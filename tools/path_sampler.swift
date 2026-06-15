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

let yFracs: [Double] = [0.88, 0.78, 0.67, 0.55, 0.44, 0.34]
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
