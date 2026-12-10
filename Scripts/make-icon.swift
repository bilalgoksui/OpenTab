import AppKit
import Foundation

let outputDir = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "Resources"
let fm = FileManager.default
try? fm.createDirectory(atPath: outputDir, withIntermediateDirectories: true)

func drawIcon(size: CGFloat) -> NSImage {
    let image = NSImage(size: NSSize(width: size, height: size))
    image.lockFocus()
    NSGraphicsContext.current?.imageInterpolation = .high

    let rect = NSRect(x: 0, y: 0, width: size, height: size)
    NSColor(calibratedRed: 0.07, green: 0.08, blue: 0.11, alpha: 1).setFill()
    NSBezierPath(roundedRect: rect, xRadius: size * 0.22, yRadius: size * 0.22).fill()

    func windowRect(_ insetX: CGFloat, _ insetY: CGFloat, _ width: CGFloat, _ height: CGFloat) -> NSRect {
        NSRect(x: size * insetX, y: size * insetY, width: size * width, height: size * height)
    }

    let back = windowRect(0.16, 0.38, 0.52, 0.42)
    NSColor(calibratedRed: 0.22, green: 0.24, blue: 0.30, alpha: 1).setFill()
    NSBezierPath(roundedRect: back, xRadius: size * 0.06, yRadius: size * 0.06).fill()

    let front = windowRect(0.32, 0.18, 0.52, 0.42)
    NSColor(calibratedRed: 0.16, green: 0.18, blue: 0.24, alpha: 1).setFill()
    NSBezierPath(roundedRect: front, xRadius: size * 0.06, yRadius: size * 0.06).fill()
    NSColor(calibratedRed: 0.35, green: 0.62, blue: 1.0, alpha: 1).setStroke()
    let ring = NSBezierPath(roundedRect: front.insetBy(dx: size * 0.012, dy: size * 0.012), xRadius: size * 0.05, yRadius: size * 0.05)
    ring.lineWidth = max(1.5, size * 0.045)
    ring.stroke()

    NSColor(calibratedRed: 0.35, green: 0.62, blue: 1.0, alpha: 1).setFill()
    NSBezierPath(ovalIn: NSRect(x: front.minX + size * 0.05, y: front.maxY - size * 0.11, width: size * 0.07, height: size * 0.07)).fill()

    image.unlockFocus()
    return image
}

func writePNG(_ image: NSImage, path: String, pixels: Int) {
    let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil,
        pixelsWide: pixels,
        pixelsHigh: pixels,
        bitsPerSample: 8,
        samplesPerPixel: 4,
        hasAlpha: true,
        isPlanar: false,
        colorSpaceName: .deviceRGB,
        bytesPerRow: 0,
        bitsPerPixel: 0
    )!
    rep.size = NSSize(width: pixels, height: pixels)
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    image.draw(
        in: NSRect(x: 0, y: 0, width: pixels, height: pixels),
        from: .zero,
        operation: .copy,
        fraction: 1
    )
    NSGraphicsContext.restoreGraphicsState()
    guard let data = rep.representation(using: .png, properties: [:]) else { return }
    try? data.write(to: URL(fileURLWithPath: path), options: .atomic)
}

let sizes = [16, 32, 64, 128, 256, 512, 1024]
let iconset = (outputDir as NSString).appendingPathComponent("AppIcon.iconset")
try? fm.removeItem(atPath: iconset)
try? fm.createDirectory(atPath: iconset, withIntermediateDirectories: true)

for size in sizes {
    let img = drawIcon(size: CGFloat(size))
    writePNG(img, path: (iconset as NSString).appendingPathComponent("icon_\(size)x\(size).png"), pixels: size)
    if size != 16 {
        writePNG(img, path: (iconset as NSString).appendingPathComponent("icon_\(size/2)x\(size/2)@2x.png"), pixels: size)
    }
}

let icns = (outputDir as NSString).appendingPathComponent("AppIcon.icns")
let process = Process()
process.executableURL = URL(fileURLWithPath: "/usr/bin/iconutil")
process.arguments = ["-c", "icns", iconset, "-o", icns]
try? process.run()
process.waitUntilExit()

if process.terminationStatus != 0 {
    writePNG(drawIcon(size: 1024), path: (outputDir as NSString).appendingPathComponent("AppIcon.png"), pixels: 1024)
}
