// Draws the app icon into an AppIcon.appiconset: a five-blade rotor inside a temperature gauge.
// The PNGs in the asset catalog come from here; change the icon here and run it again.
//
//   swift Scripts/render_app_icon.swift Sources/ThermoTune/Resources/Assets.xcassets/AppIcon.appiconset
//
// Geometry is on Apple's 1024 grid: an 824-point body with transparent margins for the shadow.

import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

func rgb(_ hex: UInt32, _ alpha: CGFloat = 1) -> CGColor {
    CGColor(srgbRed: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255, alpha: alpha)
}

let body = rgb(0x11151A)
let rotor = rgb(0xE8EDF2)
let coolant = rgb(0x3CC8D6)
let unlit = rgb(0x28303A)
// Idle, Cool, Warm, Hot, Critical: the dark-appearance thermal colours in the asset catalog.
let ramp = [0x6FB7FF, 0x3CC8D6, 0xF5B841, 0xFF7A3D, 0xF2453D].map { rgb($0) }

/// How far the gauge is lit, 0...1. Fixed: the icon shows a Mac that's comfortably warm.
let reading = 0.62
let sweepStart = -135.0, sweep = 270.0

/// Degrees clockwise from twelve o'clock, on the 1024 grid with y pointing down.
func point(_ degrees: Double, _ radius: Double) -> CGPoint {
    let a = degrees * .pi / 180
    return CGPoint(x: 512 + radius * sin(a), y: 512 - radius * cos(a))
}

func draw(pixels: Int) -> CGImage {
    let ctx = CGContext(data: nil, width: pixels, height: pixels, bitsPerComponent: 8, bytesPerRow: 0,
                        space: CGColorSpace(name: CGColorSpace.sRGB)!,
                        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    let s = CGFloat(pixels) / 1024
    ctx.translateBy(x: 0, y: CGFloat(pixels))
    ctx.scaleBy(x: s, y: -s)

    let tile = CGPath(roundedRect: CGRect(x: 100, y: 100, width: 824, height: 824),
                      cornerWidth: 186, cornerHeight: 186, transform: nil)
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -10 * s), blur: 28 * s, color: rgb(0x000000, 0.35))
    ctx.addPath(tile)
    ctx.setFillColor(body)
    ctx.fillPath()
    ctx.restoreGState()
    ctx.addPath(tile)
    ctx.setStrokeColor(rgb(0xFFFFFF, 0.08))
    ctx.setLineWidth(3)
    ctx.strokePath()

    let litEnd = sweepStart + sweep * reading
    let band = min(4, Int(reading * 5))
    ctx.setLineCap(.round)

    // Below 64 pixels the ticks blur into each other, so small sizes draw the gauge as one arc.
    if pixels <= 64 {
        func arc(from: Double, to: Double, color: CGColor) {
            let steps = 96
            ctx.move(to: point(from, 333))
            for i in 1...steps { ctx.addLine(to: point(from + (to - from) * Double(i) / Double(steps), 333)) }
            ctx.setStrokeColor(color)
            ctx.setLineWidth(46)
            ctx.strokePath()
        }
        arc(from: litEnd, to: sweepStart + sweep, color: unlit)
        for b in stride(from: band, through: 0, by: -1) {
            arc(from: sweepStart + sweep * Double(b) / 5, to: min(litEnd, sweepStart + sweep * Double(b + 1) / 5),
                color: ramp[b])
        }
    } else {
        let ticks = 37
        ctx.setLineWidth(15)
        for i in 0..<ticks {
            let t = Double(i) / Double(ticks - 1)
            let angle = sweepStart + sweep * t
            ctx.move(to: point(angle, 316))
            ctx.addLine(to: point(angle, 350))
            ctx.setStrokeColor(t <= reading + 0.001 ? ramp[min(4, Int(t * 5))] : unlit)
            ctx.strokePath()
        }
    }

    // Five swept blades. The hub covers the straight edge each one closes with.
    for k in 0..<5 {
        let o = Double(k) * 72
        ctx.move(to: point(o - 18, 80))
        ctx.addCurve(to: point(o + 40, 262), control1: point(o - 14, 170), control2: point(o + 12, 262))
        ctx.addCurve(to: point(o + 22, 80), control1: point(o + 34, 200), control2: point(o + 26, 130))
        ctx.closePath()
    }
    ctx.addEllipse(in: CGRect(x: 432, y: 432, width: 160, height: 160))
    ctx.setFillColor(rotor)
    ctx.fillPath()
    ctx.addEllipse(in: CGRect(x: 486, y: 486, width: 52, height: 52))
    ctx.setFillColor(coolant)
    ctx.fillPath()

    if pixels > 64 {
        let dot = point(litEnd, 333)
        ctx.addEllipse(in: CGRect(x: dot.x - 24, y: dot.y - 24, width: 48, height: 48))
        ctx.setFillColor(ramp[band])
        ctx.setStrokeColor(body)
        ctx.setLineWidth(10)
        ctx.drawPath(using: .fillStroke)
    }
    return ctx.makeImage()!
}

guard CommandLine.arguments.count == 2 else {
    FileHandle.standardError.write("usage: swift render_app_icon.swift <AppIcon.appiconset>\n".data(using: .utf8)!)
    exit(1)
}
let folder = URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true)
try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)

var images: [[String: String]] = []
for points in [16, 32, 128, 256, 512] {
    for scale in [1, 2] {
        let name = "icon_\(points)x\(points)\(scale == 2 ? "@2x" : "").png"
        let destination = CGImageDestinationCreateWithURL(folder.appendingPathComponent(name) as CFURL,
                                                          UTType.png.identifier as CFString, 1, nil)!
        CGImageDestinationAddImage(destination, draw(pixels: points * scale), nil)
        guard CGImageDestinationFinalize(destination) else { fatalError("could not write \(name)") }
        images.append(["filename": name, "idiom": "mac", "scale": "\(scale)x", "size": "\(points)x\(points)"])
    }
}
let contents: [String: Any] = ["images": images, "info": ["author": "xcode", "version": 1]]
try JSONSerialization.data(withJSONObject: contents, options: [.prettyPrinted, .sortedKeys])
    .write(to: folder.appendingPathComponent("Contents.json"))
