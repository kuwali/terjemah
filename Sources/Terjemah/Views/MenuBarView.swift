import SwiftUI

struct MenuBarView: View {
    @EnvironmentObject var serverManager: ServerManager
    @EnvironmentObject var translationState: TranslationState

    var onOpenSettings: (() -> Void)?

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            statusRow
                .padding(.horizontal, 12)
                .padding(.top, 8)

            Divider()

            Button("Settings…") { onOpenSettings?() }
                .keyboardShortcut(",")
                .padding(.horizontal, 12)

            Divider()

            Button("Quit") { NSApplication.shared.terminate(nil) }
                .keyboardShortcut("q")
                .padding(.horizontal, 12)
                .padding(.bottom, 8)
        }
        .frame(minWidth: 200)
    }

    private var statusRow: some View {
        HStack(spacing: 6) {
            Circle()
                .fill(dotColor)
                .frame(width: 8, height: 8)
            Text(statusLabel)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    private var dotColor: Color {
        switch serverManager.status {
        case .running:       return .green
        case .loading:       return .orange
        case .downloading:   return .yellow
        case .stopped:       return .gray
        case .error:         return .red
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
