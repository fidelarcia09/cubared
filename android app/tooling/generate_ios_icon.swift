import AppKit
import Foundation

let output = CommandLine.arguments[1]
let size = 1024
let image = NSImage(size: NSSize(width: size, height: size))
image.lockFocus()
NSColor(calibratedRed: 18/255, green: 59/255, blue: 112/255, alpha: 1).setFill()
NSBezierPath(roundedRect: NSRect(x: 0, y: 0, width: size, height: size), xRadius: 230, yRadius: 230).fill()
func bar(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ color: NSColor) {
  color.setFill()
  NSBezierPath(roundedRect: NSRect(x: x, y: y, width: w, height: h), xRadius: w/2, yRadius: w/2).fill()
}
bar(302, 340, 86, 344, .white)
bar(461, 235, 86, 554, NSColor(calibratedRed: 232/255, green: 74/255, blue: 87/255, alpha: 1))
bar(620, 398, 86, 264, .white)
image.unlockFocus()
guard let tiff = image.tiffRepresentation,
      let bitmap = NSBitmapImageRep(data: tiff),
      let png = bitmap.representation(using: .png, properties: [:]) else {
  fatalError("No se pudo generar el icono CubaRed")
}
try FileManager.default.createDirectory(atPath: output, withIntermediateDirectories: true)
try png.write(to: URL(fileURLWithPath: output).appendingPathComponent("CubaRed-1024.png"))
let contents = """
{
  "images": [
    { "filename": "CubaRed-1024.png", "idiom": "universal", "platform": "ios", "size": "1024x1024" }
  ],
  "info": { "author": "xcode", "version": 1 }
}
"""
try contents.write(to: URL(fileURLWithPath: output).appendingPathComponent("Contents.json"), atomically: true, encoding: .utf8)
