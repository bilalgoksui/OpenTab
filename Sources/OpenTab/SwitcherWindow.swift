import AppKit
import SwiftUI

final class SwitcherPanel: NSPanel {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }
}

@MainActor
final class SwitcherWindowController {
    private let store: SwitcherStore
    private var panel: SwitcherPanel?

    init(store: SwitcherStore) {
        self.store = store
    }

    func show() {
        let screen = WindowIndex.screenContainingMouse()
        let panel = ensurePanel()
        panel.setFrame(screen.frame, display: true)
        panel.contentView = NSHostingView(rootView: SwitcherView(store: store))
        panel.orderFrontRegardless()
    }

    func hide() {
        panel?.orderOut(nil)
    }

    private func ensurePanel() -> SwitcherPanel {
        if let panel { return panel }

        let screen = WindowIndex.screenContainingMouse()
        let panel = SwitcherPanel(
            contentRect: screen.frame,
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        panel.isFloatingPanel = true
        panel.becomesKeyOnlyIfNeeded = true
        panel.hidesOnDeactivate = false
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.level = .screenSaver
        panel.collectionBehavior = [
            .canJoinAllSpaces,
            .fullScreenAuxiliary,
            .stationary,
            .ignoresCycle,
            .transient
        ]
        panel.acceptsMouseMovedEvents = true
        panel.ignoresMouseEvents = false
        panel.animationBehavior = .utilityWindow
        panel.contentView = NSHostingView(rootView: SwitcherView(store: store))
        self.panel = panel
        return panel
    }
}

@MainActor
final class SetupWindowController {
    private let store: SwitcherStore
    private var window: NSWindow?

    init(store: SwitcherStore) {
        self.store = store
    }

    func show() {
        let window = ensureWindow()
        NSApp.activate(ignoringOtherApps: true)
        window.makeKeyAndOrderFront(nil)
        window.center()
    }

    private func ensureWindow() -> NSWindow {
        if let window { return window }
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 460, height: 420),
            styleMask: [.titled, .closable, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        window.title = "OpenTab"
        window.titlebarAppearsTransparent = true
        window.isReleasedWhenClosed = false
        window.level = .floating
        window.contentView = NSHostingView(rootView: SetupView(store: store))
        self.window = window
        return window
    }
}
