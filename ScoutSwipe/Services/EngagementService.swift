import Foundation
import Supabase

@MainActor
@Observable
final class EngagementService {
    static let shared = EngagementService()

    var weeklyData: [WeeklyEngagement] = []
    var totalProfileViews: Int = 0
    var totalSwipeRights: Int = 0
    var isLoading = false

    private let supabase = SupabaseService.shared.client

    private init() {}

    // MARK: - Fetch Last 8 Weeks

    func fetchEngagement(athleteId: UUID) async throws {
        isLoading = true
        defer { isLoading = false }

        let eightWeeksAgo = Calendar.current.date(byAdding: .weekOfYear, value: -8, to: Date()) ?? Date()
        let dateStr = ISO8601DateFormatter().string(from: eightWeeksAgo).prefix(10)

        let signals: [EngagementSignal] = try await supabase
            .from("engagement_signals")
            .select()
            .eq("athlete_id", value: athleteId.uuidString)
            .gte("week_start", value: String(dateStr))
            .order("week_start", ascending: true)
            .execute()
            .value

        weeklyData = buildWeeklyData(from: signals)
        totalProfileViews = signals.filter { $0.signalType == .profileView }.reduce(0) { $0 + $1.count }
        totalSwipeRights  = signals.filter { $0.signalType == .swipeRight  }.reduce(0) { $0 + $1.count }
    }

    // MARK: - Private

    private func buildWeeklyData(from signals: [EngagementSignal]) -> [WeeklyEngagement] {
        var byWeek: [Date: WeeklyEngagement] = [:]

        for signal in signals {
            let week = signal.weekStart
            if var existing = byWeek[week] {
                switch signal.signalType {
                case .profileView: existing.profileViews += signal.count
                case .swipeRight:  existing.swipeRights  += signal.count
                }
                byWeek[week] = existing
            } else {
                var entry = WeeklyEngagement(weekStart: week, profileViews: 0, swipeRights: 0)
                switch signal.signalType {
                case .profileView: entry.profileViews = signal.count
                case .swipeRight:  entry.swipeRights  = signal.count
                }
                byWeek[week] = entry
            }
        }

        return byWeek.values.sorted { $0.weekStart < $1.weekStart }
    }
}
