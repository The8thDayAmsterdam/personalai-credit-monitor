import AppKit
import SwiftUI


enum Appearance: String, CaseIterable {
    case system = "System", light = "Light", dark = "Dark"
    func apply() {
        switch self {
        case .system: NSApp.appearance = nil
        case .light: NSApp.appearance = NSAppearance(named: .aqua)
        case .dark: NSApp.appearance = NSAppearance(named: .darkAqua)
        }
    }
}

private func adaptive(_ light: NSColor, _ dark: NSColor) -> Color {
    Color(nsColor: NSColor(name: nil) { appearance in
        appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua ? dark : light
    })
}
let mint = adaptive(NSColor(srgbRed:0.0,green:0.405,blue:0.355,alpha:1),
                    NSColor(srgbRed:0.23,green:0.86,blue:0.72,alpha:1))
private let ink = adaptive(NSColor(srgbRed:0.945,green:0.958,blue:0.973,alpha:1),
                           NSColor(srgbRed:0.055,green:0.077,blue:0.106,alpha:1))
private let surface = adaptive(.white, NSColor.white.withAlphaComponent(0.047))
private let warning = adaptive(NSColor(srgbRed:0.66,green:0.27,blue:0.02,alpha:1), .systemOrange)
extension View {
    func card() -> some View {
        self.padding(18).frame(maxWidth:.infinity,alignment:.leading)
            .background(surface,in:RoundedRectangle(cornerRadius:16))
            .overlay(RoundedRectangle(cornerRadius:16).stroke(Color.primary.opacity(0.08)))
    }
}
struct QuotaCard:View {
    let q:Quota
    let now:Date
    let pace:Pace
    let prominent:Bool
    func bar(_ f:Double,_ color:Color) -> some View {
        GeometryReader { g in
            ZStack(alignment:.leading) {
                Capsule().fill(Color.primary.opacity(0.13))
                Capsule().fill(color).frame(width:g.size.width*max(0,min(1,f)))
            }
        }.frame(height:7)
    }
    var body:some View {
        VStack(alignment:.leading,spacing:11) {
            HStack {
                Text(q.title).font(.headline)
                Spacer()
                if let reset=q.window.resetsAt {
                    Label(countdown(Double(reset)-now.timeIntervalSince1970),systemImage:"clock").monospacedDigit()
                }
            }
            HStack(alignment:.firstTextBaseline) {
                Text(q.remaining.map{"\($0)%"} ?? "—")
                    .font(.system(size:prominent ? 44 : 26,weight:.semibold,design:.rounded)).foregroundColor(mint)
                Text("remaining")
                Spacer()
                if let used=q.window.usedPercent {Text("\(used)% used").foregroundColor(.secondary)}
            }
            if let r=q.remaining {bar(Double(r)/100,mint)}
            if let t=q.timeLeft(now) {
                bar(t,.indigo)
                Text("\(Int((100*t).rounded()))% of time left").foregroundColor(.secondary)
            }
            HStack {
                Text("Reset  "+Display.reset(q.window.resetsAt))
                Spacer()
                if let v=pace.hourly {
                    Text(String(format:"≈ %.2f pp/hour",v))
                }
            }.font(.callout)
            if let end=pace.estimate {
                Text("Estimated exhaustion  "+Display.stamp(end)).foregroundColor(warning)
            } else if pace.hourly == nil {
                Text("Pace needs 3 samples over 30 min in one window.").font(.caption).foregroundColor(.secondary)
            } else {Text("No exhaustion projected before reset at this pace.").font(.caption)}
        }.card()
    }
}
struct Panel:View {
    @ObservedObject var model:Monitor
    @AppStorage("appearance") var appearance: Appearance = .dark
    @AppStorage("alias") var alias=""
    var identity:String {
        if !model.name.isEmpty {return model.name}
        if !alias.isEmpty {return alias}
        if model.email.isEmpty {return "ChatGPT account"}
        return model.reveal ? model.email : String(model.email.prefix(1))+"•••@•••"
    }
    var body:some View {
        VStack(alignment:.leading,spacing:16) {
            HStack(spacing:12) {
                Image(nsImage:NSApp.applicationIconImage).resizable().frame(width:36,height:36)
                Text("Credit Monitor").font(.title2.bold())
                Spacer()
                if model.busy {ProgressView().controlSize(.small)}
                if model.signed {
                    Button { model.page=2 } label: {
                        Label(identity+"  ·  "+model.plan.capitalized,systemImage:"person.crop.circle")
                            .lineLimit(1).truncationMode(.middle)
                    }.buttonStyle(.plain)
                    Button(action:model.refresh) {Label("Refresh",systemImage:"arrow.clockwise")}
                        .keyboardShortcut("r").disabled(model.busy)
                }
            }
            if model.signed {
                Picker("View",selection:$model.page) {
                    Text("Overview").tag(0);Text("Activity").tag(1);Text("Account").tag(2);Text("Settings").tag(3)
                }.labelsHidden().pickerStyle(.segmented)
                if !model.error.isEmpty {Text(model.error).foregroundColor(warning)}
                ScrollView {
                    VStack(alignment:.leading,spacing:14) {
                        if model.page==0 {overview}
                        if model.page==1 {activity}
                        if model.page==2 {account}
                        if model.page==3 {settings}
                    }.padding(.horizontal,2)
                }
            } else {welcome}
            Divider()
            HStack {
                Circle().fill(model.stale || !model.error.isEmpty ? warning : mint).frame(width:7,height:7)
                Text(model.stale ? "Stale · "+model.status : model.status)
                Spacer()
                if let d=model.last {Text("Last read  "+Display.stamp(d))}
                if let next=model.next {Text("Next  "+Display.stamp(next,timeOnly:true))}
            }.font(.caption).foregroundColor(.secondary)
        }.padding(24).frame(minWidth:610,idealWidth:690,minHeight:580,idealHeight:720)
        .background(ink).tint(mint)
        .environment(\.locale, Display.locale)
        .onAppear { appearance.apply() }
        .onChange(of:appearance) { $0.apply() }
        .onChange(of:model.signed) { _ in model.reveal=false;model.page=0 }
        .alert(model.switching ? "Change ChatGPT session?" : "Sign out of Credit Monitor?",isPresented:$model.confirm) {
            Button("Cancel",role:.cancel){}
            Button("Sign out",role:.destructive){alias="";model.signOut(switching:model.switching)}
        } message:{Text("Ends the monitor’s session and clears this view. Your browser may still remember your account.")}
    }
    var welcome:some View {
        VStack(spacing:22) {
            Spacer()
            Image(systemName:"chart.bar.xaxis").font(.system(size:44)).foregroundColor(mint)
                .frame(width:92,height:92).background(mint.opacity(0.10),in:RoundedRectangle(cornerRadius:26))
            Text("Your usage, at a glance").font(.largeTitle.bold())
            Text("Track your allowance, reset times and daily tokens.\nSign in through OpenAI in your browser.").foregroundColor(.secondary).multilineTextAlignment(.center)
            if model.login != nil {
                Button("Cancel sign-in",action:model.cancel).controlSize(.large)
            } else if model.ready {
                Button("Sign in with ChatGPT",action:model.signIn)
                    .controlSize(.large).buttonStyle(.borderedProminent).disabled(model.busy)
            } else if !model.busy {
                Button("Retry",action:model.start)
                Text("If this continues, reinstall PersonalAI Credit Monitor.").font(.callout)
            }
            if !model.error.isEmpty {Text(model.error).foregroundColor(warning)}
            Label("Your sign-in is protected by macOS Keychain.",systemImage:"lock.shield")
                .font(.callout).foregroundColor(.secondary)
            Spacer()
        }.frame(maxWidth:.infinity)
    }
    @ViewBuilder var overview:some View {
        ForEach(model.warnings,id:\.self) { s in Label(s,systemImage:"exclamationmark.triangle").foregroundColor(warning) }
        if model.windows.isEmpty {Text("No allowance windows reported.").card()}
        ForEach(model.windows) {q in
            QuotaCard(q:q,now:model.now,pace:model.pace[q.id] ?? Pace(),prominent:q.id==model.windows.first?.id)
        }
        HStack {
            VStack(alignment:.leading,spacing:5) {
                Text("Additional credits").font(.headline)
                Text("Reported balance · Separate from plan limits").foregroundColor(.secondary)
            }
            Spacer()
            Text(model.rates?.rateLimits.credits?.label ?? "—").font(.title.bold()).textSelection(.enabled)
        }.card()
        Text("Usage is account-wide. Estimates use observations from this run only.").font(.callout).foregroundColor(.secondary)
    }
    var activity:some View {
        let days=Array((model.usage?.days ?? []).suffix(30))
        return VStack(alignment:.leading,spacing:16) {
            TokenHistory(model:model,days:days)
            VStack(alignment:.leading,spacing:10) {
                HStack {
                    Text("Account-wide measurement").font(.headline)
                    HelpDot(model:model, text:TokenText.session)
                    Spacer()
                    Button(model.session == nil ? "Start measurement" : "Stop measurement",action:model.measure).disabled(model.busy)
                }
                if let s=model.session {Text("Since "+Display.stamp(s.date)+" · "+s.difference(tokens:model.usage?.summary?.lifetimeTokens,windows:model.windows))}
                if !model.result.isEmpty {Text(model.result).textSelection(.enabled)}
                Text("Includes other clients. Reporting can lag. pp = percentage points. Token totals do not indicate credit spend.").foregroundColor(.secondary)
            }.card()
        }
    }
    var account:some View {
        VStack(alignment:.leading,spacing:16) {
            Text("Sign in with ChatGPT").font(.title3.bold())
            LabeledContent("Active account",value:identity)
            LabeledContent("Email",value:model.email.isEmpty ? "Unavailable" : (model.reveal ? model.email : "Hidden"))
            Toggle("Show email",isOn:$model.reveal)
            LabeledContent("Subscription",value:model.plan.capitalized)
            if !model.workspace.isEmpty {LabeledContent("Workspace",value:model.workspace)}
            LabeledContent("Connection",value:model.status)
            if model.name.isEmpty {TextField("Local display name (optional)",text:$alias).textFieldStyle(.roundedBorder)}
            Text("This device only. Built-in Codex 0.178.0 uses a separate Keychain session.").foregroundColor(.secondary)
            Divider()
            HStack {
                Button("Sign in again / Switch account"){model.switching=true;model.confirm=true}
                Button("Sign out"){model.switching=false;model.confirm=true}
            }.disabled(model.busy || !model.ready)
            Text("To switch, select another account on OpenAI’s sign-in page.").foregroundColor(.secondary)
        }.card()
    }
    var settings:some View {
        VStack(alignment:.leading,spacing:14) {
            HStack {
                Text("Appearance").font(.title3.bold())
                Spacer()
                Picker("Appearance", selection:$appearance) {
                    ForEach(Appearance.allCases, id:\.self) { option in
                        Text(option.rawValue).tag(option)
                    }
                }.labelsHidden().pickerStyle(.segmented).frame(width:255)
            }
            Divider()
            Text("Refresh & alerts").font(.title3.bold())
            Picker("Automatic refresh",selection:$model.interval) {
                Text("Manual").tag(0)
                ForEach([5,15,30,60],id:\.self){Text("\($0) minutes").tag($0)}
            }
            Text("Failures increase the delay. Four consecutive failures pause polling until you refresh manually.").foregroundColor(.secondary)
            Divider()
            Stepper("Low allowance: \(model.policy.threshold)%",value:$model.policy.threshold,in:0...90,step:5)
            Stepper("Rapid use: \(model.policy.rapid) pp/hour",value:$model.policy.rapid,in:0...50)
            Stepper("Estimated exhaustion within \(model.policy.soon) hours",value:$model.policy.soon,in:0...48)
            Text("Set a threshold to zero to disable it.").foregroundColor(.secondary)
            Stepper("Stale after \(model.policy.stale) minutes",value:$model.policy.stale,in:5...240,step:5)
            Toggle("Warn on connection problems",isOn:$model.warnConnection)
            Toggle("macOS notifications",isOn:$model.notify)
            Text(model.alertHelp.isEmpty ? "Generic alerts only, at most once per hour while running." : model.alertHelp).foregroundColor(.secondary)
        }.card()
    }
}
