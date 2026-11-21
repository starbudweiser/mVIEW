import AppKit
let S: CGFloat = 1024
let img = NSImage(size: NSSize(width: S, height: S))
img.lockFocus()
let r = NSRect(x: 100, y: 100, width: 824, height: 824)
let sq = NSBezierPath(roundedRect: r, xRadius: 185, yRadius: 185)
sq.addClip()
NSGradient(colors: [NSColor(srgbRed: 0.16, green: 0.10, blue: 0.30, alpha: 1), NSColor(srgbRed: 0.85, green: 0.30, blue: 0.30, alpha: 1), NSColor(srgbRed: 0.99, green: 0.69, blue: 0.30, alpha: 1)])!.draw(in: r, angle: 90)
NSColor(srgbRed: 1, green: 0.96, blue: 0.84, alpha: 1).setFill(); NSBezierPath(ovalIn: NSRect(x: 560, y: 470, width: 170, height: 170)).fill()
let m = NSBezierPath(); m.move(to: NSPoint(x: 100, y: 100)); m.line(to: NSPoint(x: 100, y: 380)); m.line(to: NSPoint(x: 330, y: 600)); m.line(to: NSPoint(x: 500, y: 430)); m.line(to: NSPoint(x: 640, y: 540)); m.line(to: NSPoint(x: 924, y: 330)); m.line(to: NSPoint(x: 924, y: 100)); m.close()
NSColor(srgbRed: 0.13, green: 0.11, blue: 0.20, alpha: 1).setFill(); m.fill()
let m2 = NSBezierPath(); m2.move(to: NSPoint(x: 100, y: 100)); m2.line(to: NSPoint(x: 100, y: 250)); m2.line(to: NSPoint(x: 300, y: 330)); m2.line(to: NSPoint(x: 560, y: 230)); m2.line(to: NSPoint(x: 924, y: 290)); m2.line(to: NSPoint(x: 924, y: 100)); m2.close()
NSColor(srgbRed: 0.07, green: 0.06, blue: 0.12, alpha: 1).setFill(); m2.fill()
img.unlockFocus()
let rep = NSBitmapImageRep(data: img.tiffRepresentation!)!
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
