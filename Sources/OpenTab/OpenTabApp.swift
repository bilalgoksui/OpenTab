import ApplicationServices
import AppKit
import SwiftUI

@main
struct OpenTabApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var delegate
    /// MacHub can hide the icon; ⌥⇥ keeps working and reopening the app brings it back.
    @AppStorage("showMenuBarIcon") private var showMenuBarIcon = true

    var body: some Scene {
        MenuBarExtra("OpenTab", systemImage: "rectangle.on.rectangle.angled", isInserted: $showMenuBarIcon) {
            Button(L10n.t("Setup & permissions", "Kurulum ve izinler")) {
                delegate.store.setup?.show()
            }
            Divider()
            Toggle(L10n.t("Current display only", "Sadece bu ekran"), isOn: displayOnly)
            Toggle(L10n.t("Include minimized windows", "Küçültülmüş pencereler"), isOn: minimized)
            Toggle(L10n.t("Launch at login", "Açılışta başlat"), isOn: launchAtLogin)
            Divider()
            Button(L10n.t("Quit", "Çıkış")) {
                NSApp.terminate(nil)
            }
            .keyboardShortcut("q")
        }
    }

    private var displayOnly: Binding<Bool> {
        Binding(
            get: { delegate.store.currentDisplayOnly },
            set: { delegate.store.setCurrentDisplayOnly($0) }
        )
    }

    private var minimized: Binding<Bool> {
        Binding(
            get: { delegate.store.includeMinimized },
            set: { delegate.store.setIncludeMinimized($0) }
        )
    }

    private var launchAtLogin: Binding<Bool> {
        Binding(
            get: { LaunchAtLogin.isEnabled },
            set: {
                _ = LaunchAtLogin.setEnabled($0)
                HubLink.reportLaunchAtLogin()
            }
        )
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    let store = SwitcherStore()
    var hotkey: HotkeyTap?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        let overlay = SwitcherWindowController(store: store)
        let setup = SetupWindowController(store: store)
        store.overlay = overlay
        store.setup = setup
        store.start()

        let tap = HotkeyTap(store: store)
        hotkey = tap
        store.restartTap = { [weak tap] in tap?.start() }
        tap.start()

        HubLink.start { [weak self] in
            guard let store = self?.store else { return }
            store.currentDisplayOnly = AppSettings().currentDisplayOnly
            store.includeMinimized = AppSettings().includeMinimized
        }

        if !store.accessibilityTrusted {
            AXIsProcessTrustedWithOptions(["AXTrustedCheckOptionPrompt": true] as CFDictionary)
            setup.show()
        }
    }

    func applicationWillTerminate(_ notification: Notification) {
        hotkey?.stop()
        store.stop()
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        UserDefaults.standard.set(true, forKey: "showMenuBarIcon")
        store.setup?.show()
        return false
    }
}
