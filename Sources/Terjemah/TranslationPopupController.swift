import AppKit
import SwiftUI

class TranslationPopupController {
    private var panel: NSPanel?
    private let translationState: TranslationState

    init(translationState: TranslationState) {
        self.translationState = translationState
    }

    func show() {
        if panel == nil { buildPanel() }
        positionNearCursor()
        panel?.orderFrontRegardless()
    }

    func hide() {
        panel?.orderOut(nil)
    }

    private func buildPanel() {
        let rootView = TranslationView(onDismiss: { [weak self] in self?.hide() })
            .environmentObject(translationState)

        let hosting = NSHostingView(rootView: rootView)

        let p = NSPanel(
            contentRect: NSRect(x: 0, y: 0, width: 420, height: 1), // height auto-sizes
            styleMask: [.titled, .closable, .fullSizeContentView, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        p.contentView = hosting
        p.isFloatingPanel = true
        p.level = .floating
        p.titlebarAppearsTransparent = true
        p.titleVisibility = .hidden
        p.isMovableByWindowBackground = true
        p.hasShadow = true
        p.backgroundColor = .clear

        panel = p
    }

    private func positionNearCursor() {
        guard let panel, let screen = NSScreen.main else { return }
        let mouse = NSEvent.mouseLocation
        let vis = screen.visibleFrame
        let w = panel.frame.width
        let h = panel.frame.height

        var x = mouse.x + 12
        var y = mouse.y - h - 12

        x = min(x, vis.maxX - w - 8)
        x = max(x, vis.minX + 8)
        y = max(y, vis.minY + 8)

        panel.setFrameOrigin(NSPoint(x: x, y: y))
    }
}
