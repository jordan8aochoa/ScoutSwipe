import Foundation

struct AthleteProfile: Codable, Identifiable, Sendable, Hashable {
    let id: UUID
    let userId: UUID
    var firstName: String
    var lastName: String
    var sport: String
    var position: String
    var schoolName: String
    var schoolState: String        // 2-letter state code
    var graduationYear: Int
    var heightInches: Int?
    var weightLbs: Int?
    var stats: [String: AnyCodable]
    var profileImageURL: String?
    var bio: String?
    var isPublished: Bool
    var contactInfo: [String: String]?
    let createdAt: Date
    var updatedAt: Date

    // Joined from highlight_videos table (optional, fetched in feed)
    var highlightVideos: [HighlightVideo]?

    var fullName: String { "\(firstName) \(lastName)" }

    var heightDisplay: String? {
        guard let h = heightInches else { return nil }
        return "\(h / 12)'\(h % 12)\""
    }

    var weightDisplay: String? {
        guard let w = weightLbs else { return nil }
        return "\(w) lbs"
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
        case schoolState = "school_state"
        case graduationYear = "graduation_year"
        case heightInches = "height_inches"
        case weightLbs = "weight_lbs"
        case stats
        case profileImageURL = "profile_image_url"
        case bio
        case isPublished = "is_published"
        case contactInfo = "contact_info"
        case createdAt = "created_at"
        case updatedAt = "updated_at"
        case highlightVideos = "highlight_videos"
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

// MARK: - Common Sports

enum Sport: String, CaseIterable, Sendable {
    case football = "football"
    case basketball = "basketball"
    case baseball = "baseball"
    case softball = "softball"
    case soccer = "soccer"
    case lacrosse = "lacrosse"
    case volleyball = "volleyball"
    case wrestling = "wrestling"
    case trackField = "track_field"
    case swimming = "swimming"
    case tennis = "tennis"
    case golf = "golf"

    var displayName: String {
        switch self {
        case .football:    return "Football"
        case .basketball:  return "Basketball"
        case .baseball:    return "Baseball"
        case .softball:    return "Softball"
        case .soccer:      return "Soccer"
        case .lacrosse:    return "Lacrosse"
        case .volleyball:  return "Volleyball"
        case .wrestling:   return "Wrestling"
        case .trackField:  return "Track & Field"
        case .swimming:    return "Swimming"
        case .tennis:      return "Tennis"
        case .golf:        return "Golf"
        }
    }

    var positions: [String] {
        switch self {
        case .football:   return ["QB", "RB", "WR", "TE", "OL", "DL", "LB", "DB", "CB", "S", "K", "P"]
        case .basketball: return ["PG", "SG", "SF", "PF", "C"]
        case .baseball:   return ["P", "C", "1B", "2B", "3B", "SS", "LF", "CF", "RF", "DH", "UTL"]
        case .softball:   return ["P", "C", "1B", "2B", "3B", "SS", "LF", "CF", "RF", "DP", "UTL"]
        case .soccer:     return ["GK", "CB", "LB", "RB", "CDM", "CM", "CAM", "LW", "RW", "ST"]
        case .lacrosse:   return ["A", "M", "D", "LSM", "FOGO", "G"]
        case .volleyball: return ["S", "OH", "MB", "OPP", "L", "DS"]
        case .wrestling:  return ["125", "133", "141", "149", "157", "165", "174", "184", "197", "285"]
        case .trackField: return ["100m", "200m", "400m", "800m", "1500m", "5000m", "10000m", "HJ", "LJ", "TJ", "PV", "SP", "DT", "HT", "JT", "Decathlon", "Heptathlon", "Relay"]
        case .swimming:   return ["Free", "Back", "Breast", "Fly", "IM", "Relay"]
        case .tennis:     return ["Singles", "Doubles"]
        case .golf:       return ["Individual"]
        }
    }
}
