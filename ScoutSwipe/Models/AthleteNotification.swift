import Foundation

struct AthleteNotification: Codable, Identifiable, Sendable {
    let id: UUID
    let athleteId: UUID
    let type: String
    let schoolName: String
    let schoolState: String
    let sport: String
    let weekStart: Date
    let createdAt: Date

    enum CodingKeys: String, CodingKey {
        case id
        case athleteId   = "athlete_id"
        case type
        case schoolName  = "school_name"
        case schoolState = "school_state"
        case sport
        case weekStart   = "week_start"
        case createdAt   = "created_at"
    }

    var displayMessage: String {
        let sportDisplay = sport.prefix(1).uppercased() + sport.dropFirst()
        return "A \(sportDisplay) coach from \(schoolName), \(schoolState) saved your profile."
    }

    var timeAgoDisplay: String {
        let days = Calendar.current.dateComponents([.day], from: createdAt, to: Date()).day ?? 0
        switch days {
        case 0:  return "Today"
        case 1:  return "Yesterday"
        case 2...6: return "\(days) days ago"
        default:
            let formatter = DateFormatter()
            formatter.dateFormat = "MMM d"
            return formatter.string(from: createdAt)
        }
    }
}
