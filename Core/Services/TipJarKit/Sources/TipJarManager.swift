import Foundation
import RevenueCat

public struct Tip: Identifiable, Equatable, Sendable {

    public var id: String

    public var title: String

    public var price: String

    public init(id: String, title: String, price: String) {
        self.id = id
        self.title = title
        self.price = price
    }

}

public enum TipOutcome: Equatable, Sendable {
    case paid
    case cancelled
    /// Ask to Buy: a parent approves it later, and RevenueCat finishes it then.
    case pending
}

public enum TipJarError: Error, Equatable, Sendable {
    case notConfigured
    case unavailable
}

/// Consumable tips that unlock nothing (App Review 3.1.1 allows tipping the developer).
public struct TipJarManager: Sendable {

    /// False in a build without a RevenueCat key; the app then offers no tips.
    public var isAvailable: @Sendable () -> Bool

    public var configure: @Sendable () -> Void

    public var tips: @Sendable () async throws -> [Tip]

    public var buy: @Sendable (_ id: Tip.ID) async throws -> TipOutcome

    public init(isAvailable: @escaping @Sendable () -> Bool,
                configure: @escaping @Sendable () -> Void,
                tips: @escaping @Sendable () async throws -> [Tip],
                buy: @escaping @Sendable (_ id: Tip.ID) async throws -> TipOutcome) {
        self.isAvailable = isAvailable
        self.configure = configure
        self.tips = tips
        self.buy = buy
    }

}

extension TipJarManager {

    private static let offering = "tips"

    /// RevenueCat's public SDK key for this build, from the `REVENUECAT_API_KEY` build setting.
    private static var apiKey: String? {
        guard let key = Bundle.main.object(forInfoDictionaryKey: "RevenueCatAPIKey") as? String, !key.isEmpty else {
            return nil
        }

        return key
    }

    public static let live = TipJarManager {
        Self.apiKey != nil
    } configure: {
        guard let apiKey = Self.apiKey, !Purchases.isConfigured else {
            return
        }

        Purchases.logLevel = .warn
        Purchases.configure(withAPIKey: apiKey)
    } tips: {
        let packages = try await Self.purchases().offerings().offering(identifier: Self.offering)?.availablePackages ?? []
        return packages
            .sorted { $0.storeProduct.price < $1.storeProduct.price }
            .map { Tip(id: $0.identifier, title: $0.storeProduct.localizedTitle, price: $0.storeProduct.localizedPriceString) }
    } buy: { id in
        let sdk = try Self.purchases()
        guard let package = try await sdk.offerings().offering(identifier: Self.offering)?.package(identifier: id) else {
            throw TipJarError.unavailable
        }

        do {
            return try await sdk.purchase(package: package).userCancelled ? .cancelled : .paid
        } catch let error as ErrorCode where error == .purchaseCancelledError {
            return .cancelled
        } catch let error as ErrorCode where error == .paymentPendingError {
            return .pending
        }
    }

    public static let preview = TipJarManager {
        true
    } configure: { } tips: {
        [
            Tip(id: "tip_small", title: "Small Tip", price: "$1.99"),
            Tip(id: "tip_medium", title: "Medium Tip", price: "$4.99"),
            Tip(id: "tip_large", title: "Large Tip", price: "$9.99"),
        ]
    } buy: { _ in
        .paid
    }

    /// `Purchases.shared` traps before `configure()`; this throws instead.
    private static func purchases() throws -> Purchases {
        guard Purchases.isConfigured else {
            throw TipJarError.notConfigured
        }

        return Purchases.shared
    }

}
