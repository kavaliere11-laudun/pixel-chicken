import AppIntents
import CoreLocation
import SwiftUI
import WidgetKit

// MARK: - Tap to feed

struct FeedChickenIntent: AppIntent {
    static let title: LocalizedStringResource = "Feed the chicken"

    func perform() async throws -> some IntentResult {
        Store.defaults.set(Date(), forKey: Store.Key.fedAt)
        return .result()   // WidgetKit reloads the timeline right after this returns
    }
}

// MARK: - Timeline

struct ChickenEntry: TimelineEntry {
    let date: Date
    let state: SceneState
    var activity: Activity = .wandering
    var name = String(localized: "Henrietta")
    /// Lock Screen widgets come with the Coop Pass (the widget gallery always shows them).
    var pass = true
}

enum WidgetGrid {
    /// Pixel columns across the widget. Rows are worked out from the real widget height.
    static func cols(for family: WidgetFamily) -> Int {
        family == .systemMedium ? 68 : 32
    }
}

struct Provider: TimelineProvider {
    /// Seconds between poses during the feeding show.
    static let feedingSpacing: TimeInterval = 1.2
    /// One pose per minute is prepared this far ahead. iOS draws every prepared pose up front,
    /// for every widget you've placed, so keep this short (two hours used too much processor time).
    static let minutesAhead = 30
    /// A fresh batch (and fresh weather) is requested before the current one runs out.
    static let refreshAfter: TimeInterval = 25 * 60

    func placeholder(in context: Context) -> ChickenEntry {
        let r = DayPlan.state(at: .now, cols: WidgetGrid.cols(for: context.family), weather: Store.weather, lastFed: nil)
        return ChickenEntry(date: .now, state: r.state, activity: r.activity)
    }

    func getSnapshot(in context: Context, completion: @escaping (ChickenEntry) -> Void) {
        completion(placeholder(in: context))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<ChickenEntry>) -> Void) {
        let cols = WidgetGrid.cols(for: context.family)
        #if DEBUG
        if let staged = StagedScene.current(cols: cols) {       // store and QA pictures only, never in a Release build
            completion(Timeline(entries: (0..<30).map {
                ChickenEntry(date: .now.addingTimeInterval(Double($0) * 60), state: staged.state, activity: staged.activity,
                             name: Store.chickenName, pass: true)
            }, policy: .never))
            return
        }
        #endif
        Task {
            let manager = CLLocationManager()
            if manager.isAuthorizedForWidgetUpdates, let loc = manager.location {
                Store.location = loc.coordinate
            }
            let weather = await WeatherClient.current()
            await CoopPassRecord.verify()       // Apple's signed record, not just the saved copy
            completion(Self.timeline(cols: cols, weather: weather, now: .now))
        }
    }

    static func timeline(cols: Int, weather: WeatherSnapshot?, now: Date) -> Timeline<ChickenEntry> {
        let fedAt = Store.defaults.object(forKey: Store.Key.fedAt) as? Date
        let name = Store.chickenName
        let pass = Store.hasCoopPass

        func entry(_ d: Date) -> ChickenEntry {
            let r = DayPlan.state(at: d, cols: cols, weather: weather, lastFed: fedAt)
            return ChickenEntry(date: d, state: r.state, activity: r.activity,
                                name: name, pass: pass)
        }

        var entries: [ChickenEntry] = []
        let current = entry(now)
        if let fedAt, now.timeIntervalSince(fedAt) < 15 {
            for (i, s) in DayPlan.feedingShow(from: current.state, cols: cols).enumerated() {
                entries.append(ChickenEntry(date: now.addingTimeInterval(Double(i) * feedingSpacing), state: s,
                                            activity: .eating, name: name, pass: pass))
            }
        } else {
            entries.append(current)
        }

        let minuteStart = Calendar.current.dateInterval(of: .minute, for: now)?.start ?? now
        let lastDate = entries.last?.date ?? now
        for i in 1...minutesAhead {
            let d = minuteStart.addingTimeInterval(Double(i) * 60)
            guard d > lastDate else { continue }
            entries.append(entry(d))
        }
        return Timeline(entries: entries, policy: .after(now.addingTimeInterval(refreshAfter)))
    }
}

#if DEBUG
/// Test builds only: the scene the store and QA pictures ask the real widgets to show (DebugLaunch `-PCWidget`), as
/// `sky.weather.occasion`, for example `day.clear.none` or `night.snow.christmas`.
enum StagedScene {
    static func current(cols: Int) -> DayPlan.Result? {
        guard let s = Store.defaults.string(forKey: "qaWidgetScene") else { return nil }
        let p = s.split(separator: ".").map(String.init)
        guard p.count == 3, let sky = SkyPhase(rawValue: p[0]), let weather = WeatherKind(rawValue: p[1]),
              let occasion = Occasion(rawValue: p[2]) else { return nil }
        return DayPlan.preview(sky: sky, weather: weather, cols: cols, date: .now, occasion: Occasion.Today(occasion: occasion))
    }
}
#endif

// MARK: - Home Screen widget

struct ChickenWidgetView: View {
    @Environment(\.widgetFamily) private var family
    @Environment(\.widgetRenderingMode) private var renderingMode
    let entry: ChickenEntry

    var body: some View {
        Button(intent: FeedChickenIntent()) {
            GeometryReader { geo in
                PixelScene(state: entry.state, activity: entry.activity, date: entry.date,
                           cols: WidgetGrid.cols(for: family), size: geo.size)
            }
            .overlay(alignment: .topLeading) {
                if AnimationDebug.enabled {
                    AnimationDebugStrip(start: AnimClock.start(for: entry.date))
                }
            }
        }
        .buttonStyle(.plain)
        .containerBackground(for: .widget) {
            if renderingMode == .accented {
                Color.clear
            } else {
                Color(rgba: RGBA(entry.state.sky.clearSky[0]))
            }
        }
    }
}

// MARK: - Temporary test strip (shows which animation method works on the device)

enum AnimationDebug {
    static let enabled = false
}

struct AnimationDebugStrip: View {
    let start: Date

    var body: some View {
        let range = start...start.addingTimeInterval(3 * 86_400)
        HStack(alignment: .top, spacing: 3) {
            // 1: plain ticking clock, system font
            Text(timerInterval: range, countsDown: false)
                .font(.system(size: 9).monospacedDigit())
                .foregroundStyle(.white)
            // 2: the animation font, no clipping
            Text(timerInterval: range, countsDown: false)
                .font(.custom("PCZzz", size: 14))
                .foregroundStyle(.yellow)
            // 3: the method the widget uses now
            FrameText(font: "PCZzz", color: .green, cols: 13, rows: 15, px: 2, start: start)
            // 4: same, but with a wide frame instead of fixedSize
            Text(timerInterval: range, countsDown: false)
                .font(.custom("PCZzz", fixedSize: 30))
                .foregroundStyle(.cyan)
                .lineLimit(1)
                .multilineTextAlignment(.trailing)
                .frame(width: 26 * 12, height: 30, alignment: .trailing)
                .frame(width: 26, height: 30, alignment: .trailing)
                .clipped()
            // 5: a normal word in the animation font's family, to check the font loads at all
            Text("0123").font(.custom("PCZzz", size: 14)).foregroundStyle(.pink)
        }
        .padding(3)
        .background(Color.black.opacity(0.75))
    }
}

// MARK: - Live animation (one frame per second)
//
// Widgets can't run animations, but a timer Text keeps ticking every second while the
// widget is on screen. The fonts in Widget/Fonts draw animation frames instead of digits,
// so the seconds digit plays a 10-frame loop. Everything else is clipped away.

enum AnimClock {
    /// The animation clocks start at the entry's time, rounded down to 10 seconds. Entries come
    /// every minute, so the clock text stays short ("0:05") and the frame is always seconds % 10,
    /// in step across every layer and widget.
    static func start(for date: Date) -> Date {
        Date(timeIntervalSinceReferenceDate: (date.timeIntervalSinceReferenceDate / 10).rounded(.down) * 10)
    }
}

struct FrameText: View {
    let font: String
    let color: Color
    let cols: Int
    let rows: Int
    let px: CGFloat
    let start: Date

    var body: some View {
        let w = CGFloat(cols) * px
        let h = CGFloat(rows) * px
        // The fonts hide every character except the last one, so the clock ("0:05") draws a
        // single frame. The wider right-aligned frame and the clip are only a fallback in case
        // that font rule isn't applied. (Using .fixedSize() here draws nothing inside a widget.)
        Text(timerInterval: start...start.addingTimeInterval(3 * 86_400), countsDown: false)
            .font(.custom(font, fixedSize: h))
            .foregroundStyle(color)
            .lineLimit(1)
            .multilineTextAlignment(.trailing)
            .frame(width: w * 5, height: h, alignment: .trailing)
            .frame(width: w, height: h, alignment: .trailing)
            .clipped()
    }
}

struct AnimatedChicken: View {
    let set: String
    let tinted: Bool
    let px: CGFloat
    let start: Date

    /// One font per colour: name suffix, colour, and strength on a tinted Home Screen.
    struct Layer: Identifiable {
        let key: String
        let hex: UInt32
        let tint: Double
        var id: String { key }
    }
    static let layers: [Layer] = [
        Layer(key: "P", hex: 0x2A2340, tint: 0.3), Layer(key: "W", hex: 0xFFFFFF, tint: 1),
        Layer(key: "G", hex: 0xD4D0E0, tint: 0.55), Layer(key: "R", hex: 0xE83B3B, tint: 0.45),
        Layer(key: "O", hex: 0xFFA52B, tint: 0.65), Layer(key: "K", hex: 0x1B1B2A, tint: 0),
    ]

    var body: some View {
        ZStack(alignment: .topLeading) {
            ForEach(Self.layers) { layer in
                if !(tinted && layer.tint == 0) {
                    FrameText(font: "PC\(set)\(layer.key)",
                              color: tinted ? Color.white.opacity(layer.tint) : Color(rgba: RGBA(layer.hex)),
                              cols: 18, rows: 18, px: px, start: start)
                }
            }
        }
    }

    /// Which looping animation fits what she's doing. Nil = use the still picture
    /// (asleep in the coop, or wearing a hat / glasses / paper fish, which don't animate).
    static func set(for s: SceneState, activity: Activity) -> String? {
        guard s.visible, s.hat == .none, !s.glasses, s.occasion != .aprilFool else { return nil }
        switch activity {
        case .eating: return "Eat"
        case .sheltering, .laying: return "Sit"
        case .coolingOff: return "Pant"
        case .wandering: return s.frame == .sit ? "Sit" : "Idle"
        case .sleeping: return nil
        }
    }

    /// Grid row of the 18×18 glyph's top edge (sprite top minus the 1px outline).
    static func top(rows: Int, state s: SceneState, set: String) -> Int {
        var t = s
        t.frame = set == "Sit" ? .sit : .stand
        return SceneRenderer.chickenTop(rows: rows, state: t) - 1
    }
}

struct PixelScene: View {
    @Environment(\.widgetRenderingMode) private var renderingMode
    let state: SceneState
    let activity: Activity
    let date: Date
    let cols: Int
    let size: CGSize

    var body: some View {
        let tinted = renderingMode == .accented
        let mode: WidgetAccentedRenderingMode = tinted ? .accentedDesaturated : .fullColor
        let s: SceneState = {
            var t = state
            t.animated = true
            t.skyless = tinted
            return t
        }()
        let px = size.width / CGFloat(cols)
        let rows = max(16, Int((size.height / px).rounded(.up)))
        let originY = size.height - CGFloat(rows) * px   // keep the grass flush with the bottom edge
        let gy = SceneRenderer.groundY(rows: rows)
        let start = AnimClock.start(for: date)
        let animSet = AnimatedChicken.set(for: s, activity: activity)
        let chicken = SceneRenderer.chickenLayer(s)
        let o = SceneRenderer.chickenOrigin(rows: rows, state: s)

        ZStack(alignment: .topLeading) {
            SceneRenderer.background(cols: cols, rows: rows, state: s).image
                .widgetAccentedRenderingMode(mode)
                .frame(width: px * CGFloat(cols), height: px * CGFloat(rows))
                .offset(y: originY)

            if let animSet {
                AnimatedChicken(set: animSet, tinted: tinted, px: px, start: start)
                    .scaleEffect(x: s.facingRight ? -1 : 1, y: 1)
                    .offset(x: CGFloat(s.x - 1) * px,
                            y: originY + CGFloat(AnimatedChicken.top(rows: rows, state: s, set: animSet)) * px)
                    .animation(.easeInOut(duration: 0.8), value: state.x)
            } else {
                chicken.image
                    .widgetAccentedRenderingMode(mode)
                    .frame(width: px * CGFloat(chicken.cols), height: px * CGFloat(chicken.rows))
                    .offset(x: CGFloat(o.x) * px, y: originY + CGFloat(o.y) * px)
                    .animation(.easeInOut(duration: 0.8), value: state.x)
            }

            // Falling rain / snow (not under the coop roof)
            if s.weather.isWet || (s.weather == .snow && Features.snow) {
                let snow = s.weather == .snow
                let colour: Color = tinted ? .white.opacity(0.7)
                    : snow ? .white : Color(rgba: RGBA(s.weather == .thunder ? 0x9FB3D6 : 0xA9D6FF))
                let coop = CGRect(x: CGFloat(SceneRenderer.coopX(cols: cols)) * px,
                                  y: CGFloat(SceneRenderer.coopTop(rows: rows)) * px,
                                  width: 24 * px, height: CGFloat(rows) * px)
                FrameText(font: snow ? "PCSnow" : "PCRain", color: colour, cols: 72, rows: 30, px: px, start: start)
                    .opacity(s.weather == .drizzle ? 0.55 : 1)
                    .frame(width: 72 * px, height: CGFloat(gy) * px, alignment: .top)
                    .clipped()
                    .mask {
                        Path { p in
                            p.addRect(CGRect(x: 0, y: 0, width: 72 * px, height: CGFloat(gy) * px))
                            if s.coop { p.addRect(coop) }
                        }
                        .fill(style: FillStyle(eoFill: true))
                    }
                    .offset(y: originY)
            }

            SceneRenderer.foreground(cols: cols, rows: rows, state: s).image
                .widgetAccentedRenderingMode(mode)
                .frame(width: px * CGFloat(cols), height: px * CGFloat(rows))
                .offset(y: originY)

            // Floating z's
            if s.zzz {
                let top = SceneRenderer.chickenTop(rows: rows, state: s)
                let zx = s.visible ? (s.facingRight ? s.x + 12 : s.x) : SceneRenderer.coopX(cols: cols) + 17
                let zy = s.visible ? top : SceneRenderer.coopTop(rows: rows) + 6
                FrameText(font: "PCZzz", color: tinted ? .white.opacity(0.9) : .white,
                          cols: 13, rows: 15, px: px, start: start)
                    .offset(x: CGFloat(zx) * px, y: originY + CGFloat(zy - 10) * px)
            }
        }
        .frame(width: size.width, height: size.height, alignment: .topLeading)
        .clipped()
    }
}

struct ChickenWidget: Widget {
    let kind = "ChickenWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: Provider()) { entry in
            ChickenWidgetView(entry: entry)
        }
        .configurationDisplayName("Pixel Chicken")
        .description("A pixel chicken that lives by the clock and your weather. Tap to feed it.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
        .contentMarginsDisabled()
    }
}

// MARK: - Lock Screen widget (R1 mini scene · C2 meal ring)

/// Lock Screen widgets are drawn in one tint, so this art is white at different strengths.
enum LockArt {
    static let sun = ["..X..", "X.X.X", ".XXX.", "XXXXX", ".XXX.", "X.X.X", "..X.."]
    static let moon = [".XXX.", "XXX..", "XX...", "XXX..", ".XXX."]
    static let z = ["XXXXX", "...X.", "..X..", ".X...", "XXXXX"]
    static let nest = ["...XX...", "..X..X..", "XXXXXXXX", ".XXXXXX."]
    static let bowl = [".XXXXXX.", "XXXXXXXX", ".XXXXXX."]

    static func white(_ level: UInt8) -> RGBA { RGBA(0xFFFFFF, alpha: level) }

    /// Body solid, comb and beak half, wing line faint, eye a hole.
    static func level(_ ch: Character) -> UInt8? {
        switch ch {
        case "K": return nil
        case "G": return 70
        case "R": return 120
        case "O": return 150
        default: return 245
        }
    }

    static func raw(_ g: inout PixelGrid, _ art: [String], x: Int, y: Int, level: UInt8 = 235) {
        for (dy, row) in art.enumerated() {
            for (dx, ch) in row.enumerated() where ch != "." { g.set(x + dx, y + dy, white(level)) }
        }
    }

    /// Draws the chicken with its lowest row on `bottom`; returns its top row.
    @discardableResult
    static func chicken(_ g: inout PixelGrid, frame: ChickenFrame, facingRight: Bool, x: Int, bottom: Int, crest: Bool = true) -> Int {
        let art = (crest ? frame.sprite : frame.spriteUnderHat).map { Array($0) }
        let top = bottom - SceneRenderer.lowestRow(frame.sprite)
        for (dy, row) in art.enumerated() {
            for dx in 0..<row.count {
                let ch = row[facingRight ? row.count - 1 - dx : dx]
                guard ch != "." else { continue }
                g.set(x + dx, top + dy, level(ch).map(white))
            }
        }
        return top
    }

    static func pose(_ s: SceneState) -> ChickenFrame { s.visible ? s.frame : .sleep }

    /// R1: a tiny monochrome version of the Home Screen scene.
    static let sceneChickenX = 14

    /// `animated`: leave out the parts that LockMotion animates (chicken, z's, rain, snow).
    static func scene(_ s: SceneState, activity: Activity, cols: Int = 44, rows: Int = 20, animated: Bool = false) -> PixelGrid {
        var g = PixelGrid(cols: cols, rows: rows)
        let gy = rows - 1
        for x in 0..<cols { g.set(x, gy, white(235)) }
        for x in stride(from: 0, to: cols, by: 3) { g.set(x, gy - 1, white(235)) }

        let cx = sceneChickenX
        let liveChicken = animated && AnimatedChicken.set(for: s, activity: activity) != nil
        if activity == .eating { raw(&g, bowl, x: 2, y: gy - 3) }
        if s.nest == .egg { raw(&g, nest, x: cols - 10, y: gy - 4) }
        let top = (gy - 1) - SceneRenderer.lowestRow(pose(s).sprite)
        if !liveChicken { chicken(&g, frame: pose(s), facingRight: s.facingRight, x: cx, bottom: gy - 1) }

        if s.sky == .night {
            raw(&g, moon, x: cols - 7, y: 0)
            if activity == .sleeping && !animated { raw(&g, z, x: cx + 1, y: max(0, top)) }
        } else if [.clear, .hot, .windy].contains(s.weather) {
            raw(&g, sun, x: cols - 8, y: 0)
        }
        if s.weather.isWet {
            if activity == .sheltering {
                for x in (cx - 2)...(cx + 17) { g.set(x, 0, white(200)) }
                for y in 0..<gy { g.set(cx - 2, y, white(200)); g.set(cx + 17, y, white(200)) }
            }
            for (i, x) in stride(from: 1, to: cols, by: 4).enumerated() where !animated && (x < cx - 2 || x > cx + 17) {
                let y = (i * 5 + s.tick) % max(1, gy - 4)
                g.set(x, y, white(170)); g.set(x, y + 1, white(170))
            }
        }
        if s.weather == .snow && !animated {
            for i in 0..<14 {
                let x = Int(SceneRenderer.hash(i, 3) * Double(cols)), y = (Int(SceneRenderer.hash(i, 7) * Double(gy)) + s.tick) % gy
                if g.get(x, y) == nil { g.set(x, y, white(235)) }
            }
        }
        return g
    }

    /// C2: just the chicken, for the middle of the ring.
    static func portrait(_ s: SceneState) -> PixelGrid {
        var g = PixelGrid(cols: 16, rows: 16)
        chicken(&g, frame: pose(s) == .peck ? .stand : pose(s), facingRight: false, x: 0, bottom: 15)
        return g
    }

    // MARK: Panorama — two rectangular widgets side by side make one wide scene

    /// The Lock Screen leaves a widget about 144 × 56 pt (156 × 60 on the largest iPhones). At 52 pixels
    /// across, all 20 rows fit in that height, hats and sun included (at 44, the top three were cut off).
    static let panelCols = 52
    static let gapCols = 3            // the space iOS leaves between two Lock Screen widgets
    static var panoramaCols: Int { panelCols * 2 + gapCols }
    static let heart = ["XX.XX", "XXXXX", ".XXX.", "..X.."]

    static func art(_ g: inout PixelGrid, _ rows: [String], x: Int, y: Int, flipped: Bool, level: UInt8) {
        for (dy, row) in rows.enumerated() {
            let chars = Array(row)
            for dx in 0..<chars.count where chars[flipped ? chars.count - 1 - dx : dx] != "." {
                g.set(x + dx, y + dy, white(level))
            }
        }
    }

    /// The hats in one colour: bright trim (#) and a half-strength body (o), so a hat never melts
    /// into the white of her head. They sit right on her head, in place of her crest. `dx`/`dy` are
    /// from the frame's `hatOffset`; three rows above it is as high as the widget goes when she stands.
    static let hats: [Hat: (art: [String], dx: Int, dy: Int)] = [
        .santa: (["...oooo..",
                  "..oooooo.",
                  ".ooooo.##",
                  ".ooooo.##",
                  "#######.."], 0, -2),
        .party: (["...#...",
                  "..ooo..",
                  "..#o#..",
                  ".o#o#o.",
                  "o#o#o#o"], 0, -2),
        .crown: (["#..#..#",
                  "##.#.##",
                  "#######",
                  "#o#o#o#"], 0, -1),
        .witch: (["....oo...",
                  "...oo....",
                  "...oooo..",
                  "..#####..",
                  "ooooooooo"], -1, -2),
    ]

    static func hat(_ g: inout PixelGrid, _ rows: [String], x: Int, y: Int, flipped: Bool) {
        for (dy, row) in rows.enumerated() {
            let chars = Array(row)
            for dx in 0..<chars.count {
                switch chars[flipped ? chars.count - 1 - dx : dx] {
                case "#": g.set(x + dx, y + dy, white(245))
                case "o": g.set(x + dx, y + dy, white(125))
                default: break
                }
            }
        }
    }

    /// Where she stands in the panorama. She's always fully inside one half — never across
    /// the gap between the two widgets: her walk maps onto the left half, then the right half.
    static func panoramaX(_ s: SceneState, activity: Activity) -> Int {
        // Sprite is 16 wide plus a 1px border each side.
        let leftMin = 1, leftMax = panelCols - 17                       // 1…35
        let rightMin = panelCols + gapCols + 1, rightMax = panoramaCols - 17  // 56…90
        switch activity {
        case .wandering:
            let span = (leftMax - leftMin) + (rightMax - rightMin)
            let pos = min(max(0, s.x - 1), 14) * span / 14
            let leftSpan = leftMax - leftMin
            return pos <= leftSpan ? leftMin + pos : rightMin + (pos - leftSpan)
        case .laying: return rightMax
        case .eating: return 7
        default: return 10
        }
    }

    static func panorama(_ s: SceneState, activity: Activity, rows: Int = 20, animated: Bool = false) -> PixelGrid {
        let cols = panoramaCols
        var g = PixelGrid(cols: cols, rows: rows)
        let gy = rows - 1
        let night = s.sky == .night
        let overcast = s.weather.isWet || [.snow, .fog, .cloudy].contains(s.weather)

        // Sky
        if night {
            if !overcast {
                for i in 0..<18 {
                    let x = Int(SceneRenderer.hash(i, 201) * Double(cols)), y = Int(SceneRenderer.hash(i, 202) * Double(gy - 8))
                    g.set(x, y, white(i % 3 == 0 && s.tick % 2 == 0 ? 90 : 170))
                }
            }
            raw(&g, moon, x: cols - 8, y: 1)
        } else {
            if [.clear, .hot, .windy].contains(s.weather) { raw(&g, sun, x: cols - 9, y: 0) }
            if s.weather != .fog && s.weather != .snow && !s.weather.isWet {
                let span = cols + 10
                let cx = ((s.cloudX % span) + span) % span
                art(&g, Sprite.cloud, x: cx - 9, y: 2, flipped: false, level: 150)
                art(&g, Sprite.cloud, x: (cx + span / 2) % span - 9, y: 6, flipped: false, level: 150)
            }
        }

        // Ground
        for x in 0..<cols { g.set(x, gy, white(235)) }
        for x in stride(from: 0, to: cols, by: 3) { g.set(x, gy - 1, white(235)) }

        // Where she is: wandering across both halves, otherwise at her usual spots
        let nestX = cols - 10
        let x = panoramaX(s, activity: activity)
        let liveChicken = animated && AnimatedChicken.set(for: s, activity: activity) != nil
        if s.nest == .egg && activity != .laying { raw(&g, nest, x: nestX, y: gy - 4) }
        if activity == .eating { raw(&g, bowl, x: 1, y: gy - 3) }

        let frame = pose(s)
        let top = (gy - 1) - SceneRenderer.lowestRow(frame.sprite)
        if !liveChicken { chicken(&g, frame: frame, facingRight: s.facingRight, x: x, bottom: gy - 1, crest: s.hat == .none) }

        // Hat
        if let h = hats[s.hat] {
            let o = frame.hatOffset
            let w = h.art[0].count
            let hx = s.facingRight ? 16 - (o.x + h.dx) - w : o.x + h.dx
            hat(&g, h.art, x: x + hx, y: top + o.y + h.dy, flipped: s.facingRight)
        }

        // Moods and weather
        if activity == .sleeping && !animated { raw(&g, z, x: s.facingRight ? x + 11 : x + 1, y: max(0, top)) }
        if s.bubble == .heart { raw(&g, heart, x: s.facingRight ? x + 9 : x + 2, y: max(0, top - 5)) }
        if s.weather.isWet {
            let roof = activity == .sheltering
            if roof {
                for rx in (x - 2)...(x + 17) { g.set(rx, 0, white(200)) }
                for ry in 0..<gy { g.set(x - 2, ry, white(200)); g.set(x + 17, ry, white(200)) }
            }
            for (i, dropX) in stride(from: 1, to: cols, by: 4).enumerated() where !animated && (!roof || dropX < x - 2 || dropX > x + 17) {
                let y = (i * 5 + s.tick) % max(1, gy - 4)
                g.set(dropX, y, white(170)); g.set(dropX, y + 1, white(170))
            }
        }
        if s.weather == .snow && !animated {
            for i in 0..<30 {
                let fx = Int(SceneRenderer.hash(i, 3) * Double(cols)), fy = (Int(SceneRenderer.hash(i, 7) * Double(gy)) + s.tick) % gy
                if g.get(fx, fy) == nil { g.set(fx, fy, white(235)) }
            }
        }
        return g
    }

    /// One half of the panorama.
    static func panel(_ full: PixelGrid, right: Bool) -> PixelGrid {
        var g = PixelGrid(cols: panelCols, rows: full.rows)
        let ox = right ? panelCols + gapCols : 0
        for y in 0..<full.rows {
            for x in 0..<panelCols { g.set(x, y, full.get(ox + x, y)) }
        }
        return g
    }
}

/// The one-colour chicken animation for the Lock Screen: the same fonts as the Home Screen,
/// drawn in white at different strengths (body solid, comb and beak half, wing faint, no outline).
struct MonoAnimatedChicken: View {
    let set: String
    let px: CGFloat
    let start: Date

    struct Layer: Identifiable {
        let key: String
        let opacity: Double
        var id: String { key }
    }
    static let layers = [Layer(key: "W", opacity: 0.96), Layer(key: "G", opacity: 0.27),
                         Layer(key: "R", opacity: 0.47), Layer(key: "O", opacity: 0.59)]

    var body: some View {
        ZStack(alignment: .topLeading) {
            ForEach(Self.layers) { layer in
                FrameText(font: "PC\(set)\(layer.key)", color: .white.opacity(layer.opacity),
                          cols: 18, rows: 18, px: px, start: start)
            }
        }
    }
}

/// Everything that moves on a Lock Screen scene: the chicken, the z's, and rain or snow.
/// Grid positions are in the scene's pixels; `shiftX` moves the view for the right panorama half.
struct LockMotion: View {
    let state: SceneState
    let activity: Activity
    let chickenX: Int
    let rows: Int
    let shiftX: Int
    let px: CGFloat
    let start: Date

    var body: some View {
        let gy = rows - 1
        let set = AnimatedChicken.set(for: state, activity: activity)
        let sleepTop = (gy - 1) - SceneRenderer.lowestRow(Sprite.sleep)
        ZStack(alignment: .topLeading) {
            if state.weather.isWet || state.weather == .snow {
                let roof = activity == .sheltering && state.weather.isWet
                FrameText(font: state.weather == .snow ? "PCSnow" : "PCRain", color: .white.opacity(0.65),
                          cols: 72, rows: 30, px: px, start: start)
                    .frame(width: 72 * px, height: CGFloat(gy - 1) * px, alignment: .top)
                    .clipped()
                    .mask {
                        Path { p in
                            p.addRect(CGRect(x: 0, y: 0, width: 72 * px, height: CGFloat(gy - 1) * px))
                            if roof {
                                p.addRect(CGRect(x: CGFloat(chickenX - 2 - shiftX) * px, y: 0,
                                                 width: 20 * px, height: CGFloat(gy) * px))
                            }
                        }
                        .fill(style: FillStyle(eoFill: true))
                    }
            }
            if let set {
                let base: ChickenFrame = set == "Sit" ? .sit : .stand
                let top = (gy - 1) - SceneRenderer.lowestRow(base.sprite)
                MonoAnimatedChicken(set: set, px: px, start: start)
                    .scaleEffect(x: state.facingRight ? -1 : 1, y: 1)
                    .offset(x: CGFloat(chickenX - 1 - shiftX) * px, y: CGFloat(top - 1) * px)
            }
            if activity == .sleeping {
                let zx = state.facingRight ? chickenX + 11 : chickenX + 1
                FrameText(font: "PCZzz", color: .white, cols: 13, rows: 15, px: px, start: start)
                    .offset(x: CGFloat(zx - shiftX) * px, y: CGFloat(sleepTop - 6) * px)
            }
        }
    }
}

extension LockArt {
    /// What to show when the always-on display dims (iOS then refreshes only about once a
    /// minute, so nothing can animate): a still, calm pose instead of a frozen mid-peck.
    static func calm(_ s: SceneState, activity: Activity) -> SceneState {
        var t = s
        if activity == .sleeping {
            t.frame = .sleep
        } else if activity == .sheltering || activity == .laying || s.frame == .sit {
            t.frame = .sit
        } else {
            t.frame = .stand
        }
        if t.bubble != .heart { t.bubble = .none }
        t.tick = 0
        return t
    }
}

struct PanoramaView: View {
    @Environment(\.isLuminanceReduced) private var dimmed
    let entry: ChickenEntry
    let right: Bool

    var body: some View {
        GeometryReader { geo in
            let px = geo.size.width / CGFloat(LockArt.panelCols)
            let height = px * 20
            ZStack(alignment: .topLeading) {
                if dimmed {
                    LockArt.panel(LockArt.panorama(LockArt.calm(entry.state, activity: entry.activity),
                                                   activity: entry.activity), right: right).image
                        .frame(width: geo.size.width, height: height)
                } else {
                    LockArt.panel(LockArt.panorama(entry.state, activity: entry.activity, animated: true), right: right).image
                        .frame(width: geo.size.width, height: height)
                    LockMotion(state: entry.state, activity: entry.activity,
                               chickenX: LockArt.panoramaX(entry.state, activity: entry.activity), rows: 20,
                               shiftX: right ? LockArt.panelCols + LockArt.gapCols : 0, px: px,
                               start: AnimClock.start(for: entry.date))
                }
            }
            .frame(width: geo.size.width, height: height, alignment: .topLeading)
            .clipped()
            .frame(width: geo.size.width, height: geo.size.height, alignment: .bottom)
        }
        .clipped()
        .containerBackground(for: .widget) { Color.clear }
    }
}

struct PanoramaLeftWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "ChickenPanoramaLeft", provider: Provider()) { entry in
            PassGate(entry: entry) { PanoramaView(entry: entry, right: false) }
        }
        .configurationDisplayName("Panorama · left half")
        .description("Put the left and right halves side by side for one wide scene.")
        .supportedFamilies([.accessoryRectangular])
        .contentMarginsDisabled()
    }
}

struct PanoramaRightWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "ChickenPanoramaRight", provider: Provider()) { entry in
            PassGate(entry: entry) { PanoramaView(entry: entry, right: true) }
        }
        .configurationDisplayName("Panorama · right half")
        .description("Put the left and right halves side by side for one wide scene.")
        .supportedFamilies([.accessoryRectangular])
        .contentMarginsDisabled()
    }
}

struct ChickenStatusView: View {
    @Environment(\.widgetFamily) private var family
    @Environment(\.isLuminanceReduced) private var dimmed
    let entry: ChickenEntry

    var body: some View {
        switch family {
        case .accessoryCircular:
            let progress = DayPlan.mealProgress(at: entry.date)
            ZStack {
                AccessoryWidgetBackground()
                Circle().stroke(Color.white.opacity(0.3), lineWidth: 4).padding(3)
                Circle()
                    .trim(from: 0, to: progress)
                    .stroke(Color.white, style: StrokeStyle(lineWidth: 4, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .padding(3)
                if !dimmed, let set = AnimatedChicken.set(for: entry.state, activity: entry.activity) {
                    // 16×16 portrait drawn as an 18×18 glyph (1px border), facing left
                    let px: CGFloat = 30.0 / 16.0
                    let base: ChickenFrame = set == "Sit" ? .sit : .stand
                    let top = 15 - SceneRenderer.lowestRow(base.sprite)
                    MonoAnimatedChicken(set: set, px: px, start: AnimClock.start(for: entry.date))
                        .offset(x: -px, y: CGFloat(top - 1) * px)
                        .frame(width: 30, height: 30, alignment: .topLeading)
                } else {
                    LockArt.portrait(LockArt.calm(entry.state, activity: entry.activity)).image
                        .frame(width: 30, height: 30)
                }
            }
            .containerBackground(for: .widget) { Color.clear }
        case .accessoryInline:
            Text("🐔 \(entry.name) · \(entry.activity.label.lowercased())")
                .containerBackground(for: .widget) { Color.clear }
        default:
            GeometryReader { geo in
                let px = min(geo.size.width / 44, geo.size.height / 20)
                ZStack(alignment: .topLeading) {
                    if dimmed {
                        LockArt.scene(LockArt.calm(entry.state, activity: entry.activity), activity: entry.activity).image
                            .frame(width: 44 * px, height: 20 * px)
                    } else {
                        LockArt.scene(entry.state, activity: entry.activity, animated: true).image
                            .frame(width: 44 * px, height: 20 * px)
                        LockMotion(state: entry.state, activity: entry.activity, chickenX: LockArt.sceneChickenX,
                                   rows: 20, shiftX: 0, px: px, start: AnimClock.start(for: entry.date))
                    }
                }
                .frame(width: 44 * px, height: 20 * px, alignment: .topLeading)
                .clipped()
                .frame(width: geo.size.width, height: geo.size.height)
            }
            .containerBackground(for: .widget) { Color.clear }
        }
    }
}

// MARK: - Coop Pass gate for the Lock Screen widgets

struct PassGate<Content: View>: View {
    let entry: ChickenEntry
    @ViewBuilder let content: () -> Content

    var body: some View {
        if entry.pass { content() } else { LockedAccessory() }
    }
}

struct LockedAccessory: View {
    @Environment(\.widgetFamily) private var family

    var body: some View {
        Group {
            switch family {
            case .accessoryInline:
                Label("Coop Pass", systemImage: "lock.fill")
            case .accessoryCircular:
                ZStack {
                    AccessoryWidgetBackground()
                    Image(systemName: "lock.fill").font(.title3)
                }
            default:
                VStack(alignment: .leading, spacing: 2) {
                    Label("Pixel Chicken", systemImage: "lock.fill").font(.headline)
                    Text("Lock Screen widgets come with the Coop Pass. Tap to see it.")
                        .font(.caption)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .widgetURL(URL(string: "pixelchicken://cooppass"))
        .containerBackground(for: .widget) { Color.clear }
    }
}

struct ChickenStatusWidget: Widget {
    let kind = "ChickenStatus"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: Provider()) { entry in
            PassGate(entry: entry) { ChickenStatusView(entry: entry) }
        }
        .configurationDisplayName("Chicken status")
        .description("A tiny version of her scene, or a ring counting down to her next meal.")
        .supportedFamilies([.accessoryRectangular, .accessoryCircular, .accessoryInline])
    }
}

@main
struct ChickenWidgetBundle: WidgetBundle {
    var body: some Widget {
        ChickenWidget()
        ChickenStatusWidget()
        PanoramaLeftWidget()
        PanoramaRightWidget()
    }
}

// MARK: - Xcode previews

extension ChickenEntry {
    static func sample(_ sky: SkyPhase, _ weather: WeatherKind, cols: Int) -> ChickenEntry {
        let r = DayPlan.preview(sky: sky, weather: weather, cols: cols, date: .now)
        return ChickenEntry(date: .now, state: r.state, activity: r.activity)
    }
}

#Preview("Small", as: .systemSmall) {
    ChickenWidget()
} timeline: {
    ChickenEntry.sample(.day, .clear, cols: 32)
    ChickenEntry.sample(.day, .rain, cols: 32)
    ChickenEntry.sample(.day, .snow, cols: 32)
    ChickenEntry.sample(.day, .windy, cols: 32)
    ChickenEntry.sample(.day, .hot, cols: 32)
    ChickenEntry.sample(.day, .thunder, cols: 32)
    ChickenEntry.sample(.day, .fog, cols: 32)
    ChickenEntry.sample(.night, .clear, cols: 32)
}

#Preview("Medium", as: .systemMedium) {
    ChickenWidget()
} timeline: {
    ChickenEntry.sample(.day, .clear, cols: 68)
    ChickenEntry.sample(.dusk, .rain, cols: 68)
    ChickenEntry.sample(.night, .clear, cols: 68)
}

#Preview("Lock Screen", as: .accessoryRectangular) {
    ChickenStatusWidget()
} timeline: {
    ChickenEntry.sample(.day, .clear, cols: 32)
    ChickenEntry.sample(.day, .rain, cols: 32)
    ChickenEntry.sample(.night, .clear, cols: 32)
}

#Preview("Lock Screen ring", as: .accessoryCircular) {
    ChickenStatusWidget()
} timeline: {
    ChickenEntry.sample(.day, .clear, cols: 32)
}
