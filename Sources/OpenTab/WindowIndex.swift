import ApplicationServices
import AppKit
import CoreGraphics
import Darwin

struct SwitchWindow: Identifiable, Equatable, Hashable {
    let windowID: CGWindowID
    let pid: pid_t
    let title: String
    let appName: String
    let bundleID: String?
    let bounds: CGRect
    let isMinimized: Bool
    let isOnscreen: Bool

    var id: String { "\(pid)-\(windowID)-\(title)" }
}

private struct AXMeta {
    var title: String
    var minimized: Bool
    var pid: pid_t
}

enum WindowIndex {
    private static let skippedNames: Set<String> = [
        "Window Server",
        "Dock",
        "Control Center",
        "Control Centre",
        "Notification Center",
        "Notification Centre",
        "SystemUIServer",
        "Wallpaper",
        "loginwindow",
        "OpenTab",
        "OSDUIHelper",
        "Spotlight",
        "WindowManager",
        "Screenshot"
    ]

    private static let skippedBundleIDs: Set<String> = [
        "com.apple.dock",
        "com.apple.controlcenter",
        "com.apple.notificationcenterui",
        "com.apple.WindowManager",
        "com.apple.loginwindow",
        "com.apple.Spotlight",
        "com.apple.screencaptureui",
        "com.apple.OSDUIHelper",
        "com.apple.UserNotificationCenter",
        "com.apple.SystemUIServer",
        "com.apple.wallpaper.agent",
        "com.bilalgoksui.OpenTab"
    ]

    static func list(currentDisplayOnly: Bool, includeMinimized: Bool) -> [SwitchWindow] {
        let snapshots = cgSnapshots()
        let ax = axByWindowID()
        let screen = currentDisplayOnly ? screenContainingMouse() : nil
        var seen = Set<CGWindowID>()
        var result: [SwitchWindow] = []

        for snap in snapshots {
            if let screen, !intersects(snap.bounds, screen: screen) { continue }
            seen.insert(snap.id)
            let meta = ax[snap.id]
            let minimized = meta?.minimized ?? false
            let running = NSRunningApplication(processIdentifier: snap.pid)
            // Offscreen windows that are neither minimized nor a hidden app's real (AX-visible) window
            // are invisible helpers, e.g. Electron apps keep extra offscreen windows.
            if !snap.onscreen && !minimized && !(running?.isHidden == true && meta != nil) { continue }
            if !includeMinimized && minimized { continue }

            let title = preferredTitle(ax: meta?.title, cg: snap.name)
            result.append(
                SwitchWindow(
                    windowID: snap.id,
                    pid: snap.pid,
                    title: title,
                    appName: running?.localizedName ?? snap.owner,
                    bundleID: running?.bundleIdentifier,
                    bounds: snap.bounds,
                    isMinimized: minimized,
                    isOnscreen: snap.onscreen
                )
            )
        }

        if includeMinimized {
            for (id, meta) in ax where !seen.contains(id) && meta.minimized {
                let running = NSRunningApplication(processIdentifier: meta.pid)
                if let bid = running?.bundleIdentifier, skippedBundleIDs.contains(bid) { continue }
                result.append(
                    SwitchWindow(
                        windowID: id,
                        pid: meta.pid,
                        title: meta.title,
                        appName: running?.localizedName ?? "",
                        bundleID: running?.bundleIdentifier,
                        bounds: .zero,
                        isMinimized: true,
                        isOnscreen: false
                    )
                )
            }
        }

        return result.filter { !$0.appName.isEmpty }
    }

    private struct CGSnap {
        let id: CGWindowID
        let pid: pid_t
        let bounds: CGRect
        let name: String
        let owner: String
        let onscreen: Bool
    }

    private static func cgSnapshots() -> [CGSnap] {
        guard let raw = CGWindowListCopyWindowInfo([.optionAll, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] else {
            return []
        }

        var result: [CGSnap] = []
        for info in raw {
            guard let id = info[kCGWindowNumber as String] as? CGWindowID,
                  let pid = info[kCGWindowOwnerPID as String] as? pid_t
            else { continue }

            let layer = info[kCGWindowLayer as String] as? Int ?? -1
            guard layer == 0 else { continue }

            let alpha = info[kCGWindowAlpha as String] as? Double ?? 1
            guard alpha > 0.05 else { continue }

            let sharing = info[kCGWindowSharingState as String] as? Int ?? 1
            guard sharing != 0 else { continue }

            let owner = info[kCGWindowOwnerName as String] as? String ?? ""
            guard !owner.isEmpty, !skippedNames.contains(owner) else { continue }

            let running = NSRunningApplication(processIdentifier: pid)
            if running?.activationPolicy == .prohibited { continue }
            if let bid = running?.bundleIdentifier, skippedBundleIDs.contains(bid) { continue }
            if running?.bundleIdentifier == Bundle.main.bundleIdentifier { continue }

            let boundsDict = info[kCGWindowBounds as String] as? NSDictionary
            let bounds = boundsDict.flatMap { CGRect(dictionaryRepresentation: $0) } ?? .zero
            guard bounds.width >= 52, bounds.height >= 52 else { continue }

            if running?.bundleIdentifier == "com.apple.finder" {
                if isLikelyDesktop(bounds: bounds, title: info[kCGWindowName as String] as? String ?? "") {
                    continue
                }
            }

            result.append(
                CGSnap(
                    id: id,
                    pid: pid,
                    bounds: bounds,
                    name: info[kCGWindowName as String] as? String ?? "",
                    owner: owner,
                    onscreen: info[kCGWindowIsOnscreen as String] as? Bool ?? false
                )
            )
        }

        // `.optionAll` does not list windows front-to-back, so ⌥⇥ kept landing on the same window.
        // Order on-screen windows by real z-order (most recently used first); off-screen ones go last.
        let onscreen = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] ?? []
        var zIndex: [CGWindowID: Int] = [:]
        for (index, info) in onscreen.enumerated() {
            if let id = info[kCGWindowNumber as String] as? CGWindowID { zIndex[id] = index }
        }
        return result.enumerated()
            .sorted { ((zIndex[$0.element.id] ?? Int.max), $0.offset) < ((zIndex[$1.element.id] ?? Int.max), $1.offset) }
            .map(\.element)
    }

    private static func axByWindowID() -> [CGWindowID: AXMeta] {
        guard AXIsProcessTrusted() else { return [:] }
        var map: [CGWindowID: AXMeta] = [:]

        let apps = NSWorkspace.shared.runningApplications.filter {
            $0.activationPolicy == .regular && !$0.isTerminated
        }

        for app in apps {
            if let bid = app.bundleIdentifier, skippedBundleIDs.contains(bid) { continue }
            let axApp = AXUIElementCreateApplication(app.processIdentifier)
            for window in AX.windows(axApp) {
                let role: String = AX.copy(window, kAXRoleAttribute as CFString) ?? ""
                guard role == kAXWindowRole as String else { continue }
                let subrole: String = AX.copy(window, kAXSubroleAttribute as CFString) ?? ""
                if subrole == "AXUnknown" { continue }
                guard let id = AXWindowNumber.id(of: window), id != 0 else { continue }
                let title: String = AX.copy(window, kAXTitleAttribute as CFString) ?? ""
                let minimized = AX.bool(window, kAXMinimizedAttribute as CFString)
                map[id] = AXMeta(title: title, minimized: minimized, pid: app.processIdentifier)
            }
        }
        return map
    }

    private static func preferredTitle(ax: String?, cg: String) -> String {
        let axTitle = ax?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if !axTitle.isEmpty { return axTitle }
        return cg.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static func isLikelyDesktop(bounds: CGRect, title: String) -> Bool {
        if title == "Desktop" || title == "Masaüstü" { return true }
        let converted = cgRectToAppKit(bounds)
        return NSScreen.screens.contains { screen in
            abs(converted.width - screen.frame.width) < 8
                && abs(converted.height - screen.frame.height) < 8
                && abs(converted.minX - screen.frame.minX) < 8
        }
    }

    static func screenContainingMouse() -> NSScreen {
        let mouse = NSEvent.mouseLocation
        return NSScreen.screens.first { $0.frame.contains(mouse) } ?? NSScreen.main ?? NSScreen.screens[0]
    }

    static func cgRectToAppKit(_ rect: CGRect) -> CGRect {
        let height = NSScreen.screens.first { $0.frame.origin == .zero }?.frame.height
            ?? NSScreen.main?.frame.height
            ?? 0
        return CGRect(
            x: rect.origin.x,
            y: height - rect.origin.y - rect.size.height,
            width: rect.size.width,
            height: rect.size.height
        )
    }

    private static func intersects(_ quartzBounds: CGRect, screen: NSScreen) -> Bool {
        cgRectToAppKit(quartzBounds).intersects(screen.frame)
    }
}

enum AX {
    static func copy<T>(_ element: AXUIElement, _ attribute: CFString) -> T? {
        var value: AnyObject?
        guard AXUIElementCopyAttributeValue(element, attribute, &value) == .success else { return nil }
        return value as? T
    }

    static func windows(_ element: AXUIElement) -> [AXUIElement] {
        var value: AnyObject?
        guard AXUIElementCopyAttributeValue(element, kAXWindowsAttribute as CFString, &value) == .success else {
            return []
        }
        guard let array = value as? [AnyObject] else { return [] }
        return array.map { ($0 as! AXUIElement) }
    }

    static func bool(_ element: AXUIElement, _ attribute: CFString) -> Bool {
        var value: AnyObject?
        guard AXUIElementCopyAttributeValue(element, attribute, &value) == .success else { return false }
        if let flag = value as? Bool { return flag }
        if let number = value as? NSNumber { return number.boolValue }
        return false
    }
}

enum AXWindowNumber {
    private static let fn: (@convention(c) (AXUIElement, UnsafeMutablePointer<CGWindowID>) -> AXError)? = {
        guard let symbol = dlsym(dlopen(nil, RTLD_NOW), "_AXUIElementGetWindow") else { return nil }
        return unsafeBitCast(
            symbol,
            to: (@convention(c) (AXUIElement, UnsafeMutablePointer<CGWindowID>) -> AXError).self
        )
    }()

    static func id(of element: AXUIElement) -> CGWindowID? {
        guard let fn else { return nil }
        var id: CGWindowID = 0
        return fn(element, &id) == .success ? id : nil
    }
}
