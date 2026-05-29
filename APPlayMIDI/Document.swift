import Cocoa
import AVFoundation

extension NSPasteboard.PasteboardType {
    static let typeMidi = NSPasteboard.PasteboardType(rawValue: "public.midi-audio")
}

class Document: NSDocument {
    var theMIDIPlayer: AVMIDIPlayer?
    var myData: Data?

    override init() {
        super.init()
    }

    override class var autosavesInPlace: Bool { false }

    override func makeWindowControllers() {
        let wc = WindowController(document: self)
        addWindowController(wc)
        wc.showWindow(self)
    }

    @IBAction func copy(_: Any) {
        guard let data = myData else { return }
        let pboard = NSPasteboard.general
        pboard.clearContents()
        pboard.setData(data, forType: .typeMidi)
    }

    override func read(from data: Data, ofType typeName: String) throws {
        theMIDIPlayer = try AVMIDIPlayer(data: data, soundBankURL: nil)
        myData = data
    }
}
