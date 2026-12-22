import CoreLocation
import SwiftUI
import WidgetKit

@main
struct PixelChickenApp: App {
    @StateObject private var pass: CoopPass

    init() {
        #if DEBUG
        DebugLaunch.applySettings()        // test builds only (QA personas)
        #endif
        _pass = StateObject(wrappedValue: CoopPass())
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(pass)
                .task {
                    await pass.load()
                    await AgeCheck.atStart()
                }
        }
    }
}

/// The chicken herself, doing what the words beside her say. (Audrey, 22 Dec 2026: Apple's flying bird wasn't relevant.)
struct ActivityIcon: View {
    let activity: Activity

    var body: some View {
        Self.picture(activity).image
            .frame(width: 24, height: 24)
            .accessibilityHidden(true)
    }

    static func picture(_ activity: Activity) -> PixelGrid {
        var g = PixelGrid(cols: 18, rows: 18)
        let sprite: [String]
        switch activity {
        case .sleeping: sprite = Sprite.sleep
        case .wandering, .eating: sprite = Sprite.peck
        case .laying, .sheltering: sprite = Sprite.sit
        case .coolingOff: sprite = Sprite.pant
        }
        g.blit(sprite, x: 1, y: 1, outline: Palette.outline)
        return g
    }
}

// MARK: - Location → weather

@MainActor
final class LocationWeather: NSObject, ObservableObject, CLLocationManagerDelegate {
    @Published var weather: WeatherSnapshot? = Store.weather
    @Published var status: CLAuthorizationStatus
    private let manager: CLLocationManager

    override init() {
        let m = CLLocationManager()
        manager = m
        status = m.authorizationStatus
        super.init()
        m.delegate = self
        m.desiredAccuracy = kCLLocationAccuracyKilometer
    }

    func start() {
        if manager.authorizationStatus == .notDetermined {
            manager.requestWhenInUseAuthorization()
        } else {
            manager.requestLocation()
        }
        Task { await refresh(force: false) }
    }

    func refresh(force: Bool) async {
        if force { Store.weather = nil }
        weather = await WeatherClient.current()
        WidgetCenter.shared.reloadAllTimelines()
    }

    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let s = manager.authorizationStatus
        Task { @MainActor in
            self.status = s
            if s == .authorizedWhenInUse || s == .authorizedAlways { self.manager.requestLocation() }
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let c = locations.last?.coordinate else { return }
        Task { @MainActor in
            let moved = Store.location.map { abs($0.latitude - c.latitude) + abs($0.longitude - c.longitude) > 0.05 } ?? true
            Store.location = c
            await self.refresh(force: moved)
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {}
}

// MARK: - Screen

struct ContentView: View {
    enum SkyChoice: String, CaseIterable { case now = "Now", day = "Day", dusk = "Dusk", night = "Night" }
    enum WeatherChoice: String, CaseIterable {
        case live = "Live", clear = "☀️", rain = "🌧️", snow = "❄️", windy = "💨", hot = "🥵", thunder = "⚡️", fog = "🌫️"
        var kind: WeatherKind? {
            switch self {
            case .live: return nil
            case .clear: return .clear
            case .rain: return .rain
            case .snow: return .snow
            case .windy: return .windy
            case .hot: return .hot
            case .thunder: return .thunder
            case .fog: return .fog
            }
        }
    }

    @StateObject private var world = LocationWeather()
    @State private var chicken = LiveChicken()
    @State private var base = DayPlan.Result(state: SceneState(), activity: .wandering)
    @State private var baseKey = ""
    @State private var skyChoice = SkyChoice.now
    @State private var weatherChoice = WeatherChoice.live
    @State private var occasionChoice: Occasion.Today? = nil
    @State private var showSettings = false
    @State private var showPass = false
    @State private var showGallery = false
    @AppStorage(Store.Key.name, store: Store.defaults) private var name = String(localized: "Henrietta")
    @EnvironmentObject private var pass: CoopPass

    private let cols = 40
    private let rows = 30
    private let timer = Timer.publish(every: 1.0 / 6.0, on: .main, in: .common).autoconnect()

    var body: some View {
        NavigationStack {
            page
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button { showSettings = true } label: { Label("Settings", systemImage: "gearshape") }
                    }
                }
        }
        .sheet(isPresented: $showSettings, onDismiss: { baseKey = "" }) { SettingsView() }
        .sheet(isPresented: $showPass) { CoopPassView() }
        #if DEBUG
        .sheet(isPresented: $showGallery) {
            WidgetGalleryView(sky: DebugLaunch.sky.flatMap(SkyPhase.init(rawValue:)) ?? (skyChoice == .now ? nil : base.state.sky),
                              weather: DebugLaunch.weather.flatMap(WeatherKind.init(rawValue:)) ?? weatherChoice.kind,
                              occasion: occasionChoice, liveWeather: world.weather)
        }
        #endif
        .onOpenURL { url in
            if url.host == "cooppass" { showPass = true }
        }
        .onAppear {
            #if DEBUG
            // Test builds only: `-PCScreen settings` or `-PCScreen pass` opens that screen, for the build check's pictures.
            if let s = DebugLaunch.sky, let c = SkyChoice(rawValue: s.capitalized) { skyChoice = c }
            if let w = DebugLaunch.weather,
               let c = WeatherChoice.allCases.first(where: { $0.kind?.rawValue == w || (w == "live" && $0 == .live) }) {
                weatherChoice = c
            }
            if let o = DebugLaunch.occasion { occasionChoice = o }
            updateBase()
            switch DebugLaunch.screen {
            case "settings", "editor": showSettings = true
            case "pass": showPass = true
            case "gallery": showGallery = true
            default: break
            }
            #endif
        }
    }

    private var page: some View {
        ScrollView {
            VStack(spacing: 18) {
                if Features.name {
                    TextField("Name your chicken", text: $name)
                        .font(.system(.largeTitle, design: .monospaced).bold())
                        .multilineTextAlignment(.center)
                        .onSubmit { WidgetCenter.shared.reloadAllTimelines() }
                } else {
                    Text("Pixel Chicken").font(.system(.largeTitle, design: .monospaced).bold())
                }

                SceneRenderer.full(cols: cols, rows: rows, state: chicken.state(base: base)).image
                    .aspectRatio(CGFloat(cols) / CGFloat(rows), contentMode: .fit)
                    .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                    .onTapGesture { if base.activity == .wandering { chicken.cheer() } }

                HStack {
                    Label { Text(verbatim: base.activity.label) } icon: { ActivityIcon(activity: base.activity) }
                        .lineLimit(1)
                        .minimumScaleFactor(0.5)      // (QA: "Sleep-ing" split at the largest text size)
                    Spacer()
                    Text("🥚 \(DayPlan.eggCount(now: .now, weather: world.weather))")
                }
                .font(.subheadline.monospaced())

                Button {
                    chicken.feed()
                    Store.defaults.set(Date(), forKey: Store.Key.fedAt)
                    WidgetCenter.shared.reloadAllTimelines()
                } label: {
                    Label("Feed", systemImage: "leaf.fill").frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .tint(.orange)
                .controlSize(.large)
                .disabled(base.activity != .wandering)

                GroupBox("Preview") {
                    Picker("Time of day", selection: $skyChoice) {
                        ForEach(SkyChoice.allCases, id: \.self) { Text(LocalizedStringKey($0.rawValue)).tag($0) }
                    }
                    .pickerStyle(.segmented)
                    Picker("Weather", selection: $weatherChoice) {
                        ForEach(WeatherChoice.allCases, id: \.self) { Text(LocalizedStringKey($0.rawValue)).tag($0) }
                    }
                    .pickerStyle(.segmented)
                    Picker("Special day", selection: $occasionChoice) {
                        Text("Today").tag(Occasion.Today?.none)
                        ForEach(previewDays, id: \.self) { day in
                            Text(previewTitle(day)).tag(Occasion.Today?.some(day))
                        }
                    }
                    .pickerStyle(.menu)
                }

                VStack(spacing: 6) {
                    if world.status == .denied || world.status == .restricted {
                        Text("Location is off, so the chicken can't see your weather. Turn it on in Settings → Privacy → Location Services → Pixel Chicken.")
                    }
                    Text("Tap her for a happy dance. Add the widget: touch and hold the Home Screen → Edit → Add Widget → Pixel Chicken. Tap the widget to feed her.")
                    WeatherAttributionView()
                }
                .font(.footnote)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            }
            .padding()
        }
        .onAppear { world.start() }
        .onReceive(timer) { _ in
            updateBase()
            if base.activity == .wandering {
                chicken.step(cols: cols, minX: SceneRenderer.walkMinX(cols: cols, occasion: base.state.occasion,
                                                                      prop: base.state.specialProp))
            } else {
                chicken.tick += 1
            }
        }
    }

    /// Every special day of your country's calendar, plus each special-day prop, for the preview menu.
    private var previewDays: [Occasion.Today] {
        let country = Store.country
        let days = Occasion.allCases
            .filter { $0 != .none && $0 != .specialDay && $0.happens(in: country) }
            .map { Occasion.Today(occasion: $0) }
        return days + SpecialProp.allCases.map { Occasion.Today(occasion: .specialDay, prop: $0) }
    }

    private func previewTitle(_ day: Occasion.Today) -> String {
        day.occasion == .specialDay
            ? String(localized: "Special day: \(day.prop.label)")
            : day.occasion.title(in: Store.country)
    }

    /// Recompute the "situation" once a minute, or when a preview switch changes.
    private func updateBase() {
        let now = Date()
        let minute = Int(now.timeIntervalSince1970 / 60)
        let choice = occasionChoice.map { "\($0.occasion.rawValue).\($0.prop.rawValue)" } ?? "today"
        let key = "\(minute)-\(skyChoice.rawValue)-\(weatherChoice.rawValue)-\(choice)-\(world.weather?.fetched.timeIntervalSince1970 ?? 0)"
        guard key != baseKey else { return }
        baseKey = key

        if skyChoice == .now && weatherChoice == .live && occasionChoice == nil {
            let fed = Store.defaults.object(forKey: Store.Key.fedAt) as? Date
            base = DayPlan.state(at: now, cols: cols, weather: world.weather, lastFed: fed)
        } else {
            let live = DayPlan.state(at: now, cols: cols, weather: world.weather, lastFed: nil).state
            let sky: SkyPhase
            switch skyChoice {
            case .now: sky = live.sky
            case .day: sky = .day
            case .dusk: sky = .dusk
            case .night: sky = .night
            }
            base = DayPlan.preview(sky: sky, weather: weatherChoice.kind ?? live.weather, cols: cols, date: now,
                                   occasion: occasionChoice)
        }
    }
}

#Preview {
    ContentView().environmentObject(CoopPass())
}
