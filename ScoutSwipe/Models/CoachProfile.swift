import Foundation

struct CoachProfile: Codable, Identifiable, Sendable {
    let id: UUID
    let userId: UUID
    var firstName: String
    var lastName: String
    var schoolName: String
    var schoolState: String
    var sport: String
    var title: String?
    var emailDomain: String
    var isVerified: Bool
    let createdAt: Date
    var updatedAt: Date

    var fullName: String { "\(firstName) \(lastName)" }

    var initials: String {
        let f = firstName.prefix(1).uppercased()
        let l = lastName.prefix(1).uppercased()
        return "\(f)\(l)"
    }

    enum CodingKeys: String, CodingKey {
        case id
        case userId = "user_id"
        case firstName = "first_name"
        case lastName = "last_name"
        case schoolName = "school_name"
        case schoolState = "school_state"
        case sport
        case title
        case emailDomain = "email_domain"
        case isVerified = "is_verified"
        case createdAt = "created_at"
        case updatedAt = "updated_at"
    }
}

struct CoachProfileCreate: Encodable {
    let userId: UUID
    let firstName: String
    let lastName: String
    let schoolName: String
    let schoolState: String
    let sport: String
    let title: String?
    let emailDomain: String

    enum CodingKeys: String, CodingKey {
        case userId = "user_id"
        case firstName = "first_name"
        case lastName = "last_name"
        case schoolName = "school_name"
        case schoolState = "school_state"
        case sport
        case title
        case emailDomain = "email_domain"
    }
}
