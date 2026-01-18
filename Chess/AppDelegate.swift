import Cocoa

@main
class AppDelegate: NSObject, NSApplicationDelegate {
    var window: NSWindow!
    var chessView: Chess3DView!

    func applicationDidFinishLaunching(_ aNotification: Notification) {
        let windowWidth: CGFloat = 800
        let windowHeight: CGFloat = 800
        let screenFrame = NSScreen.main?.frame ?? .zero
        let windowFrame = NSRect(
            x: (screenFrame.width - windowWidth) / 2,
            y: (screenFrame.height - windowHeight) / 2,
            width: windowWidth,
            height: windowHeight
        )
        
        window = NSWindow(
            contentRect: windowFrame,
            styleMask: [.titled, .closable, .miniaturizable, .resizable],
            backing: .buffered,
            defer: false
        )
        window.title = "3D Chess"
        window.isReleasedWhenClosed = false
        
        chessView = Chess3DView(frame: window.contentView!.bounds)
        chessView.autoresizingMask = [.width, .height]
        window.contentView = chessView
        window.makeKeyAndOrderFront(nil)
        
        NSApp.activate(ignoringOtherApps: true)
    }
    
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        return true
    }
}
