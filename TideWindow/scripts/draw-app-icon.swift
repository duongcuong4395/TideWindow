#!/usr/bin/env swift
//
//  Draws the app icon: a falling tide, with the Window Band in amber under it.
//  The colours are the light and dark values of PRD §0.3.
//
//  Usage, from the project folder: swift scripts/draw-app-icon.swift
//

import AppKit

let side: CGFloat = 1024
let folder = "TideWindow/Resources/Assets.xcassets/AppIcon.appiconset"

func color(_ hex: Int) -> CGColor {
    CGColor(
        srgbRed: CGFloat(hex >> 16 & 255) / 255,
        green: CGFloat(hex >> 8 & 255) / 255,
        blue: CGFloat(hex & 255) / 255,
        alpha: 1
    )
}

/// The tide's height at `x`: the crest left of centre, the low at the right edge.
func tide(_ x: CGFloat) -> CGFloat {
    480 + 245 * cos((x - 390) / 1240 * 2 * .pi)
}

func surface(from start: CGFloat, to end: CGFloat) -> CGMutablePath {
    let path = CGMutablePath()
    path.move(to: CGPoint(x: start, y: tide(start)))
    for x in stride(from: start, through: end, by: 2) {
        path.addLine(to: CGPoint(x: x, y: tide(x)))
    }
    return path
}

func water(from start: CGFloat, to end: CGFloat) -> CGPath {
    let path = surface(from: start, to: end)
    path.addLine(to: CGPoint(x: end, y: 0))
    path.addLine(to: CGPoint(x: start, y: 0))
    path.closeSubpath()
    return path
}

func draw(_ name: String, sky: Int, sea: Int, band: Int, line: Int) throws {
    // No alpha channel: App Store Connect refuses an icon that has one.
    let context = CGContext(
        data: nil, width: Int(side), height: Int(side), bitsPerComponent: 8, bytesPerRow: 0,
        space: CGColorSpace(name: CGColorSpace.sRGB)!,
        bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue
    )!
    context.setFillColor(color(sky))
    context.fill(CGRect(x: 0, y: 0, width: side, height: side))
    context.setFillColor(color(sea))
    context.addPath(water(from: 0, to: side))
    context.fillPath()
    context.setFillColor(color(band))
    context.addPath(water(from: 470, to: 760))
    context.fillPath()
    context.setStrokeColor(color(line))
    context.setLineWidth(52)
    context.setLineJoin(.round)
    context.addPath(surface(from: -20, to: side + 20))
    context.strokePath()

    let png = NSBitmapImageRep(cgImage: context.makeImage()!).representation(using: .png, properties: [:])!
    try png.write(to: URL(fileURLWithPath: "\(folder)/\(name).png"))
}

try draw("AppIcon", sky: 0x0A3B54, sea: 0x1C6282, band: 0xFFA94D, line: 0xF0F8FB)
try draw("AppIcon-Dark", sky: 0x061722, sea: 0x124A64, band: 0xFFA94D, line: 0x86C5DA)
// The system colours this one: only lightness counts, so the band is the brightest.
try draw("AppIcon-Tinted", sky: 0x000000, sea: 0x3A3A3A, band: 0xFFFFFF, line: 0xA8A8A8)
