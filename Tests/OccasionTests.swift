import XCTest

/// Which special day it is, in each country (Occasions.swift).
final class OccasionTests: XCTestCase {
    func testEasterSundays() {
        let known = [(2024, 3, 31), (2025, 4, 20), (2026, 4, 5), (2027, 3, 28), (2038, 4, 25)]
        for (y, m, d) in known {
            let easter = Occasion.easterSunday(year: y, calendar: london)
            XCTAssertTrue(london.isDate(easter, inSameDayAs: date(y, m, d)), "Easter \(y)")
        }
    }

    func testEasterLastsFromGoodFridayToEasterMonday() {
        XCTAssertEqual(occasion(date(2026, 4, 2), .uk).occasion, .none)
        XCTAssertEqual(occasion(date(2026, 4, 3), .uk).occasion, .easter)
        XCTAssertEqual(occasion(date(2026, 4, 6), .france).occasion, .easter)
        XCTAssertEqual(occasion(date(2026, 4, 7), .us).occasion, .none)
    }

    func testMothersDayDependsOnTheCountry() {
        XCTAssertEqual(occasion(date(2026, 3, 15), .uk).occasion, .mothersDay)       // Mothering Sunday
        XCTAssertEqual(occasion(date(2025, 3, 30), .uk).occasion, .mothersDay)
        XCTAssertEqual(occasion(date(2026, 5, 31), .france).occasion, .mothersDay)   // last Sunday of May
        XCTAssertEqual(occasion(date(2023, 6, 4), .france).occasion, .mothersDay)    // Pentecost on 28 May that year
        XCTAssertEqual(occasion(date(2023, 5, 28), .france).occasion, .none)
        XCTAssertEqual(occasion(date(2026, 5, 10), .us).occasion, .mothersDay)       // second Sunday of May
        XCTAssertEqual(occasion(date(2026, 5, 10), .france).occasion, .none)
        XCTAssertEqual(occasion(date(2026, 5, 10), .elsewhere).occasion, .none)
    }

    func testFathersDayIsTheThirdSundayOfJune() {
        for country in [Country.uk, .france, .us] {
            XCTAssertEqual(occasion(date(2025, 6, 15), country).occasion, .fathersDay, country.rawValue)
        }
        XCTAssertEqual(occasion(date(2025, 6, 15), .elsewhere).occasion, .none)
        XCTAssertEqual(occasion(date(2025, 6, 8), .uk).occasion, .none)
    }

    func testDaysThatBelongToOneCountry() {
        let cases: [(Date, Country, Occasion)] = [
            (date(2026, 1, 6), .france, .galette), (date(2026, 1, 6), .uk, .none),
            (date(2026, 2, 2), .france, .chandeleur), (date(2026, 2, 2), .us, .none),
            (date(2026, 2, 17), .uk, .pancakeDay), (date(2026, 2, 17), .france, .none),
            (date(2026, 4, 1), .france, .aprilFool), (date(2026, 4, 1), .us, .none),
            (date(2027, 6, 21), .france, .musique), (date(2027, 6, 21), .uk, .none),
            (date(2026, 7, 4), .us, .fourthOfJuly), (date(2026, 7, 4), .france, .none),
            (date(2026, 7, 14), .france, .quatorzeJuillet), (date(2026, 7, 14), .us, .none),
            (date(2026, 11, 5), .uk, .bonfire), (date(2026, 11, 5), .france, .none),
        ]
        for (d, country, expected) in cases {
            XCTAssertEqual(occasion(d, country).occasion, expected, "\(d) \(country)")
        }
    }

    func testDaysEverywhere() {
        let cases: [(Date, Occasion)] = [
            (date(2026, 12, 31), .newYear), (date(2027, 1, 1), .newYear), (date(2026, 2, 14), .valentine),
            (date(2026, 10, 31), .halloween), (date(2026, 11, 30), .none), (date(2026, 12, 1), .christmas),
            (date(2026, 12, 25), .christmasDay), (date(2026, 12, 26), .christmas), (date(2026, 12, 27), .none),
        ]
        for country in Country.allCases {
            for (d, expected) in cases {
                XCTAssertEqual(occasion(d, country).occasion, expected, "\(d) \(country)")
            }
        }
    }

    func testYourBirthdayComesFirst() {
        let birthday = MonthDay(month: 12, day: 25)
        XCTAssertEqual(occasion(date(2026, 12, 25), .uk, birthday: birthday).occasion, .yourBirthday)
        XCTAssertEqual(occasion(date(2026, 12, 24), .uk, birthday: birthday).occasion, .christmas)
    }

    func testBirthdayOn29FebruaryIsKeptOn28FebruaryInOtherYears() {
        let leap = MonthDay(month: 2, day: 29)
        XCTAssertEqual(occasion(date(2027, 2, 28), .uk, birthday: leap).occasion, .yourBirthday)
        XCTAssertEqual(occasion(date(2028, 2, 29), .uk, birthday: leap).occasion, .yourBirthday)
        XCTAssertEqual(occasion(date(2028, 2, 28), .uk, birthday: leap).occasion, .none)
    }

    func testSpecialDayBringsItsProp() {
        let salmon = SpecialDay(name: "A", date: MonthDay(month: 1, day: 18), prop: .salmon)
        let hearts = SpecialDay(name: "B", date: MonthDay(month: 9, day: 9), prop: .hearts)
        XCTAssertEqual(occasion(date(2027, 1, 18), .uk, special: [salmon, hearts]),
                       Occasion.Today(occasion: .specialDay, prop: .salmon))
        XCTAssertEqual(occasion(date(2027, 9, 9), .uk, special: [salmon, hearts]),
                       Occasion.Today(occasion: .specialDay, prop: .hearts))
        XCTAssertEqual(occasion(date(2027, 1, 19), .uk, special: [salmon, hearts]).occasion, .none)
    }

    func testHerBirthdayIsTheInstallAnniversary() {
        let installed = date(2025, 11, 6)
        XCTAssertEqual(occasion(date(2025, 11, 6), .uk, firstLaunch: installed).occasion, .none)
        XCTAssertEqual(occasion(date(2026, 11, 6), .uk, firstLaunch: installed).occasion, .herBirthday)
    }

    func testHatsAndProps() {
        XCTAssertEqual(Occasion.christmas.hat, .santa)
        XCTAssertEqual(Occasion.galette.hat, .crown)
        XCTAssertEqual(Occasion.halloween.hat, .witch)
        XCTAssertEqual(SpecialProp.hearts.hat, .none)
        XCTAssertEqual(SpecialProp.salmon.hat, .party)
        XCTAssertTrue(Occasion.quatorzeJuillet.fireworksAtNight)
        XCTAssertFalse(Occasion.bonfire.daytimeParty)
    }

    func testEveryDayHasATitleInEachCountry() {
        for o in Occasion.allCases {
            for c in Country.allCases {
                XCTAssertFalse(o.title(in: c).isEmpty)
            }
        }
        XCTAssertEqual(Occasion.mothersDay.title(in: .uk), "Mothering Sunday")
        XCTAssertEqual(Occasion.fathersDay.title(in: .france), "Fête des pères")
    }
}
