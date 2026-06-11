#!/usr/bin/env swift
import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

// Renders a placeholder SoundSwitch app icon (neon waveform motif) and packages
// it as Resources/AppIcon.icns via iconutil. Pure CoreGraphics/ImageIO so it
// renders headlessly (no window server / AppKit run loop required).
//
// Usage: swift Scripts/make-icon.swift

let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
let resources = root.appendingPathComponent("Resources")
let iconset = resources.appendingPathComponent("AppIcon.iconset")
let icns = resources.appendingPathComponent("AppIcon.icns")

func cg(_ hex: UInt32, _ alpha: CGFloat = 1) -> CGColor {
    CGColor(
        srgbRed: CGFloat((hex >> 16) & 0xFF) / 255,
        green: CGFloat((hex >> 8) & 0xFF) / 255,
        blue: CGFloat(hex & 0xFF) / 255,
        alpha: alpha
    )
}

func draw(in ctx: CGContext, size: CGFloat) {
    ctx.clear(CGRect(x: 0, y: 0, width: size, height: size))

    // Rounded "squircle" tile with a small inset, matching macOS icon shape.
    let inset = size * 0.085
    let tile = CGRect(x: inset, y: inset, width: size - inset * 2, height: size - inset * 2)
    let corner = tile.width * 0.225
    let tilePath = CGPath(roundedRect: tile, cornerWidth: corner, cornerHeight: corner, transform: nil)

    ctx.saveGState()
    ctx.addPath(tilePath)
    ctx.clip()
    let space = CGColorSpaceCreateDeviceRGB()
    if let gradient = CGGradient(colorsSpace: space, colors: [cg(0x16161F), cg(0x05050A)] as CFArray, locations: [0, 1]) {
        ctx.drawLinearGradient(
            gradient,
            start: CGPoint(x: tile.minX, y: tile.maxY),
            end: CGPoint(x: tile.maxX, y: tile.minY),
            options: []
        )
    }
    ctx.restoreGState()

    // Neon equalizer bars.
    let neon = [cg(0x00F5FF), cg(0x9D4DFF), cg(0xFF2BD6), cg(0x39FF14), cg(0xFF6A00)]
    let heights: [CGFloat] = [0.34, 0.66, 0.92, 0.5, 0.74]
    let area = tile.insetBy(dx: tile.width * 0.2, dy: tile.height * 0.22)
    let gap = area.width * 0.06
    let barWidth = (area.width - gap * CGFloat(heights.count - 1)) / CGFloat(heights.count)

    for (index, fraction) in heights.enumerated() {
        let height = area.height * fraction
        let x = area.minX + CGFloat(index) * (barWidth + gap)
        let rect = CGRect(x: x, y: area.midY - height / 2, width: barWidth, height: height)
        let path = CGPath(roundedRect: rect, cornerWidth: barWidth / 2, cornerHeight: barWidth / 2, transform: nil)
        let color = neon[index % neon.count]

        ctx.saveGState()
        ctx.setShadow(offset: .zero, blur: size * 0.018, color: color.copy(alpha: 0.75))
        ctx.addPath(path)
        ctx.setFillColor(color)
        ctx.fillPath()
        ctx.restoreGState()
    }
}

func renderPNG(pixels: Int, to url: URL) throws {
    guard let ctx = CGContext(
        data: nil,
        width: pixels,
        height: pixels,
        bitsPerComponent: 8,
        bytesPerRow: 0,
        space: CGColorSpaceCreateDeviceRGB(),
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    ) else {
        throw IconError.contextFailed
    }

    draw(in: ctx, size: CGFloat(pixels))

    guard let image = ctx.makeImage(),
          let destination = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil)
    else {
        throw IconError.encodeFailed
    }

    CGImageDestinationAddImage(destination, image, nil)
    guard CGImageDestinationFinalize(destination) else {
        throw IconError.encodeFailed
    }
}

enum IconError: Error {
    case contextFailed
    case encodeFailed
}

// (filename, pixel size) entries iconutil expects in an .iconset.
let variants: [(String, Int)] = [
    ("icon_16x16.png", 16),
    ("icon_16x16@2x.png", 32),
    ("icon_32x32.png", 32),
    ("icon_32x32@2x.png", 64),
    ("icon_128x128.png", 128),
    ("icon_128x128@2x.png", 256),
    ("icon_256x256.png", 256),
    ("icon_256x256@2x.png", 512),
    ("icon_512x512.png", 512),
    ("icon_512x512@2x.png", 1024)
]

do {
    try? FileManager.default.removeItem(at: iconset)
    try FileManager.default.createDirectory(at: iconset, withIntermediateDirectories: true)

    for (name, pixels) in variants {
        try renderPNG(pixels: pixels, to: iconset.appendingPathComponent(name))
    }

    let process = Process()
    process.executableURL = URL(fileURLWithPath: "/usr/bin/iconutil")
    process.arguments = ["-c", "icns", "-o", icns.path, iconset.path]
    try process.run()
    process.waitUntilExit()
    guard process.terminationStatus == 0 else {
        throw IconError.encodeFailed
    }

    try? FileManager.default.removeItem(at: iconset)
    print("Wrote \(icns.path)")
} catch {
    FileHandle.standardError.write(Data("make-icon failed: \(error)\n".utf8))
    exit(1)
}
