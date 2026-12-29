// swift scripts/art/pack_flight.swift build/38
// Pack the orthographic Blender renders with identical cell indices on both
// platforms. Watch uses smaller cells so it never decodes the phone sheets.
import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

let input = URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true)
let columns = 19
struct Sheet {
    let folder: String
    let model: String
    let name: String
    let rows: Int
    let pixels: Int
    let wristPixels: Int

    func pack(to output: String, cell: Int) throws {
        let width = columns * cell, height = rows * cell
        let canvas = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8,
                               bytesPerRow: width * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                               bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        canvas.interpolationQuality = .high
        canvas.clear(CGRect(x: 0, y: 0, width: width, height: height))
        for y in 0..<rows {
            for x in 0..<columns {
                let key = model + String(format: "-%02d", x) + (rows > 1 ? String(format: "-%02d", y) : "")
                let file = input.appendingPathComponent(folder + "/" + key + ".png")
                guard let source = CGImageSourceCreateWithURL(file as CFURL, nil),
                      let frame = CGImageSourceCreateImageAtIndex(source, 0, nil),
                      frame.width == pixels, frame.height == pixels else { fatalError(file.path) }
                canvas.draw(frame, in: CGRect(x: x*cell, y: (rows-1-y)*cell, width: cell, height: cell))
            }
        }
        let folder = URL(fileURLWithPath: output, isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let path = folder.appendingPathComponent(name + ".png")
        let target = CGImageDestinationCreateWithURL(path as CFURL, UTType.png.identifier as CFString, 1, nil)!
        CGImageDestinationAddImage(target, canvas.makeImage()!, nil)
        precondition(CGImageDestinationFinalize(target))
        print(path.lastPathComponent, width, height)
    }
}
let sheets = [
    Sheet(folder: "driver", model: "driver", name: "flightDriver", rows: 10, pixels: 192, wristPixels: 96),
    Sheet(folder: "driver", model: "chassis", name: "flightChassis", rows: 1, pixels: 192, wristPixels: 96),
    Sheet(folder: "driver", model: "cargo", name: "flightCargo", rows: 1, pixels: 192, wristPixels: 96),
    Sheet(folder: "runners", model: "deer", name: "flightDeer", rows: 12, pixels: 96, wristPixels: 48),
    Sheet(folder: "runners", model: "lead", name: "flightLeader", rows: 12, pixels: 96, wristPixels: 48)
]
for sheet in sheets where CommandLine.arguments.count == 2 || CommandLine.arguments[2] == sheet.folder {
    try autoreleasepool { try sheet.pack(to: "Echo/Christmas/Flight/Art", cell: sheet.pixels) }
    try autoreleasepool { try sheet.pack(to: "EchoWatch/FlightArt", cell: sheet.wristPixels) }
}
