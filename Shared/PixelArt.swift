import CoreGraphics
import Foundation
import SwiftUI

// MARK: - Feature switches (one per option from the preview gallery)

enum Features {
    static let rainShelter = true   // W1  hides under the coop when it rains
    static let snow = true          // W2  snowy ground, flakes, puffed-up chicken
    static let wind = true          // W3  streaks and flying leaves
    static let heat = true          // W4  pants in the shade of a tree above 25 °C
    static let thunder = true       // W5  lightning, startled "!"
    static let fog = true           // W6  drifting fog over everything
    static let coopBedtime = true   // E1  sleeps inside the coop
    static let autumn = true        // E2  leaves on the ground in Oct–Nov
    static let occasions = true     // E3 + O1–O14 + personal days (see Occasions.swift)
    static let springChick = true   // O7  a chick follows her some of the time in spring
    static let summerGlasses = true // O8  sunglasses on sunny summer days
    static let snowman = true       // O14 snowman when it snows
    static let bokAtSunrise = true  // E4  "BOK!" speech bubble just after sunrise
    static let hunger = true        // E5  hungry thought bubble before meals if you haven't tapped to feed
    static let name = true          // E6  name shown in the app
    static let lockScreen = true    // E7  Lock Screen widget
}

// MARK: - Sprites
// Every sprite is drawn facing LEFT. "." = transparent. Letters are colours (see Palette).

enum Sprite {
    static let stand: [String] = [
        "................",
        "....RR..........",
        "...RRRR.........",
        "...WWWW.........",
        "..WWKWWW........",
        ".OOWWWWW.....W..",
        "..RWWWWW....WWW.",
        "..RWWWWWW...WWW.",
        "...WWWWWWWWWWWW.",
        "...WWWWWWWWWWWW.",
        "...WWWGGGGWWWWW.",
        "....WWWGGGWWWW..",
        ".....WWWWWWWW...",
        ".......O..O.....",
        ".......O..O.....",
        "......OO.OO.....",
    ]

    static let walk: [String] = Array(stand.prefix(13)) + [
        "......O....O....",
        ".....O......O...",
        "....OO.....OO...",
    ]

    static let look: [String] = [
        "....RR..........",
        "...RRRR.........",
        "...WWWW.........",
        "..WWWKWW........",
        ".OOWWWWW........",
        "..RWWWWW.....W..",
        "..RWWWWW....WWW.",
        "...WWWWWW...WWW.",
    ] + Array(stand.suffix(8))

    static let pant: [String] = Array(stand.prefix(3)) + [
        "...WWWW.........",
        ".OOWKWWW........",
        "..KWWWWW.....W..",
        ".ORWWWWW....WWW.",
        "..RWWWWWW...WWW.",
    ] + Array(stand.suffix(8))

    static let peck: [String] = [
        "................",
        "................",
        "................",
        "................",
        "................",
        ".............W..",
        "............WWW.",
        "....WWWWWWWWWWW.",
        "..RWWWWWWWWWWWW.",
        ".RRWWWWGGGGWWWW.",
        ".WWWWWWWGGGWWWW.",
        ".WKWWWWWWWWWWW..",
        "OOWWWWWWWWWWW...",
        ".R.....O..O.....",
        ".......O..O.....",
        "......OO.OO.....",
    ]

    static let sit: [String] = [
        "................",
        "................",
        "................",
        "....RR..........",
        "...RRRR.........",
        "...WWWW.........",
        "..WWKWWW........",
        ".OOWWWWW.....W..",
        "..RWWWWWW...WWW.",
        "..RWWWWWWWWWWWW.",
        "...WWWWWWWWWWWW.",
        "...WWWGGGGWWWWW.",
        "...WWWWGGGWWWWW.",
        "...WWWWWWWWWWW..",
        "....WWWWWWWWW...",
        "................",
    ]

    static let sleep: [String] = [
        "................",
        "................",
        "................",
        "................",
        "................",
        "....RR..........",
        "...RRRR.........",
        "..WWWWWW.....W..",
        ".OOWGGWW....WWW.",
        "..RWWWWWWWWWWWW.",
        "..RWWWWWWWWWWWW.",
        "...WWWWGGGGWWWW.",
        "...WWWWWGGGWWWW.",
        "...WWWWWWWWWWW..",
        "....WWWWWWWWW...",
        "................",
    ]

    static let egg: [String] = [".EE.", "EEEE", "EEEE", ".EE."]
    static let sun: [String] = [".SSS.", "SSSSS", "SSSSS", "SSSSS", ".SSS."]
    static let moon: [String] = [".MMM.", "MMM..", "MM...", "MMM..", ".MMM."]
    static let cloud: [String] = ["..CC....", ".CCCCC..", "CCCCCCCC"]
    static let z: [String] = ["ZZZZZ", "...Z.", "..Z..", ".Z...", "ZZZZZ"]
    static let heart: [String] = ["HH.HH", "HHHHH", ".HHH.", "..H.."]
    static let bowl: [String] = [".YYYYYY.", "UUUUUUUU", ".UUUUUU."]
    static let nestEmpty: [String] = ["........", "........", "XXXXXXXX", ".XXXXXX."]
    static let nestEgg: [String] = ["...EE...", "..XEEX..", "XXXXXXXX", ".XXXXXX."]
    static let hat: [String] = ["..RRR...", ".RRRRRRV", "VVVVVV.."]
    static let bang: [String] = ["V", "V", "V", ".", "V"]
    static let seedBubble: [String] = [".VVVVVVV.", "VVYVVVVVV", "VVVVVYVVV", "VVYVVVVYV", ".VVVVVVV."]
    static let leaf: [String] = ["AA", ".A"]
    static let bolt: [String] = ["..LL", ".LL.", "LLLL", "..L.", ".L..", "L..."]
    static let tree: [String] = [
        "....TTTTTT....",
        "..TTTTTTTTTT..",
        ".TTTTTTTTTTTT.",
        "TTTTTTTTTTTTTT",
        "TTTTTTTTTTTTTT",
        ".TTTTTTTTTTTT.",
        "..TTTTTTTTTT..",
        "......DD......",
        "......DD......",
        "......DD......",
        "......DD......",
        "......DD......",
        "......DD......",
        ".....DDDD.....",
    ]
    static let coop: [String] = [
        "........FFFFFFFF........",
        ".....FFFFFFFFFFFFFF.....",
        "..FFFFFFFFFFFFFFFFFFFF..",
        "FFFFFFFFFFFFFFFFFFFFFFFF",
        ".BDBBBBBBBBBBBBBBBBBBDB.",
        ".BDBBBBBBBNNNNBBBBBBBDB.",
        ".BDBBBBBBBNNNNBBBBBBBDB.",
        ".BDBBBBBBBNNNNBBBBBBBDB.",
        ".BDBBBBBBBNNNNBBBBBBBDB.",
        ".DDDDDDDDDDDDDDDDDDDDDD.",
    ]
    // Occasions
    static let party: [String] = ["...w...", "...I...", "..IJI..", "..JIJ..", ".IJIJI.", "IJIJIJI"]
    static let crown: [String] = ["Q.Q.Q", "QQQQQ", "QrQeQ"]
    static let witch: [String] = ["...J...", "..JJ...", "..JJJ..", ".JJJJ..", ".JJJJJ.", "QQQQQQQ", "JJJJJJJ"]
    static let glasses: [String] = ["bbbbbb", ".bb.bb"]
    static let paperFish: [String] = [
        ".....ss......",
        "...ffffff....",
        ".fffffffff.ff",
        "fbfwffffffff.",
        "ffffffffffff.",
        ".fffffffff.ff",
        "...ffffff....",
    ]
    static let smallHeart: [String] = ["I.I", "III", ".I."]
    static let note: [String] = [".bb", ".b.", ".b.", "bb.", "bb."]
    static let chick: [String] = ["..yy..", ".yyyb.", "yyyyyO", "yyyyy.", ".yyy..", ".O.O.."]
    static let pancake: [String] = [".kkkkkk.", "kkkkkkkk"]
    static let pan: [String] = ["nnnnnnnnnnnn", ".nnnnnnnn...", "..nnnnnn...."]
    static let cake: [String] = ["...Q....", "...w....", ".IIIIII.", "wwwwwwww", "IIIIIIII", "wwwwwwww"]
    static let pumpkin: [String] = ["...g...", ".ooooo.", "ooQoQoo", "ooooooo", "ooQQQoo", ".ooooo."]
    static let bat: [String] = ["b.b.b", "bbbbb", ".b.b."]
    static let present: [String] = ["..r.r..", "...r...", "eeereee", "eeereee", "eeereee", "eeereee"]
    static let snowman: [String] = ["..bb..", ".bbbb.", ".wwww.", "wwbwbw", ".wwOw.", "wwwwww", "wwwbww", "wwwwww", ".wwww."]
    static let nestEaster: [String] = ["rr.ee.JJ", "rrXeeXJJ", "XXXXXXXX", ".XXXXXX."]
    static let balloon: [String] = [".I.", "III", "III", ".I."]
    static let salmon: [String] = [
        "...ppppppp......",
        ".ppppbpppbppp.pp",
        "pbppppppppppppp.",
        "pppmmmmmmmmpppp.",
        ".pmmmmmmmmmmp.pp",
        "...mmmmmmm......",
    ]
    static let rooster: [String] = [
        "...R.R..........",
        "...RRRR.........",
        "..RRRRR...bb....",
        "...WWWW..bebb...",
        "..WWKWWW.beebb..",
        ".OOWWWWW.bbeeb..",
        "..RWOOWW..bbeb..",
        "..RWOOOWW..bbe..",
        "...WOOWWWWWbeb..",
        "...WWWWWWWWWbb..",
        "...WWWbbbbWWWb..",
        "....WWWbbbWWW...",
        ".....WWWWWWWW...",
        ".......O..O.....",
        ".......O..O.....",
        "......OO.OO.....",
    ]

    /// 3×5 pixel letters for the speech bubble.
    static let font: [Character: [String]] = [
        "B": ["PP.", "P.P", "PP.", "P.P", "PP."],
        "O": [".P.", "P.P", "P.P", "P.P", ".P."],
        "K": ["P.P", "P.P", "PP.", "P.P", "P.P"],
        "!": [".P.", ".P.", ".P.", "...", ".P."],
    ]
}

enum ChickenFrame: String, Hashable, Codable {
    case stand, walk, look, pant, peck, sit, sleep

    var sprite: [String] {
        switch self {
        case .stand: return Sprite.stand
        case .walk: return Sprite.walk
        case .look: return Sprite.look
        case .pant: return Sprite.pant
        case .peck: return Sprite.peck
        case .sit: return Sprite.sit
        case .sleep: return Sprite.sleep
        }
    }

    /// The rows of her red crest (not the wattle under her beak).
    var crestRows: ClosedRange<Int> {
        switch self {
        case .stand, .walk, .pant: return 1...2
        case .look: return 0...1
        case .sit: return 3...4
        case .sleep: return 5...6
        case .peck: return 8...9
        }
    }

    /// Her sprite without the crest: a hat sits right on her head.
    var spriteUnderHat: [String] {
        sprite.enumerated().map { y, row in
            crestRows.contains(y) ? row.replacingOccurrences(of: "R", with: ".") : row
        }
    }

    /// Top-left of the sunglasses (left-facing sprite coordinates); nil = eyes closed.
    var glassesOffset: (x: Int, y: Int)? {
        switch self {
        case .stand, .walk, .pant: return (2, 4)
        case .look: return (3, 3)
        case .sit: return (2, 6)
        case .peck: return (0, 11)
        case .sleep: return nil
        }
    }

    /// Where the paper fish gets stuck (left-facing sprite coordinates).
    var fishOffset: (x: Int, y: Int) {
        switch self {
        case .stand, .walk, .look, .pant: return (4, 6)
        case .peck: return (2, 7)
        case .sit, .sleep: return (4, 8)
        }
    }

    /// Where the Santa hat sits, in left-facing sprite coordinates.
    var hatOffset: (x: Int, y: Int) {
        switch self {
        case .stand, .walk, .pant: return (2, 0)
        case .look: return (2, -1)
        case .sit: return (2, 2)
        case .sleep: return (2, 4)
        case .peck: return (0, 6)
        }
    }
}

// MARK: - Colours

struct RGBA: Hashable {
    var r: UInt8, g: UInt8, b: UInt8, a: UInt8 = 255

    init(_ hex: UInt32, alpha: UInt8 = 255) {
        r = UInt8((hex >> 16) & 0xFF)
        g = UInt8((hex >> 8) & 0xFF)
        b = UInt8(hex & 0xFF)
        a = alpha
    }

    init(r: UInt8, g: UInt8, b: UInt8, a: UInt8 = 255) {
        self.r = r; self.g = g; self.b = b; self.a = a
    }

    /// `self` drawn over `below`.
    func over(_ below: RGBA) -> RGBA {
        let fa = Double(a) / 255
        let ba = Double(below.a) / 255
        let oa = fa + ba * (1 - fa)
        guard oa > 0 else { return RGBA(r: 0, g: 0, b: 0, a: 0) }
        func mix(_ f: UInt8, _ b: UInt8) -> UInt8 {
            UInt8(((Double(f) * fa + Double(b) * ba * (1 - fa)) / oa).rounded())
        }
        return RGBA(r: mix(r, below.r), g: mix(g, below.g), b: mix(b, below.b), a: UInt8((oa * 255).rounded()))
    }
}

enum Palette {
    static let outline = RGBA(0x2A2340)

    static func color(_ ch: Character) -> RGBA? {
        switch ch {
        case "W": return RGBA(0xFFFFFF)
        case "G": return RGBA(0xD4D0E0)
        case "R": return RGBA(0xE83B3B)
        case "O": return RGBA(0xFFA52B)
        case "K": return RGBA(0x1B1B2A)
        case "E": return RGBA(0xFFF1D0)
        case "Y": return RGBA(0xFFD84A)
        case "S": return RGBA(0xFFE066)
        case "M": return RGBA(0xFFF6C8)
        case "C": return RGBA(0xFFFFFF)
        case "Z": return RGBA(0xFFFFFF)
        case "H": return RGBA(0xFF5C8A)
        case "U": return RGBA(0x3B7DD8)
        case "X": return RGBA(0xD9A441)
        case "V": return RGBA(0xFFFFFF)
        case "A": return RGBA(0xE8742A)
        case "T": return RGBA(0x3E9B4F)
        case "D": return RGBA(0x6B3A24)
        case "L": return RGBA(0xFFF59E)
        case "B": return RGBA(0x9C5B3A)
        case "F": return RGBA(0xB8433A)
        case "N": return RGBA(0x3A2418)
        case "P": return RGBA(0x2A2340)
        case "I": return RGBA(0xFF7EB6)
        case "J": return RGBA(0x7C5CFF)
        case "Q": return RGBA(0xFFD86B)
        case "b": return RGBA(0x1B1B2A)
        case "o": return RGBA(0xF07F1E)
        case "l": return RGBA(0x7FC8FF)
        case "y": return RGBA(0xFFE14D)
        case "n": return RGBA(0x4A3A30)
        case "k": return RGBA(0xE9B872)
        case "g": return RGBA(0x2F8F46)
        case "w": return RGBA(0xFFFFFF)
        case "r": return RGBA(0xD7263D)
        case "e": return RGBA(0x5ED1A0)
        case "s": return RGBA(0xC9C9D6)
        case "p": return RGBA(0xF7836A)
        case "m": return RGBA(0xFFC9B0)
        case "f": return RGBA(0x4FA3F7)
        default: return nil
        }
    }
}

struct GroundColors {
    let top: RGBA, base: RGBA, tuft: RGBA, dirt: RGBA
    init(_ t: UInt32, _ b: UInt32, _ u: UInt32, _ d: UInt32) {
        top = RGBA(t); base = RGBA(b); tuft = RGBA(u); dirt = RGBA(d)
    }
}

enum SkyPhase: String, Hashable, Codable {
    case night, dawn, day, dusk

    /// Fixed hours — used when no sunrise/sunset is known (and for the app's preview switch).
    init(hour: Int) {
        switch hour {
        case 6..<8: self = .dawn
        case 8..<18: self = .day
        case 18..<21: self = .dusk
        default: self = .night
        }
    }

    /// Real sun: dawn and dusk are the half hour either side of sunrise / sunset.
    init(minute m: Int, sunrise: Int, sunset: Int) {
        if m < sunrise - 30 || m >= sunset + 30 { self = .night }
        else if m < sunrise + 30 { self = .dawn }
        else if m < sunset - 30 { self = .day }
        else { self = .dusk }
    }

    var clearSky: [UInt32] {
        switch self {
        case .night: return [0x141A3A, 0x1F2A5C, 0x2D3A78]
        case .dawn: return [0x7A8AD8, 0xF5A3B5, 0xFFD3A0]
        case .day: return [0x5FB8FF, 0x86CCFF, 0xB5E2FF]
        case .dusk: return [0x5B4A9E, 0xE4708A, 0xFFB36B]
        }
    }
}

// MARK: - Pixel grid

struct PixelGrid {
    let cols: Int
    let rows: Int
    private(set) var pixels: [RGBA?]

    init(cols: Int, rows: Int) {
        self.cols = cols
        self.rows = rows
        pixels = Array(repeating: nil, count: cols * rows)
    }

    func get(_ x: Int, _ y: Int) -> RGBA? {
        guard x >= 0, y >= 0, x < cols, y < rows else { return nil }
        return pixels[y * cols + x]
    }

    /// Opaque colours replace; translucent ones blend over what's there.
    mutating func put(_ x: Int, _ y: Int, _ c: RGBA) {
        guard x >= 0, y >= 0, x < cols, y < rows else { return }
        let i = y * cols + x
        if c.a == 255 || pixels[i] == nil { pixels[i] = c } else if let below = pixels[i] { pixels[i] = c.over(below) }
    }

    /// Sets a pixel exactly (nil = transparent), without blending.
    mutating func set(_ x: Int, _ y: Int, _ c: RGBA?) {
        guard x >= 0, y >= 0, x < cols, y < rows else { return }
        pixels[y * cols + x] = c
    }

    /// Draws a sprite with its top-left corner at (ox, oy), optionally mirrored and outlined.
    mutating func blit(_ sprite: [String], x ox: Int, y oy: Int, flipped: Bool = false, outline: RGBA? = nil) {
        let art = sprite.map { Array($0) }
        let h = art.count
        let w = art.first?.count ?? 0
        func at(_ x: Int, _ y: Int) -> Character {
            guard y >= 0, y < h, x >= 0, x < w else { return "." }
            return art[y][flipped ? w - 1 - x : x]
        }
        if let outline {
            for y in -1...h {
                for x in -1...w where at(x, y) == "." {
                    if at(x - 1, y) != "." || at(x + 1, y) != "." || at(x, y - 1) != "." || at(x, y + 1) != "." {
                        put(ox + x, oy + y, outline)
                    }
                }
            }
        }
        for y in 0..<h {
            for x in 0..<w {
                if let c = Palette.color(at(x, y)) { put(ox + x, oy + y, c) }
            }
        }
    }

    /// Draws another grid on top of this one.
    mutating func draw(_ g: PixelGrid, x ox: Int, y oy: Int) {
        for y in 0..<g.rows {
            for x in 0..<g.cols {
                if let c = g.pixels[y * g.cols + x] { put(ox + x, oy + y, c) }
            }
        }
    }

    func cgImage() -> CGImage? {
        var bytes = [UInt8](repeating: 0, count: cols * rows * 4)
        for i in 0..<pixels.count {
            if let p = pixels[i] {
                let a = Int(p.a)
                bytes[i * 4] = UInt8(Int(p.r) * a / 255)       // premultiplied
                bytes[i * 4 + 1] = UInt8(Int(p.g) * a / 255)
                bytes[i * 4 + 2] = UInt8(Int(p.b) * a / 255)
                bytes[i * 4 + 3] = p.a
            }
        }
        guard let provider = CGDataProvider(data: Data(bytes) as CFData),
              let space = CGColorSpace(name: CGColorSpace.sRGB) else { return nil }
        return CGImage(
            width: cols, height: rows,
            bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: cols * 4,
            space: space,
            bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue),
            provider: provider, decode: nil, shouldInterpolate: false, intent: .defaultIntent
        )
    }

    /// Crisp, scalable SwiftUI image (nearest-neighbour scaling).
    var image: Image {
        guard let cg = cgImage() else { return Image(systemName: "questionmark") }
        return Image(decorative: cg, scale: 1).interpolation(.none).resizable()
    }
}

extension Color {
    init(rgba c: RGBA) {
        self.init(.sRGB, red: Double(c.r) / 255, green: Double(c.g) / 255, blue: Double(c.b) / 255)
    }
}

// MARK: - Scene

enum NestState: String, Hashable, Codable { case hidden, empty, egg }
enum Bubble: String, Hashable, Codable { case none, heart, bok, hungry, startled }

struct SceneState: Hashable {
    var sky: SkyPhase = .day
    var weather: WeatherKind = .clear
    var frame: ChickenFrame = .stand
    var x = 8                      // grid column of the sprite's left edge
    var facingRight = false
    var visible = true             // false = asleep inside the coop
    var dy = 0                     // vertical nudge (startled jump)
    var seeds: [Int] = []          // ground columns with a seed
    var eggs: [Int] = []           // loose eggs (app only)
    var bowl = false
    var nest: NestState = .hidden
    var coop = false
    var tree = false
    var autumn = false
    var hat: Hat = .none
    var glasses = false
    var occasion: Occasion = .none
    var specialProp: SpecialProp = .salmon
    var spring = false
    var springChick = false
    var bubble: Bubble = .none
    var zzz = false
    var bolt = false
    var cloudX = 0
    var tick = 0                   // drives raindrops, flakes, twinkling, Zs
    var animated = false           // widget: rain, snow and z's are drawn by the live animation layers instead
    var skyless = false            // widget on a tinted Home Screen: leave the sky see-through
}

enum SceneRenderer {
    static let groundHeight = 6
    static let chickenPadTop = 7   // room above the sprite for hats
    static let chickenPadSide = 2

    /// Cheap deterministic noise in [0, 1).
    static func hash(_ a: Int, _ b: Int) -> Double {
        var n = UInt32(truncatingIfNeeded: a &* 374_761_393 &+ b &* 668_265_263)
        n = (n ^ (n >> 13)) &* 1_274_126_177
        n = n ^ (n >> 16)
        return Double(n) / 4_294_967_296.0
    }

    static func lowestRow(_ s: [String]) -> Int {
        s.lastIndex { row in row.contains { $0 != "." } } ?? (s.count - 1)
    }

    static func groundY(rows: Int) -> Int { rows - groundHeight }

    /// Grid row of the sprite's top edge so its feet (or belly) rest on the grass.
    static func chickenTop(rows: Int, state s: SceneState) -> Int {
        groundY(rows: rows) - lowestRow(s.frame.sprite) + s.dy
    }

    // Fixed scenery positions
    static func coopX(cols: Int) -> Int { (cols - 24) / 2 }   // centred
    static func coopTop(rows: Int) -> Int { max(0, groundY(rows: rows) - 25) }
    static func shelterX(cols: Int) -> Int { coopX(cols: cols) + 4 }

    /// Width of a special day's prop standing on the grass at the left (0 when there's none).
    static func leftPropWidth(_ occasion: Occasion, _ prop: SpecialProp) -> Int {
        switch occasion {
        case .specialDay:
            switch prop {
            case .salmon: return Sprite.salmon[0].count
            case .cake: return Sprite.cake[0].count
            case .present: return Sprite.present[0].count
            case .balloons, .hearts: return 0
            }
        case .herBirthday: return Sprite.cake[0].count
        case .christmasDay: return Sprite.present[0].count
        case .halloween: return Sprite.pumpkin[0].count
        case .pancakeDay, .chandeleur: return Sprite.pan[0].count
        default: return 0
        }
    }

    /// Leftmost column she walks to, so she doesn't stand on the prop (QA, 21 Dec 2026: the salmon and the pan were
    /// under her). On narrow widgets she still gets a few columns to wander, even if her tail touches the prop.
    static func walkMinX(cols: Int, occasion: Occasion, prop: SpecialProp) -> Int {
        let width = leftPropWidth(occasion, prop)
        guard width > 0 else { return 1 }
        return max(1, min(width + 2, max(1, cols - 17) - 6))
    }
    static let bowlX = 1
    static let eatX = 6
    static func nestX(cols: Int) -> Int { cols - 10 }
    static func layX(cols: Int) -> Int { nestX(cols: cols) - 5 }
    static let shadeX = 6

    // MARK: Layers

    /// Everything behind the chicken.
    static func background(cols: Int, rows: Int, state s: SceneState) -> PixelGrid {
        let gy = groundY(rows: rows)
        var g = PixelGrid(cols: cols, rows: rows)
        let night = s.sky == .night

        // Sky colours: clear sky by time of day, overridden by weather in daylight.
        var sky = s.sky.clearSky
        var showSun = !night
        if !night {
            switch s.weather {
            case .rain, .drizzle: sky = [0x7D8A9E, 0x97A3B5, 0xB3BDCB]; showSun = false
            case .thunder: sky = [0x2B2D42, 0x3D405B, 0x4F5373]; showSun = false
            case .snow: sky = [0xA9B8D6, 0xC2CDE3, 0xD9E0EE]; showSun = false
            case .fog: sky = [0xB7BFCB, 0xC6CDD7, 0xD3D9E1]; showSun = false
            case .cloudy: sky = [0x8FA5BF, 0xA9BBCF, 0xC5D2DF]; showSun = false
            case .hot where s.sky == .day: sky = [0x4FB2FF, 0x7CC7FF, 0xFFE3A8]
            case .windy where s.sky == .day: sky = [0x6FAFE6, 0x93C6F0, 0xBBDDF7]
            default: break
            }
        } else if s.weather == .thunder {
            sky = [0x101225, 0x1A1D38, 0x262A4D]
        }
        if !s.skyless {
            for y in 0..<rows {
                let band = y < gy / 3 ? 0 : (y < 2 * gy / 3 ? 1 : 2)
                for x in 0..<cols { g.put(x, y, RGBA(sky[band])) }
            }
        }

        let cloudy = ([.rain, .drizzle, .thunder, .snow, .fog, .cloudy] as [WeatherKind]).contains(s.weather)
        if night {
            if !cloudy {
                for y in 0..<max(0, gy - 4) {
                    for x in 0..<cols where hash(x, y) < 0.03 {
                        let twinkle = hash(y, x) < 0.4 && s.tick % 2 == 1
                        g.put(x, y, twinkle ? RGBA(0x8F9BFF) : RGBA(0xFFFFFF))
                    }
                }
                g.blit(Sprite.moon, x: cols - 8, y: 2)
            }
        } else if showSun {
            switch s.sky {
            case .dawn: g.blit(Sprite.sun, x: 2, y: gy - 10)
            case .dusk: g.blit(Sprite.sun, x: cols - 7, y: gy - 10)
            default: g.blit(Sprite.sun, x: cols - 8, y: 2)
            }
        }

        if !night && s.weather != .fog && s.weather != .snow {
            let span = cols + 10
            let speed = s.weather == .windy ? 3 : 1
            let cx = (((s.cloudX * speed) % span) + span) % span
            let n = s.weather == .cloudy || s.weather.isWet ? 3 : (cols > 40 ? 2 : 1)
            for i in 0..<n {
                g.blit(Sprite.cloud, x: (cx + i * span / n) % span - 9, y: 3 + (i % 2) * 5)
            }
        }

        // Ground
        let gr: GroundColors
        if s.weather == .snow && Features.snow {
            gr = night ? GroundColors(0x9AA8C7, 0x8796B8, 0x7A89AC, 0x6F7FA3) : GroundColors(0xF4F8FF, 0xDCE6F5, 0xC5D3EA, 0xB9C7DE)
        } else if night {
            gr = GroundColors(0x2F6B44, 0x24543A, 0x1C4430, 0x3A2E2A)
        } else if s.autumn {
            gr = GroundColors(0x9DB04A, 0x8E9F43, 0x7A8A37, 0x8A5A3C)
        } else if s.sky == .day {
            gr = GroundColors(0x7FD36B, 0x4CAF50, 0x3A8F3F, 0x8A5A3C)
        } else {
            gr = GroundColors(0x6FBF5E, 0x43984A, 0x337A3A, 0x7A4E34)
        }

        if s.tree {
            g.blit(Sprite.tree, x: 0, y: gy - 13)
        }
        if s.coop {
            let cx = coopX(cols: cols), top = coopTop(rows: rows)
            g.blit(Sprite.coop, x: cx, y: top, outline: Palette.outline)
            for y in (top + 10)..<gy {
                for x in [cx + 1, cx + 2, cx + 21, cx + 22] { g.put(x, y, Palette.color("D")!) }
            }
        }

        for x in 0..<cols where hash(x, 99) < 0.2 { g.put(x, gy - 1, gr.top) }
        for y in gy..<rows {
            for x in 0..<cols {
                var c = y == gy ? gr.top : gr.base
                if y > gy && hash(x + 7, y * 3) < 0.12 { c = gr.tuft }
                if y > gy + 1 && hash(x * 5, y + 11) < 0.05 { c = gr.dirt }
                g.put(x, y, c)
            }
        }
        if s.tree {
            for y in gy..<min(rows, gy + 2) { for x in 0..<16 { g.put(x, y, RGBA(0x143C1E, alpha: 90)) } }
        }
        if s.autumn && !(s.weather == .snow && Features.snow) {
            let colours: [UInt32] = [0xE8742A, 0xC0392B, 0xF2B134]
            for i in 0..<(cols / 2) {
                g.put(Int(hash(i, 21) * Double(cols)), gy + Int(hash(i, 22) * 5), RGBA(colours[i % 3]))
            }
        }
        if s.weather.isWet && Features.rainShelter {
            for i in 0..<max(2, cols / 16) {
                let px = Int(hash(i, 41) * Double(cols - 6))
                for x in px..<(px + 5) {
                    g.put(x, gy, RGBA(0x6FA8DC))
                    g.put(x + 1, gy + 1, RGBA(0x5B93C7))
                }
            }
        }

        if s.spring && !(s.weather == .snow) {
            let petals: [Character] = ["I", "Q", "w", "J"]
            for i in 0..<(cols / 3) {
                let x = Int(hash(i, 61) * Double(cols)), y = gy + Int(hash(i, 62) * 2)
                g.put(x, y + 1, Palette.color("T")!)
                g.put(x, y, Palette.color(petals[i % 4])!)
            }
        }

        // Occasion props, standing on the grass at the left (or right for the rooster)
        let o = Features.occasions ? s.occasion : .none
        let px = s.bowl ? nestX(cols: cols) - 9 : 1     // move aside at mealtimes so the bowl isn't on top
        switch o {
        case .specialDay where s.specialProp == .salmon && !s.bowl:
            g.blit(Sprite.salmon, x: 1, y: gy - 5, outline: Palette.outline)
            g.blit(Sprite.party, x: 3, y: gy - 12, outline: Palette.outline)
        case .specialDay where s.specialProp == .cake:
            g.blit(Sprite.cake, x: px, y: gy - 6, outline: Palette.outline)
            if s.tick % 2 == 1 { g.put(px + 3, gy - 7, Palette.color("o")!) }
        case .specialDay where s.specialProp == .present:
            g.blit(Sprite.present, x: px, y: gy - 6, outline: Palette.outline)
        case .pancakeDay, .chandeleur:
            g.blit(Sprite.pan, x: s.bowl ? nestX(cols: cols) - 13 : 1, y: gy - 3, outline: Palette.outline)
            let h = [0, 3, 6, 8, 6, 3, 0, 0, 0, 0, 0, 0][s.tick % 12]
            g.blit(Sprite.pancake, x: (s.bowl ? nestX(cols: cols) - 13 : 1) + 2, y: gy - 5 - h, outline: Palette.outline)
        case .herBirthday:
            g.blit(Sprite.cake, x: px, y: gy - 6, outline: Palette.outline)
            if s.tick % 2 == 1 { g.put(px + 3, gy - 7, Palette.color("o")!) }
        case .halloween:
            g.blit(Sprite.pumpkin, x: px, y: gy - 6, outline: Palette.outline)
        case .christmasDay:
            g.blit(Sprite.present, x: px, y: gy - 6, outline: Palette.outline)
        case .fathersDay:
            g.blit(Sprite.rooster, x: cols - 17, y: gy - 15, outline: Palette.outline)
        default: break
        }
        if s.weather == .snow && Features.snowman && o == .none {
            g.blit(Sprite.snowman, x: 1, y: gy - 9, outline: Palette.outline)
        }

        if let seed = Palette.color("Y") {
            for sx in s.seeds { g.put(sx, gy, seed) }
        }
        if s.bowl { g.blit(Sprite.bowl, x: bowlX, y: gy - 2, outline: Palette.outline) }
        switch s.nest {
        case .hidden: break
        case .empty:
            g.blit(o == .easter ? Sprite.nestEaster : Sprite.nestEmpty, x: nestX(cols: cols), y: gy - 3, outline: Palette.outline)
        case .egg:
            g.blit(o == .easter ? Sprite.nestEaster : Sprite.nestEgg, x: nestX(cols: cols), y: gy - 3, outline: Palette.outline)
        }
        for ex in s.eggs { g.blit(Sprite.egg, x: ex, y: gy - 3, outline: Palette.outline) }
        return g
    }

    /// The chicken (and hat) on a small transparent canvas. Draw it at `chickenOrigin`.
    static func chickenLayer(_ s: SceneState) -> PixelGrid {
        let px = chickenPadSide, py = chickenPadTop
        var g = PixelGrid(cols: 16 + 2 * px, rows: 16 + py + 1)
        guard s.visible else { return g }
        g.blit(s.hat == .none ? s.frame.sprite : s.frame.spriteUnderHat, x: px, y: py, flipped: s.facingRight, outline: Palette.outline)

        /// Draws an accessory given its left-facing offset, mirroring it when she faces right.
        func wear(_ sprite: [String], _ o: (x: Int, y: Int), outline: Bool = true) {
            let w = sprite[0].count
            let x = s.facingRight ? 16 - o.x - w : o.x
            g.blit(sprite, x: px + x, y: py + o.y, flipped: s.facingRight, outline: outline ? Palette.outline : nil)
        }
        if s.occasion == .aprilFool { wear(Sprite.paperFish, s.frame.fishOffset) }
        if s.glasses, let o = s.frame.glassesOffset { wear(Sprite.glasses, o, outline: false) }
        var h = s.frame.hatOffset
        if s.glasses && s.frame.glassesOffset != nil { h.y += 1 }     // the hat rests on her sunglasses
        switch s.hat {
        case .none: break
        case .santa: wear(Sprite.hat, (h.x, h.y - 1))
        case .party: wear(Sprite.party, (h.x, h.y - 4))
        case .crown: wear(Sprite.crown, (h.x + 1, h.y - 1))
        case .witch: wear(Sprite.witch, (h.x, h.y - 5))
        }
        return g
    }

    static func chickenOrigin(rows: Int, state s: SceneState) -> (x: Int, y: Int) {
        (s.x - chickenPadSide, chickenTop(rows: rows, state: s) - chickenPadTop)
    }

    /// Everything in front of the chicken: weather, bubbles, Zs.
    static func foreground(cols: Int, rows: Int, state s: SceneState) -> PixelGrid {
        let gy = groundY(rows: rows)
        var g = PixelGrid(cols: cols, rows: rows)
        let top = chickenTop(rows: rows, state: s)
        let t = s.tick

        // Rain / drizzle / thunder
        let drops: Int
        switch s.weather {
        case .drizzle: drops = cols / 2
        case .rain: drops = cols + cols / 4
        case .thunder: drops = Features.thunder ? cols + cols / 2 : cols + cols / 4
        default: drops = 0
        }
        if drops > 0 && !s.animated {
            let cx = coopX(cols: cols), ctop = coopTop(rows: rows)
            let colour = RGBA(s.weather == .thunder ? 0x9FB3D6 : 0xA9D6FF)
            for i in 0..<drops {
                let x = Int(hash(i, 5) * Double(cols))
                let y = (Int(hash(i, 9) * Double(rows)) + t * 3) % (gy + 1)
                if s.coop && x >= cx && x <= cx + 23 && y >= ctop { continue }
                g.put(x, y, colour)
                g.put(x, y - 1, colour)
            }
        }
        if s.bolt {
            g.blit(Sprite.bolt, x: cols - 8, y: 2)
            g.blit(Sprite.bolt, x: cols - 10, y: 8)
        }

        // Snow
        if s.weather == .snow && Features.snow && !s.animated {
            for i in 0..<cols {
                let x = (Int(hash(i, 3) * Double(cols)) + Int(2 * sin(Double(t + i) / 2)) + cols) % cols
                let y = (Int(hash(i, 7) * Double(rows)) + t) % (gy + 1)
                g.put(x, y, RGBA(0xFFFFFF))
            }
        }

        // Wind
        if s.weather == .windy && Features.wind {
            for i in 0..<(cols / 4) {
                let x = ((Int(hash(i, 1) * Double(cols + 8)) - t * 4) % (cols + 8) + cols + 8) % (cols + 8) - 4
                let y = 3 + Int(hash(i, 2) * Double(gy - 6))
                for k in 0..<5 { g.put(x + k, y, RGBA(0xFFFFFF, alpha: 140)) }
            }
            for i in 0..<3 {
                let x = ((Int(hash(i, 8) * Double(cols + 8)) - t * 3) % (cols + 8) + cols + 8) % (cols + 8) - 4
                g.blit(Sprite.leaf, x: x, y: 8 + Int(hash(i, 4) * 12) + (t + i) % 3)
            }
        }

        // Falling autumn leaves (dry, daytime)
        if s.autumn && s.sky != .night && !s.weather.isWet && s.weather != .snow {
            for i in 0..<3 {
                let x = (Int(hash(i, 31) * Double(cols)) + Int(2 * sin(Double(t + 3 * i) / 2)) + cols) % cols
                g.blit(Sprite.leaf, x: x, y: (Int(hash(i, 32) * Double(gy)) + t) % gy)
            }
        }

        // Heat shimmer
        if s.tree {
            for i in 0..<4 {
                let x = cols - 12 + i * 3
                for y in (gy - 8)..<(gy - 2) where (y + t + i) % 3 == 0 {
                    g.put(x + y % 2, y, RGBA(0xFFF0B4, alpha: 128))
                }
            }
        }

        // Occasions in the sky and around her
        let occ = Features.occasions ? s.occasion : .none
        let night = s.sky == .night
        if occ.fireworksAtNight && night {
            // Kept left of the moon (top right), and out of step so two or three are always bursting
            // (QA, 21 Dec 2026: a burst sat on the moon and often only one showed).
            let bursts: [(Int, Int, Character)] = [(cols / 5, 6, "I"), (cols * 2 / 5, 3, "Q"), (cols * 3 / 5, 8, "e"), (cols / 2, 11, "l")]
            let phase = [0, 1, 3, 4]
            for (i, b) in bursts.enumerated() {
                let r = (t + phase[i]) % 6
                guard r > 0, let c = Palette.color(b.2) else { continue }
                for k in 0..<8 {
                    let a = Double(k) * .pi / 4
                    g.put(b.0 + Int((Double(r) * cos(a)).rounded()), b.1 + Int((Double(r) * sin(a)).rounded()), c)
                }
                g.put(b.0, b.1, RGBA(0xFFFFFF))
            }
        }
        let prop: SpecialProp? = occ == .specialDay ? s.specialProp : nil
        if (occ.confetti && prop?.confetti != false) || (occ.daytimeParty && !night) {
            let colours: [Character] = ["I", "Q", "e", "l", "J"]
            for i in 0..<(cols / 2) {
                let x = Int(hash(i, 71) * Double(cols)), y = (Int(hash(i, 72) * Double(gy - 2)) + t * 2) % (gy - 2)
                g.put(x, y, Palette.color(colours[i % 5])!)
            }
        }
        if occ == .yourBirthday || prop == .balloons {
            for (i, bx) in [1, 5, cols - 5].enumerated() {
                let colour: Character = (["I", "J", "Q"] as [Character])[i]
                let art = Sprite.balloon.map { row in String(row.map { ch in ch == "I" ? colour : ch }) }
                let by = 6 + i % 2 + ((t + i) % 4 < 2 ? 1 : 0)
                g.blit(art, x: bx, y: by, outline: Palette.outline)
                for k in 0..<6 { g.put(bx + 1 + k % 2, by + 5 + k, RGBA(0xEDEDF5)) }
            }
        }
        if occ == .valentine || prop == .hearts {
            for i in 0..<max(3, cols / 6) {
                let x = 3 + i * 6 + Int(1.5 * sin(Double(t + i * 2) / 2))
                g.blit(Sprite.smallHeart, x: x, y: gy - 2 - ((t * 2 + i * 7) % (gy - 2)))
            }
        }
        if occ == .musique {
            for i in 0..<max(3, cols / 10) {
                let x = 4 + i * 9 + Int(2 * sin(Double(t + i * 3) / 2))
                g.blit(Sprite.note, x: x, y: 12 - ((t + i * 4) % 10), outline: RGBA(0xFFFFFF))
            }
        }
        if occ == .halloween && night {
            for i in 0..<2 {
                let bx = (Int(hash(i, 91) * Double(cols)) + t * (2 + i)) % (cols + 8) - 4
                g.blit(Sprite.bat, x: bx, y: 3 + i * 5 + (t + i) % 2)
            }
        }
        if occ == .christmas || occ == .christmasDay {
            let lights: [Character] = ["r", "Q", "e", "l"]
            for (i, x) in stride(from: 0, to: cols, by: 3).enumerated() {
                let lit = (i + t) % 3 != 0
                g.put(x, 1 + (i % 2), lit ? Palette.color(lights[(i + t) % 4])! : RGBA(0x444466))
            }
        }

        // Chicks: Mother's Day, Easter, Father's Day, spring
        if s.visible {
            let inView = { (x: Int) in min(max(0, x), cols - 6) }
            let behind = inView(s.facingRight ? s.x - 7 : s.x + 17)
            let ahead = inView(s.facingRight ? s.x + 17 : s.x - 7)
            let bob = t % 4 < 2 ? 1 : 0
            switch occ {
            case .mothersDay:
                g.blit(Sprite.chick, x: behind, y: gy - 6 + bob, flipped: s.facingRight, outline: Palette.outline)
                g.blit(Sprite.chick, x: ahead, y: gy - 6 + (1 - bob), flipped: !s.facingRight, outline: Palette.outline)
                if s.frame == .sit || s.frame == .stand {
                    let backX = s.facingRight ? s.x + 2 : s.x + 8
                    let backY = top + (s.frame == .sit ? 3 : 2)
                    g.blit(Sprite.chick, x: backX, y: backY, flipped: s.facingRight, outline: Palette.outline)
                }
            case .easter:
                g.blit(Sprite.chick, x: nestX(cols: cols) - 7, y: gy - 6 + bob, outline: Palette.outline)
            case .fathersDay:
                g.blit(Sprite.chick, x: cols - 7, y: gy - 6 + bob, outline: Palette.outline)
            default:
                if s.springChick && !s.zzz {
                    g.blit(Sprite.chick, x: behind, y: gy - 6 + bob, flipped: s.facingRight, outline: Palette.outline)
                }
            }
        }

        // Zs
        if s.zzz && !s.animated {
            let p = t % 3
            let (zx, zy): (Int, Int) = s.visible
                ? (s.facingRight ? s.x + 12 : s.x, top)
                : (coopX(cols: cols) + 20, coopTop(rows: rows) + 6)
            g.blit(Sprite.z, x: zx, y: zy - p)
            if p > 0 { g.blit(Sprite.z, x: zx + (s.facingRight || !s.visible ? 4 : -4), y: zy - 5 - p) }
        }

        // Bubbles
        switch s.bubble {
        case .none: break
        case .heart:
            g.blit(Sprite.heart, x: s.facingRight ? s.x + 9 : s.x + 2, y: top - 4, outline: Palette.outline)
        case .startled:
            g.blit(Sprite.bang, x: s.facingRight ? s.x + 11 : s.x + 4, y: top - 6, outline: Palette.outline)
        case .hungry:
            // Thought bubble above her head: two little dots, then a cloud with seeds in it.
            let headX = s.facingRight ? s.x + 10 : s.x + 5
            let bx = min(max(1, headX - 4), cols - 10)
            g.put(headX, top - 1, RGBA(0xFFFFFF))
            g.put(headX + (s.facingRight ? 1 : -1), top - 3, RGBA(0xFFFFFF))
            g.blit(Sprite.seedBubble, x: bx, y: top - 9, outline: Palette.outline)
        case .bok:
            // Speech bubble just above her head.
            let w = 17, h = 9
            let headX = s.facingRight ? s.x + 10 : s.x + 4
            let bx = min(max(1, headX - w / 2), cols - w - 1)
            let by = max(1, top - h - 2)
            for y in (by - 1)...(by + h) {
                for x in (bx - 1)...(bx + w) {
                    let edge = y == by - 1 || y == by + h || x == bx - 1 || x == bx + w
                    g.put(x, y, edge ? Palette.outline : RGBA(0xFFFFFF))
                }
            }
            var lx = bx + 2
            for ch in "BOK!" {
                if let glyph = Sprite.font[ch] { g.blit(glyph, x: lx, y: by + 2) }
                lx += 4
            }
        }

        // Fog over everything
        if s.weather == .fog && Features.fog && !s.skyless {
            for y in 0..<rows {
                let a = 0.35 + 0.25 * sin(Double(y + t) / 3)
                for x in 0..<cols { g.put(x, y, RGBA(0xE0E5EC, alpha: UInt8(a * 255))) }
            }
        }
        return g
    }

    /// Whole scene flattened into one grid (used by the app's live animation).
    static func full(cols: Int, rows: Int, state s: SceneState) -> PixelGrid {
        var g = background(cols: cols, rows: rows, state: s)
        let o = chickenOrigin(rows: rows, state: s)
        g.draw(chickenLayer(s), x: o.x, y: o.y)
        g.draw(foreground(cols: cols, rows: rows, state: s), x: 0, y: 0)
        return g
    }
}
