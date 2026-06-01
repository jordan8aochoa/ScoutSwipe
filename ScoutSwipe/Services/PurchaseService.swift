import Foundation

// ─────────────────────────────────────────────────────────────────────────────
// PurchaseService — handles both subscription tiers
//
// Priority Plan ($4.99/month — optional add-on)
//   Product ID:   com.scoutswipe.priority
//   Entitlement:  "priority"
//   Unlocks:      shown first in every scout's feed
//
// XCODE SETUP REQUIRED (one-time, ~5 min):
//
// 1. Add RevenueCat Swift Package:
//    File → Add Package Dependencies →
//    URL: https://github.com/RevenueCat/purchases-ios
//    Version: Up to Next Major from 4.0.0
//
// 2. Create RevenueCat account at revenuecat.com
//    - New project → iOS → copy Public SDK Key
//    - Paste into Config.xcconfig as REVENUECAT_API_KEY
//
// 3. In App Store Connect — create one subscription group "ScoutSwipe Priority":
//    - "Priority Plan"  $4.99/mo   ID: com.scoutswipe.priority
//
// 4. In RevenueCat dashboard:
//    - Add the product com.scoutswipe.priority
//    - Create entitlement "priority" → link com.scoutswipe.priority
//    - Webhook → your revenuecat-webhook Supabase function URL
//
// 5. Uncomment lines marked // ◀︎ UNCOMMENT
// ─────────────────────────────────────────────────────────────────────────────

// import RevenueCat  // ◀︎ UNCOMMENT after adding the package

@MainActor
final class PurchaseService {
    static let shared = PurchaseService()
    private init() {}

    // MARK: - App Launch Init

    static func initialize(apiKey: String, userId: String?) {
        guard !apiKey.isEmpty else { return }
        // Purchases.logLevel = .error                                            // ◀︎ UNCOMMENT
        // Purchases.configure(withAPIKey: apiKey)                                // ◀︎ UNCOMMENT
        // if let userId { Purchases.shared.logIn(userId) { _,_,_ in } }         // ◀︎ UNCOMMENT
    }

    // MARK: - User Lifecycle

    func login(userId: String) {
        // Purchases.shared.logIn(userId) { _, _, _ in }                         // ◀︎ UNCOMMENT
    }

    func logout() {
        // Purchases.shared.logOut { _, _ in }                                   // ◀︎ UNCOMMENT
    }

    // MARK: - Status Checks

    func isPriorityActive() async -> Bool {
        // do {                                                                   // ◀︎ UNCOMMENT
        //     let info = try await Purchases.shared.customerInfo()               // ◀︎ UNCOMMENT
        //     return info.entitlements["priority"]?.isActive == true             // ◀︎ UNCOMMENT
        // } catch { return false }                                               // ◀︎ UNCOMMENT
        return false
    }

    // MARK: - Purchase Priority Plan ($4.99/month — optional)

    func purchasePriority() async throws {
        // let offerings = try await Purchases.shared.offerings()                 // ◀︎ UNCOMMENT
        // guard let package = offerings.current?.availablePackages.first(        // ◀︎ UNCOMMENT
        //     where: { $0.storeProduct.productIdentifier == "com.scoutswipe.priority" }  // ◀︎ UNCOMMENT
        // ) else { throw PurchaseError.productNotFound }                         // ◀︎ UNCOMMENT
        // let (_, _, cancelled) = try await Purchases.shared.purchase(package: package) // ◀︎ UNCOMMENT
        // if cancelled { throw PurchaseError.cancelled }                         // ◀︎ UNCOMMENT
    }

    // MARK: - Restore

    func restorePurchases() async throws {
        // let info = try await Purchases.shared.restorePurchases()               // ◀︎ UNCOMMENT
        // guard info.entitlements["priority"]?.isActive == true                  // ◀︎ UNCOMMENT
        // else { throw PurchaseError.noPurchaseFound }                           // ◀︎ UNCOMMENT
        throw PurchaseError.noPurchaseFound
    }
}

enum PurchaseError: LocalizedError {
    case productNotFound
    case cancelled
    case noPurchaseFound

    var errorDescription: String? {
        switch self {
        case .productNotFound:  return "Subscription not available right now. Try again later."
        case .cancelled:        return nil
        case .noPurchaseFound:  return "No previous purchase found for this Apple ID."
        }
    }
}
