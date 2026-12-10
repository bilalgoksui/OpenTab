import ApplicationServices
import AppKit
import Combine
import SwiftUI

@MainActor
final class SwitcherStore: ObservableObject {
    @Published var windows: [SwitchWindow] = []
    @Published var selectedIndex: Int = 0
    @Published var isPresented = false
    @Published var thumbnails: [String: NSImage] = [:]
    @Published var icons: [pid_t: NSImage] = [:]
    @Published var accessibilityTrusted = false
    @Published var screenCaptureAllowed = false
    @Published var currentDisplayOnly = AppSettings().currentDisplayOnly
    @Published var includeMinimized = AppSettings().includeMinimized

    var overlay: SwitcherWindowController?
    var setup: SetupWindowController?
    var restartTap: (() -> Void)?
    private var thumbnailTask: Task<Void, Never>?
    private var permissionTask: Task<Void, Never>?

    var columns: Int {
        Self.columnCount(for: windows.count)
    }

    static func columnCount(for count: Int) -> Int {
        switch count {
        case 0...5: return max(count, 1)
        case 6: return 3
        case 7...8: return 4
        default: return 5
        }
    }

    static func cardWidth(for count: Int, columns: Int) -> CGFloat {
        switch count {
        case 0, 1: return 226
        case 2: return 208
        case 3, 4: return 194
        default: return columns >= 5 ? 152 : 164
        }
    }

    func start() {
        refreshPermissions()
        permissionTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(1.5))
                self?.refreshPermissions()
            }
        }
    }

    func stop() {
        permissionTask?.cancel()
        thumbnailTask?.cancel()
        cancel()
    }

    func refreshPermissions() {
        accessibilityTrusted = AXIsProcessTrusted()
        screenCaptureAllowed = CGPreflightScreenCaptureAccess()
        if accessibilityTrusted {
            restartTap?()
        }
    }

    func promptAccessibility() {
        AXIsProcessTrustedWithOptions(["AXTrustedCheckOptionPrompt": true] as CFDictionary)
        NSWorkspace.shared.open(SettingsURL.accessibility)
    }

    func promptScreenCapture() {
        CGRequestScreenCaptureAccess()
        NSWorkspace.shared.open(SettingsURL.screenRecording)
    }

    func setCurrentDisplayOnly(_ value: Bool) {
        currentDisplayOnly = value
        var settings = AppSettings()
        settings.currentDisplayOnly = value
    }

    func setIncludeMinimized(_ value: Bool) {
        includeMinimized = value
        var settings = AppSettings()
        settings.includeMinimized = value
    }

    func handleTab(reverse: Bool) {
        guard accessibilityTrusted else {
            setup?.show()
            return
        }
        if !isPresented {
            open(reverse: reverse)
        } else {
            move(by: reverse ? -1 : 1)
        }
    }

    func open(reverse: Bool) {
        windows = WindowIndex.list(currentDisplayOnly: currentDisplayOnly, includeMinimized: includeMinimized)
        guard !windows.isEmpty else { return }
        cacheIcons()
        if reverse {
            selectedIndex = windows.count - 1
        } else {
            selectedIndex = windows.count > 1 ? 1 : 0
        }
        isPresented = true
        overlay?.show()
        fetchThumbnails()
    }

    func move(by delta: Int) {
        guard !windows.isEmpty else { return }
        let count = windows.count
        selectedIndex = (selectedIndex + delta % count + count) % count
    }

    func moveVertical(by rows: Int) {
        move(by: rows * columns)
    }

    func select(_ index: Int) {
        guard windows.indices.contains(index) else { return }
        selectedIndex = index
    }

    func selectShortcut(_ number: Int) {
        guard isPresented else { return }
        let index = number - 1
        guard windows.indices.contains(index) else { return }
        confirm(index: index)
    }

    func closeWindow(at index: Int) {
        guard isPresented, let window = windows[safe: index] else { return }
        WindowFocus.close(window)
        let keepIndex = index
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(200))
            guard isPresented else { return }
            // Some apps (Chrome, Electron) take longer than 200ms to drop the window; don't show it again.
            windows = WindowIndex.list(currentDisplayOnly: currentDisplayOnly, includeMinimized: includeMinimized)
                .filter { $0.windowID != window.windowID }
            if windows.isEmpty {
                dismiss()
                return
            }
            selectedIndex = min(keepIndex, windows.count - 1)
            cacheIcons()
            fetchThumbnails()
        }
    }

    func confirm(index: Int? = nil) {
        guard isPresented else { return }
        if let index { selectedIndex = index }
        let target = windows[safe: selectedIndex]
        dismiss()
        if let target {
            WindowFocus.focus(target)
        }
    }

    func cancel() {
        guard isPresented else { return }
        dismiss()
    }

    private func dismiss() {
        thumbnailTask?.cancel()
        isPresented = false
        overlay?.hide()
        windows = []
        selectedIndex = 0
    }

    private func cacheIcons() {
        for window in windows where icons[window.pid] == nil {
            icons[window.pid] = NSRunningApplication(processIdentifier: window.pid)?.icon
        }
    }

    private func fetchThumbnails() {
        thumbnailTask?.cancel()
        let snapshot = windows
        thumbnailTask = Task { [weak self] in
            var missing: [SwitchWindow] = []
            for window in snapshot {
                if Task.isCancelled { return }
                if let image = Thumbnails.capture(window.windowID) {
                    self?.thumbnails[window.id] = image
                } else {
                    missing.append(window)
                }
                await Task.yield()
            }
            for window in missing {
                if Task.isCancelled { return }
                if let image = await Thumbnails.captureViaSC(window.windowID) {
                    self?.thumbnails[window.id] = image
                }
            }
        }
    }
}
