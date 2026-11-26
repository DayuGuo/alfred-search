// Rebuild the monochrome macOS workflow icon from its geometric source.
import AppKit

let size = 512
let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: size, pixelsHigh: size,
                           bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                           colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
NSGraphicsContext.current?.cgContext.clear(CGRect(x: 0, y: 0, width: size, height: size))
NSColor.black.setStroke()
let lens = NSBezierPath(ovalIn: NSRect(x: 111, y: 173, width: 208, height: 208))
lens.lineWidth = 30
lens.stroke()
let handle = NSBezierPath()
handle.lineWidth = 32
handle.lineCapStyle = .round
handle.move(to: NSPoint(x: 291, y: 201))
handle.line(to: NSPoint(x: 377, y: 115))
handle.stroke()
NSGraphicsContext.restoreGraphicsState()
try rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: "workflow/icon.png"))
