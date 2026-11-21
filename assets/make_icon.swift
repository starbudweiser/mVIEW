import AppKit
let S: CGFloat = 1024
let img = NSImage(size: NSSize(width: S, height: S))
img.lockFocus()
let r = NSRect(x: 100, y: 100, width: 824, height: 824)
NSColor(srgbRed: 0.957, green: 0.945, blue: 0.925, alpha: 1).setFill()
NSBezierPath(roundedRect: r, xRadius: 185, yRadius: 185).fill()
NSBezierPath(roundedRect: r, xRadius: 185, yRadius: 185).addClip()
let g = NSGradient(colors: [NSColor(srgbRed: 0.15, green: 0.14, blue: 0.12, alpha: 1), NSColor(srgbRed: 0.15, green: 0.14, blue: 0.12, alpha: 1)])!
g.draw(in: NSRect(x: 190, y: 250, width: 644, height: 524), angle: 0)
// cadre intérieur arrondi : ciel + montagnes
let inner = NSBezierPath(roundedRect: NSRect(x: 190, y: 250, width: 644, height: 524), xRadius: 56, yRadius: 56)
inner.addClip()
NSGradient(colors: [NSColor(srgbRed: 0.85, green: 0.38, blue: 0.17, alpha: 1), NSColor(srgbRed: 0.97, green: 0.70, blue: 0.40, alpha: 1)])!.draw(in: NSRect(x: 190, y: 250, width: 644, height: 524), angle: 90)
NSColor(srgbRed: 1, green: 0.96, blue: 0.84, alpha: 1).setFill(); NSBezierPath(ovalIn: NSRect(x: 560, y: 520, width: 130, height: 130)).fill()
let m = NSBezierPath(); m.move(to: NSPoint(x: 190, y: 250)); m.line(to: NSPoint(x: 190, y: 430)); m.line(to: NSPoint(x: 360, y: 580)); m.line(to: NSPoint(x: 500, y: 450)); m.line(to: NSPoint(x: 620, y: 540)); m.line(to: NSPoint(x: 834, y: 400)); m.line(to: NSPoint(x: 834, y: 250)); m.close()
NSColor(srgbRed: 0.15, green: 0.14, blue: 0.12, alpha: 1).setFill(); m.fill()
img.unlockFocus()
let rep = NSBitmapImageRep(data: img.tiffRepresentation!)!
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
