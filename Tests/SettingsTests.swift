import CoreLocation
import XCTest

/// What's saved in Settings, read back safely, and the Coop Pass gate (Settings.swift).
final class SettingsTests: StoreTestCase {
    func testDatesAreChecked() {
        XCTAssertTrue(MonthDay(month: 2, day: 29).isValid)
        XCTAssertFalse(MonthDay(month: 2, day: 30).isValid)
        XCTAssertFalse(MonthDay(month: 4, day: 31).isValid)
        XCTAssertFalse(MonthDay(month: 13, day: 1).isValid)
        XCTAssertFalse(MonthDay(month: 0, day: 1).isValid)
        XCTAssertEqual(MonthDay.daysIn(month: 2), 29)
        XCTAssertEqual(MonthDay.daysIn(month: 99), 31)   // never out of range
    }

    func testBirthdayRoundTripAndDamagedBirthday() throws {
        Store.birthday = MonthDay(month: 6, day: 12)
        XCTAssertEqual(Store.birthday, MonthDay(month: 6, day: 12))
        Store.defaults.set(try JSONEncoder().encode(MonthDay(month: 14, day: 40)), forKey: Store.Key.birthday)
        XCTAssertNil(Store.birthday)
        Store.defaults.set(Data("not json".utf8), forKey: Store.Key.birthday)
        XCTAssertNil(Store.birthday)
        Store.birthday = nil
        XCTAssertNil(Store.defaults.object(forKey: Store.Key.birthday))
    }

    func testDamagedSpecialDaysAreLeftOut() throws {
        let good = SpecialDay(name: "Good", date: MonthDay(month: 1, day: 18), prop: .salmon)
        let bad = SpecialDay(name: "Bad", date: MonthDay(month: 2, day: 31), prop: .cake)
        Store.defaults.set(try JSONEncoder().encode([good, bad]), forKey: Store.Key.specialDays)
        XCTAssertEqual(Store.specialDays, [good])
        Store.defaults.set(Data("{".utf8), forKey: Store.Key.specialDays)
        XCTAssertEqual(Store.specialDays, [])
    }

    func testNameIsTrimmedAndKeptShort() {
        Store.defaults.set("   ", forKey: Store.Key.name)
        XCTAssertEqual(Store.chickenName, "Henrietta")
        Store.defaults.set(String(repeating: "A", count: 40), forKey: Store.Key.name)
        XCTAssertEqual(Store.chickenName.count, 24)
        Store.defaults.set("  Cocotte ", forKey: Store.Key.name)
        XCTAssertEqual(Store.chickenName, "Cocotte")
    }

    func testUnknownCountryFallsBackSafely() {
        Store.defaults.set("narnia", forKey: Store.Key.country)
        XCTAssertTrue(Country.allCases.contains(Store.country))
        Store.country = .france
        XCTAssertEqual(Store.country, .france)
    }

    func testYourDaysNeedTheCoopPass() {
        Store.birthday = MonthDay(month: 6, day: 12)
        Store.specialDays = [SpecialDay(name: "X", date: MonthDay(month: 1, day: 18), prop: .salmon)]
        Store.hasCoopPass = false
        XCTAssertNil(OccasionSettings.current.birthday)
        XCTAssertEqual(OccasionSettings.current.specialDays.count, 0)
        Store.hasCoopPass = true
        XCTAssertEqual(OccasionSettings.current.birthday, MonthDay(month: 6, day: 12))
        XCTAssertEqual(OccasionSettings.current.specialDays.count, 1)
    }

    func testSeasonsFlipSouthOfTheEquator() {
        Store.location = .init(latitude: 51.5, longitude: -0.12)          // London
        XCTAssertEqual(Store.seasonMonth(12), 12)
        Store.location = .init(latitude: -33.87, longitude: 151.21)       // Sydney
        XCTAssertEqual(Store.seasonMonth(12), 6)
        XCTAssertEqual(Store.seasonMonth(1), 7)
        XCTAssertEqual(Store.seasonMonth(6), 12)
    }

    func testLocationIsStoredRoundedToAboutOneKilometre() {
        Store.location = .init(latitude: 51.507412, longitude: -0.127758)
        XCTAssertEqual(Store.location?.latitude, 51.51)
        XCTAssertEqual(Store.location?.longitude, -0.13)
    }
}
