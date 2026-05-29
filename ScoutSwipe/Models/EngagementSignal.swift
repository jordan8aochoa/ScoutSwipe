import Foundation

enum SignalType: String, Codable, Sendable {
    case profileView = "profile_view"
    case swipeRight = "swipe_right"

    var displayName: String {
        switch self {
        case .profileView: return "Profile Views"
        case .swipeRight:  return "Interested Coaches"
        }
    }
}

struct EngagementSignal: Codable, Identifiable, Sendable {
    let id: UUID
    let athleteId: UUID
    let signalType: SignalType
    let weekStart: Date
    let count: Int

    enum CodingKeys: String, CodingKey {
        case id
        case athleteId = "athlete_id"
        case signalType = "signal_type"
        case weekStart = "week_start"
        case count
    }

    var weekLabel: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM d"
        return "Week of \(formatter.string(from: weekStart))"
    }
}

/// Aggregated weekly engagement data for display
struct WeeklyEngagement: Identifiable, Sendable {
    let id = UUID()
    let weekStart: Date
    var profileViews: Int
    var swipeRights: Int

    var weekLabel: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM d"
        return formatter.string(from: weekStart)
    }
}
