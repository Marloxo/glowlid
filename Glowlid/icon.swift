import AppKit

func color(_ hex: Int, _ a: CGFloat = 1) -> CGColor {
    CGColor(srgbRed: CGFloat(hex >> 16 & 255) / 255, green: CGFloat(hex >> 8 & 255) / 255, blue: CGFloat(hex & 255) / 255, alpha: a)
}
func canvas(_ w: Int, _ h: Int, _ draw: (CGContext) -> Void) -> NSBitmapImageRep {
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: w, pixelsHigh: h, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    draw(NSGraphicsContext.current!.cgContext)
    NSGraphicsContext.restoreGraphicsState()
    return rep
}
func rr(_ c: CGContext, _ r: CGRect, _ radius: CGFloat) -> CGPath { CGPath(roundedRect: r, cornerWidth: radius, cornerHeight: radius, transform: nil) }
func fill(_ c: CGContext, _ p: CGPath, _ col: CGColor) { c.addPath(p); c.setFillColor(col); c.fillPath() }
func gradient(_ c: CGContext, _ p: CGPath, _ top: Int, _ bottom: Int) {
    c.saveGState(); c.addPath(p); c.clip()
    let g = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB), colors: [color(top), color(bottom)] as CFArray, locations: [0, 1])!
    c.drawLinearGradient(g, start: CGPoint(x: 0, y: p.boundingBox.maxY), end: CGPoint(x: 0, y: p.boundingBox.minY), options: [])
    c.restoreGState()
}
func circle(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat) -> CGPath { CGPath(ellipseIn: CGRect(x: x - r, y: y - r, width: 2 * r, height: 2 * r), transform: nil) }
func glow(_ c: CGContext, _ p: CGPath, _ col: Int, _ blur: CGFloat) {
    c.saveGState(); c.setShadow(offset: .zero, blur: blur * c.ctm.a, color: color(col, 0.95)); fill(c, p, color(0xFFEBBE)); fill(c, p, color(0xFFEBBE)); c.restoreGState()
}
let base = { (c: CGContext) -> CGPath in rr(c, CGRect(x: 100, y: 100, width: 824, height: 824), 186) }

// A: the lid with its light
func lid(_ c: CGContext) {
    gradient(c, base(c), 0x2E3440, 0x12151C)
    let body = rr(c, CGRect(x: 222, y: 300, width: 580, height: 420), 44)
    gradient(c, body, 0x7C8494, 0x4A5160)
    fill(c, rr(c, CGRect(x: 170, y: 262, width: 684, height: 34), 17), color(0x9AA2B1))
    glow(c, circle(512, 510, 74), 0xFFE2A8, 120)
}
// Usage: swift icon.swift App/Assets.xcassets/AppIcon.appiconset
let out = CommandLine.arguments[1]
try! FileManager.default.createDirectory(atPath: out, withIntermediateDirectories: true)
var images: [[String: String]] = []
for size in [16, 32, 128, 256, 512] {
    for scale in [1, 2] {
        let px = size * scale
        let image = canvas(px, px) { c in c.scaleBy(x: CGFloat(px) / 1024, y: CGFloat(px) / 1024); lid(c) }
        let name = "icon_\(size)x\(size)\(scale == 2 ? "@2x" : "").png"
        try! image.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: "\(out)/\(name)"))
        images.append(["idiom": "mac", "size": "\(size)x\(size)", "scale": "\(scale)x", "filename": name])
    }
}
let contents: [String: Any] = ["images": images, "info": ["author": "xcode", "version": 1]]
try! JSONSerialization.data(withJSONObject: contents, options: [.prettyPrinted, .sortedKeys]).write(to: URL(fileURLWithPath: "\(out)/Contents.json"))
