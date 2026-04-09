import SwiftUI

struct TranslationView: View {
    @EnvironmentObject var state: TranslationState
    let onDismiss: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            header
            Divider()
            sourceSection
            Divider()
            translationSection
        }
        .frame(width: 420)
        .background(.regularMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private var header: some View {
        HStack(spacing: 6) {
            Image(systemName: "translate")
                .foregroundStyle(.primary)
            Text("Terjemah")
                .font(.headline)
            Spacer()
            Button(action: onDismiss) {
                Image(systemName: "xmark.circle.fill")
                    .foregroundStyle(.secondary)
                    .imageScale(.medium)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }

    private var sourceSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            Label("Original", systemImage: "doc.text")
                .font(.caption)
                .foregroundStyle(.secondary)

            Text(state.sourceText)
                .font(.body)
                .textSelection(.enabled)
                .lineLimit(6)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }

    private var translationSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Label("→ \(state.targetLanguage)", systemImage: "text.bubble")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
                if state.isTranslating {
                    ProgressView()
                        .scaleEffect(0.65)
                        .frame(height: 14)
                }
            }

            Group {
                if let translated = state.translatedText {
                    Text(translated)
                        .font(.body)
                        .textSelection(.enabled)
                        .lineLimit(10)
                        .fixedSize(horizontal: false, vertical: true)
                } else if state.isTranslating {
                    Text("Translating…")
                        .font(.body)
                        .foregroundStyle(.tertiary)
                        .italic()
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }
}
