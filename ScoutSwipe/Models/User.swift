import Foundation

enum UserRole: String, Codable, Sendable {
    case athlete
    case scout
}

enum SubscriptionStatus: String, Codable, Sendable {
    case none
    case active
    case expired
    case cancelled

    var isActive: Bool { self == .active }
}

struct AppUser: Codable, Identifiable, Sendable {
    let id: UUID
    let email: String
    let role: UserRole
    var isActive: Bool
    var subscriptionStatus: SubscriptionStatus
    let createdAt: Date
    var updatedAt: Date

    var hasActiveSubscription: Bool { subscriptionStatus.isActive }

    enum CodingKeys: String, CodingKey {
        case id
        case email
        case role
        case isActive = "is_active"
        case subscriptionStatus = "subscription_status"
        case createdAt = "created_at"
        case updatedAt = "updated_at"
    }
}
