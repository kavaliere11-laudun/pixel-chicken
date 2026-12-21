import CoreLocation
import Foundation
import WeatherKit

// MARK: - Shared storage (App Group, so the app and the widget see the same data)

enum Store {
    /// Set per build in Info.plist (AppGroupID = group.$(BUNDLE_PREFIX).pixelchicken).
    static let groupID = Bundle.main.object(forInfoDictionaryKey: "AppGroupID") as? String ?? ""

    /// (The unit tests have no App Group: they use the standard defaults.)
    static var defaults: UserDefaults { groupID.isEmpty ? .standard : (UserDefaults(suiteName: groupID) ?? .standard) }

    enum Key {
        static let fedAt = "fedAt"
        static let latitude = "lat"
        static let longitude = "lon"
        static let weather = "weather"
        static let firstLaunch = "firstLaunch"
        static let name = "chickenName"
        static let country = "country"
        static let birthday = "birthday"
        static let specialDays = "specialDays"
        static let coopPass = "coopPass"
    }

    static var location: CLLocationCoordinate2D? {
        get {
            let d = defaults
            guard d.object(forKey: Key.latitude) != nil else { return nil }
            return CLLocationCoordinate2D(latitude: d.double(forKey: Key.latitude), longitude: d.double(forKey: Key.longitude))
        }
        set {
            guard let c = newValue else { return }
            // ~1 km precision is plenty for weather and keeps the stored location coarse.
            defaults.set((c.latitude * 100).rounded() / 100, forKey: Key.latitude)
            defaults.set((c.longitude * 100).rounded() / 100, forKey: Key.longitude)
        }
    }

    static var weather: WeatherSnapshot? {
        get {
            guard let data = defaults.data(forKey: Key.weather) else { return nil }
            return try? JSONDecoder().decode(WeatherSnapshot.self, from: data)
        }
        set {
            defaults.set(try? JSONEncoder().encode(newValue), forKey: Key.weather)
        }
    }

    static var firstLaunch: Date {
        if let d = defaults.object(forKey: Key.firstLaunch) as? Date { return d }
        let now = Date()
        defaults.set(now, forKey: Key.firstLaunch)
        return now
    }
}

// MARK: - Weather

enum WeatherKind: String, Codable, CaseIterable {
    case clear, cloudy, fog, drizzle, rain, snow, thunder, windy, hot

    /// Apple Weather's condition + temperature (°C) + wind (km/h).
    init(condition: WeatherCondition, temperature: Double, wind: Double) {
        switch condition {
        case .thunderstorms, .isolatedThunderstorms, .scatteredThunderstorms, .strongStorms,
             .tropicalStorm, .hurricane:
            self = .thunder
        case .snow, .heavySnow, .flurries, .sunFlurries, .blizzard, .blowingSnow, .sleet, .wintryMix, .hail:
            self = .snow
        case .rain, .heavyRain, .sunShowers, .freezingRain:
            self = .rain
        case .drizzle, .freezingDrizzle:
            self = .drizzle
        case .foggy, .haze, .smoky, .blowingDust:
            self = .fog
        case .windy, .breezy:
            self = .windy
        case .hot:
            self = .hot
        default:
            let cloudy = condition == .cloudy || condition == .mostlyCloudy
            if wind >= 35 { self = .windy }
            else if temperature >= 25 && !cloudy { self = .hot }
            else if cloudy { self = .cloudy }
            else { self = .clear }
        }
    }

    var isWet: Bool { self == .rain || self == .drizzle || self == .thunder }
}

struct HourForecast: Codable, Hashable {
    var time: Date
    var kind: WeatherKind
    var temperature: Double
}

struct SunTimes: Codable, Hashable {
    var sunrise: Date
    var sunset: Date
}

struct WeatherSnapshot: Codable {
    var fetched: Date
    var hours: [HourForecast]
    var days: [SunTimes]

    func hour(at date: Date) -> HourForecast? {
        hours.last { $0.time <= date && date.timeIntervalSince($0.time) < 3600 }
    }

    func sun(on date: Date, calendar: Calendar = .current) -> SunTimes? {
        days.first { calendar.isDate($0.sunrise, inSameDayAs: date) }
    }
}

enum WeatherClient {
    static let maxAge: TimeInterval = 30 * 60

    /// Cached weather, refreshed from Apple Weather when older than 30 minutes and a location is known.
    static func current(now: Date = .now) async -> WeatherSnapshot? {
        let cached = Store.weather
        if let cached, now.timeIntervalSince(cached.fetched) < maxAge { return cached }
        guard let loc = Store.location else { return cached }
        do {
            let fresh = try await fetch(latitude: loc.latitude, longitude: loc.longitude)
            Store.weather = fresh
            return fresh
        } catch {
            return cached
        }
    }

    /// Today and tomorrow, hour by hour, plus sunrise and sunset.
    static func fetch(latitude: Double, longitude: Double) async throws -> WeatherSnapshot {
        let location = CLLocation(latitude: latitude, longitude: longitude)
        let start = Calendar.current.startOfDay(for: .now)
        let end = start.addingTimeInterval(2 * 86_400)
        let (hourly, daily) = try await WeatherService.shared.weather(
            for: location,
            including: .hourly(startDate: start, endDate: end), .daily(startDate: start, endDate: end))

        let hours = hourly.forecast.map { h in
            let temp = h.temperature.converted(to: .celsius).value
            let wind = h.wind.speed.converted(to: .kilometersPerHour).value
            return HourForecast(time: h.date,
                                kind: WeatherKind(condition: h.condition, temperature: temp, wind: wind),
                                temperature: temp)
        }
        let days: [SunTimes] = daily.forecast.compactMap { d in
            guard let sunrise = d.sun.sunrise, let sunset = d.sun.sunset else { return nil }   // none during polar day/night
            return SunTimes(sunrise: sunrise, sunset: sunset)
        }
        return WeatherSnapshot(fetched: .now, hours: hours, days: days)
    }
}
