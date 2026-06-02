import Foundation

struct AthleteProfile: Codable, Identifiable, Sendable, Hashable {
    let id: UUID
    let userId: UUID
    var firstName: String
    var lastName: String
    var sport: String
    var position: String
    var schoolName: String
    var schoolCity: String
    var schoolState: String        // 2-letter state code
    var graduationYear: Int
    var heightInches: Int?
    var weightLbs: Int?
    var stats: [String: AnyCodable]
    var profileImageURL: String?
    var bio: String?
    var isPublished: Bool
    var isPriority: Bool
    var saveCount: Int
    var contactInfo: [String: String]?
    let createdAt: Date
    var updatedAt: Date

    // Joined from highlight_videos table (optional, fetched in feed)
    var highlightVideos: [HighlightVideo]?

    // Set locally after fetching swipe_actions — not stored on athlete_profiles
    var note: String?
    var isTopPriority: Bool = false

    var fullName: String { "\(firstName) \(lastName)" }

    var heightDisplay: String? {
        guard let h = heightInches else { return nil }
        return "\(h / 12)'\(h % 12)\""
    }

    var weightDisplay: String? {
        guard let w = weightLbs else { return nil }
        return "\(w) lbs"
    }

    var fortyTime: Double? {
        guard let v = stats["forty_time"] else { return nil }
        switch v.value {
        case let d as Double: return d
        case let i as Int:    return Double(i)
        default:              return nil
        }
    }

    // Initials for avatar fallback
    var initials: String {
        let f = firstName.prefix(1).uppercased()
        let l = lastName.prefix(1).uppercased()
        return "\(f)\(l)"
    }

    enum CodingKeys: String, CodingKey {
        case id
        case userId = "user_id"
        case firstName = "first_name"
        case lastName = "last_name"
        case sport
        case position
        case schoolName = "school_name"
        case schoolCity = "school_city"
        case schoolState = "school_state"
        case graduationYear = "graduation_year"
        case heightInches = "height_inches"
        case weightLbs = "weight_lbs"
        case stats
        case profileImageURL = "profile_image_url"
        case bio
        case isPublished = "is_published"
        case isPriority = "is_priority"
        case saveCount = "save_count"
        case contactInfo = "contact_info"
        case createdAt = "created_at"
        case updatedAt = "updated_at"
        case highlightVideos = "highlight_videos"
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        userId = try container.decode(UUID.self, forKey: .userId)
        firstName = try container.decode(String.self, forKey: .firstName)
        lastName = try container.decode(String.self, forKey: .lastName)
        sport = try container.decode(String.self, forKey: .sport)
        position = try container.decode(String.self, forKey: .position)
        schoolName = try container.decode(String.self, forKey: .schoolName)
        schoolCity = try container.decode(String.self, forKey: .schoolCity)
        schoolState = try container.decode(String.self, forKey: .schoolState)
        graduationYear = try container.decode(Int.self, forKey: .graduationYear)
        heightInches = try container.decodeIfPresent(Int.self, forKey: .heightInches)
        weightLbs = try container.decodeIfPresent(Int.self, forKey: .weightLbs)
        stats = try container.decodeIfPresent([String: AnyCodable].self, forKey: .stats) ?? [:]
        profileImageURL = try container.decodeIfPresent(String.self, forKey: .profileImageURL)
        bio = try container.decodeIfPresent(String.self, forKey: .bio)
        isPublished = try container.decodeIfPresent(Bool.self, forKey: .isPublished) ?? false
        isPriority = try container.decodeIfPresent(Bool.self, forKey: .isPriority) ?? false
        saveCount = try container.decodeIfPresent(Int.self, forKey: .saveCount) ?? 0
        contactInfo = try container.decodeIfPresent([String: String].self, forKey: .contactInfo)
        createdAt = try container.decodeIfPresent(Date.self, forKey: .createdAt) ?? Date()
        updatedAt = try container.decodeIfPresent(Date.self, forKey: .updatedAt) ?? createdAt
        highlightVideos = try container.decodeIfPresent([HighlightVideo].self, forKey: .highlightVideos)
    }
}

// Flexible JSON value wrapper for `stats: JSONB`
struct AnyCodable: Codable, Sendable, Hashable {
    let value: any Sendable

    init(_ value: any Sendable) { self.value = value }

    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        switch value {
        case let v as Int:    try container.encode(v)
        case let v as Double: try container.encode(v)
        case let v as String: try container.encode(v)
        case let v as Bool:   try container.encode(v)
        default:              try container.encodeNil()
        }
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if let v = try? container.decode(Int.self)    { value = v; return }
        if let v = try? container.decode(Double.self) { value = v; return }
        if let v = try? container.decode(String.self) { value = v; return }
        if let v = try? container.decode(Bool.self)   { value = v; return }
        value = ""
    }

    static func == (lhs: AnyCodable, rhs: AnyCodable) -> Bool {
        switch (lhs.value, rhs.value) {
        case (let l as Int, let r as Int):       return l == r
        case (let l as Double, let r as Double): return l == r
        case (let l as String, let r as String): return l == r
        case (let l as Bool, let r as Bool):     return l == r
        default: return false
        }
    }

    func hash(into hasher: inout Hasher) {
        switch value {
        case let v as Int:    hasher.combine(v)
        case let v as Double: hasher.combine(v)
        case let v as String: hasher.combine(v)
        case let v as Bool:   hasher.combine(v)
        default: break
        }
    }

    var displayString: String {
        switch value {
        case let v as Int:    return "\(v)"
        case let v as Double: return String(format: "%.1f", v)
        case let v as String: return v
        case let v as Bool:   return v ? "Yes" : "No"
        default: return ""
        }
    }
}

// MARK: - Badge System

struct AthleteBadge: Sendable {
    let name: String
    let color: String   // SF Symbol color name for ParadoxBadge
    let level: Int

    static func from(saveCount: Int) -> AthleteBadge? {
        switch saveCount {
        case 450...: return AthleteBadge(name: "Blue Chip",      color: "purple", level: 5)
        case 350...: return AthleteBadge(name: "Top Recruit",    color: "red",    level: 4)
        case 250...: return AthleteBadge(name: "Elite Prospect", color: "yellow", level: 3)
        case 150...: return AthleteBadge(name: "Hot Prospect",   color: "gray",   level: 2)
        case 50...:  return AthleteBadge(name: "Rising Star",    color: "brown",  level: 1)
        default:     return nil
        }
    }
}

extension AthleteProfile {
    var badge: AthleteBadge? { AthleteBadge.from(saveCount: saveCount) }
}

// MARK: - Football Positions

let footballPositions: [String] = ["QB", "RB", "WR", "TE", "OL", "DL", "LB", "DB", "CB", "S", "K", "P"]
