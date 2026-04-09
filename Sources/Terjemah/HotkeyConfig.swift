import Foundation
import AppKit

struct HotkeyConfig: Codable, Equatable {
    var keyCode: Int64
    var modifierFlags: UInt         // NSEvent.ModifierFlags.rawValue
    var isDoubleTap: Bool
    var displayString: String

    static let `default` = HotkeyConfig(
        keyCode: 8,                                         // 'c'
        modifierFlags: NSEvent.ModifierFlags.command.rawValue,
        isDoubleTap: true,
        displayString: "⌘C ×2"
    )

    private static let key = "hotkeyConfig"

    static func load() -> HotkeyConfig {
        guard let data = UserDefaults.standard.data(forKey: key),
              let config = try? JSONDecoder().decode(HotkeyConfig.self, from: data)
        else { return .default }
        return config
    }

    func save() {
        if let data = try? JSONEncoder().encode(self) {
            UserDefaults.standard.set(data, forKey: HotkeyConfig.key)
        }
    }
}
