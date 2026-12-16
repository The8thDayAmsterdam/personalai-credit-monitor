import AppKit
import SwiftUI
import UserNotifications
signal(SIGPIPE,SIG_IGN)
final class AppDelegate:NSObject,NSApplicationDelegate,UNUserNotificationCenterDelegate {
    let model=Monitor()
    var window:NSWindow!
    var timer:Timer?
    func applicationDidFinishLaunching(_ note:Notification) {
        let menu=NSMenu()
        func add(_ name:String,_ items:[(String,Selector,String)]) {
            let item=NSMenuItem(), sub=NSMenu(title:name)
            menu.addItem(item);item.submenu=sub
            for (title,action,key) in items {sub.addItem(withTitle:title,action:action,keyEquivalent:key)}
        }
        add("Credit Monitor",[("Quit Credit Monitor",#selector(NSApplication.terminate(_:)),"q")])
        add("Edit",[("Copy",#selector(NSText.copy(_:)),"c"),("Paste",#selector(NSText.paste(_:)),"v"),("Select All",#selector(NSText.selectAll(_:)),"a")])
        NSApp.mainMenu=menu
        UNUserNotificationCenter.current().delegate=self
        window=NSWindow(contentViewController:NSHostingController(rootView:Panel(model:model)))
        window.title="PersonalAI Credit Monitor"
        window.isReleasedWhenClosed=false
        window.setContentSize(NSSize(width:690,height:720))
        window.center()
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps:true)
        timer=Timer.scheduledTimer(withTimeInterval:1,repeats:true){[weak self] _ in self?.model.tick()}
        model.start()
    }
    func userNotificationCenter(_ center:UNUserNotificationCenter,willPresent notification:UNNotification,withCompletionHandler completionHandler:@escaping(UNNotificationPresentationOptions)->Void){completionHandler([.banner])}
    func applicationShouldTerminateAfterLastWindowClosed(_ sender:NSApplication)->Bool {true}
    func applicationWillTerminate(_ note:Notification){model.server?.stop()}
}
let app=NSApplication.shared
let delegate=AppDelegate()
app.delegate=delegate
app.setActivationPolicy(.regular)
app.run()
