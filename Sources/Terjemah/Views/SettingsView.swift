import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var serverManager: ServerManager
    @EnvironmentObject var translationState: TranslationState
    @ObservedObject var hotkeyManager: HotkeyManager

    var onSave: (() -> Void)?
    var onTestTranslation: (() -> Void)?

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Settings")
                .font(.title2.bold())

            hotkeySection
            languageSection
            modelSection
            debugSection

            Spacer()

            HStack {
                Spacer()
                Button("Save") {
                    hotkeyManager.config.save()
                    UserDefaults.standard.set(serverManager.precision, forKey: "precision")
                    onSave?()
                }
                .keyboardShortcut(.return)
                .buttonStyle(.borderedProminent)
            }
        }
        .padding(24)
        .frame(width: 460, height: 540)
    }

    // MARK: - Sections

    private var hotkeySection: some View {
        GroupBox(label: Text("Hotkey").font(.headline)) {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text("Trigger")
                        .foregroundStyle(.secondary)
                    Spacer()
                    KeyRecorderView(config: $hotkeyManager.config)
                        .frame(width: 130, height: 28)
                }
                Toggle("Double-tap (press twice quickly)", isOn: $hotkeyManager.config.isDoubleTap)
                    .onChange(of: hotkeyManager.config.isDoubleTap) { enabled in
                        var base = hotkeyManager.config.displayString
                            .replacingOccurrences(of: " ×2", with: "")
                        if enabled { base += " ×2" }
                        hotkeyManager.config.displayString = base
                    }
                Text("Click the box above, then press your desired key combination.")
                    .font(.caption)
                    .foregroundStyle(.tertiary)
            }
            .padding(8)
        }
    }

    private var languageSection: some View {
        GroupBox(label: Text("Language").font(.headline)) {
            HStack {
                Text("Translate to")
                    .foregroundStyle(.secondary)
                Spacer()
                Picker("", selection: $translationState.targetLanguage) {
                    ForEach(translationState.supportedLanguages, id: \.self) { lang in
                        Text(lang).tag(lang)
                    }
                }
                .frame(width: 180)
            }
            .padding(8)
        }
    }

    private var modelSection: some View {
        GroupBox(label: Text("Model").font(.headline)) {
            HStack {
                Text("Precision")
                    .foregroundStyle(.secondary)
                Spacer()
                Picker("", selection: $serverManager.precision) {
                    Text("4-bit (fastest, least RAM)").tag("4bit")
                    Text("8-bit (balanced)").tag("8bit")
                    Text("bf16 (best quality, ~20 GB)").tag("bf16")
                }
                .frame(width: 220)
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 6)

            Text("Takes effect after restarting the app.")
                .font(.caption)
                .foregroundStyle(.tertiary)
                .padding(.horizontal, 8)
                .padding(.bottom, 6)
        }
    }

    private var debugSection: some View {
        GroupBox(label: Text("Debug").font(.headline)) {
            VStack(alignment: .leading, spacing: 8) {
                statusRow
                accessibilityRow
                Button("Test Translation (uses current clipboard)") {
                    onTestTranslation?()
                }
                .disabled(!serverManager.isRunning)
            }
            .padding(8)
        }
    }

    private var statusRow: some View {
        HStack(spacing: 6) {
            Circle().fill(statusColor).frame(width: 8, height: 8)
            Text(statusLabel).font(.callout)
            Spacer()
        }
    }

    private var accessibilityRow: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 6) {
                Circle()
                    .fill(accessibilityGranted ? Color.green : Color.red)
                    .frame(width: 8, height: 8)
                Text(accessibilityGranted ? "Accessibility granted" : "Accessibility NOT granted")
                    .font(.callout)
                    .foregroundColor(accessibilityGranted ? .primary : .red)
                Spacer()
                if !accessibilityGranted {
                    Button("Grant…") {
                        let opts = [kAXTrustedCheckOptionPrompt.takeUnretainedValue(): true] as CFDictionary
                        AXIsProcessTrustedWithOptions(opts)
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.small)
                }
            }
            if !accessibilityGranted {
                Text("After granting: remove existing Terjemah entry in System Settings → Accessibility, click Grant… again, then restart the app.")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
    }

    // MARK: - Helpers

    private var accessibilityGranted: Bool { AXIsProcessTrusted() }

    private var statusColor: Color {
        switch serverManager.status {
        case .running:      return .green
        case .loading:      return .orange
        case .downloading:  return .yellow
        case .stopped:      return .gray
        case .error:        return .red
        }
    }

    private var statusLabel: String {
        switch serverManager.status {
        case .running:              return "Server ready"
        case .loading:              return "Loading model…"
        case .downloading(let msg): return msg
        case .stopped:              return "Server stopped"
        case .error(let msg):       return "Error: \(msg)"
        }
    }
}
