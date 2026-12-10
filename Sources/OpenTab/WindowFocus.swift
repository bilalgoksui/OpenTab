import ApplicationServices
import AppKit

enum WindowFocus {
    @MainActor
    static func focus(_ window: SwitchWindow) {
        guard let running = NSRunningApplication(processIdentifier: window.pid) else { return }
        let axApp = AXUIElementCreateApplication(window.pid)
        let axWindow = findAXWindow(window)

        if running.isHidden {
            running.unhide()
        }

        if let axWindow {
            if AX.bool(axWindow, kAXMinimizedAttribute as CFString) {
                AXUIElementSetAttributeValue(axWindow, kAXMinimizedAttribute as CFString, kCFBooleanFalse)
            }
            AXUIElementSetAttributeValue(axWindow, kAXMainAttribute as CFString, kCFBooleanTrue)
            AXUIElementSetAttributeValue(axWindow, kAXFocusedAttribute as CFString, kCFBooleanTrue)
            AXUIElementPerformAction(axWindow, kAXRaiseAction as CFString)
            AXUIElementSetAttributeValue(axApp, kAXFocusedWindowAttribute as CFString, axWindow)
        }

        NSApp.yieldActivation(to: running)
        _ = running.activate(from: NSRunningApplication.current)

        if let axWindow {
            AXUIElementPerformAction(axWindow, kAXRaiseAction as CFString)
            AXUIElementSetAttributeValue(axApp, kAXFocusedWindowAttribute as CFString, axWindow)
        }
    }

    @MainActor
    static func close(_ window: SwitchWindow) {
        guard let axWindow = findAXWindow(window) else { return }
        var button: AnyObject?
        guard AXUIElementCopyAttributeValue(axWindow, kAXCloseButtonAttribute as CFString, &button) == .success,
              let button else { return }
        AXUIElementPerformAction(button as! AXUIElement, kAXPressAction as CFString)
    }

    private static func findAXWindow(_ window: SwitchWindow) -> AXUIElement? {
        let axApp = AXUIElementCreateApplication(window.pid)
        let windows = AX.windows(axApp)
        if window.windowID != 0, let match = windows.first(where: { AXWindowNumber.id(of: $0) == window.windowID }) {
            return match
        }
        let wanted = window.title.trimmingCharacters(in: .whitespacesAndNewlines)
        if !wanted.isEmpty {
            return windows.first { ax in
                let title: String = AX.copy(ax, kAXTitleAttribute as CFString) ?? ""
                return title == wanted
            }
        }
        return windows.first
    }
}
