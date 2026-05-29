import Foundation
import Supabase

@MainActor
@Observable
final class CoachService {
    static let shared = CoachService()

    var profile: CoachProfile?
    var isLoading = false
    var error: String?

    private let supabase = SupabaseService.shared.client

    private init() {}

    // MARK: - Fetch Own Profile

    func fetchProfile(userId: UUID) async throws {
        isLoading = true
        defer { isLoading = false }

        let result: [CoachProfile] = try await supabase
            .from("coach_profiles")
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
        title: String?,
        emailDomain: String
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
            "email_domain": .string(emailDomain),
        ]
        if let t = title { body["title"] = .string(t) }

        let created: CoachProfile = try await supabase
            .from("coach_profiles")
            .insert(body)
            .select()
            .single()
            .execute()
            .value

        profile = created

        // Trigger auto-verification
        await triggerVerification()
    }

    // MARK: - Trigger Verification Edge Function

    func triggerVerification() async {
        do {
            let response = try await supabase.functions.invoke("verify-coach")
            let result = try JSONDecoder().decode([String: Bool].self, from: response)
            if result["verified"] == true {
                profile?.isVerified = true
            }
        } catch {
            // Verification pending — not a fatal error
        }
    }

    // MARK: - Update Profile

    func updateProfile(_ updates: [String: AnyJSON]) async throws {
        guard let profileId = profile?.id else { throw ScoutSwipeError.profileNotFound }

        let updated: CoachProfile = try await supabase
            .from("coach_profiles")
            .update(updates)
            .eq("id", value: profileId.uuidString)
            .select()
            .single()
            .execute()
            .value

        profile = updated
    }
}
