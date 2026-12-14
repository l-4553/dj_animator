// Puts character sprites side by side, standing on one line, at their sizes from the scenes, on a transparent
// background. Run: swift scripts/cast-lineup.swift out.png sprite.png …   (see scripts/export-web.sh)
import AppKit

let args = CommandLine.arguments
let out = URL(fileURLWithPath: args[1])
let sprites = args.dropFirst(2).compactMap { NSImage(contentsOfFile: $0)?.cgImage(forProposedRect: nil, context: nil, hints: nil) }
let gap = 6, margin = 12
let width = sprites.reduce(0) { $0 + $1.width } + gap * (sprites.count - 1) + 2 * margin
let height = (sprites.map(\.height).max() ?? 0) + 2 * margin
let ctx = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
                    space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
var x = margin
for s in sprites {
    ctx.draw(s, in: CGRect(x: x, y: margin, width: s.width, height: s.height))
    x += s.width + gap
}
try NSBitmapImageRep(cgImage: ctx.makeImage()!).representation(using: .png, properties: [:])!.write(to: out)
