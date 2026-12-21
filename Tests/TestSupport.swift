import Foundation
import XCTest

/// Dates in London time, at noon unless an hour is given.
let london: Calendar = {
    var c = Calendar(identifier: .gregorian)
    c.timeZone = TimeZone(identifier: "Europe/London")!
    return c
}()

func date(_ y: Int, _ m: Int, _ d: Int, _ h: Int = 12, _ min: Int = 0) -> Date {
    london.date(from: DateComponents(year: y, month: m, day: d, hour: h, minute: min))!
}

func occasion(_ d: Date, _ country: Country, birthday: MonthDay? = nil, special: [SpecialDay] = [],
              firstLaunch: Date? = nil) -> Occasion.Today {
    Occasion.on(d, settings: OccasionSettings(country: country, birthday: birthday, specialDays: special,
                                              firstLaunch: firstLaunch), calendar: london)
}

/// Every test starts from an empty store (no pass, no dates, no weather, no location).
class StoreTestCase: XCTestCase {
    override func setUp() {
        super.setUp()
        for key in [Store.Key.fedAt, Store.Key.latitude, Store.Key.longitude, Store.Key.weather, Store.Key.firstLaunch,
                    Store.Key.name, Store.Key.country, Store.Key.birthday, Store.Key.specialDays, Store.Key.coopPass] {
            Store.defaults.removeObject(forKey: key)
        }
    }
}
