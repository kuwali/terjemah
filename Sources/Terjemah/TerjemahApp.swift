import SwiftUI

@main
struct TerjemahApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    var body: some Scene {
        MenuBarExtra("Terjemah", systemImage: "translate") {
            MenuBarView(onOpenSettings: { appDelegate.openSettings() })
                .environmentObject(appDelegate.serverManager)
                .environmentObject(appDelegate.translationState)
        }
        .menuBarExtraStyle(.menu)
    }
}
