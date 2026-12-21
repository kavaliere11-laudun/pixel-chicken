import Foundation

enum Activity: String, Hashable, Codable {
    case sleeping, wandering, eating, laying, sheltering, coolingOff

    var label: String {
        switch self {
        case .sleeping: return String(localized: "Sleeping")
        case .wandering: return String(localized: "Pecking about")
        case .eating: return String(localized: "Eating")
        case .laying: return String(localized: "Laying an egg")
        case .sheltering: return String(localized: "Sheltering")
        case .coolingOff: return String(localized: "Cooling off")
        }
    }
}

// MARK: - The chicken's day

/// Everything that's fixed for one calendar day.
struct DayContext {
    static let lunch = (12 * 60)..<(12 * 60 + 15)
    static let dinner = (19 * 60)..<(19 * 60 + 15)

    let day: Int
    let month: Int
    let dayOfMonth: Int
    let sunrise: Int            // minutes after midnight
    let sunset: Int
    let eggMinute: Int
    let fedMinute: Int?         // last tap-to-feed today, if any
    let occasion: Occasion
    let prop: SpecialProp       // what appears on one of your special days
    let seasonMonth: Int        // month shifted by six south of the equator
    private let hourly: [Int: WeatherKind]

    /// Stays up for dinner — and on fireworks nights she stays up to watch until midnight.
    var bedtime: Int { occasion.fireworksAtNight ? 24 * 60 : max(sunset + 30, Self.dinner.upperBound) }

    init(date: Date, weather: WeatherSnapshot?, lastFed: Date?, calendar: Calendar = .current) {
        day = calendar.ordinality(of: .day, in: .era, for: date) ?? 0
        month = calendar.component(.month, from: date)
        dayOfMonth = calendar.component(.day, from: date)

        func minuteOfDay(_ d: Date) -> Int {
            let c = calendar.dateComponents([.hour, .minute], from: d)
            return (c.hour ?? 0) * 60 + (c.minute ?? 0)
        }
        if let sun = weather?.sun(on: date, calendar: calendar) {
            sunrise = minuteOfDay(sun.sunrise)
            sunset = minuteOfDay(sun.sunset)
        } else {
            // Rough England-ish fallback until the first weather download.
            let summer = (4...9).contains(month)
            sunrise = summer ? 5 * 60 + 30 : 7 * 60 + 15
            sunset = summer ? 20 * 60 + 30 : 16 * 60 + 30
        }

        let start = sunrise + 60
        let end = max(start + 60, 15 * 60)
        var egg = start + Int(SceneRenderer.hash(day, 7) * Double(end - start))
        if (11 * 60 + 50)..<(12 * 60 + 20) ~= egg { egg += 35 }
        eggMinute = egg

        if let lastFed, calendar.isDate(lastFed, inSameDayAs: date) { fedMinute = minuteOfDay(lastFed) } else { fedMinute = nil }

        var h: [Int: WeatherKind] = [:]
        if let weather {
            let startOfDay = calendar.startOfDay(for: date)
            for hour in 0..<24 {
                if let w = weather.hour(at: startOfDay.addingTimeInterval(Double(hour) * 3600 + 1)) { h[hour] = w.kind }
            }
        }
        hourly = h
        let today = Features.occasions ? Occasion.on(date, settings: .current, calendar: calendar) : Occasion.Today()
        occasion = today.occasion
        prop = today.prop
        seasonMonth = Store.seasonMonth(month)
    }

    /// Santa hat from 1 to 26 December inclusive.
    var isChristmas: Bool { DayContext.isChristmas(month: month, day: dayOfMonth) }
    static func isChristmas(month: Int, day: Int) -> Bool { month == 12 && day <= 26 }

    func weather(at minute: Int) -> WeatherKind { hourly[minute / 60] ?? .clear }
    func sky(at minute: Int) -> SkyPhase { SkyPhase(minute: minute, sunrise: sunrise, sunset: sunset) }
    func isAwake(_ m: Int) -> Bool {
        if occasion == .newYear && month == 1 && m < 30 { return true }   // still up just after midnight
        return m >= sunrise && m < bedtime
    }
}

enum DayPlan {
    static let walkStep = 3

    struct Result {
        var state: SceneState
        var activity: Activity
    }

    /// Replays the day from midnight so consecutive minutes line up and the chicken slides smoothly.
    static func state(at date: Date, cols: Int, weather: WeatherSnapshot?, lastFed: Date?,
                      calendar: Calendar = .current) -> Result {
        let ctx = DayContext(date: date, weather: weather, lastFed: lastFed, calendar: calendar)
        let c = calendar.dateComponents([.hour, .minute], from: date)
        let target = (c.hour ?? 12) * 60 + (c.minute ?? 0)
        // On Father's Day the rooster stands on the right, so she keeps to the left.
        let maxX = ctx.occasion == .fathersDay ? max(1, cols - 33) : max(1, cols - 17)

        let minX = SceneRenderer.walkMinX(cols: cols, occasion: ctx.occasion, prop: ctx.prop)
        var x = max(minX, maxX / 2)
        var dir = -1
        var result = Result(state: SceneState(), activity: .wandering)

        for m in 0...target {
            var s = SceneState()
            s.sky = ctx.sky(at: m)
            s.weather = ctx.weather(at: m)
            s.cloudX = m / 2
            s.tick = m
            s.autumn = Features.autumn && (10...11).contains(ctx.seasonMonth)
            DayPlan.dress(&s, seasonMonth: ctx.seasonMonth, occasion: ctx.occasion, prop: ctx.prop, day: ctx.day, minute: m)
            s.nest = m >= ctx.eggMinute + 3 ? .egg : .empty
            s.coop = cols >= 60 && (Features.rainShelter || Features.coopBedtime)
            var activity = Activity.wandering

            let shelter = s.weather.isWet && Features.rainShelter
            let hot = s.weather == .hot && Features.heat && s.sky == .day

            if !ctx.isAwake(m) {
                activity = .sleeping
                s.zzz = true
                if Features.coopBedtime {
                    s.coop = true
                    s.visible = false
                } else {
                    s.frame = .sleep
                }
            } else if DayContext.lunch ~= m || DayContext.dinner ~= m {
                activity = .eating
                x = SceneRenderer.eatX
                dir = -1
                s.bowl = true
                s.frame = m % 2 == 0 ? .peck : .stand
                let meal = DayContext.lunch ~= m ? DayContext.lunch : DayContext.dinner
                if m == meal.upperBound - 1 { s.bubble = .heart }
            } else if m >= ctx.eggMinute && m < ctx.eggMinute + 3 {
                activity = .laying
                x = SceneRenderer.layX(cols: cols)
                dir = -1
                s.frame = .sit
                s.nest = .hidden    // she's sitting on it
            } else if shelter {
                activity = .sheltering
                s.coop = true
                x = SceneRenderer.shelterX(cols: cols)
                dir = -1
                s.frame = m % 3 == 0 ? .look : .sit
                if s.weather == .thunder && Features.thunder && SceneRenderer.hash(m, 13) < 0.33 {
                    s.bolt = true
                    s.bubble = .startled
                    s.frame = .stand
                }
            } else if hot {
                activity = .coolingOff
                s.tree = true
                x = SceneRenderer.shadeX
                dir = 1
                s.frame = m % 2 == 0 ? .pant : .stand
            } else {
                let r = SceneRenderer.hash(ctx.day, m)
                if r < 0.30 {
                    s.frame = .peck
                    s.seeds = dir > 0 ? [x + 14, x + 16] : [x - 1, x + 1]
                } else if r < 0.42 {
                    s.frame = .stand
                } else if r < 0.54 {
                    s.frame = .look
                } else {
                    if SceneRenderer.hash(m, ctx.day) < 0.15 { dir = -dir }
                    x = min(max(x, minX), maxX)
                    x += dir * walkStep
                    if x <= minX { x = minX; dir = 1 } else if x >= maxX { x = maxX; dir = -1 }
                    s.frame = m % 2 == 0 ? .walk : .stand
                }
                if s.weather == .snow && Features.snow && s.frame == .stand { s.frame = .sit }   // puffed up

                if Features.bokAtSunrise && m >= ctx.sunrise && m < ctx.sunrise + 10 && m % 2 == 0 {
                    s.bubble = .bok
                    s.frame = .look
                }
                if Features.hunger && isHungry(m, ctx) && SceneRenderer.hash(m, 77) < 0.6 {
                    s.bubble = .hungry
                    s.frame = .sit
                }
            }

            if s.bubble == .none && activity == .wandering && m % 4 == 0
                && ([.mothersDay, .fathersDay, .valentine].contains(ctx.occasion)
                    || (ctx.occasion == .specialDay && [.salmon, .hearts].contains(ctx.prop))) {
                s.bubble = .heart
            }
            if s.glasses && activity != .wandering && activity != .coolingOff { s.glasses = false }

            s.x = x
            s.facingRight = dir > 0
            result = Result(state: s, activity: activity)
        }
        return result
    }

    /// Seasonal and special-day extras that don't depend on what she's doing.
    static func dress(_ s: inout SceneState, seasonMonth month: Int, occasion: Occasion, prop: SpecialProp,
                      day: Int, minute m: Int) {
        s.occasion = occasion
        s.specialProp = prop
        s.hat = occasion == .specialDay ? prop.hat : occasion.hat
        s.spring = (3...5).contains(month)
        s.springChick = Features.springChick && s.spring && SceneRenderer.hash(day, m / 10) < 0.5
        s.glasses = Features.summerGlasses && (6...8).contains(month) && s.sky == .day
            && (s.weather == .clear || s.weather == .hot)
    }

    /// Hungry in the hour before a meal, unless you tapped to feed it in the last two hours.
    static func isHungry(_ m: Int, _ ctx: DayContext) -> Bool {
        let beforeMeal = (11 * 60)..<(12 * 60) ~= m || (18 * 60)..<(19 * 60) ~= m
        guard beforeMeal else { return false }
        if let fed = ctx.fedMinute, m - fed >= 0, m - fed < 120 { return false }
        return true
    }

    /// A short burst of poses after the widget is tapped: run to the seeds, peck three times, heart.
    static func feedingShow(from base: SceneState, cols: Int) -> [SceneState] {
        let maxX = max(1, cols - 17)
        let target = min(maxX, max(1, cols / 2 - 8))
        var s = base
        s.bubble = .none
        s.visible = true
        s.zzz = false
        s.bowl = false
        s.bolt = false
        if target != s.x { s.facingRight = target > s.x }
        let seedsAt = s.facingRight ? [target + 14, target + 15, target + 16] : [target - 1, target, target + 1]

        var out: [SceneState] = []
        func add(_ frame: ChickenFrame, x: Int, seeds: Int, heart: Bool = false) {
            var t = s
            t.frame = frame
            t.x = x
            t.seeds = Array(seedsAt.prefix(seeds))
            t.bubble = heart ? .heart : .none
            t.tick += out.count
            out.append(t)
        }
        add(.look, x: s.x, seeds: 3)
        add(.walk, x: target, seeds: 3)
        add(.peck, x: target, seeds: 3)
        add(.stand, x: target, seeds: 2)
        add(.peck, x: target, seeds: 2)
        add(.stand, x: target, seeds: 1)
        add(.peck, x: target, seeds: 1)
        add(.stand, x: target, seeds: 0, heart: true)
        add(.stand, x: target, seeds: 0, heart: true)
        return out
    }

    /// How far we are from the last meal to the next one (0…1), for the Lock Screen ring.
    static func mealProgress(at date: Date, calendar: Calendar = .current) -> Double {
        let start = calendar.startOfDay(for: date)
        let starts = [-1, 0, 1].flatMap { dayOffset in
            [DayContext.lunch.lowerBound, DayContext.dinner.lowerBound].map {
                start.addingTimeInterval(Double(dayOffset) * 86_400 + Double($0) * 60)
            }
        }.sorted()
        guard let prev = starts.last(where: { $0 <= date }), let next = starts.first(where: { $0 > date }) else { return 0 }
        return date.timeIntervalSince(prev) / next.timeIntervalSince(prev)
    }

    /// Eggs laid since the app was first opened (one a day).
    static func eggCount(now: Date, weather: WeatherSnapshot?, calendar: Calendar = .current) -> Int {
        let first = calendar.startOfDay(for: Store.firstLaunch)
        let today = calendar.startOfDay(for: now)
        let pastDays = calendar.dateComponents([.day], from: first, to: today).day ?? 0
        let ctx = DayContext(date: now, weather: weather, lastFed: nil, calendar: calendar)
        let c = calendar.dateComponents([.hour, .minute], from: now)
        let m = (c.hour ?? 0) * 60 + (c.minute ?? 0)
        return max(0, pastDays) + (m >= ctx.eggMinute + 3 ? 1 : 0)
    }

    /// A one-off scene for the app's preview switches (any sky × any weather).
    static func preview(sky: SkyPhase, weather: WeatherKind, cols: Int, date: Date, occasion: Occasion.Today? = nil,
                        calendar: Calendar = .current) -> Result {
        let month = Store.seasonMonth(calendar.component(.month, from: date))
        let day = calendar.ordinality(of: .day, in: .era, for: date) ?? 0
        let today = occasion ?? (Features.occasions ? Occasion.on(date, settings: .current, calendar: calendar) : Occasion.Today())
        let occ = today.occasion
        var s = SceneState()
        s.sky = sky
        s.weather = weather
        s.autumn = Features.autumn && (10...11).contains(month)
        s.nest = .empty
        DayPlan.dress(&s, seasonMonth: month, occasion: occ, prop: today.prop, day: day, minute: 0)
        s.coop = cols >= 60
        var activity = Activity.wandering
        if sky == .night && !occ.fireworksAtNight {
            activity = .sleeping
            s.zzz = true
            if Features.coopBedtime { s.coop = true; s.visible = false } else { s.frame = .sleep }
        } else if weather.isWet && Features.rainShelter {
            activity = .sheltering
            s.coop = true
            s.x = SceneRenderer.shelterX(cols: cols)
            s.frame = .sit
        } else if weather == .hot && Features.heat && sky == .day {
            activity = .coolingOff
            s.tree = true
            s.x = SceneRenderer.shadeX
            s.facingRight = true
        }
        if activity == .wandering {
            s.x = min(max(s.x, SceneRenderer.walkMinX(cols: cols, occasion: occ, prop: today.prop)), max(1, cols - 17))
        }
        return Result(state: s, activity: activity)
    }
}

// MARK: - App behaviour (live, ~6 fps)

struct LiveChicken {
    enum Mode { case walk, peck, idle, lay, happy }
    struct Egg { var x: Int; var age = 0 }

    var x = 12
    var facingRight = false
    var mode: Mode = .walk
    var timer = 24
    var tick = 0
    var frame: ChickenFrame = .stand
    var seeds: [Int] = []
    var eggs: [Egg] = []
    var heart = 0
    var hop = 0                      // vertical lift during the happy dance
    private var fed = false

    /// Two little hops with a turn in the middle (one value per frame, ~6 fps).
    static let happyHops = [0, -2, -3, -2, 0, 0, -2, -3, -2, 0, 0, 0]

    /// Takes the "situation" (sky, weather, activity) and animates the chicken inside it.
    func state(base: DayPlan.Result) -> SceneState {
        var s = base.state
        s.tick = tick / 2
        s.cloudX = tick / 6
        s.eggs = eggs.map { $0.x }
        switch base.activity {
        case .wandering:
            s.x = x
            s.facingRight = facingRight
            s.frame = (s.weather == .snow && Features.snow && frame == .stand) ? .sit : frame
            s.seeds = seeds
            s.dy = hop
            if heart > 0 || mode == .happy { s.bubble = .heart } else if mode != .idle && s.bubble == .bok { s.bubble = .none }
        case .eating:
            s.frame = (tick / 3) % 2 == 0 ? .peck : .stand
        case .coolingOff:
            s.frame = (tick / 2) % 2 == 0 ? .pant : .stand
        case .sheltering:
            s.frame = (tick / 12) % 3 == 0 ? .look : .sit
            if s.weather == .thunder && Features.thunder && tick % 36 < 4 {
                s.bolt = true
                s.bubble = .startled
                s.frame = .stand
            }
        case .laying:
            s.frame = .sit
        case .sleeping:
            s.tick = tick / 4
        }
        return s
    }

    mutating func step(cols: Int, minX: Int = 1) {
        tick += 1
        if heart > 0 { heart -= 1 }
        eggs = eggs.compactMap { egg in
            var e = egg
            e.age += 1
            return e.age < 150 ? e : nil
        }
        let maxX = max(1, cols - 17)
        if mode != .happy { hop = 0 }

        switch mode {
        case .happy:
            let i = Self.happyHops.count - timer
            hop = Self.happyHops[max(0, min(i, Self.happyHops.count - 1))]
            frame = hop < 0 ? .look : .stand
            if i == 5 { facingRight.toggle() }
            timer -= 1
            if timer <= 0 {
                hop = 0
                mode = .walk
                timer = Int.random(in: 14...36)
            }
        case .walk:
            frame = tick % 4 < 2 ? .walk : .stand
            if tick % 2 == 0 { x += facingRight ? 1 : -1 }
            if x <= minX { x = minX; facingRight = true } else if x >= maxX { x = maxX; facingRight = false }
            timer -= 1
            if timer <= 0 {
                let r = Double.random(in: 0..<1)
                if r < 0.55 {
                    startPeck(food: false)
                } else {
                    mode = .idle
                    timer = Int.random(in: 6...14)
                }
            }
        case .peck:
            frame = tick % 4 < 2 ? .peck : .stand
            if tick % 4 == 1 && !seeds.isEmpty { seeds.removeLast() }
            timer -= 1
            if timer <= 0 {
                if fed { heart = 10 }
                fed = false
                seeds = []
                mode = .walk
                timer = Int.random(in: 14...36)
                if Bool.random() { facingRight.toggle() }
            }
        case .idle:
            frame = (timer / 4) % 2 == 0 ? .look : .stand
            timer -= 1
            if timer <= 0 {
                mode = .walk
                timer = Int.random(in: 14...36)
                if Bool.random() { facingRight.toggle() }
            }
        case .lay:
            frame = .sit
            timer -= 1
            if timer == 5 {
                let ex = facingRight ? x - 3 : x + 15
                eggs.append(Egg(x: min(max(0, ex), cols - 4)))
            }
            if timer <= 0 {
                mode = .walk
                timer = 20
            }
        }
    }

    mutating func feed() {
        guard mode != .lay else { return }
        fed = true
        startPeck(food: true)
    }

    /// A happy little dance when you tap her in the app.
    mutating func cheer() {
        guard mode != .lay && mode != .happy else { return }
        seeds = []
        fed = false
        mode = .happy
        timer = Self.happyHops.count
    }

    mutating func layEgg() {
        guard mode != .lay else { return }
        seeds = []
        fed = false
        mode = .lay
        timer = 14
    }

    private mutating func startPeck(food: Bool) {
        mode = .peck
        timer = food ? 14 : Int.random(in: 8...14)
        let beak = facingRight ? [x + 14, x + 15, x + 16] : [x - 1, x, x + 1]
        seeds = food ? beak : Array(beak.prefix(2))
    }
}
