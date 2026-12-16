import Foundation

struct Window: Decodable, Equatable {
    let usedPercent: Int?
    let windowDurationMins: Int?
    let resetsAt: Int?
}
struct Credits: Decodable {
    let hasCredits: Bool?
    let unlimited: Bool?
    let balance: String?
    var label: String {
        if unlimited == true { return "Unlimited" }
        if let text = balance?.trimmingCharacters(in: .whitespacesAndNewlines), !text.isEmpty { return String(text.prefix(48)) }
        return hasCredits == false ? "No credits" : "—"
    }
}
struct Individual: Decodable {
    let remainingPercent: Int?
    let resetsAt: Int?
}
struct Limits: Decodable {
    let credits: Credits?
    let primary: Window?
    let secondary: Window?
    let limitName: String?
    let limitId: String?
    let individualLimit: Individual?
}
struct Quota: Identifiable {
    let id: String
    let title: String
    let window: Window
    var remaining: Int? { window.usedPercent.map { max(0,100-$0) } }
    var weekly: Bool { window.windowDurationMins == 10080 }
    func timeLeft(_ now: Date) -> Double? {
        guard let end = window.resetsAt, let m = window.windowDurationMins, m > 0 else { return nil }
        return min(1,max(0,(Double(end)-now.timeIntervalSince1970)/(Double(m)*60)))
    }
}
struct RateReply: Decodable {
    let rateLimits: Limits
    let rateLimitsByLimitId: [String:Limits]?
    var windows: [Quota] {
        var list = [Quota]()
        func append(_ limits: Limits, key: String) {
            let group = limits.limitId ?? key
            let name = limits.limitName ?? group
            func add(_ slot:String,_ w:Window?) {
                guard let w else { return }
                let id = group + "/" + slot
                if list.contains(where: { $0.id == id && $0.window == w }) { return }
                let period = w.windowDurationMins.map { m in
                    m == 10080 ? "Weekly" : (m % 1440 == 0 ? "\(m/1440) days" : (m % 60 == 0 ? "\(m/60)h" : "\(m) min"))
                } ?? slot
                list.append(Quota(id:id + (list.contains{ $0.id == id } ? "/"+key : ""),title:name+" · "+period,window:w))
            }
            add("Primary",limits.primary)
            add("Secondary",limits.secondary)
            if let i = limits.individualLimit {
                add("Individual",Window(usedPercent:i.remainingPercent.map{100-$0},windowDurationMins:nil,resetsAt:i.resetsAt))
            }
        }
        append(rateLimits,key:"codex")
        for (k,v) in (rateLimitsByLimitId ?? [:]).sorted(by:{$0.key<$1.key}) { append(v,key:k) }
        return list.filter{$0.weekly}+list.filter{!$0.weekly}
    }
}
struct Summary: Decodable {
    let lifetimeTokens: Int?
    let peakDailyTokens: Int?
}
struct Bucket: Decodable { let startDate:String; let tokens:Int }
struct Usage: Decodable {
    let summary: Summary?
    let dailyUsageBuckets: [Bucket]?
    var days: [Bucket] { (dailyUsageBuckets ?? []).sorted{$0.startDate<$1.startDate} }
    var recordDays:[Bucket] {
        guard let peak=summary?.peakDailyTokens else {return []}
        return days.filter { $0.tokens == peak }
    }
    var recordDate:String {
        let matches=recordDays
        guard let latest=matches.last else {return "Date unavailable"}
        return TokenText.date(latest.startDate,full:true) + (matches.count>1 ? "  (+\(matches.count-1))" : "")
    }
    var recordHelp:String {
        guard let peak=summary?.peakDailyTokens else {return TokenText.peak}
        let matches=recordDays
        let dateInfo=matches.suffix(3).reversed().map{TokenText.date($0.startDate,full:true)}.joined(separator:", ")
        let note=matches.isEmpty ? "No matching date in the available daily readings." :
            (matches.count>3 ? "Latest three matching days: " : "") + dateInfo
        return Display.number(peak)+" tokens · "+note+"\n\n"+TokenText.peak
    }
    func comparisonText(detail:Bool)->String {
        let pair=days.suffix(2)
        guard pair.count==2,let prior=pair.first,let last=pair.last else {return "Two reported days needed for comparison"}
        let delta=last.tokens-prior.tokens
        let signed=(delta>0 ? "+" : "")+Display.number(delta)
        if !detail {return TokenText.date(last.startDate)+" vs "+TokenText.date(prior.startDate)+"   "+signed}
        let rows=[last,prior].map {TokenText.date($0.startDate,full:true)+" · "+Display.number($0.tokens)+" tokens"}
        return signed+" tokens\n"+rows.joined(separator:"\n")+"\n\n"+TokenText.change
    }
    var comparison:String {comparisonText(detail:false)}
}
struct Sample {
    let date:Date
    let used:Int
    let reset:Int
}
struct Pace {
    var points = [Sample]()
    mutating func add(_ q:Quota, at date:Date) {
        guard let reset=q.window.resetsAt, let used=q.window.usedPercent, Double(reset)>date.timeIntervalSince1970 else { points=[]; return }
        if let last=points.last, last.reset != reset || last.used > used || date < last.date { points=[] }
        points.removeAll{date.timeIntervalSince($0.date)>86400}
        if let last=points.last, date.timeIntervalSince(last.date)<60 { return }
        points.append(Sample(date:date,used:used,reset:reset))
    }
    var hourly:Double? {
        guard points.count>=3, let first=points.first, let last=points.last else { return nil }
        let dt=last.date.timeIntervalSince(first.date)
        guard dt>=1800 else { return nil }
        return Double(last.used-first.used)*3600/dt
    }
    var estimate:Date? {
        guard let speed=hourly, speed>0, let last=points.last, last.used<100 else { return nil }
        let end=last.date.addingTimeInterval(Double(100-last.used)*3600/speed)
        return end.timeIntervalSince1970<Double(last.reset) ? end : nil
    }
}
struct Measurement {
    let date:Date
    let tokens:Int?
    let windows:[Quota]
    func difference(tokens current:Int?, windows other:[Quota])->String {
        var parts=[String]()
        if let current,let tokens,current>=tokens { parts.append(Display.number(current-tokens)+" tokens") }
        for q in windows {
            guard let reset=q.window.resetsAt,let a=q.remaining,let b=other.first(where:{$0.id==q.id && $0.window.resetsAt==reset})?.remaining, a>=b else { continue }
            parts.append(q.title+" −\(a-b) pp")
        }
        return parts.isEmpty ? "No comparable measurements" : parts.joined(separator:" · ")
    }
}
func countdown(_ seconds:Double)->String {
    if seconds<=0 { return "Reset due" }
    let n=Int(seconds.rounded(.up))
    return String(format:"%dd %02d:%02d:%02d",n/86400,(n/3600)%24,(n/60)%60,n%60)
}
struct Policy {
    var threshold=20, rapid=5, soon=6, stale=30
    func warnings(_ q: Quota, _ pace:Pace, now:Date)->[String] {
        var reasons=[String]()
        if threshold>0, let r=q.remaining, r<=threshold { reasons.append("Low allowance") }
        if rapid>0, let h=pace.hourly, h>=Double(rapid) { reasons.append("Rapid consumption") }
        if soon>0, let end=pace.estimate, end.timeIntervalSince(now)<=Double(soon*3600) { reasons.append("Exhaustion forecast soon") }
        return reasons
    }
}
func delay(_ minutes:Int, failures:Int)->Double {
    min(21600,Double(max(5,minutes)*60)*pow(2,Double(min(5,max(0,failures)))))
}
