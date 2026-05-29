import Cocoa
import AVFoundation

class ViewController: NSViewController {

    private let document: Document

    init(document: Document) {
        self.document = document
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) not supported")
    }

    var viewMIDIPlayer: AVMIDIPlayer? {
        return document.theMIDIPlayer
    }

    private var myTimer: Timer?
    private var playGeneration = 0

    // MARK: - UI Elements

    private let currentTimeField = NSTextField(labelWithString: "00:00:00")
    private let endTimeField     = NSTextField(labelWithString: "00:00:00")
    private let theSlider        = NSSlider()
    private let playButton       = NSButton()
    private let rewindButton     = NSButton()
    private let loopCheckbox     = NSButton(checkboxWithTitle: "Loop", target: nil, action: nil)

    // MARK: - View Lifecycle

    override func loadView() {
        view = NSView(frame: NSRect(x: 0, y: 0, width: 480, height: 100))
        view.wantsLayer = true
        setupControls()
        setupLayout()
    }

    override func viewDidAppear() {
        super.viewDidAppear()
        guard let midiPlayer = viewMIDIPlayer else { return }

        if let url = document.fileURL {
            view.window?.title = url.lastPathComponent
            view.window?.representedURL = url
        }

        theSlider.maxValue = midiPlayer.duration
        midiPlayer.prepareToPlay()
        endTimeField.stringValue = formattedTimeString(midiPlayer.duration)

        myTimer = Timer.scheduledTimer(timeInterval: 0.1, target: self,
                                       selector: #selector(updateDisplay),
                                       userInfo: nil, repeats: true)

        view.window?.makeFirstResponder(view)
    }

    override func viewDidDisappear() {
        super.viewDidDisappear()
        document.theMIDIPlayer = nil
        myTimer?.invalidate()
        myTimer = nil
    }

    // MARK: - First Responder

    override var acceptsFirstResponder: Bool { true }

    override func keyDown(with event: NSEvent) {
        switch event.keyCode {
        case 49: // Space
            playSwitch(playButton)
        default:
            super.keyDown(with: event)
        }
    }

    // MARK: - Controls Setup

    private func setupControls() {
        let monoFont = NSFont.monospacedDigitSystemFont(ofSize: 13, weight: .regular)
        currentTimeField.font = monoFont
        endTimeField.font     = monoFont
        currentTimeField.alignment = .center
        endTimeField.alignment     = .center

        theSlider.sliderType   = .linear
        theSlider.minValue     = 0
        theSlider.isContinuous = false
        theSlider.target       = self
        theSlider.action       = #selector(moveSlider(_:))

        playButton.bezelStyle     = .rounded
        playButton.setButtonType(.toggle)
        playButton.image          = NSImage(systemSymbolName: "play.fill", accessibilityDescription: "Play")
        playButton.alternateImage = NSImage(systemSymbolName: "pause.fill", accessibilityDescription: "Pause")
        playButton.imageScaling   = .scaleProportionallyDown
        playButton.target         = self
        playButton.action         = #selector(playSwitch(_:))
        playButton.setAccessibilityLabel("Play / Pause")

        rewindButton.bezelStyle   = .rounded
        rewindButton.image        = NSImage(systemSymbolName: "backward.end.fill", accessibilityDescription: "Rewind")
        rewindButton.imageScaling = .scaleProportionallyDown
        rewindButton.target       = self
        rewindButton.action       = #selector(backToStart(_:))
        rewindButton.setAccessibilityLabel("Rewind to Start")

        loopCheckbox.target = self
        loopCheckbox.action = #selector(loopToggled(_:))
        loopCheckbox.setAccessibilityLabel("Loop")
    }

    private func setupLayout() {
        let controls: [NSView] = [currentTimeField, theSlider, endTimeField,
                                   playButton, rewindButton, loopCheckbox]
        controls.forEach {
            $0.translatesAutoresizingMaskIntoConstraints = false
            view.addSubview($0)
        }

        let pad: CGFloat = 12
        NSLayoutConstraint.activate([
            // Slider row
            currentTimeField.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: pad),
            currentTimeField.topAnchor.constraint(equalTo: view.topAnchor, constant: pad),
            currentTimeField.widthAnchor.constraint(equalToConstant: 72),

            theSlider.leadingAnchor.constraint(equalTo: currentTimeField.trailingAnchor, constant: 8),
            theSlider.centerYAnchor.constraint(equalTo: currentTimeField.centerYAnchor),
            theSlider.trailingAnchor.constraint(equalTo: endTimeField.leadingAnchor, constant: -8),

            endTimeField.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -pad),
            endTimeField.centerYAnchor.constraint(equalTo: currentTimeField.centerYAnchor),
            endTimeField.widthAnchor.constraint(equalToConstant: 72),

            // Button row
            playButton.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: pad),
            playButton.topAnchor.constraint(equalTo: currentTimeField.bottomAnchor, constant: 10),
            playButton.bottomAnchor.constraint(lessThanOrEqualTo: view.bottomAnchor, constant: -pad),
            playButton.widthAnchor.constraint(equalToConstant: 44),

            rewindButton.leadingAnchor.constraint(equalTo: playButton.trailingAnchor, constant: 8),
            rewindButton.centerYAnchor.constraint(equalTo: playButton.centerYAnchor),
            rewindButton.widthAnchor.constraint(equalToConstant: 44),

            loopCheckbox.leadingAnchor.constraint(equalTo: rewindButton.trailingAnchor, constant: 16),
            loopCheckbox.centerYAnchor.constraint(equalTo: playButton.centerYAnchor),
        ])
    }

    // MARK: - Actions

    @objc func playSwitch(_ sender: Any) {
        guard let midiPlayer = viewMIDIPlayer else { return }
        if midiPlayer.isPlaying {
            midiPlayer.stop()
            playButton.state = .off
        } else {
            startPlaying(midiPlayer)
        }
    }

    @objc private func moveSlider(_ sender: Any) {
        guard let midiPlayer = viewMIDIPlayer else { return }
        midiPlayer.stop()
        midiPlayer.currentPosition = theSlider.doubleValue
        updateDisplay()
        midiPlayer.prepareToPlay()
        startPlaying(midiPlayer)
    }

    @objc private func backToStart(_ sender: Any) {
        guard let midiPlayer = viewMIDIPlayer else { return }
        midiPlayer.stop()
        midiPlayer.currentPosition = 0
        midiPlayer.prepareToPlay()
        startPlaying(midiPlayer)
    }

    private func startPlaying(_ midiPlayer: AVMIDIPlayer) {
        playGeneration &+= 1
        let generation = playGeneration
        playButton.state = .on
        midiPlayer.play { [weak self] in
            self?.completed(generation: generation)
        }
    }

    @objc private func loopToggled(_ sender: Any) {}

    private func completed(generation: Int) {
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            // Ignore stale callbacks from before the last scrub or restart
            guard generation == self.playGeneration else { return }
            guard let midiPlayer = self.viewMIDIPlayer else { return }
            if midiPlayer.currentPosition >= (midiPlayer.duration - 1),
               self.loopCheckbox.state == .on {
                midiPlayer.currentPosition = 0
                midiPlayer.prepareToPlay()
                self.startPlaying(midiPlayer)
            } else {
                self.playButton.state = .off
            }
        }
    }

    @objc func updateDisplay() {
        guard let midiPlayer = viewMIDIPlayer else { return }
        if midiPlayer.currentPosition <= midiPlayer.duration {
            theSlider.doubleValue = midiPlayer.currentPosition
            currentTimeField.stringValue = formattedTimeString(midiPlayer.currentPosition)
        }
    }

    // MARK: - Helpers

    private func formattedTimeString(_ time: TimeInterval) -> String {
        let h = Int(floor(time / 3600))
        let m = Int(floor(time.truncatingRemainder(dividingBy: 3600) / 60))
        let s = Int(time) % 60
        return String(format: "%02d:%02d:%02d", h, m, s)
    }
}
