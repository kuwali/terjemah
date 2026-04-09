import Cocoa

class HotkeyManager: ObservableObject {
    var onTriggered: (() -> Void)?

    private var eventTap: CFMachPort?
    private var lastPressTime: Date?
    private let doublePressInterval: TimeInterval = 0.4

    @Published var config: HotkeyConfig

    init(config: HotkeyConfig = .load()) {
        self.config = config
    }

    func update(config: HotkeyConfig) {
        self.config = config
        lastPressTime = nil
    }

    func start() {
        let mask = CGEventMask(1 << CGEventType.keyDown.rawValue)

        let callback: CGEventTapCallBack = { _, _, event, refcon in
            guard let refcon else { return Unmanaged.passRetained(event) }
            let mgr = Unmanaged<HotkeyManager>.fromOpaque(refcon).takeUnretainedValue()
            return mgr.handle(event: event)
        }

        guard let tap = CGEvent.tapCreate(
            tap: .cgSessionEventTap,
            place: .headInsertEventTap,
            options: .defaultTap,
            eventsOfInterest: mask,
            callback: callback,
            userInfo: Unmanaged.passUnretained(self).toOpaque()
        ) else {
            print("[Terjemah] ❌ CGEvent tap failed — go to System Settings > Privacy & Security > Accessibility and enable Terjemah")
            return
        }

        eventTap = tap
        let source = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, tap, 0)
        CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
        CGEvent.tapEnable(tap: tap, enable: true)
        print("[Terjemah] ✅ Hotkey tap registered — watching for \(config.displayString)")
    }

    func stop() {
        guard let tap = eventTap else { return }
        CGEvent.tapEnable(tap: tap, enable: false)
        eventTap = nil
    }

    private func handle(event: CGEvent) -> Unmanaged<CGEvent>? {
        let keyCode = event.getIntegerValueField(.keyboardEventKeycode)
        let cgFlags = event.flags

        guard keyCode == config.keyCode else { return Unmanaged.passRetained(event) }

        // Map CGEventFlags → NSEvent.ModifierFlags for comparison
        var nsFlags: NSEvent.ModifierFlags = []
        if cgFlags.contains(.maskCommand)  { nsFlags.insert(.command) }
        if cgFlags.contains(.maskShift)    { nsFlags.insert(.shift) }
        if cgFlags.contains(.maskAlternate){ nsFlags.insert(.option) }
        if cgFlags.contains(.maskControl)  { nsFlags.insert(.control) }

        let expected = NSEvent.ModifierFlags(rawValue: config.modifierFlags)
            .intersection(.deviceIndependentFlagsMask)

        guard nsFlags == expected else { return Unmanaged.passRetained(event) }

        print("[Terjemah] 🔑 Hotkey matched: \(config.displayString), doubleTap=\(config.isDoubleTap)")

        if config.isDoubleTap {
            let now = Date()
            if let last = lastPressTime, now.timeIntervalSince(last) < doublePressInterval {
                lastPressTime = nil
                print("[Terjemah] 🔑 Double-tap confirmed — triggering")
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) { self.onTriggered?() }
            } else {
                lastPressTime = now
            }
        } else {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) { self.onTriggered?() }
        }

        return Unmanaged.passRetained(event)
    }
}
