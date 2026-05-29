import Cocoa

class WindowController: NSWindowController {

    convenience init(document: Document) {
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 480, height: 120),
            styleMask: [.titled, .closable, .miniaturizable, .resizable],
            backing: .buffered,
            defer: false
        )
        window.title = "APPlayMIDI"
        window.isReleasedWhenClosed = false
        window.center()
        window.contentMinSize = NSSize(width: 380, height: 100)

        // Wire the ViewController to the document before the window is shown
        // so viewDidAppear can immediately access the MIDI player.
        let viewController = ViewController(document: document)
        window.contentViewController = viewController

        self.init(window: window)
        shouldCascadeWindows = true
        self.document = document
    }

    override func windowDidLoad() {
        super.windowDidLoad()
    }
}
