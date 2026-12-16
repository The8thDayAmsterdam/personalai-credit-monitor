import Foundation
import CryptoKit

typealias Object = [String:Any]
enum BootError: Error { case missing, unsafe }
struct Profile {
    let home:URL
    let cli:URL
    var marker: URL { home.appendingPathComponent(".managed-login") }
    var enrolled:Bool { FileManager.default.fileExists(atPath:marker.path) }
    static func bundledRuntime(in bundle:URL) throws -> URL {
        let path = bundle.resolvingSymlinksInPath().appendingPathComponent("Contents/Helpers/codex")
        guard path.resolvingSymlinksInPath().path == path.path,
              FileManager.default.isExecutableFile(atPath:path.path),
              try path.resourceValues(forKeys:[.isRegularFileKey]).isRegularFile == true else {throw BootError.missing}
        let bytes = try Data(contentsOf:path,options:.mappedIfSafe)
        let digest = SHA256.hash(data:bytes).map{String(format:"%02x",$0)}.joined()
        guard digest == "0c74a23811249746933bfb63fa345d14486cd88f199701b600ea503466e27532" else {throw BootError.missing}
        return path
    }
    static func discover() throws -> Profile {
        let fm=FileManager.default
        let cli = try bundledRuntime(in: Bundle.main.bundleURL)
        let base=try fm.url(for:.applicationSupportDirectory,in:.userDomainMask,appropriateFor:nil,create:true).resolvingSymlinksInPath()
        let root=base.appendingPathComponent("PersonalAI Credit Monitor Standalone",isDirectory:true)
        let home=root.appendingPathComponent("ManagedCodex-Encrypted",isDirectory:true)
        for dir in [root,home] {
            if !fm.fileExists(atPath:dir.path) { try fm.createDirectory(at:dir,withIntermediateDirectories:false,attributes:[.posixPermissions:0o700]) }
            let a=try fm.attributesOfItem(atPath:dir.path)
            guard dir.resolvingSymlinksInPath().path == dir.path, a[.type] as? FileAttributeType == .typeDirectory,
                  (a[.ownerAccountID] as? NSNumber)?.uint32Value == getuid(),
                  ((a[.posixPermissions] as? NSNumber)?.intValue ?? 511) & 0o077 == 0 else { throw BootError.unsafe }
        }
        let defaultPath=ProcessInfo.processInfo.environment["CODEX_HOME"] ?? fm.homeDirectoryForCurrentUser.appendingPathComponent(".codex").path
        guard URL(fileURLWithPath:defaultPath).resolvingSymlinksInPath().path != home.path else { throw BootError.unsafe }
        let names=try fm.contentsOfDirectory(atPath:home.path)
        guard !names.contains("auth.json"),!names.contains("config.toml") else { throw BootError.unsafe }
        return Profile(home:home,cli:cli)
    }
}
func trustedURL(_ value:String)->URL? {
    guard let u=URL(string:value),u.scheme=="https",let host=u.host,
          ["auth.openai.com","chatgpt.com"].contains(host.lowercased()),u.user==nil,u.password==nil,u.port==nil || u.port==443 else {return nil}
    return u
}
final class Server {
    let proc=Process(), input=Pipe(), output=Pipe()
    var serial=0, stopped=false
    var replies=[Int:(Object?)->Void]()
    var event:((String,Object)->Void)?
    var disconnected:(()->Void)?
    init(_ profile:Profile) throws {
        proc.executableURL=profile.cli
        proc.currentDirectoryURL=profile.home
        proc.environment=["HOME":FileManager.default.homeDirectoryForCurrentUser.path,"CODEX_HOME":profile.home.path,"PATH":"/usr/bin:/bin","TMPDIR":NSTemporaryDirectory()]
        proc.arguments=["app-server","--listen","stdio://","--enable","secret_auth_storage","-c","cli_auth_credentials_store=\"keyring\"","-c","forced_login_method=\"chatgpt\""]
        proc.standardInput=input
        proc.standardOutput=output
        proc.standardError=FileHandle.nullDevice
        try proc.run()
        let handle=output.fileHandleForReading
        DispatchQueue.global(qos:.utility).async { [weak self] in
            var data=Data()
            while true {
                let part=handle.availableData
                if part.isEmpty { break }
                data.append(part)
                if data.count>8388608 { break }
                while let i=data.firstIndex(of:10) {
                    let line=Data(data[..<i])
                    data.removeSubrange(...i)
                    if let message=try? JSONSerialization.jsonObject(with:line) as? Object {
                        DispatchQueue.main.async { [weak self] in self?.receive(message) }
                    }
                }
            }
            DispatchQueue.main.async { [weak self] in self?.fail() }
        }
    }
    func receive(_ msg:Object) {
        guard !stopped else {return}
        if let m=msg["method"] as? String {
            if msg["id"] == nil { event?(m,msg["params"] as? Object ?? [:]) }
        } else if let id=msg["id"] as? Int {
            replies.removeValue(forKey:id)?(msg["result"] as? Object)
        }
    }
    func send(_ body:Object) {
        do {
            var bytes=try JSONSerialization.data(withJSONObject:body)
            bytes.append(10)
            try input.fileHandleForWriting.write(contentsOf:bytes)
        } catch { fail() }
    }
    func request(_ method:String,_ params:Object?=nil,_ callback:@escaping(Object?)->Void) {
        guard !stopped else {return}
        serial+=1
        let id=serial
        var body:Object=["method":method,"id":id]
        if let params {body["params"]=params}
        replies[id]=callback
        send(body)
        DispatchQueue.main.asyncAfter(deadline:.now()+30) { [weak self] in
            if self?.replies[id] != nil {self?.fail()}
        }
    }
    func fail() {
        guard !stopped else {return}
        stop()
        disconnected?()
    }
    func stop() {
        stopped=true
        replies.removeAll()
        try? input.fileHandleForWriting.close()
        if proc.isRunning {proc.terminate()}
    }
}

func loginProblem(_ description:String?) -> String {
    let text=(description ?? "").lowercased()
    if text.contains("persist_failed") || text.contains("saved locally") || text.contains("keyring") || text.contains("keychain") {
        return "OpenAI login reached local storage. Check Keychain access and try again."
    }
    if text.contains("exchange") {return "Codex could not complete the exchange with OpenAI. Check connectivity and retry."}
    if text.contains("workspace") {return "OpenAI workspace policy blocked sign-in."}
    if text.contains("cancel") {return "Sign-in cancelled."}
    if text.contains("timeout") || text.contains("timed out") {return "Sign-in timed out. Start a fresh login."}
    return "Sign-in did not finish. Close the previous login tab and retry."
}
