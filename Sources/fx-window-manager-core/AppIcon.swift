import AppKit
import CoreGraphics
import Foundation

/// The Dock icon, drawn in code so `fx-build` writes the `.icns` on every build and there is no binary asset.
///
/// A light tile with the snapping grid on it, and a window snapped to the left half. Neutrals dominate; red
/// (#e4002b) is only the window's title bar.
public enum AppIcon {

    // Apple's icon grid leaves the tile short of the canvas, for the Dock's shadow and bounce.
    private static let tileInset:    CGFloat = 0.094
    private static let cornerRatio:  CGFloat = 0.2237   // the macOS squircle, near enough
    private static let contentInset: CGFloat = 0.17
    private static let gapRatio:     CGFloat = 0.05

    private static let tileTop    = color(0xFFFFFF)
    private static let tileBottom = color(0xE6E6EB)
    private static let cell       = color(0xD3D3DB)
    private static let window     = color(0x3C3C46)
    private static let accent     = color(0xE4002B)

    public static func draw(in context: CGContext, size: CGFloat) {
        let tile   = CGRect(x: 0, y: 0, width: size, height: size).insetBy(dx: size * tileInset, dy: size * tileInset)
        let radius = tile.width * cornerRatio

        context.saveGState()
        context.addPath(CGPath(roundedRect: tile, cornerWidth: radius, cornerHeight: radius, transform: nil))
        context.clip()

        // Lit from the top, like the other icons in the Dock.
        let gradient = CGGradient(colorsSpace: sRGB, colors: [tileTop, tileBottom] as CFArray, locations: [0, 1])!
        context.drawLinearGradient(gradient, start: CGPoint(x: tile.midX, y: tile.maxY), end: CGPoint(x: tile.midX, y: tile.minY), options: [])

        let content = tile.insetBy(dx: tile.width * contentInset, dy: tile.height * contentInset)
        let gap     = content.width * gapRatio
        let side    = (content.width - gap * 2) / 3

        // The grid's middle and right columns; the left column is under the snapped window.
        for column in 1...2 {
            for row in 0...2 {
                let rect = CGRect(x: content.minX + (side + gap) * CGFloat(column), y: content.minY + (side + gap) * CGFloat(row), width: side, height: side)
                fill(rect, color: cell, radius: side * 0.18, in: context)
            }
        }

        let snapped = CGRect(x: content.minX, y: content.minY, width: side, height: content.height)
        fill(snapped, color: window, radius: side * 0.18, in: context)

        let titleBar = CGRect(x: snapped.minX, y: snapped.maxY - side * 0.32, width: snapped.width, height: side * 0.32)
        context.saveGState()
        context.addPath(CGPath(roundedRect: snapped, cornerWidth: side * 0.18, cornerHeight: side * 0.18, transform: nil))
        context.clip()
        context.setFillColor(accent)
        context.fill(titleBar)
        context.restoreGState()

        context.restoreGState()

        // A hairline round the tile, so a light icon keeps its edge on a light Dock.
        context.saveGState()
        context.addPath(CGPath(roundedRect: tile.insetBy(dx: size * 0.002, dy: size * 0.002), cornerWidth: radius, cornerHeight: radius, transform: nil))
        context.setStrokeColor(CGColor(gray: 0, alpha: 0.10))
        context.setLineWidth(size * 0.004)
        context.strokePath()
        context.restoreGState()
    }

    public static func cgImage(size: CGFloat) -> CGImage {
        let pixels  = Int(size)
        let context = CGContext(data: nil, width: pixels, height: pixels, bitsPerComponent: 8, bytesPerRow: 0, space: sRGB, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        draw(in: context, size: size)
        return context.makeImage()!
    }

    public static func png(size: CGFloat) -> Data {
        NSBitmapImageRep(cgImage: cgImage(size: size)).representation(using: .png, properties: [:])!
    }

    /// An `.icns` is a header and a run of tagged PNGs, simple enough to write directly, which keeps `iconutil` out
    /// of the build. `ic11`–`ic14` are the @2x sizes from 16 pt up, `ic07`–`ic10` the @1x ones from 128 px up.
    public static func icns() -> Data {
        let entries: [(type: String, size: CGFloat)] = [
            ("ic11", 32), ("ic12", 64), ("ic07", 128), ("ic13", 256),
            ("ic08", 256), ("ic14", 512), ("ic09", 512), ("ic10", 1024),
        ]

        var body = Data()
        for entry in entries {
            let image = png(size: entry.size)
            body.append(contentsOf: entry.type.utf8)
            body.append(bigEndian: UInt32(image.count + 8))
            body.append(image)
        }

        var icns = Data("icns".utf8)
        icns.append(bigEndian: UInt32(body.count + 8))
        icns.append(body)
        return icns
    }

    private static let sRGB = CGColorSpace(name: CGColorSpace.sRGB)!

    private static func color(_ hex: UInt32) -> CGColor {
        CGColor(srgbRed: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255, blue: CGFloat(hex & 0xFF) / 255, alpha: 1)
    }

    private static func fill(_ rect: CGRect, color: CGColor, radius: CGFloat, in context: CGContext) {
        context.addPath(CGPath(roundedRect: rect, cornerWidth: radius, cornerHeight: radius, transform: nil))
        context.setFillColor(color)
        context.fillPath()
    }
}


private extension Data {

    mutating func append(bigEndian value: UInt32) {
        Swift.withUnsafeBytes(of: value.bigEndian) { append(contentsOf: $0) }
    }
}
