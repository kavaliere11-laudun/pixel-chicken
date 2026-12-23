import StoreKit
import SwiftUI
import WeatherKit
import WidgetKit

// MARK: - Links shown in the app

enum Links {
    /// On the Feather & Field website (also given to App Store Connect); each page opens in the phone's language.
    static let privacy = URL(string: "https://kavaliere11-laudun.github.io/feather-and-field/pixel-chicken/privacy.html")!
    static let support = URL(string: "https://kavaliere11-laudun.github.io/feather-and-field/pixel-chicken/support.html")!
    /// Apple's standard licence agreement, which covers apps that don't have their own terms.
    static let terms = URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/")!
}

// MARK: - The Coop Pass: a one-off purchase (non-consumable in-app purchase)

@MainActor
final class CoopPass: ObservableObject {
    static let productID = CoopPassRecord.productID

    @Published private(set) var product: Product?
    @Published private(set) var owned = Store.hasCoopPass
    @Published private(set) var busy = false
    @Published var message: String?

    private var updates: Task<Void, Never>?

    init() {
        // Purchases approved later (Ask to Buy), refunds and purchases made on another device.
        updates = Task { [weak self] in
            for await result in StoreKit.Transaction.updates {
                if case .verified(let transaction) = result { await transaction.finish() }
                await self?.refresh()
            }
        }
    }


    func load() async {
        if product == nil {
            product = try? await Product.products(for: [Self.productID]).first
        }
        await refresh()
    }

    /// Asks Apple (works offline) whether this Apple Account owns the pass.
    func refresh() async {
        let was = Store.hasCoopPass
        owned = await CoopPassRecord.verify()
        if owned != was { WidgetCenter.shared.reloadAllTimelines() }
    }

    func buy() async {
        guard let product else {
            message = String(localized: "The Coop Pass isn't available right now. Please try again in a moment.")
            return
        }
        busy = true
        defer { busy = false }
        do {
            switch try await product.purchase() {
            case .success(let verification):
                if case .verified(let transaction) = verification {
                    await transaction.finish()
                    await refresh()
                    message = nil
                } else {
                    message = String(localized: "The App Store couldn't confirm this purchase.")
                }
            case .pending:
                message = String(localized: "Waiting for approval. The pass will unlock as soon as it's approved.")
            case .userCancelled:
                break
            @unknown default:
                break
            }
        } catch {
            message = error.localizedDescription
        }
    }

    func restore() async {
        busy = true
        defer { busy = false }
        try? await AppStore.sync()
        await refresh()
        message = owned ? String(localized: "Your Coop Pass is back.") : String(localized: "No Coop Pass found for this Apple Account.")
    }

}

struct CoopPassView: View {
    @EnvironmentObject private var pass: CoopPass
    @Environment(\.dismiss) private var dismiss
    /// The perks' icons grow with the text size, so they need a wider column at the largest sizes.
    @ScaledMetric(relativeTo: .title2) private var iconWidth: CGFloat = 34

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    SceneRenderer.full(cols: 40, rows: 30, state: Self.partyScene).image
                        .aspectRatio(40.0 / 30.0, contentMode: .fit)
                        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))

                    VStack(alignment: .leading, spacing: 14) {
                        perk("lock.rectangle.stack", "All the Lock Screen widgets",
                             "The mini scene, the meal ring and the two-piece panorama.")
                        perk("birthday.cake", "Your birthday", "Balloons, a party hat and confetti all day.")
                        perk("calendar.badge.plus", "Your own special days",
                             "Birthdays and anniversaries, with a salmon, a cake, balloons, hearts or a present.")
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)

                    if pass.owned {
                        Label("Your Coop Pass is active. Thank you!", systemImage: "checkmark.seal.fill")
                            .font(.headline)
                            .foregroundStyle(.green)
                    } else {
                        // Before the button and set apart: California (Business and Professions Code 17500.6) wants
                        // buyers told that a digital purchase is a licence, with a link to its terms.
                        VStack(spacing: 4) {
                            Text("Buying the Coop Pass gives you a licence to use it in Pixel Chicken, not ownership of it.")
                                .multilineTextAlignment(.center)
                                .fixedSize(horizontal: false, vertical: true)
                            Link("Read the licence terms", destination: Links.terms)
                        }
                        .font(.subheadline)
                        .padding(12)
                        .frame(maxWidth: .infinity)
                        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(.secondary.opacity(0.5)))

                        Button {
                            Task { await pass.buy() }
                        } label: {
                            Group {
                                if let product = pass.product {
                                    Text("Get the Coop Pass · \(product.displayPrice)")
                                } else {
                                    Text("Get the Coop Pass")
                                }
                            }
                            .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(.orange)
                        .controlSize(.large)
                        .disabled(pass.busy)

                        Text("One-off purchase. No subscription.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                        if AgeCheck.band != .adult && AgeCheck.band != nil {
                            Text("Ask a parent or guardian before you buy. Apple may ask them to approve it.")
                                .font(.footnote)
                                .multilineTextAlignment(.center)
                        }
                    }

                    if let message = pass.message {
                        Text(message).font(.footnote).multilineTextAlignment(.center)
                    }

                    Button("Restore Purchases") { Task { await pass.restore() } }
                        .disabled(pass.busy)

                    HStack(spacing: 16) {
                        Link("Privacy Policy", destination: Links.privacy)
                        Link("Terms of Use", destination: Links.terms)
                    }
                    .font(.footnote)
                }
                .padding()
            }
            .navigationTitle("Coop Pass")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } }
            }
            .task { await pass.load() }
        }
    }

    private func perk(_ symbol: String, _ title: LocalizedStringKey, _ detail: LocalizedStringKey) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: symbol)
                .font(.title2)
                .foregroundStyle(.orange)
                .frame(width: min(iconWidth, 64))
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.headline)
                Text(detail).font(.subheadline).foregroundStyle(.secondary)
            }
        }
    }

    private static var partyScene: SceneState {
        DayPlan.preview(sky: .day, weather: .clear, cols: 40, date: .now,
                        occasion: Occasion.Today(occasion: .yourBirthday)).state
    }
}

// MARK: - Apple Weather attribution (required wherever WeatherKit data is used)

struct WeatherAttributionView: View {
    @Environment(\.colorScheme) private var scheme
    @State private var attribution: WeatherAttribution?

    var body: some View {
        VStack(spacing: 4) {
            if let a = attribution {
                AsyncImage(url: scheme == .dark ? a.combinedMarkDarkURL : a.combinedMarkLightURL) { image in
                    image.resizable().scaledToFit()
                } placeholder: {
                    Text(a.serviceName)
                }
                .frame(height: 14)
                Link("Weather data sources", destination: a.legalPageURL)
            } else {
                Text(" Weather")
                Link("Weather data sources", destination: URL(string: "https://weatherkit.apple.com/legal-attribution.html")!)
            }
        }
        .task { attribution = try? await WeatherService.shared.attribution }
    }
}
