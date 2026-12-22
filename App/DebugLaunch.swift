#if DEBUG
import SwiftUI
import WidgetKit

/// Test builds only (never in TestFlight or App Store builds, which are Release): launch options that put the app in a
/// chosen state, so the QA personas (QA/personas.json) can photograph every screen. For example
/// `-PCCountry france -PCPass 1 -PCBirthday 3-14 -PCSpecial 9-9-cake-Léo -PCScreen gallery -PCOccasion galette`.
enum DebugLaunch {
    static func arg(_ key: String) -> String? { UserDefaults.standard.string(forKey: key) }

    /// Saved settings, applied as the app starts.
    static func applySettings() {
        if let c = arg("PCCountry").flatMap(Country.init(rawValue:)) { Store.country = c }
        if let n = arg("PCName") { Store.defaults.set(n, forKey: Store.Key.name) }
        if let b = arg("PCBirthday") {
            let p = b.split(separator: "-").compactMap { Int($0) }
            Store.birthday = p.count == 2 ? MonthDay(month: p[0], day: p[1]) : nil
        }
        if let s = arg("PCSpecial") {                     // month-day-prop-name
            let p = s.split(separator: "-", maxSplits: 3).map(String.init)
            if p.count == 4, let m = Int(p[0]), let d = Int(p[1]), let prop = SpecialProp(rawValue: p[2]) {
                Store.specialDays = [SpecialDay(name: p[3], date: MonthDay(month: m, day: d), prop: prop)]
            }
        }
        if let scene = arg("PCWidget") {                  // what the real widgets show (StagedScene, in the widget)
            Store.defaults.set(scene, forKey: "qaWidgetScene")
            WidgetCenter.shared.reloadAllTimelines()
        }
        if let pass = arg("PCPass") { Store.hasCoopPass = pass == "1" }
        if let lat = arg("PCLat").flatMap(Double.init), let lon = arg("PCLon").flatMap(Double.init) {
            Store.location = .init(latitude: lat, longitude: lon)
        }
    }

    static var screen: String? { arg("PCScreen") }
    static var sky: String? { arg("PCSky") }
    static var weather: String? { arg("PCWeather") }

    /// `galette`, `christmas`… or `special-salmon`, `special-cake`…
    static var occasion: Occasion.Today? {
        guard let o = arg("PCOccasion") else { return nil }
        if o.hasPrefix("special-"), let prop = SpecialProp(rawValue: String(o.dropFirst(8))) {
            return Occasion.Today(occasion: .specialDay, prop: prop)
        }
        return Occasion(rawValue: o).map { Occasion.Today(occasion: $0) }
    }
}

/// The scene at the sizes of the Home Screen widgets (small, medium, large), for the QA pictures.
struct WidgetGalleryView: View {
    let sky: SkyPhase?
    let weather: WeatherKind?
    let occasion: Occasion.Today?
    let liveWeather: WeatherSnapshot?

    private func scene(cols: Int) -> SceneState {
        if sky == nil && weather == nil && occasion == nil {
            return DayPlan.state(at: .now, cols: cols, weather: liveWeather, lastFed: nil).state
        }
        let live = DayPlan.state(at: .now, cols: cols, weather: liveWeather, lastFed: nil).state
        return DayPlan.preview(sky: sky ?? live.sky, weather: weather ?? live.weather, cols: cols, date: .now,
                               occasion: occasion).state
    }

    private func tile(_ cols: Int, _ rows: Int, width: CGFloat, height: CGFloat) -> some View {
        SceneRenderer.full(cols: cols, rows: rows, state: scene(cols: cols)).image
            .frame(width: width, height: height)
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                tile(68, 32, width: 344, height: 162)
                HStack(spacing: 14) {
                    tile(32, 32, width: 162, height: 162)
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Widgets").font(.headline)
                        Text(occasion.map { $0.occasion == .specialDay ? $0.prop.label : $0.occasion.title(in: Store.country) } ?? "Today")
                            .font(.caption)
                        Text([sky?.rawValue, weather?.rawValue].compactMap { $0 }.joined(separator: " · "))
                            .font(.caption).foregroundStyle(.secondary)
                    }
                    .frame(width: 162, alignment: .leading)
                }
                tile(32, 34, width: 344, height: 365)
            }
            .padding(.top, 8)
        }
    }
}
#endif
