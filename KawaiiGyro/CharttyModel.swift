// chartty on my mf watch
import SwiftUI
typealias Shader = (_ x: Double, _ y: Double, _ t: Double, _ cols: Double, _ rows: Double) -> (v: Double, c: Double) // left input, right output

// define preset structure
struct Preset {
    let name: String
    let shader: Shader
}

// define Palette object, both name and lumetri color
struct Palette {
    let name: String
    let lut: [Color] //lookup table
}

struct Cell {
    var char: Int // index into current charset
    var color: Int // index into palette lookup 0..31
}


// pallette builder mapping
extension Palette {
    init(_ name: String, _ f: (Double) -> Color) {
        self.name = name
        self.lut = (0..<32).map { f(Double($0) / 31)}
    }
}

// gradient stops
func gradient(_ stops: [(Double, Double, Double)], _ n: Double) -> Color {
    let seg = Double(stops.count - 1 )
    let pos = n * seg
    let low = min(Int(pos), stops.count - 2)
    let t = pos - Double(low)
    let a = stops[low], b = stops[low + 1]
    return Color(red:   (a.0 + (b.0 - a.0) * t) / 255,
                 green: (a.1 + (b.1 - a.1) * t) / 255,
                 blue:  (a.2 + (b.2 - a.2) * t) / 255)
}

// palettes
let palettes: [Palette] = [
    Palette("lava") { gradient([(0,0,0), (120,0,0), (255, 160, 0), (255,255,255)], $0) },
    Palette("acid") { Color(hue: 0.25 + 0.12 * sin($0 * .pi * 4), saturation: 1, brightness: 0.2 + 0.8 * $0) },
    Palette("plasma") { n in
        Color(red:   0.5 + 0.5 * sin(n * .pi * 2),
              green: 0.5 + 0.5 * sin(n * .pi * 2 + 2.094),
              blue:  0.5 + 0.5 * sin(n * .pi * 2 + 4.189))
    }
]

// char arrays
let charsets: [[Character]] = [
    Array(" ·:│▒█"), // default
    Array(" ⠁⠃⠇⠇⣇⣧⣷⣿") // zen
    
]
// add more later...

// ex acid
let acid = Preset(name: "acid", shader: {x, y, t, cols, rows in
    var v = sin(x / 3 + sin(y / 4 + t))
    v += sin(y / 3 + sin(x / 4 - t))
    return (v, v)
})
// add more later...

func sample(_ preset: Preset, t: Double, cols: Int, rows: Int, charCount: Int) -> [[Cell]] {
    let n = charCount - 1 // charCount is length of chars ramp
    var grid: [[Cell]] = [] // 2D array, empty
    grid.reserveCapacity(rows) // avoid reallocation, reserve upfroont 
    for y in 0..<rows {
        var row: [Cell] = []
        row.reserveCapacity(cols)
        for x in 0..<cols {
            
        }
    }
}
