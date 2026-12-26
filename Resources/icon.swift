import Cocoa

let bmp = NSBitmapImageRep(
  bitmapDataPlanes: nil, pixelsWide: 512, pixelsHigh: 512, bitsPerSample: 8, samplesPerPixel: 4,
  hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bmp)
let path = NSBezierPath(
  roundedRect: NSRect(x: 38, y: 38, width: 436, height: 436), xRadius: 102, yRadius: 102)
NSGradient(
  starting: NSColor(red: 0.03, green: 0.2, blue: 0.31, alpha: 1),
  ending: NSColor(red: 0.02, green: 0.79, blue: 0.69, alpha: 1))!.draw(in: path, angle: 64)
func star(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat) {
  let p = NSBezierPath()
  p.move(to: CGPoint(x: x, y: y + r))
  for i in 0..<4 {
    let t = Double(i) * Double.pi / 2
    let a = sin(t)
    let b = cos(t)
    p.curve(
      to: CGPoint(x: x + r * b, y: y - r * a),
      controlPoint1: CGPoint(x: x + 0.2 * r * a, y: y + 0.2 * r * b),
      controlPoint2: CGPoint(x: x + 0.2 * r * b, y: y - 0.2 * r * a))
  }
  p.fill()
}
NSColor.white.setFill()
star(224, 226, 152)
star(352, 349, 67)
star(148, 369, 29)
let data = bmp.representation(using: .png, properties: [:])!
var out = Data()
for (k, n) in [("icns", 16), ("ic09", 8)] {
  out.append(Data(k.utf8))
  var i = UInt32(data.count + n).bigEndian
  out.append(Data(bytes: &i, count: 4))
}
out.append(data)
try out.write(to: URL(fileURLWithPath: ".build/MacSweep.app/Contents/Resources/Cleaner.icns"))
