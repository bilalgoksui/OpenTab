import AppKit
import CoreGraphics
import ScreenCaptureKit

enum Thumbnails {
    static func capture(_ windowID: CGWindowID) -> NSImage? {
        guard windowID != 0 else { return nil }
        guard let cg = CGWindowListCreateImage(
            .null,
            .optionIncludingWindow,
            windowID,
            [.boundsIgnoreFraming, .bestResolution]
        ) else { return nil }
        guard cg.width > 2, cg.height > 2 else { return nil }
        return NSImage(cgImage: cg, size: NSSize(width: cg.width, height: cg.height))
    }

    static func captureViaSC(_ windowID: CGWindowID) async -> NSImage? {
        guard windowID != 0 else { return nil }
        do {
            let content = try await SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: false)
            guard let window = content.windows.first(where: { $0.windowID == windowID }) else { return nil }
            let filter = SCContentFilter(desktopIndependentWindow: window)
            let config = SCStreamConfiguration()
            let width = max(window.frame.width, 1)
            let height = max(window.frame.height, 1)
            let scale = min(2.0, 360 / max(width, 1))
            config.width = Int(width * scale)
            config.height = Int(height * scale)
            config.showsCursor = false
            config.scalesToFit = true
            let image = try await SCScreenshotManager.captureImage(contentFilter: filter, configuration: config)
            return NSImage(cgImage: image, size: NSSize(width: image.width, height: image.height))
        } catch {
            return nil
        }
    }
}
