# APPlayMIDI — Developer Guide

A macOS MIDI file player, forked from [benwiggy/APPlayMIDI](https://github.com/benwiggy/APPlayMIDI) and modernized for Xcode-free development.

---

## Prerequisites

- macOS 12 (Monterey) or later
- Xcode Command Line Tools 16.x: `xcode-select --install`
- **No Xcode required.** All builds run from the terminal.

### One-time CLT fix (required on CLT 16.2)

A bug in CLT 16.2 ships two conflicting Swift module maps. Fix it once:

```bash
sudo mv /Library/Developer/CommandLineTools/usr/include/swift/module.modulemap \
        /Library/Developer/CommandLineTools/usr/include/swift/module.modulemap.bak
```

This is safe and reversible. Without it, `swiftc` will fail on any Cocoa import.

---

## Building

```bash
make          # same as make build
make build    # compiles, assembles APPlayMIDI.app, ad-hoc signs
make run      # build + open the app
make clean    # remove APPlayMIDI.app and build artifacts
```

The built app lands at `APPlayMIDI.app` in the project root. It is gitignored.

---

## Opening a MIDI file

**From the terminal (recommended during development):**
```bash
# Run directly — bypasses Launch Services so the dev build always wins
APPlayMIDI.app/Contents/MacOS/APPlayMIDI "path/to/file.mid" &

# Or use make run (opens the app without a file; use File → Open from inside)
make run
```

> **Note:** If you have the released APPlayMIDI.app in `/Applications`, `open -a APPlayMIDI.app` may resolve to that copy instead of your dev build. Always use the binary path above during development.

**From Finder:**
After first launch, right-click any `.mid` file → Open With → Other… → navigate to your dev build.

**From Finder:**
After first launch, right-click any `.mid` file → Open With → APPlayMIDI.

**From within the app:**
File → Open… (⌘O)

---

## Project structure

```
APPlayMIDI/
├── Makefile                        # CLI build system (no Xcode needed)
├── DEVELOPMENT.md                  # this file
├── README.md                       # user-facing readme
├── .gitignore
│
├── APPlayMIDI/                     # Main app source
│   ├── AppDelegate.swift           # @main entry point, menu bar setup
│   ├── Document.swift              # NSDocument subclass, AVMIDIPlayer init
│   ├── WindowController.swift      # Programmatic NSWindow creation
│   ├── ViewController.swift        # Playback UI (all programmatic, no storyboard)
│   └── Info.plist                  # Bundle metadata (tokens resolved by Makefile)
│
└── qlMIDI/                         # QuickLook extension (not yet built by Makefile)
    ├── PreviewViewController.swift
    └── PreviewProvider.swift
```

---

## Architecture

The app is a standard Cocoa **document-based application**:

- `AppDelegate` — sets up the menu bar programmatically, no storyboard
- `Document` — subclasses `NSDocument`, reads MIDI data into `AVMIDIPlayer`
- `WindowController` — creates `NSWindow` programmatically, owns a `ViewController`
- `ViewController` — owns all UI controls (slider, play/pause, rewind, loop checkbox), drives a 0.1s display timer

MIDI playback is handled entirely by `AVMIDIPlayer` (AVFoundation). It uses the system's built-in General MIDI soundbank by default (`soundBankURL: nil`).

---

## Makefile internals

The Makefile does what Xcode does behind the scenes:

1. **Compiles** all Swift sources with `swiftc` targeting `arm64-apple-macosx12.0`
2. **Assembles** the `.app` bundle (`Contents/MacOS/`, `Contents/Resources/`)
3. **Substitutes** Xcode build variables (`$(PRODUCT_MODULE_NAME)` etc.) in `Info.plist` using `sed`
4. **Signs** the bundle ad-hoc with `codesign --sign -`

No storyboard or XIB files are used — the UI is built entirely in Swift.

---

## Roadmap

- [ ] Custom SoundFont (`.sf2` / `.dls`) picker — `AVMIDIPlayer` already accepts `soundBankURL`
- [ ] MIDI metadata display (track count, tempo, time signature, channel map)
- [ ] Per-channel mute/solo (requires replacing `AVMIDIPlayer` with `AVAudioEngine` + `AVAudioUnitSampler`)
- [ ] Full CC message visibility (sustain, expression, modulation, etc.)
- [ ] QuickLook extension build support in Makefile
- [ ] Universal binary (arm64 + x86_64)
