// Draws the Colimate app icon: a pixel-art llama carrying containers.
//
//   swift tools/IconGenerator.swift        (from the repo root)
//
// Writes both representations of the one design:
//   Resources/AppIcon.icon   Icon Composer document (macOS 26, compiled by actool)
//   Resources/AppIcon.icns   flat fallback
// plus assets/AppIcon.png, the 1024 px image the README shows.

import AppKit

let llama = [
    "",
    "",
    "...W.W....bbbbb",
    "...W.W....bBBBb",
    "..WWWWW...bBBBb",
    ".WWEWWW...bBBBb",
    ".WWWWWW...bbbbb",
    ".NNWWWW.rrrrryyyyy",
    "...WWWW.rRRRryYYYy",
    "...WWWW.rRRRryYYYy",
    "...WWWW.rRRRryYYYy",
    "...WWWW.rrrrryyyyy",
    "...WWWWWWWWWWWWWWWWW",
    "...WWWWWWWWWWWWWWWWW",
    "...WWWWWWWWWWWWWWWW",
    "...SWWWWWWWWWWWWWWW",
    "....SSSSSSSSSSSSSS",
    "....WW.WW.....WW.WW",
    "....WW.WW.....WW.WW",
    "....WW.WW.....WW.WW",
    "....HH.HH.....HH.HH",
]
let gridSize = 22
let empty: Character = "."
let outline: Character = "K"
let palette: [Character: Int] = [
    "W": 0xFBF1DC, "S": 0xDCC7A1, "E": 0x2B1D16, "N": 0xE8A9A0, "H": 0x5A4032,
    "b": 0x1D5FD1, "B": 0x4C8DF6, "r": 0xB8323A, "R": 0xEC5B5F, "y": 0xC98A00, "Y": 0xF9C230,
    outline: 0x2B1D16,
]
let sky = 0x8FD3F4, cloud = 0xF4FBFE, grass = 0x7BC96F, grassEdge = 0x5DAA55
let cloudRows = [(x: 17, y: 3, width: 4), (x: 16, y: 4, width: 6)]

struct Fill {
    let rect: CGRect
    let hex: Int
}

/// The square the art fills, in pixels with a top-left origin. Every edge lands
/// on a whole pixel, so neighbouring cells never show a seam.
struct Plate {
    let side: Int
    let cell: Int
    var left: Int { (side - gridSize * cell) / 2 }
    var top: Int { cell * 5 / 4 }

    func cells(x: Int, y: Int, width: Int) -> CGRect {
        CGRect(x: left + x * cell, y: top + y * cell, width: width * cell, height: cell)
    }

    var scenery: [Fill] {
        let grassTop = top + (gridSize - 1) * cell
        return [
            Fill(rect: CGRect(x: 0, y: grassTop, width: side, height: side - grassTop), hex: grass),
            Fill(rect: CGRect(x: 0, y: grassTop, width: side, height: cell), hex: grassEdge),
        ] + cloudRows.map { Fill(rect: cells(x: $0.x, y: $0.y, width: $0.width), hex: cloud) }
    }

    var llamaFills: [Fill] {
        outlinedLlama.enumerated().flatMap { y, row in
            horizontalRuns(in: row).map { Fill(rect: cells(x: $0.x, y: y, width: $0.width), hex: palette[$0.key]!) }
        }
    }
}

let outlinedLlama: [[Character]] = {
    let bare = (0..<gridSize).map { y in
        Array((y < llama.count ? llama[y] : "").padding(toLength: gridSize, withPad: String(empty), startingAt: 0))
    }
    func isPainted(_ x: Int, _ y: Int) -> Bool {
        bare.indices.contains(y) && bare[y].indices.contains(x) && bare[y][x] != empty
    }
    var outlined = bare
    for y in 0..<gridSize {
        for x in 0..<gridSize where !isPainted(x, y) {
            if isPainted(x - 1, y) || isPainted(x + 1, y) || isPainted(x, y - 1) || isPainted(x, y + 1) {
                outlined[y][x] = outline
            }
        }
    }
    return outlined
}()

func horizontalRuns(in row: [Character]) -> [(x: Int, width: Int, key: Character)] {
    var runs: [(x: Int, width: Int, key: Character)] = []
    for (x, key) in row.enumerated() where key != empty {
        if let last = runs.last, last.key == key, last.x + last.width == x {
            runs[runs.count - 1].width += 1
        } else {
            runs.append((x, 1, key))
        }
    }
    return runs
}

func color(_ hex: Int) -> NSColor {
    NSColor(srgbRed: CGFloat(hex >> 16 & 255) / 255, green: CGFloat(hex >> 8 & 255) / 255,
            blue: CGFloat(hex & 255) / 255, alpha: 1)
}

// MARK: - Flat icon

let canvas = 1024

func bitmap(side: Int) -> NSBitmapImageRep {
    NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: side, pixelsHigh: side, bitsPerSample: 8,
                     samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
                     bytesPerRow: 0, bitsPerPixel: 0)!
}

func drawing(into rep: NSBitmapImageRep, _ draw: (CGContext) -> Void) -> Data {
    let context = NSGraphicsContext(bitmapImageRep: rep)!
    NSGraphicsContext.current = context
    draw(context.cgContext)
    context.flushGraphics()
    return rep.representation(using: .png, properties: [:])!
}

/// macOS's icon grid: an 824 px rounded square inset 100 px in a 1024 canvas.
let flatPlate = Plate(side: 824, cell: 32)
let flatInset = 100, flatCornerRadius: CGFloat = 186

let master = bitmap(side: canvas)
let masterPNG = drawing(into: master) { cg in
    cg.translateBy(x: CGFloat(flatInset), y: CGFloat(canvas - flatInset))
    cg.scaleBy(x: 1, y: -1)
    let plateRect = CGRect(x: 0, y: 0, width: flatPlate.side, height: flatPlate.side)
    cg.addPath(CGPath(roundedRect: plateRect, cornerWidth: flatCornerRadius, cornerHeight: flatCornerRadius, transform: nil))
    cg.clip()
    for fill in [Fill(rect: plateRect, hex: sky)] + flatPlate.scenery + flatPlate.llamaFills {
        cg.setFillColor(color(fill.hex).cgColor)
        cg.fill(fill.rect)
    }
}

func downscaledPNG(side: Int) -> Data {
    drawing(into: bitmap(side: side)) { _ in
        NSGraphicsContext.current!.imageInterpolation = .high
        master.draw(in: NSRect(x: 0, y: 0, width: side, height: side))
    }
}

func writeFlatIcon() throws {
    try masterPNG.write(to: URL(filePath: "assets/AppIcon.png"))

    let iconset = FileManager.default.temporaryDirectory.appending(path: "Colimate-AppIcon.iconset")
    try? FileManager.default.removeItem(at: iconset)
    try FileManager.default.createDirectory(at: iconset, withIntermediateDirectories: true)
    for points in [16, 32, 128, 256, 512] {
        try downscaledPNG(side: points).write(to: iconset.appending(path: "icon_\(points)x\(points).png"))
        try downscaledPNG(side: points * 2).write(to: iconset.appending(path: "icon_\(points)x\(points)@2x.png"))
    }
    let iconutil = try Process.run(URL(filePath: "/usr/bin/iconutil"),
                                   arguments: ["-c", "icns", iconset.path, "-o", "Resources/AppIcon.icns"])
    iconutil.waitUntilExit()
    guard iconutil.terminationStatus == 0 else { fatalError("iconutil failed") }
}

// MARK: - Layered icon (Icon Composer)

/// Icon Composer layers are full-bleed: macOS applies the rounded mask itself.
let layeredPlate = Plate(side: canvas, cell: 40)

func svg(_ fills: [Fill]) -> String {
    let rects = fills.map { fill in
        let r = fill.rect
        return "  <rect x=\"\(Int(r.minX))\" y=\"\(Int(r.minY))\" width=\"\(Int(r.width))\" height=\"\(Int(r.height))\""
            + " fill=\"#\(String(format: "%06X", fill.hex))\"/>"
    }
    return """
        <svg xmlns="http://www.w3.org/2000/svg" width="\(canvas)" height="\(canvas)" viewBox="0 0 \(canvas) \(canvas)" shape-rendering="crispEdges">
        \(rects.joined(separator: "\n"))
        </svg>

        """
}

func iconComposerColor(_ hex: Int) -> String {
    let c = color(hex)
    return String(format: "extended-srgb:%.5f,%.5f,%.5f,1.00000", c.redComponent, c.greenComponent, c.blueComponent)
}

/// Glass and shadows stay off so the pixels remain flat and hard-edged.
func layerGroup(name: String, image: String) -> String {
    """
        {
          "layers" : [
            {
              "glass" : false,
              "image-name" : "\(image)",
              "name" : "\(name)"
            }
          ],
          "shadow" : {
            "kind" : "none",
            "opacity" : 0.5
          },
          "translucency" : {
            "enabled" : false,
            "value" : 0.5
          }
        }
    """
}

func writeLayeredIcon() throws {
    let assets = URL(filePath: "Resources/AppIcon.icon/Assets")
    try FileManager.default.createDirectory(at: assets, withIntermediateDirectories: true)
    try svg(layeredPlate.llamaFills).write(to: assets.appending(path: "llama.svg"), atomically: true, encoding: .utf8)
    try svg(layeredPlate.scenery).write(to: assets.appending(path: "scenery.svg"), atomically: true, encoding: .utf8)

    let document = """
        {
          "fill" : {
            "solid" : "\(iconComposerColor(sky))"
          },
          "groups" : [
        \(layerGroup(name: "Llama", image: "llama.svg")),
        \(layerGroup(name: "Scenery", image: "scenery.svg"))
          ],
          "supported-platforms" : {
            "squares" : "shared"
          }
        }
        """
    try document.write(to: assets.deletingLastPathComponent().appending(path: "icon.json"), atomically: true, encoding: .utf8)
}

try writeFlatIcon()
try writeLayeredIcon()
print("Wrote Resources/AppIcon.icns, Resources/AppIcon.icon and assets/AppIcon.png")
