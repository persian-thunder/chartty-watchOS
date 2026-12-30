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

// pallette builder mapping
extension Palette {
    
}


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
