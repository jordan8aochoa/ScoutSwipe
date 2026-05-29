import Foundation
import Supabase

struct FeedFilters: Sendable {
    var sport: String?
    var positions: [String] = []
    var gradYears: [Int] = []
    var state: String?
}

struct FeedResponse: Decodable, Sendable {
    let athletes: [AthleteProfile]
    let cursor: Int
    let hasMore: Bool

    enum CodingKeys: String, CodingKey {
        case athletes
        case cursor
        case hasMore = "has_more"
    }
}

@MainActor
@Observable
final class SwipeFeedService {
    static let shared = SwipeFeedService()

    var cards: [AthleteProfile] = []
    var isLoading = false
    var error: String?
    var hasMore = true
    var filters = FeedFilters()

    private var cursor: Int = 0
    private var isFetching = false

    private let supabase = SupabaseService.shared.client

    private init() {}

    // MARK: - Load Feed

    func loadFeed(reset: Bool = false) async {
        guard !isFetching else { return }
        guard reset || hasMore else { return }

        if reset {
            cursor = 0
            hasMore = true
            cards = []
        }

        isFetching = true
        isLoading = cards.isEmpty
        defer {
            isFetching = false
            isLoading = false
        }

        do {
            var body: [String: AnyJSON] = [
                "cursor": .number(Double(cursor)),
                "limit":  .number(20),
            ]
            if let sport = filters.sport { body["sport"] = .string(sport) }
            if !filters.positions.isEmpty {
                body["positions"] = .array(filters.positions.map { .string($0) })
            }
            if !filters.gradYears.isEmpty {
                body["grad_years"] = .array(filters.gradYears.map { .number(Double($0)) })
            }
            if let state = filters.state { body["state"] = .string(state) }

            let response: FeedResponse = try await supabase.functions
                .invoke("get-swipe-feed", options: .init(body: body))

            cards.append(contentsOf: response.athletes)
            cursor = response.cursor
            hasMore = response.hasMore
        } catch {
            self.error = error.localizedDescription
        }
    }

    // MARK: - Prefetch (called when stack drops to 5 cards)

    func prefetchIfNeeded() async {
        guard cards.count <= 5, hasMore else { return }
        await loadFeed()
    }

    // MARK: - Record Swipe

    func recordSwipe(coachId: UUID, athlete: AthleteProfile, direction: SwipeDirection) async {
        // Remove from local stack immediately (optimistic)
        cards.removeAll { $0.id == athlete.id }

        // Prefetch if stack is running low
        Task { await prefetchIfNeeded() }

        do {
            // Write swipe_action to database
            let body: [String: AnyJSON] = [
                "coach_id":   .string(coachId.uuidString),
                "athlete_id": .string(athlete.id.uuidString),
                "action":     .string(direction.rawValue),
            ]
            try await supabase.from("swipe_actions").insert(body).execute()

            // Record engagement signal for "interested" swipes
            if direction == .interested {
                await recordEngagement(athleteId: athlete.id)
            }
        } catch {
            // Swipe already recorded or network error — log but don't surface to user
            print("Swipe record error:", error)
        }
    }

    // MARK: - Saved Athletes (interested)

    func fetchSavedAthletes(coachId: UUID) async throws -> [AthleteProfile] {
        let actions: [SwipeAction] = try await supabase
            .from("swipe_actions")
            .select()
            .eq("coach_id", value: coachId.uuidString)
            .eq("action", value: SwipeDirection.interested.rawValue)
            .order("created_at", ascending: false)
            .execute()
            .value

        guard !actions.isEmpty else { return [] }

        let athleteIds = actions.map { $0.athleteId.uuidString }
        let athletes: [AthleteProfile] = try await supabase
            .from("athlete_profiles")
            .select("*, highlight_videos(*)")
            .in("id", values: athleteIds)
            .execute()
            .value

        // Preserve "interested" sort order
        let athleteMap = Dictionary(uniqueKeysWithValues: athletes.map { ($0.id, $0) })
        return actions.compactMap { athleteMap[$0.athleteId] }
    }

    // MARK: - Private

    private func recordEngagement(athleteId: UUID) async {
        do {
            let body: [String: AnyJSON] = [
                "athlete_id":  .string(athleteId.uuidString),
                "signal_type": .string(SignalType.swipeRight.rawValue),
            ]
            try await supabase.functions.invoke(
                "record-engagement",
                options: .init(body: body)
            )
        } catch {
            print("Engagement signal error:", error)
        }
    }
}
