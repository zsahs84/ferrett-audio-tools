// Draws the 1024px app icon: a waveform split down the middle.
// Usage: make_icon out.png   (build.sh runs this once and keeps app/AppIcon.icns)
import AppKit

let px = 1024
let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: px, pixelsHigh: px, bitsPerSample: 8,
                           samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                           colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)

// macOS icon grid: 824pt rounded square centred on a 1024 canvas.
let body = NSRect(x: 100, y: 100, width: 824, height: 824)
let squircle = NSBezierPath(roundedRect: body, xRadius: 186, yRadius: 186)

let shadow = NSShadow()
shadow.shadowColor = NSColor.black.withAlphaComponent(0.35)
shadow.shadowOffset = NSSize(width: 0, height: -12)
shadow.shadowBlurRadius = 28
NSGraphicsContext.saveGraphicsState()
shadow.set()
NSColor.black.setFill()
squircle.fill()
NSGraphicsContext.restoreGraphicsState()

NSGradient(colors: [
    NSColor(calibratedRed: 0.30, green: 0.18, blue: 0.92, alpha: 1),
    NSColor(calibratedRed: 0.78, green: 0.20, blue: 0.78, alpha: 1),
    NSColor(calibratedRed: 1.00, green: 0.36, blue: 0.45, alpha: 1),
])!.draw(in: squircle, angle: -55)

// Waveform bars: solid above the split, translucent below - one sound becoming layers.
let heights: [CGFloat] = [0.26, 0.50, 0.74, 0.96, 0.62, 0.86, 0.46, 0.68, 0.30]
let barW: CGFloat = 46, gapX: CGFloat = 26, split: CGFloat = 16, maxH: CGFloat = 290
let total = CGFloat(heights.count) * barW + CGFloat(heights.count - 1) * gapX
var x = 512 - total / 2
for h in heights {
    let up = NSRect(x: x, y: 512 + split, width: barW, height: max(barW, h * maxH))
    NSColor.white.setFill()
    NSBezierPath(roundedRect: up, xRadius: barW / 2, yRadius: barW / 2).fill()

    let dh = max(barW, h * maxH * 0.78)
    let down = NSRect(x: x, y: 512 - split - dh, width: barW, height: dh)
    NSColor.white.withAlphaComponent(0.45).setFill()
    NSBezierPath(roundedRect: down, xRadius: barW / 2, yRadius: barW / 2).fill()
    x += barW + gapX
}

NSGraphicsContext.restoreGraphicsState()
let png = rep.representation(using: .png, properties: [:])!
try! png.write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
