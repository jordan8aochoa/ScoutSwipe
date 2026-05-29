import Foundation

enum SwipeDirection: String, Codable, Sendable {
    case interested
    case pass
}

struct SwipeAction: Codable, Identifiable, Sendable {
    let id: UUID
    let coachId: UUID
    let athleteId: UUID
    let action: SwipeDirection
    let createdAt: Date

    enum CodingKeys: String, CodingKey {
        case id
        case coachId = "coach_id"
        case athleteId = "athlete_id"
        case action
        case createdAt = "created_at"
    }
}

struct SwipeActionCreate: Encodable {
    let coachId: UUID
    let athleteId: UUID
    let action: SwipeDirection

    enum CodingKeys: String, CodingKey {
        case coachId = "coach_id"
        case athleteId = "athlete_id"
        case action
    }
}
