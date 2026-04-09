import AppKit
import SwiftUI

// NSView that becomes first responder and captures the next key press
class KeyRecorderNSView: NSView {
    var isRecording = false { didSet { needsDisplay = true } }
    var displayString: String = "" { didSet { needsDisplay = true } }
    var onRecorded: ((Int64, NSEvent.ModifierFlags, String) -> Void)?

    // Key codes for pure modifier keys — ignore these as the hotkey itself
    private let modifierKeyCodes: Set<UInt16> = [54, 55, 56, 57, 58, 59, 60, 61, 62, 63]

    override var acceptsFirstResponder: Bool { true }
    override var canBecomeKeyView: Bool { true }

    override func mouseDown(with event: NSEvent) {
        guard !isRecording else { return }
        isRecording = true
        window?.makeFirstResponder(self)
    }

    override func keyDown(with event: NSEvent) {
        guard isRecording, !modifierKeyCodes.contains(event.keyCode) else { return }

        let mods = event.modifierFlags.intersection(.deviceIndependentFlagsMask)
        let display = modString(mods) + keyString(for: event.keyCode)
        isRecording = false
        window?.makeFirstResponder(nil)
        onRecorded?(Int64(event.keyCode), mods, display)
    }

    override func flagsChanged(with event: NSEvent) {
        // Escape cancels recording
        if event.keyCode == 53 { isRecording = false }
    }

    override func draw(_ dirtyRect: NSRect) {
        let bg: NSColor = isRecording ? .controlAccentColor.withAlphaComponent(0.15) : .controlBackgroundColor
        bg.setFill()
        let path = NSBezierPath(roundedRect: bounds, xRadius: 6, yRadius: 6)
        path.fill()

        NSColor.separatorColor.setStroke()
        path.stroke()

        let label = isRecording ? "Press keys…" : displayString
        let color: NSColor = isRecording ? .controlAccentColor : .labelColor
        let attrs: [NSAttributedString.Key: Any] = [
            .font: NSFont.monospacedSystemFont(ofSize: 13, weight: .medium),
            .foregroundColor: color
        ]
        let size = label.size(withAttributes: attrs)
        let origin = CGPoint(x: (bounds.width - size.width) / 2,
                             y: (bounds.height - size.height) / 2)
        label.draw(at: origin, withAttributes: attrs)
    }

    // MARK: - Helpers

    private func keyString(for keyCode: UInt16) -> String {
        let map: [UInt16: String] = [
            0: "A", 1: "S", 2: "D", 3: "F", 4: "H", 5: "G", 6: "Z", 7: "X",
            8: "C", 9: "V", 11: "B", 12: "Q", 13: "W", 14: "E", 15: "R",
            16: "Y", 17: "T", 32: "U", 34: "I", 31: "O", 35: "P", 37: "L",
            38: "J", 40: "K", 45: "N", 46: "M",
            18: "1", 19: "2", 20: "3", 21: "4", 22: "6", 23: "5",
            24: "=", 25: "9", 26: "7", 27: "-", 28: "8", 29: "0",
            36: "↩", 48: "⇥", 49: "Space", 51: "⌫", 53: "Esc",
            123: "←", 124: "→", 125: "↓", 126: "↑"
        ]
        return map[keyCode] ?? "(\(keyCode))"
    }

    private func modString(_ mods: NSEvent.ModifierFlags) -> String {
        var s = ""
        if mods.contains(.control) { s += "⌃" }
        if mods.contains(.option)  { s += "⌥" }
        if mods.contains(.shift)   { s += "⇧" }
        if mods.contains(.command) { s += "⌘" }
        return s
    }
}

// SwiftUI wrapper
struct KeyRecorderView: NSViewRepresentable {
    @Binding var config: HotkeyConfig

    func makeNSView(context: Context) -> KeyRecorderNSView {
        let v = KeyRecorderNSView()
        v.displayString = config.displayString
        v.onRecorded = { keyCode, mods, display in
            config = HotkeyConfig(
                keyCode: keyCode,
                modifierFlags: mods.rawValue,
                isDoubleTap: false,
                displayString: display
            )
        }
        return v
    }

    func updateNSView(_ nsView: KeyRecorderNSView, context: Context) {
        nsView.displayString = config.displayString
    }
}
