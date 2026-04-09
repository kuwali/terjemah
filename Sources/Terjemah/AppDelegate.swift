import AppKit
import SwiftUI

class AppDelegate: NSObject, NSApplicationDelegate {
    let serverManager = ServerManager()
    let translationState = TranslationState()

    private(set) var hotkeyManager: HotkeyManager?
    private var popupController: TranslationPopupController?
    private var settingsWindow: NSWindow?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)

        requestAccessibilityIfNeeded()
        serverManager.start()

        let config = HotkeyConfig.load()
        hotkeyManager = HotkeyManager(config: config)
        hotkeyManager?.onTriggered = { [weak self] in self?.handleHotkey() }
        hotkeyManager?.start()

        popupController = TranslationPopupController(translationState: translationState)
    }

    func applicationWillTerminate(_ notification: Notification) {
        serverManager.stop()
        hotkeyManager?.stop()
    }

    // MARK: - Hotkey trigger

    func handleHotkey() {
        print("[Terjemah] 🔔 handleHotkey called — reading clipboard")
        performTranslation()
    }

    func performTranslation() {
        guard let text = NSPasteboard.general.string(forType: .string), !text.isEmpty else {
            print("[Terjemah] ⚠️ Clipboard empty after Cmd+C — nothing selected?")
            return
        }
        print("[Terjemah] 📋 Translating: \(text.prefix(60))…")

        translationState.sourceText = text
        translationState.translatedText = nil
        translationState.isTranslating = true

        popupController?.show()

        serverManager.translate(text, to: translationState.targetLanguage) { [weak self] result in
            self?.translationState.translatedText = result ?? "Translation failed"
            self?.translationState.isTranslating = false
        }
    }

    // MARK: - Settings window

    func openSettings() {
        if settingsWindow == nil { buildSettingsWindow() }
        NSApp.activate(ignoringOtherApps: true)
        settingsWindow?.makeKeyAndOrderFront(nil)
    }

    private func buildSettingsWindow() {
        guard let hotkeyManager else { return }

        let view = SettingsView(
            hotkeyManager: hotkeyManager,
            onSave: { [weak self] in self?.settingsWindow?.orderOut(nil) },
            onTestTranslation: { [weak self] in self?.performTranslation() }
        )
        .environmentObject(serverManager)
        .environmentObject(translationState)

        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 460, height: 540),
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: false
        )
        window.title = "Terjemah Settings"
        window.contentView = NSHostingView(rootView: view)
        window.center()
        window.isReleasedWhenClosed = false
        settingsWindow = window
    }

    // MARK: - Accessibility

    private func requestAccessibilityIfNeeded() {
        let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue(): true] as CFDictionary
        let trusted = AXIsProcessTrustedWithOptions(options)
        print("[Terjemah] Accessibility trusted: \(trusted)")
    }
}
