import AppKit
import ServiceManagement
import SwiftUI

enum Theme {
    static let panel = Color.black.opacity(0.72)
    static let card = Color.white.opacity(0.06)
    static let text = Color.white
    static let muted = Color.white.opacity(0.55)
    static let faint = Color.white.opacity(0.12)
    static let accent = Color(red: 0.35, green: 0.62, blue: 1.0)
    static let panelGradient = LinearGradient(
        colors: [
            Color(red: 0.36, green: 0.30, blue: 0.62).opacity(0.50),
            Color(red: 0.20, green: 0.32, blue: 0.58).opacity(0.42),
            Color(red: 0.16, green: 0.44, blue: 0.52).opacity(0.40)
        ],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
}

enum L10n {
    static var turkish: Bool {
        Locale.autoupdatingCurrent.language.languageCode?.identifier == "tr"
    }

    static func t(_ en: String, _ tr: String) -> String {
        turkish ? tr : en
    }
}

enum LaunchAtLogin {
    static var isEnabled: Bool {
        SMAppService.mainApp.status == .enabled
    }

    @discardableResult
    static func setEnabled(_ enabled: Bool) -> String? {
        do {
            if enabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
            return nil
        } catch {
            return error.localizedDescription
        }
    }
}

enum SettingsURL {
    static let accessibility = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!
    static let screenRecording = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_ScreenCapture")!
}

struct AppSettings {
    var currentDisplayOnly: Bool {
        get { UserDefaults.standard.object(forKey: "currentDisplayOnly") as? Bool ?? false }
        set { UserDefaults.standard.set(newValue, forKey: "currentDisplayOnly") }
    }

    var includeMinimized: Bool {
        get { UserDefaults.standard.object(forKey: "includeMinimized") as? Bool ?? true }
        set { UserDefaults.standard.set(newValue, forKey: "includeMinimized") }
    }
}

extension Array {
    subscript(safe index: Int) -> Element? {
        indices.contains(index) ? self[index] : nil
    }
}
