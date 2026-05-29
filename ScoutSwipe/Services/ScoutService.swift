import Foundation
import Supabase

@MainActor
@Observable
final class ScoutService {
    static let shared = ScoutService()

    var profile: ScoutProfile?
    var isLoading = false
    var error: String?

    private let supabase = SupabaseService.shared.client

    private init() {}

    // MARK: - Fetch Own Profile

    func fetchProfile(userId: UUID) async throws {
        isLoading = true
        defer { isLoading = false }

        let result: [ScoutProfile] = try await supabase
            .from("scout_profiles")
            .select()
            .eq("user_id", value: userId.uuidString)
            .limit(1)
            .execute()
            .value

        profile = result.first
    }

    // MARK: - Create Profile

    func createProfile(
        userId: UUID,
        firstName: String,
        lastName: String,
        schoolName: String,
        schoolState: String,
        sport: String,
        title: String?
    ) async throws {
        isLoading = true
        defer { isLoading = false }

        var body: [String: AnyJSON] = [
            "user_id":      .string(userId.uuidString),
            "first_name":   .string(firstName),
            "last_name":    .string(lastName),
            "school_name":  .string(schoolName),
            "school_state": .string(schoolState),
            "sport":        .string(sport),
        ]
        if let t = title { body["title"] = .string(t) }

        let created: ScoutProfile = try await supabase
            .from("scout_profiles")
            .insert(body)
            .select()
            .single()
            .execute()
            .value

        profile = created
    }

    // MARK: - Update Profile

    func updateProfile(_ updates: [String: AnyJSON]) async throws {
        guard let profileId = profile?.id else { throw ScoutSwipeError.profileNotFound }

        let updated: ScoutProfile = try await supabase
            .from("scout_profiles")
            .update(updates)
            .eq("id", value: profileId.uuidString)
            .select()
            .single()
            .execute()
            .value

        profile = updated
    }
}
