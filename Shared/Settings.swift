import Foundation
import StoreKit

// MARK: - Things you choose in Settings (shared with the widget through the App Group)

/// Which country's calendar of special days she follows.
enum Country: String, CaseIterable, Identifiable, Codable {
    case uk, france, us, elsewhere

    var id: String { rawValue }

    var label: String {
        switch self {
        case .uk: return String(localized: "United Kingdom")
        case .france: return String(localized: "France")
        case .us: return String(localized: "United States")
        case .elsewhere: return String(localized: "Somewhere else")
        }
    }

    /// First guess, from the phone's region, until you pick one.
    static var fromLocale: Country {
        switch Locale.current.region?.identifier {
        case "GB": return .uk
        case "FR": return .france
        case "US": return .us
        default: return .elsewhere
        }
    }
}

struct MonthDay: Codable, Hashable {
    var month: Int
    var day: Int

    /// 29 February is celebrated on 28 February in other years.
    func matches(month m: Int, day d: Int, year: Int) -> Bool {
        if month == 2 && day == 29 && !MonthDay.isLeap(year) { return m == 2 && d == 28 }
        return m == month && d == day
    }

    static func isLeap(_ y: Int) -> Bool { (y % 4 == 0 && y % 100 != 0) || y % 400 == 0 }

    static var monthNames: [String] {
        var cal = Calendar(identifier: .gregorian)
        cal.locale = .current
        return cal.monthSymbols
    }

    static func daysIn(month: Int) -> Int { [31, 29, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31][max(1, min(12, month)) - 1] }

    /// Saved dates are checked when they're read back, so a damaged one can't break the app.
    var isValid: Bool { (1...12).contains(month) && (1...MonthDay.daysIn(month: month)).contains(day) }
    var label: String { "\(day) \(MonthDay.monthNames[max(0, min(11, month - 1))])" }
}

/// What appears next to her on one of your special days.
enum SpecialProp: String, Codable, CaseIterable, Identifiable, Hashable {
    case salmon, cake, balloons, hearts, present

    var id: String { rawValue }

    var label: String {
        switch self {
        case .salmon: return String(localized: "A salmon in a party hat 🐟")
        case .cake: return String(localized: "A birthday cake 🎂")
        case .balloons: return String(localized: "Balloons 🎈")
        case .hearts: return String(localized: "Floating hearts ❤️")
        case .present: return String(localized: "A present 🎁")
        }
    }

    var hat: Hat { self == .hearts ? .none : .party }
    var confetti: Bool { self != .hearts }
}

/// A date of your own: a birthday, an anniversary…
struct SpecialDay: Codable, Hashable, Identifiable {
    var id = UUID()
    var name: String
    var date: MonthDay
    var prop: SpecialProp
}

/// Everything `Occasion.on` needs, read once per day rather than once per minute.
struct OccasionSettings {
    var country: Country
    var birthday: MonthDay?
    var specialDays: [SpecialDay]
    var firstLaunch: Date?

    /// Your birthday and special days are part of the Coop Pass.
    static var current: OccasionSettings {
        let pass = Store.hasCoopPass
        return OccasionSettings(country: Store.country,
                                birthday: pass ? Store.birthday : nil,
                                specialDays: pass ? Store.specialDays : [],
                                firstLaunch: Store.firstLaunch)
    }
}

extension Store {
    static var country: Country {
        get { defaults.string(forKey: Key.country).flatMap(Country.init(rawValue:)) ?? .fromLocale }
        set { defaults.set(newValue.rawValue, forKey: Key.country) }
    }

    static var birthday: MonthDay? {
        get {
            defaults.data(forKey: Key.birthday)
                .flatMap { try? JSONDecoder().decode(MonthDay.self, from: $0) }
                .flatMap { $0.isValid ? $0 : nil }
        }
        set {
            if let newValue { defaults.set(try? JSONEncoder().encode(newValue), forKey: Key.birthday) }
            else { defaults.removeObject(forKey: Key.birthday) }
        }
    }

    static var specialDays: [SpecialDay] {
        get {
            let days = defaults.data(forKey: Key.specialDays)
                .flatMap { try? JSONDecoder().decode([SpecialDay].self, from: $0) } ?? []
            return Array(days.filter { $0.date.isValid }.prefix(100))
        }
        set { defaults.set(try? JSONEncoder().encode(newValue), forKey: Key.specialDays) }
    }

    /// The last answer from Apple (see CoopPassRecord), shared by the app and the widget.
    static var hasCoopPass: Bool {
        get { defaults.bool(forKey: Key.coopPass) }
        set { defaults.set(newValue, forKey: Key.coopPass) }
    }

    /// Spring, summer sunglasses and autumn leaves come six months later south of the equator.
    /// Her name, at most 24 characters.
    static var chickenName: String {
        let n = defaults.string(forKey: Key.name)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return n.isEmpty ? String(localized: "Henrietta") : String(n.prefix(24))
    }

    static var southernHemisphere: Bool { (location?.latitude ?? 1) < 0 }

    static func seasonMonth(_ month: Int) -> Int {
        southernHemisphere ? (month + 5) % 12 + 1 : month
    }
}

// MARK: - Whether you own the Coop Pass, from Apple's signed record

enum CoopPassRecord {
    /// Must match the Product ID you create in App Store Connect (and PixelChicken.storekit for testing).
    static let productID = "com.audreybellegarde.pixelchicken.cooppass"

    /// Asks StoreKit 2 (it works offline, in the app and in the widget) and keeps the answer for both.
    /// Only a purchase Apple has signed and not refunded counts; the saved copy is never trusted on its own.
    @discardableResult
    static func verify() async -> Bool {
        #if DEBUG
        if let forced = UserDefaults.standard.string(forKey: "PCPass") {   // test builds only (QA personas)
            Store.hasCoopPass = forced == "1"
            return forced == "1"
        }
        #endif
        var has = false
        for await result in StoreKit.Transaction.currentEntitlements {
            if case .verified(let t) = result, t.productID == productID, t.revocationDate == nil { has = true }
        }
        Store.hasCoopPass = has
        return has
    }
}
