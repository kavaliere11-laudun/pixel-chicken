import WeatherKit
import XCTest

/// Apple Weather's conditions turned into what she reacts to (WorldData.swift).
final class WeatherTests: XCTestCase {
    func kind(_ c: WeatherCondition, _ temp: Double = 12, wind: Double = 5) -> WeatherKind {
        WeatherKind(condition: c, temperature: temp, wind: wind)
    }

    func testConditions() {
        XCTAssertEqual(kind(.rain), .rain)
        XCTAssertEqual(kind(.heavyRain), .rain)
        XCTAssertEqual(kind(.drizzle), .drizzle)
        XCTAssertEqual(kind(.thunderstorms), .thunder)
        XCTAssertEqual(kind(.flurries), .snow)
        XCTAssertEqual(kind(.sleet), .snow)
        XCTAssertEqual(kind(.foggy), .fog)
        XCTAssertEqual(kind(.breezy), .windy)
        XCTAssertEqual(kind(.cloudy), .cloudy)
        XCTAssertEqual(kind(.partlyCloudy), .clear)
        XCTAssertEqual(kind(.clear), .clear)
    }

    func testHeatAndWind() {
        XCTAssertEqual(kind(.clear, 27), .hot)
        XCTAssertEqual(kind(.mostlyClear, 25), .hot)
        XCTAssertEqual(kind(.cloudy, 27), .cloudy)        // no shade-seeking under clouds
        XCTAssertEqual(kind(.clear, 15, wind: 40), .windy)
        XCTAssertEqual(kind(.rain, 30, wind: 60), .rain)  // rain wins
    }

    func testWetWeather() {
        XCTAssertTrue(WeatherKind.rain.isWet)
        XCTAssertTrue(WeatherKind.thunder.isWet)
        XCTAssertFalse(WeatherKind.snow.isWet)
    }

    func testSnapshotFindsTheHour() {
        let start = london.startOfDay(for: date(2026, 1, 20))
        let hours = (0..<24).map { HourForecast(time: start.addingTimeInterval(Double($0) * 3600),
                                                kind: $0 < 12 ? .rain : .clear, temperature: 5) }
        let snap = WeatherSnapshot(fetched: .now, hours: hours, days: [SunTimes(sunrise: date(2026, 1, 20, 8), sunset: date(2026, 1, 20, 16))])
        XCTAssertEqual(snap.hour(at: date(2026, 1, 20, 9, 30))?.kind, .rain)
        XCTAssertEqual(snap.hour(at: date(2026, 1, 20, 13, 0))?.kind, .clear)
        XCTAssertNil(snap.hour(at: date(2026, 1, 22, 13, 0)))
        XCTAssertNotNil(snap.sun(on: date(2026, 1, 20), calendar: london))
    }

    func testSnapshotSurvivesSavingAndLoading() throws {
        let snap = WeatherSnapshot(fetched: date(2026, 1, 20), hours: [], days: [])
        let back = try JSONDecoder().decode(WeatherSnapshot.self, from: JSONEncoder().encode(snap))
        XCTAssertEqual(back.fetched, snap.fetched)
    }
}
