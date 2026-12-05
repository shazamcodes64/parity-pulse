// One-shot generator for the 1024x1024 app icon placeholder.
import CoreGraphics
import CoreText
import ImageIO
import UniformTypeIdentifiers
import AppKit
import Foundation

let size = 1024
let cs = CGColorSpace(name: CGColorSpace.sRGB)!
let ctx = CGContext(data: nil, width: size, height: size, bitsPerComponent: 8, bytesPerRow: 0,
                    space: cs, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!

// Deep space blue background (subtle vertical gradient)
let top = CGColor(srgbRed: 0.043, green: 0.118, blue: 0.227, alpha: 1)   // #0B1E3A
let bottom = CGColor(srgbRed: 0.02, green: 0.08, blue: 0.18, alpha: 1)
let grad = CGGradient(colorsSpace: cs, colors: [top, bottom] as CFArray, locations: [0, 1])!
ctx.drawLinearGradient(grad, start: CGPoint(x: 0, y: CGFloat(size)), end: CGPoint(x: 0, y: 0), options: [])

// Accent ring
ctx.setStrokeColor(CGColor(srgbRed: 0.039, green: 0.518, blue: 1.0, alpha: 1))  // #0A84FF
ctx.setLineWidth(48)
ctx.strokeEllipse(in: CGRect(x: 192, y: 192, width: 640, height: 640))

// "PP" text in white monospaced
let font = CTFontCreateWithName("Menlo-Bold" as CFString, 360, nil)
let attrs: [NSAttributedString.Key: Any] = [
    .font: font,
    .foregroundColor: CGColor(srgbRed: 1, green: 1, blue: 1, alpha: 1)
]
let str = NSAttributedString(string: "PP", attributes: attrs)
let line = CTLineCreateWithAttributedString(str)
let bounds = CTLineGetBoundsWithOptions(line, .useOpticalBounds)
ctx.textPosition = CGPoint(x: (CGFloat(size) - bounds.width) / 2, y: (CGFloat(size) - bounds.height) / 2 - bounds.minY)
CTLineDraw(line, ctx)

let img = ctx.makeImage()!
let url = URL(fileURLWithPath: CommandLine.arguments[1]) as CFURL
let dest = CGImageDestinationCreateWithURL(url, UTType.png.identifier as CFString, 1, nil)!
CGImageDestinationAddImage(dest, img, nil)
CGImageDestinationFinalize(dest)
print("wrote \(CommandLine.arguments[1])")
