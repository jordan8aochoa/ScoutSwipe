import Foundation
import Supabase

@MainActor
@Observable
final class AthleteDiscoverService {
    static let shared = AthleteDiscoverService()
    private init() {}

    var cards: [AthleteProfile] = []
    var isLoading = false

    private let supabase = SupabaseService.shared.client
    private var nextCursor = 0
    private var hasMore = true

    // MARK: - Feed

    func loadFeed(reset: Bool = false) async {
        guard !isLoading else { return }
        if reset {
            cards = []
            nextCursor = 0
            hasMore = true
        }
        guard hasMore else { return }

        isLoading = true
        defer { isLoading = false }

        do {
            let session = try await supabase.auth.session
            let body: [String: AnyJSON] = [
                "cursor": .integer(nextCursor),
                "limit": .integer(20)
            ]
            let response: AthleteDiscoverFeedResponse = try await supabase.functions
                .invoke("get-athlete-feed", options: .init(
                    headers: ["Authorization": "Bearer \(session.accessToken)"],
                    body: body
                ))
            if reset {
                cards = response.athletes
            } else {
                cards.append(contentsOf: response.athletes)
            }
            nextCursor = response.cursor
            hasMore = response.hasMore
        } catch {
            print("AthleteDiscoverService.loadFeed error:", error)
        }
    }

    // MARK: - Like / Skip

    /// Records a like and removes the card from the stack.
    func recordLike(myAthleteId: UUID, likedAthlete: AthleteProfile) async {
        removeCard(likedAthlete)
        prefetchIfNeeded()

        do {
            try await supabase
                .from("athlete_likes")
                .insert([
                    "liker_id": myAthleteId.uuidString,
                    "liked_id": likedAthlete.id.uuidString
                ])
                .execute()
        } catch {
            print("AthleteDiscoverService.recordLike error:", error)
        }
    }

    /// Removes the card from the local stack (skip = no DB record needed).
    func skip(athlete: AthleteProfile) {
        removeCard(athlete)
        prefetchIfNeeded()
    }

    // MARK: - Private

    private func removeCard(_ athlete: AthleteProfile) {
        cards.removeAll { $0.id == athlete.id }
    }

    private func prefetchIfNeeded() {
        if cards.count <= 5 {
            Task { await loadFeed() }
        }
    }
}

// MARK: - Response model

private struct AthleteDiscoverFeedResponse: Decodable {
    let athletes: [AthleteProfile]
    let cursor: Int
    let hasMore: Bool

    enum CodingKeys: String, CodingKey {
        case athletes, cursor
        case hasMore = "has_more"
    }
}
