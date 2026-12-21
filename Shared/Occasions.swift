import Foundation

/// Special days through the year. Only one applies per day (see the order in `on(_:settings:)`).
enum Occasion: String, Hashable, Codable, CaseIterable {
    case none
    case newYear            // 31 Dec – 1 Jan: party hat, fireworks at night
    case galette            // 6 Jan (France): golden crown
    case chandeleur         // 2 Feb (France): crêpe flipping
    case valentine          // 14 Feb: floating hearts
    case pancakeDay         // Shrove Tuesday (UK): pancake flipping
    case aprilFool          // 1 Apr (France): paper fish on her side
    case easter             // Good Friday – Easter Monday: painted eggs + chick
    case mothersDay         // UK Mothering Sunday / French Fête des mères / US Mother's Day: chicks
    case fathersDay         // third Sunday of June: rooster visits
    case yourBirthday       // from Settings: balloons, party hat, confetti
    case specialDay         // one of your own dates from Settings (salmon, cake, balloons…)
    case musique            // 21 Jun (France): music notes
    case quatorzeJuillet    // 14 Jul (France): fireworks at night
    case fourthOfJuly       // 4 Jul (US): fireworks at night
    case herBirthday        // anniversary of installing the app: cake
    case halloween          // 31 Oct: witch hat, pumpkin, bats
    case bonfire            // 5 Nov (UK): fireworks at night
    case christmas          // 1 – 26 Dec: Santa hat, fairy lights
    case christmasDay       // 25 Dec: + a present

    func title(in country: Country) -> String {
        switch self {
        case .none: return String(localized: "Ordinary day")
        case .newYear: return String(localized: "New Year")
        case .galette: return String(localized: "Galette des rois")
        case .chandeleur: return String(localized: "Chandeleur")
        case .valentine: return String(localized: "Valentine's Day")
        case .pancakeDay: return String(localized: "Pancake Day")
        case .aprilFool: return String(localized: "Poisson d'avril")
        case .easter: return String(localized: "Easter")
        case .mothersDay:
            switch country {
            case .uk: return String(localized: "Mothering Sunday")
            case .france: return String(localized: "Fête des mères")
            default: return String(localized: "Mother's Day")
            }
        case .fathersDay: return country == .france ? String(localized: "Fête des pères") : String(localized: "Father's Day")
        case .yourBirthday: return String(localized: "Your birthday")
        case .specialDay: return String(localized: "Your special day")
        case .musique: return String(localized: "Fête de la musique")
        case .quatorzeJuillet: return String(localized: "14 Juillet")
        case .fourthOfJuly: return String(localized: "Fourth of July")
        case .herBirthday: return String(localized: "Her birthday")
        case .halloween: return String(localized: "Halloween")
        case .bonfire: return String(localized: "Bonfire Night")
        case .christmas: return String(localized: "Christmas")
        case .christmasDay: return String(localized: "Christmas Day")
        }
    }

    /// Days that only belong to one country's calendar.
    func happens(in country: Country) -> Bool {
        switch self {
        case .galette, .chandeleur, .aprilFool, .musique, .quatorzeJuillet: return country == .france
        case .pancakeDay, .bonfire: return country == .uk
        case .fourthOfJuly: return country == .us
        case .mothersDay, .fathersDay: return country != .elsewhere
        default: return true
        }
    }

    struct Today: Hashable {
        var occasion: Occasion = .none
        var prop: SpecialProp = .salmon     // only used on a special day
    }

    static func on(_ date: Date, settings: OccasionSettings, calendar: Calendar = .current) -> Today {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = calendar.timeZone
        let y = cal.component(.year, from: date)
        let m = cal.component(.month, from: date)
        let d = cal.component(.day, from: date)
        let country = settings.country
        func same(_ other: Date?) -> Bool { other.map { cal.isDate($0, inSameDayAs: date) } ?? false }
        func day(_ o: Occasion) -> Today? { o.happens(in: country) ? Today(occasion: o) : nil }

        // Your own days first
        if let b = settings.birthday, b.matches(month: m, day: d, year: y) { return Today(occasion: .yourBirthday) }
        if let s = settings.specialDays.first(where: { $0.date.matches(month: m, day: d, year: y) }) {
            return Today(occasion: .specialDay, prop: s.prop)
        }
        if let first = settings.firstLaunch,
           cal.component(.month, from: first) == m, cal.component(.day, from: first) == d,
           cal.component(.year, from: first) < y {
            return Today(occasion: .herBirthday)
        }

        if (m == 12 && d == 31) || (m == 1 && d == 1) { return Today(occasion: .newYear) }
        if m == 1 && d == 6, let t = day(.galette) { return t }
        if m == 2 && d == 2, let t = day(.chandeleur) { return t }
        if m == 2 && d == 14 { return Today(occasion: .valentine) }
        if m == 4 && d == 1, let t = day(.aprilFool) { return t }

        let easter = easterSunday(year: y, calendar: cal)
        if same(cal.date(byAdding: .day, value: -47, to: easter)), let t = day(.pancakeDay) { return t }
        for offset in -2...1 where same(cal.date(byAdding: .day, value: offset, to: easter)) { return Today(occasion: .easter) }

        if same(mothersDayDate(country, year: y, calendar: cal)) { return Today(occasion: .mothersDay) }
        if same(fathersDayDate(country, year: y, calendar: cal)) { return Today(occasion: .fathersDay) }
        if m == 6 && d == 21, let t = day(.musique) { return t }
        if m == 7 && d == 4, let t = day(.fourthOfJuly) { return t }
        if m == 7 && d == 14, let t = day(.quatorzeJuillet) { return t }
        if m == 10 && d == 31 { return Today(occasion: .halloween) }
        if m == 11 && d == 5, let t = day(.bonfire) { return t }
        if m == 12 && d == 25 { return Today(occasion: .christmasDay) }
        if m == 12 && d <= 26 { return Today(occasion: .christmas) }
        return Today()
    }

    /// Western Easter Sunday (anonymous Gregorian algorithm).
    static func easterSunday(year y: Int, calendar cal: Calendar) -> Date {
        let a = y % 19, b = y / 100, c = y % 100
        let d = b / 4, e = b % 4, f = (b + 8) / 25, g = (b - f + 1) / 3
        let h = (19 * a + b - d - g + 15) % 30
        let i = c / 4, k = c % 4
        let l = (32 + 2 * e + 2 * i - h - k) % 7
        let m = (a + 11 * h + 22 * l) / 451
        let month = (h + l - 7 * m + 114) / 31
        let day = (h + l - 7 * m + 114) % 31 + 1
        return cal.date(from: DateComponents(year: y, month: month, day: day, hour: 12)) ?? Date()
    }

    static func mothersDayDate(_ country: Country, year y: Int, calendar cal: Calendar) -> Date? {
        switch country {
        case .uk:       // Mothering Sunday: three weeks before Easter
            return cal.date(byAdding: .day, value: -21, to: easterSunday(year: y, calendar: cal))
        case .france:
            return frenchMothersDay(year: y, calendar: cal)
        case .us:       // second Sunday of May
            return nthSunday(2, month: 5, year: y, calendar: cal)
        case .elsewhere:
            return nil
        }
    }

    static func fathersDayDate(_ country: Country, year y: Int, calendar cal: Calendar) -> Date? {
        country == .elsewhere ? nil : nthSunday(3, month: 6, year: y, calendar: cal)
    }

    /// Last Sunday of May — or the first Sunday of June when that's Pentecost (loi du 24 mai 1950).
    static func frenchMothersDay(year y: Int, calendar cal: Calendar) -> Date? {
        guard let may31 = cal.date(from: DateComponents(year: y, month: 5, day: 31, hour: 12)) else { return nil }
        let back = (cal.component(.weekday, from: may31) - 1) % 7      // weekday 1 = Sunday
        guard let lastSunday = cal.date(byAdding: .day, value: -back, to: may31) else { return nil }
        let pentecost = cal.date(byAdding: .day, value: 49, to: easterSunday(year: y, calendar: cal))
        if let pentecost, cal.isDate(pentecost, inSameDayAs: lastSunday) {
            return cal.date(byAdding: .day, value: 7, to: lastSunday)
        }
        return lastSunday
    }

    static func nthSunday(_ n: Int, month: Int, year y: Int, calendar cal: Calendar) -> Date? {
        guard let first = cal.date(from: DateComponents(year: y, month: month, day: 1, hour: 12)) else { return nil }
        let ahead = (8 - cal.component(.weekday, from: first)) % 7
        return cal.date(byAdding: .day, value: ahead + 7 * (n - 1), to: first)
    }

    // What she wears / what appears (a special day's hat depends on its prop, see DayPlan.dress)
    var hat: Hat {
        switch self {
        case .newYear, .yourBirthday, .herBirthday: return .party
        case .galette: return .crown
        case .halloween: return .witch
        case .christmas, .christmasDay: return .santa
        default: return .none
        }
    }
    var confetti: Bool { self == .yourBirthday || self == .herBirthday || self == .specialDay }
    var fireworksAtNight: Bool { [.newYear, .bonfire, .quatorzeJuillet, .fourthOfJuly].contains(self) }
    /// Confetti in the daytime before fireworks at night (not on Bonfire Night).
    var daytimeParty: Bool { fireworksAtNight && self != .bonfire }
}

enum Hat: String, Hashable, Codable { case none, santa, party, crown, witch }
