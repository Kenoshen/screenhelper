// Draws the ScreenHelper app icon as a 1024×1024 PNG.
// Usage: swift scripts/art/make-icon.swift out.png
import AppKit

let size: CGFloat = 1024
let out = CommandLine.arguments[1]

func color(_ hex: UInt32, _ alpha: CGFloat = 1) -> CGColor {
    CGColor(
        srgbRed: CGFloat((hex >> 16) & 0xFF) / 255,
        green: CGFloat((hex >> 8) & 0xFF) / 255,
        blue: CGFloat(hex & 0xFF) / 255,
        alpha: alpha)
}

func linear(_ ctx: CGContext, _ colors: [CGColor], from: CGPoint, to: CGPoint) {
    let gradient = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB), colors: colors as CFArray, locations: nil)!
    ctx.drawLinearGradient(gradient, start: from, end: to, options: [])
}

func rounded(_ rect: CGRect, _ radius: CGFloat) -> CGPath {
    CGPath(roundedRect: rect, cornerWidth: radius, cornerHeight: radius, transform: nil)
}

/// A monitor: bezel, screen with a gradient, and optionally a menu bar strip and a letter.
func monitor(_ ctx: CGContext, screen: CGRect, bezel: CGFloat, screenColors: [CGColor],
             menuBar: Bool, letter: String, letterAlpha: CGFloat, letterX: CGFloat? = nil, shadow: Bool) {
    let frame = screen.insetBy(dx: -bezel, dy: -bezel)

    // Stand: neck and foot below the frame.
    let neckWidth = frame.width * 0.14
    let neck = CGRect(x: frame.midX - neckWidth / 2, y: frame.minY - frame.height * 0.16,
                      width: neckWidth, height: frame.height * 0.17)
    let footWidth = frame.width * 0.40
    let foot = CGRect(x: frame.midX - footWidth / 2, y: neck.minY - bezel * 0.9,
                      width: footWidth, height: bezel * 1.2)

    ctx.saveGState()
    if shadow {
        ctx.setShadow(offset: CGSize(width: 0, height: -18), blur: 40, color: color(0x0A1440, 0.45))
    }
    ctx.setFillColor(color(0xDCE3F5))
    ctx.addPath(rounded(neck, 4))
    ctx.addPath(rounded(foot, foot.height / 2))
    ctx.fillPath()
    ctx.setFillColor(color(0xF7F9FF))
    ctx.addPath(rounded(frame, bezel * 1.4))
    ctx.fillPath()
    ctx.restoreGState()

    // Screen.
    ctx.saveGState()
    ctx.addPath(rounded(screen, bezel * 0.6))
    ctx.clip()
    linear(ctx, screenColors, from: CGPoint(x: screen.minX, y: screen.maxY), to: CGPoint(x: screen.maxX, y: screen.minY))
    if menuBar {
        let bar = CGRect(x: screen.minX, y: screen.maxY - screen.height * 0.11,
                         width: screen.width, height: screen.height * 0.11)
        ctx.setFillColor(color(0xFFFFFF, 0.92))
        ctx.fill(bar)
    }
    ctx.restoreGState()

    // Big letter, like the overlay ScreenHelper shows on each display.
    let font = NSFont.systemFont(ofSize: screen.height * 0.62, weight: .heavy)
    let text = NSAttributedString(string: letter, attributes: [
        .font: font,
        .foregroundColor: NSColor(white: 1, alpha: letterAlpha),
    ])
    let line = CTLineCreateWithAttributedString(text)
    let bounds = CTLineGetBoundsWithOptions(line, .useGlyphPathBounds)
    let centerY = menuBar ? screen.midY - screen.height * 0.055 : screen.midY
    ctx.textPosition = CGPoint(x: (letterX ?? screen.midX) - bounds.midX, y: centerY - bounds.midY)
    CTLineDraw(line, ctx)
}

let ctx = CGContext(
    data: nil, width: Int(size), height: Int(size), bitsPerComponent: 8, bytesPerRow: 0,
    space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!

// macOS icon grid: an 824pt rounded square centered on the 1024 canvas.
let tile = CGRect(x: 100, y: 100, width: 824, height: 824)
ctx.saveGState()
ctx.setShadow(offset: CGSize(width: 0, height: -10), blur: 24, color: color(0x000000, 0.30))
ctx.addPath(rounded(tile, 185))
ctx.setFillColor(color(0x2A4BD0))
ctx.fillPath()
ctx.restoreGState()

ctx.saveGState()
ctx.addPath(rounded(tile, 185))
ctx.clip()
linear(ctx, [color(0x4C7DFF), color(0x2B3FC4), color(0x1B1F7A)],
       from: CGPoint(x: tile.minX, y: tile.maxY), to: CGPoint(x: tile.maxX, y: tile.minY))
// Soft highlight in the upper left.
let glow = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB),
                      colors: [color(0xFFFFFF, 0.22), color(0xFFFFFF, 0)] as CFArray, locations: nil)!
ctx.drawRadialGradient(glow, startCenter: CGPoint(x: 260, y: 860), startRadius: 0,
                       endCenter: CGPoint(x: 260, y: 860), endRadius: 620, options: [])

// Secondary display, behind and up-left.
monitor(ctx, screen: CGRect(x: 196, y: 500, width: 380, height: 236), bezel: 16,
        screenColors: [color(0x6E8BD8), color(0x3A4FA8)],
        menuBar: false, letter: "B", letterAlpha: 0.6, letterX: 282, shadow: true)

// Main display, in front, with the menu bar.
monitor(ctx, screen: CGRect(x: 388, y: 338, width: 452, height: 284), bezel: 18,
        screenColors: [color(0x5FD3FF), color(0x2E7BF0)],
        menuBar: true, letter: "A", letterAlpha: 1, shadow: true)
ctx.restoreGState()

let rep = NSBitmapImageRep(cgImage: ctx.makeImage()!)
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: out))
