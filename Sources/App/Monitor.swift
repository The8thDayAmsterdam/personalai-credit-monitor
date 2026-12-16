import AppKit
import SwiftUI
import UserNotifications

final class Monitor: ObservableObject {
    @Published var hoverHint:String?
    @Published var hoverDay:String?
    @Published var pinnedDay:String?
    var displayedDay:String? { pinnedDay ?? hoverDay }
    func selectDay(_ key:String?) {
        hoverHint=nil
        hoverDay=nil
        pinnedDay = pinnedDay == key ? nil : key
    }
    @Published var page=0
    @Published var confirm=false
    @Published var switching=false
    @Published var reveal=false
    @Published var now=Date()
    @Published var busy=false
    @Published var ready=false
    @Published var signed=false
    @Published var missing=false
    @Published var status="Starting Codex…"
    @Published var email=""
    @Published var plan=""
    @Published var name=""
    @Published var workspace=""
    @Published var login:String?
    @Published var last:Date?
    @Published var rates:RateReply?
    @Published var usage:Usage?
    @Published var session:Measurement?
    @Published var result=""
    @Published var error=""
    @Published var next:Date?
    @Published var pace=[String:Pace]()
    @Published var interval=UserDefaults.standard.object(forKey:"minutes") as? Int ?? 15 {
        didSet { save(interval,"minutes"); schedule() }
    }
    @Published var notify=UserDefaults.standard.bool(forKey:"alerts") {
        didSet { save(notify,"alerts"); if notify {authorize()} }
    }
    @Published var policy=Policy() {
        didSet {save([policy.threshold,policy.rapid,policy.soon,policy.stale],"policy")}
    }
    @Published var warnConnection=true { didSet {save(!warnConnection,"muteOffline")} }
    @Published var alertHelp=""
    var server:Server?,profile:Profile?,identity="",failures=0, loginStart=Date()
    var measuring=false
    var lastAlert=Date.distantPast, noticePending=false
    var stale:Bool { last.map{now.timeIntervalSince($0)>Double(policy.stale*60)} ?? false }
    var windows:[Quota] {rates?.windows ?? []}
    var warnings:[String] {
        var list=[String]()
        if !error.isEmpty && warnConnection { list.append("Connection or account check required") }
        if stale {list.append("Stale readings")}
        if !stale && error.isEmpty {
            for q in windows {
                let w=policy.warnings(q,pace[q.id] ?? Pace(),now:now)
                if !w.isEmpty {list.append(q.title+" · "+w.joined(separator:", "))}
            }
        }
        return list
    }
    init() {
        let d=UserDefaults.standard
        if let a=d.array(forKey:"policy") as? [Int],a.count==4 {policy=Policy(threshold:a[0],rapid:a[1],soon:a[2],stale:a[3])}
        warnConnection = !d.bool(forKey:"muteOffline")
    }
    func save(_ value:Any,_ key:String) {UserDefaults.standard.set(value,forKey:key)}
    func authorize() {
        UNUserNotificationCenter.current().requestAuthorization(options:[.alert,.sound]) { ok,_ in
            DispatchQueue.main.async {self.alertHelp=ok ? "Notifications allowed" : "Allow notifications in System Settings."}
        }
    }
    func alert() {
        guard notify,!warnings.isEmpty,now.timeIntervalSince(lastAlert)>3600 else{return}
        lastAlert=now
        let c=UNMutableNotificationContent()
        c.title="Credit Monitor"
        c.body="Check your usage or connection in the app."
        UNUserNotificationCenter.current().add(UNNotificationRequest(identifier:"monitor",content:c,trigger:nil)) { err in
            if err != nil { DispatchQueue.main.async {self.alertHelp="Notification unavailable. Check macOS permissions."} }
        }
    }
    func schedule() {
        next=interval>0 && signed && failures<4 ? Date().addingTimeInterval(delay(interval,failures:failures)) : nil
    }
    func tick() {
        now=Date()
        if login != nil && now.timeIntervalSince(loginStart)>300 {cancel();return}
        if !busy,let next,next<=now {refresh()}
        if signed && !busy {alert()}
    }
    func start() {
        server?.stop()
        ready=false; busy=true; missing=false; error=""; next=nil; login=nil
        status="Checking private session…"
        do {
            let p=try Profile.discover()
            profile=p
            let client=try Server(p)
            server=client
            client.disconnected={ [weak self] in
                self?.ready=false;self?.login=nil
                self?.failed("The built-in account service stopped or timed out. Retry.")
            }
            client.event={ [weak self] m,p in self?.event(m,p) }
            client.request("initialize",["clientInfo":["name":"personalai_credit_monitor","version":"0.4.1"]]) { [weak self] a in
                guard let self else{return}
                guard a != nil else {self.block("The built-in account service did not initialize.");return}
                client.send(["method":"initialized"])
                self.ready=true
                self.account()
            }
        } catch BootError.missing { missing=true;block("The built-in account service is missing or damaged. Restore the complete app.") }
        catch {block("Private profile or runtime unavailable. Check permissions and Keychain.")}
    }
    func block(_ text:String) {
        server?.stop(); ready=false; clear(); failed(text)
    }
    func failed(_ text:String) {
        measuring=false;busy=false;failures+=1;error=text;status="Unavailable";schedule();alert()
    }
    func clear() {
        selectDay(nil)
        identity=""; signed=false;email="";plan="";name="";workspace=""
        measuring=false;session=nil;result="";last=nil;usage=nil;rates=nil;pace=[:];next=nil;noticePending=false
    }
    func account() {
        busy=true
        server?.request("account/read",["refreshToken":false]) { [weak self] data in
            guard let self else{return}
            guard let data, let value=data["account"] else {self.failed("Cannot verify account. Check Keychain or retry.");return}
            if value is NSNull {
                self.clear();self.busy=false;self.error="";self.status="Signed out";return
            }
            guard let a=value as? Object,a["type"] as? String=="chatgpt",self.profile?.enrolled==true else {
                self.block("Unrecognized session. Account actions disabled for safety.");return
            }
            let key=(data["userId"] as? String ?? "")+"|"+(a["email"] as? String ?? "")+"|"+(a["workspaceName"] as? String ?? "")
            if self.identity != key {let measuring=self.measuring;self.clear();self.measuring=measuring;self.reveal=false;self.page=0}
            self.identity=key;self.signed=true
            self.email=a["email"] as? String ?? ""
            self.name=a["name"] as? String ?? ""
            self.workspace=a["workspaceName"] as? String ?? ""
            self.plan=a["planType"] as? String ?? "Unavailable"
            self.read()
        }
    }
    func event(_ method:String,_ p:Object) {
        switch method {
        case "account/login/completed":
            guard let id=login,p["loginId"] as? String==id else{return}
            login=nil;busy=false
            guard p["success"] as? Bool==true,let profile else {failed(loginProblem(p["error"] as? String));return}
            do { try Data("managed".utf8).write(to:profile.marker,options:.atomic) }
            catch {block("Cannot confirm local session ownership.");return}
            NSApp.activate(ignoringOtherApps:true)
            NSApp.windows.first(where:{$0.title=="PersonalAI Credit Monitor"})?.makeKeyAndOrderFront(nil)
            account()
        case "account/updated":
            if signed && !busy && login==nil && (p["authMode"] is NSNull || (p["planType"] as? String).map{$0 != plan} == true) {account()}
        case "account/rateLimits/updated":
            if signed && !busy && !noticePending && failures==0 {
                noticePending=true
                DispatchQueue.main.asyncAfter(deadline:.now()+5) { [weak self] in
                    guard let self,self.noticePending else{return}
                    self.noticePending=false
                    if self.signed && !self.busy && Date().timeIntervalSince(self.last ?? .distantPast)>60 {self.refresh()}
                }
            }
        default: break
        }
    }
    func signIn() {
        guard ready,!busy,!signed,login==nil else{return}
        busy=true;error="";status="Starting secure login…"
        server?.request("account/login/start",["type":"chatgpt"]) { [weak self] answer in
            guard let self else{return}
            guard let id=answer?["loginId"] as? String,let address=answer?["authUrl"] as? String,let url=trustedURL(address) else {
                self.block("Official sign-in is unavailable. Try again later.");return
            }
            self.login=id;self.loginStart=Date();self.status="Finish sign-in in your browser"
            let ws=NSWorkspace.shared
            if let chrome=ws.urlForApplication(withBundleIdentifier:"com.google.Chrome") {
                ws.open([url],withApplicationAt:chrome,configuration:NSWorkspace.OpenConfiguration()) { _,err in
                    if err != nil { DispatchQueue.main.async {if self.login==id && !ws.open(url) {self.cancel()} } }
                }
            } else if !ws.open(url) {self.cancel()}
        }
    }
    func cancel() {
        guard let id=login else{return}
        login=nil;status="Cancelling…"
        server?.request("account/login/cancel",["loginId":id]) { [weak self] _ in self?.account() }
    }
    func signOut(switching:Bool) {
        guard signed,ready,!busy,profile?.enrolled==true else{return}
        busy=true;next=nil
        server?.request("account/logout") { [weak self] a in
            guard let self else{return}
            guard a != nil else {self.failed("Sign-out unconfirmed. Verify the connection.");return}
            self.server?.request("account/read",["refreshToken":false]) { [weak self] data in
                guard let self else{return}
                guard data?["account"] is NSNull else {self.block("Sign-out unconfirmed. Retry safely.");return}
                if let marker=self.profile?.marker {try? FileManager.default.removeItem(at:marker)}
                self.clear();self.busy=false;self.error="";self.status="Signed out"
                if switching {self.signIn()}
            }
        }
    }
    func refresh() {
        guard !busy else{return}
        next=nil
        if !ready {start()} else {account()}
    }
    func decode<T:Decodable>(_ obj:Object?,_ type:T.Type)->T? {
        guard let obj,let data=try? JSONSerialization.data(withJSONObject:obj) else{return nil}
        return try? JSONDecoder().decode(type,from:data)
    }
    func read() {
        status="Refreshing…"
        server?.request("account/rateLimits/read") { [weak self] a in
            guard let self else{return}
            let limits=self.decode(a,RateReply.self)
            self.server?.request("account/usage/read") { [weak self] b in
                guard let self else{return}
                let u=self.decode(b,Usage.self)
                self.busy=false; self.now=Date()
                guard limits != nil || u?.summary != nil else {
                    self.failed("Reads failed. Check connection or sign in again.");return
                }
                self.rates=limits;self.usage=u;self.last=self.now
                for q in self.windows {self.pace[q.id,default:Pace()].add(q,at:self.now)}
                let full=limits != nil && u?.summary != nil
                self.status=full ? "Current" : "Partial"
                self.error=full ? "" : "Some account readings are unavailable."
                self.failures=full ? 0 : self.failures+1
                if self.measuring {self.measuring=false;if full {self.capture()} else {self.result="Session needs a complete reading."}}
                self.schedule();self.alert()
            }
        }
    }
    func measure() { guard !busy,signed else{return};measuring=true;refresh() }
    func capture() {
        if let s=session {
            result=s.difference(tokens:usage?.summary?.lifetimeTokens,windows:windows)
            session=nil
        } else {
            session=Measurement(date:last ?? now,tokens:usage?.summary?.lifetimeTokens,windows:windows)
            result=""
        }
    }
}
