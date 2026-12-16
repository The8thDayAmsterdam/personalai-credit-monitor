import AppKit
import Foundation
let fm=FileManager.default
let dir=fm.temporaryDirectory.appendingPathComponent(UUID().uuidString)
try fm.createDirectory(at:dir,withIntermediateDirectories:false)
defer {try? fm.removeItem(at:dir)}
let prof=Profile(home:dir,cli:URL(fileURLWithPath:fm.currentDirectoryPath+"/Tests/fake.py"))
try Data().write(to:prof.marker)
func waitFor(_ ok:()->Bool) {
    let end=Date().addingTimeInterval(6)
    while !ok() && Date()<end {RunLoop.main.run(until:Date().addingTimeInterval(0.02))}
    precondition(ok())
}
func attach()->Monitor {
    let m=Monitor()
    m.profile=prof
    m.server=try! Server(prof)
    m.ready=true
    m.refresh()
    waitFor{ !m.busy }
    return m
}
let m=attach()
precondition(m.signed && m.plan=="plus" && m.windows.first?.remaining==8 && m.usage?.summary?.lifetimeTokens==456)
precondition(!m.warnings.isEmpty)
m.next=Date.distantPast
m.tick(); m.refresh()
waitFor{ !m.busy }
let count=try String(contentsOf:dir.appendingPathComponent("reads"),encoding:.utf8)
precondition(count=="rr")
m.measure()
waitFor{m.session != nil}
m.measure()
waitFor{!m.busy}
precondition(m.result.contains("0 tokens"))
let offline=dir.appendingPathComponent("offline")
try Data().write(to:offline)
let old=m.last
m.refresh()
waitFor{ !m.busy }
precondition(m.failures==1 && m.last==old && !m.error.isEmpty)
m.now=Date().addingTimeInterval(15000)
precondition(m.stale)
try fm.removeItem(at:offline)
m.refresh()
waitFor{ !m.busy }
precondition(m.failures==0 && m.error.isEmpty && !m.stale)
m.server?.stop()
let second=attach()
precondition(second.signed)
second.signOut(switching:false)
waitFor{ !second.busy }
precondition(!second.signed && !prof.enrolled && second.email.isEmpty)
second.server?.stop()
print("PASS synthetic account, usage, auto/manual overlap guard, session, stale, failure/recovery, profile reopen, mock logout")
