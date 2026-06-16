import AppKit

// Loads the map PNG and, for a set of y-fractions, finds the horizontal centre
// of the painted path (light tan, low-saturation) so map nodes can sit on it.

let path = CommandLine.arguments[1]
guard let image = NSImage(contentsOfFile: path),
      let tiff = image.tiffRepresentation,
      let bmp = NSBitmapImageRep(data: tiff) else {
    fatalError("cannot load \(path)")
}
let w = bmp.pixelsWide, h = bmp.pixelsHigh

func isPath(_ x: Int, _ y: Int) -> Bool {
    guard let c = bmp.colorAt(x: x, y: y) else { return false }
    let r = c.redComponent * 255, g = c.greenComponent * 255, b = c.blueComponent * 255
    let mx = max(r, g, b), mn = min(r, g, b)
    // light, low-saturation, warm (tan) — not saturated grass green, not dark
    return mn > 150 && (mx - mn) < 70 && r >= g - 20 && g >= b - 10
}

// 10 levels; y values skip the river gap (≈0.56–0.63) and put two nodes on the bridge.
let yFracs: [Double] = [0.875, 0.80, 0.72, 0.645, 0.52, 0.45, 0.39, 0.32, 0.255, 0.205]
for yf in yFracs {
    let y = Int(yf * Double(h))
    var bestStart = 0, bestLen = 0, curStart = 0, curLen = 0
    for x in 0..<w {
        if isPath(x, y) {
            if curLen == 0 { curStart = x }
            curLen += 1
            if curLen > bestLen { bestLen = curLen; bestStart = curStart }
        } else {
            curLen = 0
        }
    }
    if bestLen > 0 {
        let centerX = Double(bestStart) + Double(bestLen) / 2
        let xf = centerX / Double(w)
        print(String(format: "y=%.2f  x=%.3f  (run %d px)", yf, xf, bestLen))
    } else {
        print(String(format: "y=%.2f  NO PATH FOUND", yf))
    }
}
