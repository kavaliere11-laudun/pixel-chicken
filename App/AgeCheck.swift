import Foundation
import UIKit
#if canImport(DeclaredAgeRange)
import DeclaredAgeRange
#endif

/// The person's age band from Apple, the same way as Feather & Field (FFAgePlugin.swift).
/// The US app store age laws (Texas since 4 June 2026, California from 1 January 2027, then Alabama, Utah, Louisiana)
/// ask an app to read the age range the App Store holds for the person on the device.
/// Where the law asks for it, it's read at each start (Apple remembers the answer, so the sheet doesn't come back each time).
/// Not shared there: treated as a child (the safe side) until it is.
/// Only the band is kept, on this phone; never an age or a birth date, and nothing is sent anywhere.
/// What it decides: under 18, the Coop Pass screen asks them to check with a parent first (Apple's Ask to Buy does the rest).
enum AgeBand: String {
    case child, teen, adult
}

@MainActor
enum AgeCheck {
    private static let key = "ageBand"

    static var band: AgeBand? {
        get { Store.defaults.string(forKey: key).flatMap(AgeBand.init(rawValue:)) }   // anything else reads as unknown
        set { Store.defaults.set(newValue?.rawValue, forKey: key) }
    }

    static func atStart() async {
        #if DEBUG
        if let forced = UserDefaults.standard.string(forKey: "PCAge") {   // test builds only (QA personas)
            band = AgeBand(rawValue: forced)
            return
        }
        #endif
        guard await required() else { return }
        if let b = await fromApple() {
            band = b
        } else if band == nil {
            band = .child
        }
    }

    /// Whether the law asks for it here, for this person.
    static func required() async -> Bool {
        #if canImport(DeclaredAgeRange)
        if #available(iOS 26.4, *) {
            let features = try? await AgeRangeService.shared.requiredRegulatoryFeatures
            return features?.contains(.declaredAgeRangeRequired) ?? false
        }
        if #available(iOS 26.2, *) {
            return (try? await AgeRangeService.shared.isEligibleForAgeFeatures) ?? false
        }
        #endif
        return false
    }

    /// The system's own sheet asking to share the age range (gates 13, 15, 18, as Feather & Field).
    static func fromApple() async -> AgeBand? {
        #if canImport(DeclaredAgeRange)
        if #available(iOS 26.0, *) {
            guard let vc = topViewController() else { return nil }
            do {
                let response = try await AgeRangeService.shared.requestAgeRange(ageGates: 13, 15, 18, in: vc)
                switch response {
                case let .sharing(range):
                    guard let lower = range.lowerBound else { return .child }   // no lower bound: under 13
                    return lower < 13 ? .child : (lower >= 18 ? .adult : .teen)
                case .declinedSharing:
                    return nil
                @unknown default:
                    return nil
                }
            } catch {
                return nil
            }
        }
        #endif
        return nil
    }

    private static func topViewController() -> UIViewController? {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        let scene = scenes.first { $0.activationState == .foregroundActive } ?? scenes.first
        var vc = scene?.keyWindow?.rootViewController
        while let presented = vc?.presentedViewController { vc = presented }
        return vc
    }
}
