import Foundation
import Supabase

struct FeedFilters: Sendable {
    var positions: [String] = []
    var gradYears: [Int] = []
    var state: String?
    var minHeightInches: Int?     // e.g. 72 = 6'0"
    var minWeightLbs: Int?        // e.g. 200
    var maxFortyTime: Double?     // e.g. 4.6
    var minGPA: Double?

    var isActive: Bool {
        !positions.isEmpty || !gradYears.isEmpty || state != nil ||
        minHeightInches != nil || minWeightLbs != nil || maxFortyTime != nil || minGPA != nil
    }

    var activeCount: Int {
        [!positions.isEmpty, !gradYears.isEmpty, state != nil,
         minHeightInches != nil, minWeightLbs != nil, maxFortyTime != nil, minGPA != nil]
            .filter { $0 }.count
    }

    var activeChips: [FilterChip] {
        var chips: [FilterChip] = []
        for pos in positions {
            chips.append(FilterChip(label: pos) { $0.positions.removeAll { $0 == pos } })
        }
        for year in gradYears {
            chips.append(FilterChip(label: "'\(String(year).suffix(2))") { $0.gradYears.removeAll { $0 == year } })
        }
        if let s = state {
            chips.append(FilterChip(label: s) { $0.state = nil })
        }
        if let h = minHeightInches {
            let ft = h / 12; let inches = h % 12
            chips.append(FilterChip(label: "\(ft)'\(inches)\"+ ht") { $0.minHeightInches = nil })
        }
        if let w = minWeightLbs {
            chips.append(FilterChip(label: "\(w)+ lbs") { $0.minWeightLbs = nil })
        }
        if let f = maxFortyTime {
            chips.append(FilterChip(label: String(format: "≤%.1fs", f)) { $0.maxFortyTime = nil })
        }
        if let g = minGPA {
            chips.append(FilterChip(label: "GPA \(String(format: "%.1f", g))+") { $0.minGPA = nil })
        }
        return chips
    }
}

struct FilterChip: Sendable {
    let label: String
    let remove: @Sendable (inout FeedFilters) -> Void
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
    var lastPassed: AthleteProfile?   // enables undo on left swipe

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
            body["sport"] = .string("football")
            if !filters.positions.isEmpty {
                body["positions"] = .array(filters.positions.map { .string($0) })
            }
            if !filters.gradYears.isEmpty {
                body["grad_years"] = .array(filters.gradYears.map { .number(Double($0)) })
            }
            if let state = filters.state { body["state"] = .string(state) }
            if let gpa = filters.minGPA { body["min_gpa"] = .number(gpa) }

            let response: FeedResponse = try await supabase.functions
                .invoke("get-swipe-feed", options: .init(body: body))

            let filtered = response.athletes.filter { passes(athlete: $0) }
            cards.append(contentsOf: filtered)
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
        // Save last pass so the scout can undo
        lastPassed = direction == .pass ? athlete : nil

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

            // Record engagement signal + notify athlete for "interested" swipes
            if direction == .interested {
                await recordEngagement(athleteId: athlete.id)
                await notifyAthleteInterest(athlete: athlete, coachId: coachId)
            }
        } catch {
            // Swipe already recorded or network error — log but don't surface to user
            print("Swipe record error:", error)
        }
    }

    // MARK: - Undo Last Pass

    func undoLastPass(coachId: UUID) async {
        guard let athlete = lastPassed else { return }
        lastPassed = nil

        // Re-insert at the front of the stack
        cards.insert(athlete, at: 0)

        // Delete the swipe_action row so the feed won't permanently exclude them
        do {
            try await supabase.from("swipe_actions")
                .delete()
                .eq("coach_id", value: coachId.uuidString)
                .eq("athlete_id", value: athlete.id.uuidString)
                .execute()
        } catch {
            print("Undo swipe error:", error)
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
        var athletes: [AthleteProfile] = try await supabase
            .from("athlete_profiles")
            .select("*, highlight_videos(*)")
            .in("id", values: athleteIds)
            .execute()
            .value

        // Attach notes and priority flags from swipe_actions
        let noteMap = Dictionary(uniqueKeysWithValues: actions.compactMap { action -> (UUID, String)? in
            guard let note = action.notes, !note.isEmpty else { return nil }
            return (action.athleteId, note)
        })
        let prioritySet = Set(actions.filter { $0.isPriority }.map { $0.athleteId })
        for i in athletes.indices {
            athletes[i].note = noteMap[athletes[i].id]
            athletes[i].isTopPriority = prioritySet.contains(athletes[i].id)
        }

        // Sort: top priority first, then preserve "interested" order
        let athleteMap = Dictionary(uniqueKeysWithValues: athletes.map { ($0.id, $0) })
        let ordered = actions.compactMap { athleteMap[$0.athleteId] }
        return ordered.sorted { $0.isTopPriority && !$1.isTopPriority }
    }

    // MARK: - Update Note on Saved Athlete

    func updateNote(coachId: UUID, athleteId: UUID, note: String) async {
        do {
            let trimmed = note.trimmingCharacters(in: .whitespacesAndNewlines)
            let body: [String: AnyJSON] = trimmed.isEmpty
                ? ["notes": .null]
                : ["notes": .string(trimmed)]
            try await supabase
                .from("swipe_actions")
                .update(body)
                .eq("coach_id", value: coachId.uuidString)
                .eq("athlete_id", value: athleteId.uuidString)
                .execute()
        } catch {
            print("Note update error:", error)
        }
    }

    // MARK: - Toggle Top Priority

    func togglePriority(coachId: UUID, athleteId: UUID, isPriority: Bool) async {
        do {
            let body: [String: AnyJSON] = ["is_priority": .bool(isPriority)]
            try await supabase
                .from("swipe_actions")
                .update(body)
                .eq("coach_id", value: coachId.uuidString)
                .eq("athlete_id", value: athleteId.uuidString)
                .execute()
        } catch {
            print("Priority toggle error:", error)
        }
    }

    // MARK: - Private

    private func passes(athlete: AthleteProfile) -> Bool {
        if let minH = filters.minHeightInches, let h = athlete.heightInches, h < minH { return false }
        if let minW = filters.minWeightLbs,    let w = athlete.weightLbs,    w < minW { return false }
        if let maxF = filters.maxFortyTime,    let f = athlete.fortyTime,    f > maxF { return false }
        return true
    }

    private func notifyAthleteInterest(athlete: AthleteProfile, coachId: UUID) async {
        do {
            let coachProfile = await ScoutService.shared.profile
            guard let coach = coachProfile else { return }
            let body: [String: AnyJSON] = [
                "athlete_id":   .string(athlete.id.uuidString),
                "school_name":  .string(coach.schoolName),
                "school_state": .string(coach.schoolState),
                "sport":        .string(coach.sport),
            ]
            try await supabase.functions.invoke(
                "notify-athlete-interest",
                options: .init(body: body)
            )
        } catch {
            print("Notify athlete error:", error)
        }
    }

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
