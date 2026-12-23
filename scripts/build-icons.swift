// The Breakpip logo mark: "pip", a tiny pixel creature on a 16×16 grid (so it stays sharp at
// favicon size). Draws every icon from that one grid, using only macOS tools.
// Usage (from the repo root): swift scripts/build-icons.swift
import Foundation
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers

// . empty  K outline  G body  W eye glint  P peach sprout and cheeks
let pip = [
    "..........PP....",
    ".........PPP....",
    "........KP......",
    ".......K........",
    "....KKKKKKKK....",
    "..KKGGGGGGGGKK..",
    ".KGGGGGGGGGGGGK.",
    ".KGWKGGGGGGWKGK.",
    ".KGKKGGGGGGKKGK.",
    "KGGGGGGGGGGGGGGK",
    "KGPPGGKGGKGGPPGK",
    "KGGGGGGKKGGGGGGK",
    ".KGGGGGGGGGGGGK.",
    "..KKGGGGGGGGKK..",
    "....KKKKKKKK....",
    "...KKK....KKK...",
]
let palette: [Character: UInt32] = ["K": 0x173a2a, "G": 0xb9d989, "W": 0xf5f4eb, "P": 0xf49b80]
precondition(pip.count == 16 && pip.allSatisfy { $0.count == 16 && $0.allSatisfy { $0 == "." || palette[$0] != nil } })

func color(_ hex: UInt32) -> CGColor {
    CGColor(red: CGFloat((hex >> 16) & 255) / 255, green: CGFloat((hex >> 8) & 255) / 255, blue: CGFloat(hex & 255) / 255, alpha: 1)
}

// `tile` puts the mark on a rounded cream square (app icons); otherwise it fills the canvas.
func render(_ size: Int, tile: Bool) -> Data {
    let ctx = CGContext(data: nil, width: size, height: size, bitsPerComponent: 8, bytesPerRow: size * 4, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    let s = CGFloat(size)
    if tile {
        ctx.setFillColor(color(0xf5f4eb))
        ctx.addPath(CGPath(roundedRect: CGRect(x: 0, y: 0, width: s, height: s), cornerWidth: s * 0.195, cornerHeight: s * 0.195, transform: nil))
        ctx.fillPath()
    }
    let cell = tile ? max(1, floor(s * 0.75 / 16)) : s / 16
    let inset = (s - cell * 16) / 2
    ctx.setShouldAntialias(false)
    for (y, row) in pip.enumerated() {
        for (x, key) in row.enumerated() where key != "." {
            ctx.setFillColor(color(palette[key]!))
            ctx.fill(CGRect(x: inset + CGFloat(x) * cell, y: inset + CGFloat(15 - y) * cell, width: cell, height: cell))
        }
    }
    let data = NSMutableData()
    let destination = CGImageDestinationCreateWithData(data, UTType.png.identifier as CFString, 1, nil)!
    CGImageDestinationAddImage(destination, ctx.makeImage()!, nil)
    precondition(CGImageDestinationFinalize(destination))
    return data as Data
}

func write(_ data: Data, _ path: String) { try! data.write(to: URL(fileURLWithPath: path)) }

// SVG: one rect per horizontal run of a colour.
var rects = ""
for (y, row) in pip.enumerated() {
    let keys = Array(row)
    var x = 0
    while x < 16 {
        var end = x + 1
        while end < 16 && keys[end] == keys[x] { end += 1 }
        if let hex = palette[keys[x]] {
            rects += "<rect x=\"\(x)\" y=\"\(y)\" width=\"\(end - x)\" height=\"1\" fill=\"#\(String(format: "%06x", hex))\"/>"
        }
        x = end
    }
}
let mark = "<svg xmlns=\"http://www.w3.org/2000/svg\" viewBox=\"0 0 16 16\" shape-rendering=\"crispEdges\">\(rects)</svg>\n"
write(Data(mark.utf8), "website/dist/assets/logo.svg")
write(Data(mark.utf8), "extension/store-assets/src/logo.svg")
let tiled = "<svg xmlns=\"http://www.w3.org/2000/svg\" viewBox=\"0 0 1024 1024\" shape-rendering=\"crispEdges\"><rect width=\"1024\" height=\"1024\" rx=\"200\" fill=\"#f5f4eb\"/><g transform=\"translate(128 128) scale(48)\">\(rects)</g></svg>\n"
write(Data(tiled.utf8), "build/icon.svg")

write(render(1024, tile: true), "build/icon.png")
// The tray resizes this to 16 or 24 px, so it has no tile around the mark.
write(render(192, tile: false), "resources/icon.png")
for size in [16, 32, 48] { write(render(size, tile: false), "extension/public/icons/icon-\(size).png") }
write(render(128, tile: true), "extension/public/icons/icon-128.png")
write(render(128, tile: true), "extension/store-assets/store-icon-128.png")

// Windows .ico: a directory of PNG images.
let icoSizes = [16, 24, 32, 48, 64, 128, 256]
let images = icoSizes.map { render($0, tile: $0 >= 64) }
var ico = Data()
func le16(_ v: Int) { ico.append(contentsOf: [UInt8(v & 255), UInt8((v >> 8) & 255)]) }
func le32(_ v: Int) { le16(v & 0xffff); le16(v >> 16) }
le16(0); le16(1); le16(images.count)
var offset = 6 + 16 * images.count
for (size, image) in zip(icoSizes, images) {
    ico.append(contentsOf: [UInt8(size % 256), UInt8(size % 256), 0, 0])
    le16(1); le16(32); le32(image.count); le32(offset)
    offset += image.count
}
images.forEach { ico.append($0) }
write(ico, "build/icon.ico")

// macOS .icns, through iconutil.
let iconset = FileManager.default.temporaryDirectory.appendingPathComponent("breakpip-\(UUID().uuidString).iconset")
try! FileManager.default.createDirectory(at: iconset, withIntermediateDirectories: true)
for size in [16, 32, 128, 256, 512] {
    write(render(size, tile: size >= 64), iconset.appendingPathComponent("icon_\(size)x\(size).png").path)
    write(render(size * 2, tile: size >= 32), iconset.appendingPathComponent("icon_\(size)x\(size)@2x.png").path)
}
let iconutil = Process()
iconutil.executableURL = URL(fileURLWithPath: "/usr/bin/iconutil")
iconutil.arguments = ["-c", "icns", iconset.path, "-o", "build/icon.icns"]
try! iconutil.run()
iconutil.waitUntilExit()
precondition(iconutil.terminationStatus == 0)
try! FileManager.default.removeItem(at: iconset)
