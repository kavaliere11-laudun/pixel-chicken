import XCTest

/// Her day: sleep, meals, the egg, the weather (ChickenBehaviour.swift). No weather downloaded, so the
/// standard sunrise and sunset are used: winter 07:15–16:30, summer 05:30–20:30.
final class DayPlanTests: StoreTestCase {
    func activity(_ d: Date, weather: WeatherSnapshot? = nil) -> Activity {
        DayPlan.state(at: d, cols: 68, weather: weather, lastFed: nil, calendar: london).activity
    }

    func testSleepsAtNight() {
        let r = DayPlan.state(at: date(2026, 3, 10, 3), cols: 68, weather: nil, lastFed: nil, calendar: london)
        XCTAssertEqual(r.activity, .sleeping)
        XCTAssertTrue(r.state.zzz)
    }

    func testEatsAtNoonAndSeven() {
        XCTAssertEqual(activity(date(2026, 1, 20, 12, 5)), .eating)
        XCTAssertEqual(activity(date(2026, 1, 20, 19, 5)), .eating)
        XCTAssertNotEqual(activity(date(2026, 1, 20, 12, 30)), .eating)
    }

    func testStaysUpForDinnerInWinterThenSleeps() {
        XCTAssertNotEqual(activity(date(2026, 1, 20, 18, 0)), .sleeping)   // after sunset, before dinner
        XCTAssertEqual(activity(date(2026, 1, 20, 20, 0)), .sleeping)
    }

    func testSummerBedtimeIsAfterSunset() {
        XCTAssertNotEqual(activity(date(2026, 6, 20, 20, 45)), .sleeping)
        XCTAssertEqual(activity(date(2026, 6, 20, 22, 0)), .sleeping)
    }

    func testStaysUpForBonfireNightFireworks() {
        Store.country = .uk
        XCTAssertNotEqual(activity(date(2026, 11, 5, 23, 0)), .sleeping)
        Store.country = .france
        XCTAssertEqual(activity(date(2026, 11, 5, 23, 0)), .sleeping)
    }

    func testLaysExactlyOneEggADay() {
        var layings = 0
        var wasLaying = false
        for minute in stride(from: 5 * 60, through: 16 * 60, by: 1) {
            let laying = activity(date(2026, 3, 10, minute / 60, minute % 60)) == .laying
            if laying && !wasLaying { layings += 1 }
            wasLaying = laying
        }
        XCTAssertEqual(layings, 1)
    }

    func testEggCount() {
        Store.defaults.set(date(2026, 3, 8, 9), forKey: Store.Key.firstLaunch)
        XCTAssertEqual(DayPlan.eggCount(now: date(2026, 3, 10, 23, 59), weather: nil, calendar: london), 3)
        XCTAssertEqual(DayPlan.eggCount(now: date(2026, 3, 10, 0, 30), weather: nil, calendar: london), 2)
    }

    func rainyDay(_ d: Date, _ kind: WeatherKind) -> WeatherSnapshot {
        let start = london.startOfDay(for: d)
        let hours = (0..<24).map { HourForecast(time: start.addingTimeInterval(Double($0) * 3600), kind: kind, temperature: 28) }
        return WeatherSnapshot(fetched: .now, hours: hours, days: [])
    }

    func testSheltersFromTheRain() {
        XCTAssertEqual(activity(date(2026, 6, 20, 16, 30), weather: rainyDay(date(2026, 6, 20), .rain)), .sheltering)
    }

    func testCoolsOffWhenHot() {
        XCTAssertEqual(activity(date(2026, 6, 20, 16, 30), weather: rainyDay(date(2026, 6, 20), .hot)), .coolingOff)
    }

    func testFeedingShowHasFrames() {
        let s = DayPlan.state(at: date(2026, 3, 10, 10), cols: 68, weather: nil, lastFed: nil, calendar: london).state
        XCTAssertFalse(DayPlan.feedingShow(from: s, cols: 68).isEmpty)
    }
}

/// QA, 21 Dec 2026: on special days she stood on the salmon, the cake or the pan.
final class PropTests: StoreTestCase {
    func testSheNeverStandsOnTheSalmonOnTheMediumWidget() {
        Store.hasCoopPass = true
        Store.specialDays = [SpecialDay(name: "S", date: MonthDay(month: 3, day: 10), prop: .salmon)]
        let minX = SceneRenderer.walkMinX(cols: 68, occasion: .specialDay, prop: .salmon)
        XCTAssertGreaterThan(minX, Sprite.salmon[0].count)
        for minute in stride(from: 8 * 60, through: 18 * 60, by: 7) {
            let r = DayPlan.state(at: date(2026, 3, 10, minute / 60, minute % 60), cols: 68, weather: nil, lastFed: nil,
                                  calendar: london)
            XCTAssertEqual(r.state.occasion, .specialDay)
            if r.activity == .wandering { XCTAssertGreaterThanOrEqual(r.state.x, minX, "at \(minute / 60):\(minute % 60)") }
        }
    }

    func testNarrowWidgetsStillLeaveRoomToWalk() {
        for prop in SpecialProp.allCases {
            let minX = SceneRenderer.walkMinX(cols: 32, occasion: .specialDay, prop: prop)
            XCTAssertLessThan(minX, 32 - 17, "\(prop)")
        }
        XCTAssertEqual(SceneRenderer.walkMinX(cols: 68, occasion: .none, prop: .salmon), 1)
    }

    func testPreviewKeepsHerOffThePan() {
        let s = DayPlan.preview(sky: .day, weather: .clear, cols: 68, date: date(2026, 2, 17),
                                occasion: Occasion.Today(occasion: .pancakeDay), calendar: london).state
        XCTAssertGreaterThan(s.x, Sprite.pan[0].count)
    }
}
