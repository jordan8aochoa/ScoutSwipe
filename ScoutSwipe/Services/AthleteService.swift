import Foundation
import Supabase

@MainActor
@Observable
final class AthleteService {
    static let shared = AthleteService()

    var profile: AthleteProfile?
    var isLoading = false
    var error: String?

    private let supabase = SupabaseService.shared.client

    private init() {}

    // MARK: - Fetch Own Profile

    func fetchProfile(userId: UUID) async throws {
        isLoading = true
        defer { isLoading = false }

        let result: [AthleteProfile] = try await supabase
            .from("athlete_profiles")
            .select("*, highlight_videos(*)")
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
        sport: String,
        position: String,
        schoolName: String,
        schoolCity: String,
        schoolState: String,
        graduationYear: Int,
        stats: [String: AnyCodable] = [:]
    ) async throws {
        isLoading = true
        defer { isLoading = false }

        var statsJSON: [String: AnyJSON] = [:]
        for (key, val) in stats {
            switch val.value {
            case let d as Double: statsJSON[key] = .number(d)
            case let i as Int:    statsJSON[key] = .number(Double(i))
            default: break
            }
        }

        var body: [String: AnyJSON] = [
            "user_id":         .string(userId.uuidString),
            "first_name":      .string(firstName),
            "last_name":       .string(lastName),
            "sport":           .string(sport),
            "position":        .string(position),
            "school_name":     .string(schoolName),
            "school_city":     .string(schoolCity),
            "school_state":    .string(schoolState),
            "graduation_year": .number(Double(graduationYear)),
            "is_published":    .bool(false),
        ]
        if !statsJSON.isEmpty {
            body["stats"] = .object(statsJSON)
        }

        let created: AthleteProfile = try await supabase
            .from("athlete_profiles")
            .insert(body)
            .select("*, highlight_videos(*)")
            .single()
            .execute()
            .value

        profile = created
    }

    // MARK: - Update Profile

    func updateProfile(_ updates: [String: AnyJSON]) async throws {
        guard let profileId = profile?.id else { throw ScoutSwipeError.profileNotFound }

        isLoading = true
        defer { isLoading = false }

        let updated: AthleteProfile = try await supabase
            .from("athlete_profiles")
            .update(updates)
            .eq("id", value: profileId.uuidString)
            .select("*, highlight_videos(*)")
            .single()
            .execute()
            .value

        profile = updated
    }

    // MARK: - Update Physical Stats

    func updatePhysical(heightInches: Int?, weightLbs: Int?) async throws {
        var updates: [String: AnyJSON] = [:]
        if let h = heightInches { updates["height_inches"] = .number(Double(h)) }
        if let w = weightLbs    { updates["weight_lbs"]    = .number(Double(w)) }
        try await updateProfile(updates)
    }

    // MARK: - Update Stats (sport-specific JSONB)

    func updateStats(_ stats: [String: AnyJSON]) async throws {
        try await updateProfile(["stats": .object(stats)])
    }

    // MARK: - Update Bio

    func updateBio(_ bio: String) async throws {
        try await updateProfile(["bio": .string(bio)])
    }

    // MARK: - Update Contact Info (social links)

    func updateContactInfo(_ contactInfo: [String: String]) async throws {
        var jsonObject: [String: AnyJSON] = [:]
        for (key, value) in contactInfo {
            jsonObject[key] = .string(value)
        }
        try await updateProfile(["contact_info": .object(jsonObject)])
    }

    // MARK: - Upload Profile Image

    func uploadProfileImage(userId: UUID, imageData: Data) async throws {
        let path = "\(userId.uuidString).jpg"
        _ = try await supabase.storage
            .from("avatars")
            .upload(path, data: imageData, options: .init(contentType: "image/jpeg", upsert: true))
        let publicURL = try supabase.storage
            .from("avatars")
            .getPublicURL(path: path)
        try await updateProfileImageURL(publicURL.absoluteString)
    }

    // MARK: - Update Profile Image URL

    func updateProfileImageURL(_ url: String) async throws {
        try await updateProfile(["profile_image_url": .string(url)])
    }

    // MARK: - Publish / Unpublish

    func setPublished(_ published: Bool) async throws {
        try await updateProfile(["is_published": .bool(published)])
    }

    // MARK: - Reorder Videos

    func reorderVideos(videos: [HighlightVideo], from: IndexSet, to: Int) async throws {
        var reordered = videos
        reordered.move(fromOffsets: from, toOffset: to)

        // Update sort_order for each video based on new position
        for (index, video) in reordered.enumerated() {
            try await supabase
                .from("highlight_videos")
                .update(["sort_order": index + 1])
                .eq("id", value: video.id.uuidString)
                .execute()
        }

        // Refresh local profile
        if let userId = profile?.userId {
            try await fetchProfile(userId: userId)
        }
    }

    // MARK: - Delete Video

    func deleteVideo(videoId: UUID) async throws {
        try await supabase
            .from("highlight_videos")
            .delete()
            .eq("id", value: videoId.uuidString)
            .execute()

        if let userId = profile?.userId {
            try await fetchProfile(userId: userId)
        }
    }

    // MARK: - Set Preview Start Time

    func setPreviewStart(videoId: UUID, seconds: Int) async throws {
        try await supabase
            .from("highlight_videos")
            .update(["preview_start_seconds": seconds])
            .eq("id", value: videoId.uuidString)
            .execute()

        // Refresh local profile so the card preview updates
        if let userId = profile?.userId {
            try await fetchProfile(userId: userId)
        }
    }
}
