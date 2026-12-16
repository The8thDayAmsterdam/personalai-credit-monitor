import Foundation
let json=#"{"rateLimits":{"credits":{"balance":"17.50","unlimited":false},"primary":{"usedPercent":35,"resetsAt":2000000000,"windowDurationMins":300},"secondary":{"usedPercent":90,"windowDurationMins":10080,"resetsAt":2000000000}},"rateLimitsByLimitId":{"review":{"primary":{"usedPercent":1}}}}"#
let r=try JSONDecoder().decode(RateReply.self,from:Data(json.utf8))
precondition(r.windows.count==3 && r.windows[0].weekly && r.windows[0].remaining==10 && r.rateLimits.credits?.label=="17.50")
let u=try JSONDecoder().decode(Usage.self,from:Data(#"{"dailyUsageBuckets":[{"startDate":"2026-01-03","tokens":100},{"startDate":"2026-01-02","tokens":12}]}"#.utf8))
precondition(u.comparison.contains("88"))
let now=Date(timeIntervalSince1970:1999900000)
var p=Pace()
func q(_ n:Int)->Quota {Quota(id:"test",title:"Test",window:Window(usedPercent:n,windowDurationMins:10080,resetsAt:2000000000))}
p.add(q(80),at:now);p.add(q(85),at:now.addingTimeInterval(900))
precondition(p.estimate==nil)
p.add(q(90),at:now.addingTimeInterval(1800))
precondition(p.hourly==20 && p.estimate==now.addingTimeInterval(3600))
precondition(Policy().warnings(q(90),p,now:now).count==3)
precondition(q(90).timeLeft(now) != nil)
p.add(q(2),at:now.addingTimeInterval(1900))
precondition(p.hourly==nil)
precondition(countdown(90061)=="1d 01:01:01" && countdown(-1)=="Reset due")
precondition(delay(5,failures:1)==600 && delay(5,failures:0)==300)
precondition(trustedURL("https://auth.openai.com/authorize") != nil && trustedURL("https://example.com") == nil)
let diff=Measurement(date:now,tokens:50,windows:[q(80)]).difference(tokens:60,windows:[q(90)])
precondition(diff.contains("10 tokens") && diff.contains("10 pp"))
print("PASS multiple windows, balance, history, session, forecasts, alerts, reset, countdown, backoff, URL policy")
precondition(loginProblem("persist_failed").contains("Keychain") && loginProblem("Token exchange failed").contains("exchange"))
print("PASS safe sign-in categories")
for n in 1...30 {
    for w in [380.0,450,535,710] {
        let t=TokenText.ticks(n,width:w)
        precondition(t.first==0 && t.last==n-1)
        let x=t.map{min(w-34,max(34,w*(Double($0)+0.5)/Double(n)))}
        for (a,b) in zip(x,x.dropFirst()) {precondition(b-a>=68)}
    }
}
precondition(!TokenText.compact(150000000).contains("E"))
print("PASS axis spacing 120 cases",TokenText.date("2026-12-15"),TokenText.compact(150000000))
func sample(_ numbers:[Int],peak:Int)->Usage {
    Usage(summary:Summary(lifetimeTokens:nil,peakDailyTokens:peak),dailyUsageBuckets:numbers.enumerated().map {Bucket(startDate:"2026-01-0"+String($0.offset+1),tokens:$0.element)})
}
let tie=sample([50,10,50],peak:50)
precondition(tie.recordDate.contains("(+1)") && tie.recordHelp.contains(TokenText.date("2026-01-01",full:true)))
precondition(sample([10],peak:20).recordDays.isEmpty)
precondition(sample([50,10],peak:50).recordDate==TokenText.date("2026-01-01",full:true))
for (values,expected) in [([50,10],"-40"),([10,50],"+40"),([50,50],"0")] {
    let report=sample(values,peak:50).comparisonText(detail:true)
    precondition(report.hasPrefix(expected+" tokens") && report.contains(TokenText.date("2026-01-02",full:true)))
}
print("PASS record date, tie, absent record and signed comparison details")

precondition(Display.number(1234567) == "1,234,567")
precondition(TokenText.date("2026-12-15",full:true) == "Dec 15, 2026")
precondition(TokenText.compact(1500000) == "1.5M")
precondition(TokenText.peak.hasPrefix("The most tokens"))
print("PASS English dates, grouping, abbreviations and help")
let fixture=FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
let helper=fixture.appendingPathComponent("Contents/Helpers/codex")
try FileManager.default.createDirectory(at:helper.deletingLastPathComponent(),withIntermediateDirectories:true)
defer {try? FileManager.default.removeItem(at:fixture)}
precondition((try? Profile.bundledRuntime(in:fixture)) == nil)
try Data("invalid".utf8).write(to:helper)
try FileManager.default.setAttributes([.posixPermissions:0o700],ofItemAtPath:helper.path)
precondition((try? Profile.bundledRuntime(in:fixture)) == nil)
try FileManager.default.removeItem(at:helper)
try FileManager.default.createSymbolicLink(atPath:helper.path,withDestinationPath:"/usr/bin/true")
precondition((try? Profile.bundledRuntime(in:fixture)) == nil)
print("PASS missing, invalid and linked runtime refused")
