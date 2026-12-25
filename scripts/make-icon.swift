// Draws assets/icon.png (1024 x 1024). Run: swift scripts/make-icon.swift assets/icon.png
import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

let size = 1024
let space = CGColorSpace(name: CGColorSpace.sRGB)!
let ctx = CGContext(
    data: nil, width: size, height: size, bitsPerComponent: 8, bytesPerRow: 0,
    space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!

func rgb(_ hex: Int, _ alpha: CGFloat = 1) -> CGColor {
    CGColor(
        srgbRed: CGFloat(hex >> 16 & 0xff) / 255, green: CGFloat(hex >> 8 & 0xff) / 255,
        blue: CGFloat(hex & 0xff) / 255, alpha: alpha)
}

// macOS icon grid: an 824-point body centered in 1024, so the size matches other Dock icons.
let body = CGRect(x: 100, y: 100, width: 824, height: 824)
let shape = CGPath(roundedRect: body, cornerWidth: 186, cornerHeight: 186, transform: nil)

ctx.saveGState()
ctx.setShadow(offset: CGSize(width: 0, height: -12), blur: 28, color: rgb(0x000000, 0.35))
ctx.addPath(shape)
ctx.setFillColor(rgb(0x15181d))
ctx.fillPath()
ctx.restoreGState()

ctx.saveGState()
ctx.addPath(shape)
ctx.clip()
let fill = CGGradient(colorsSpace: space, colors: [rgb(0x2b3038), rgb(0x121418)] as CFArray, locations: nil)!
ctx.drawLinearGradient(fill, start: CGPoint(x: 512, y: 924), end: CGPoint(x: 512, y: 100), options: [])
ctx.addPath(shape)
ctx.setStrokeColor(rgb(0xffffff, 0.12))
ctx.setLineWidth(8)
ctx.strokePath()
ctx.restoreGState()

// Prompt mark.
ctx.setStrokeColor(rgb(0xf3f4f6))
ctx.setLineWidth(84)
ctx.setLineCap(.round)
ctx.setLineJoin(.round)
ctx.move(to: CGPoint(x: 280, y: 690))
ctx.addLine(to: CGPoint(x: 458, y: 512))
ctx.addLine(to: CGPoint(x: 280, y: 334))
ctx.strokePath()

// One status dot per agent: working, waiting, done.
for (y, color) in [(690, 0x4c9dff), (512, 0xffb020), (334, 0x3ecf7a)] {
    ctx.setFillColor(rgb(color))
    ctx.fillEllipse(in: CGRect(x: 690 - 60, y: y - 60, width: 120, height: 120))
}

let url = URL(fileURLWithPath: CommandLine.arguments[1]) as CFURL
let dest = CGImageDestinationCreateWithURL(url, UTType.png.identifier as CFString, 1, nil)!
CGImageDestinationAddImage(dest, ctx.makeImage()!, nil)
guard CGImageDestinationFinalize(dest) else { fatalError("could not write the icon") }
