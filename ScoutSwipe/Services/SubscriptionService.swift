import Foundation
import StoreKit
import Supabase

// MARK: - Product IDs
// Configure these in App Store Connect → Subscriptions
private let kAthleteMonthlyProductID = "com.scoutswipe.athlete.monthly"

@MainActor
@Observable
final class SubscriptionService {
    static let shared = SubscriptionService()

    var isLoading = false
    var error: String?
    var products: [Product] = []

    private let supabase = SupabaseService.shared.client
    private var transactionListener: Task<Void, Error>?

    private init() {
        transactionListener = listenForTransactions()
    }

    deinit {
        transactionListener?.cancel()
    }

    // MARK: - Load Products

    func loadProducts() async {
        do {
            products = try await Product.products(for: [kAthleteMonthlyProductID])
        } catch {
            self.error = error.localizedDescription
        }
    }

    var monthlyProduct: Product? {
        products.first { $0.id == kAthleteMonthlyProductID }
    }

    // MARK: - Purchase

    func purchase() async throws {
        guard let product = monthlyProduct else {
            throw SubscriptionError.productNotFound
        }

        isLoading = true
        defer { isLoading = false }

        let result = try await product.purchase()

        switch result {
        case .success(let verification):
            let transaction = try checkVerified(verification)
            await updateSubscriptionStatus(active: true)
            await transaction.finish()

        case .userCancelled:
            throw SubscriptionError.cancelled

        case .pending:
            throw SubscriptionError.pending

        @unknown default:
            throw SubscriptionError.unknown
        }
    }

    // MARK: - Restore Purchases

    func restorePurchases() async throws {
        isLoading = true
        defer { isLoading = false }

        try await AppStore.sync()
        await checkCurrentEntitlements()
    }

    // MARK: - Check Entitlements

    func checkCurrentEntitlements() async {
        var hasActive = false

        for await result in Transaction.currentEntitlements {
            if case .verified(let transaction) = result,
               transaction.productID == kAthleteMonthlyProductID,
               transaction.revocationDate == nil {
                hasActive = true
                break
            }
        }

        await updateSubscriptionStatus(active: hasActive)
    }

    // MARK: - Update Supabase

    private func updateSubscriptionStatus(active: Bool) async {
        do {
            let session = try await supabase.auth.session
            try await supabase
                .from("users")
                .update(["subscription_status": active ? "active" : "expired"])
                .eq("id", value: session.user.id.uuidString)
                .execute()
        } catch {
            self.error = error.localizedDescription
        }
    }

    // MARK: - Transaction Listener

    private func listenForTransactions() -> Task<Void, Error> {
        Task.detached {
            for await result in Transaction.updates {
                if case .verified(let transaction) = result {
                    let isActive = transaction.revocationDate == nil
                    await self.updateSubscriptionStatus(active: isActive)
                    await transaction.finish()
                }
            }
        }
    }

    // MARK: - Helpers

    private func checkVerified<T>(_ result: VerificationResult<T>) throws -> T {
        switch result {
        case .unverified: throw SubscriptionError.verificationFailed
        case .verified(let value): return value
        }
    }
}

enum SubscriptionError: LocalizedError {
    case productNotFound
    case cancelled
    case pending
    case verificationFailed
    case unknown

    var errorDescription: String? {
        switch self {
        case .productNotFound:    return "Subscription product not found. Please try again later."
        case .cancelled:          return "Purchase cancelled."
        case .pending:            return "Purchase is pending approval."
        case .verificationFailed: return "Purchase verification failed."
        case .unknown:            return "An unknown error occurred."
        }
    }
}
