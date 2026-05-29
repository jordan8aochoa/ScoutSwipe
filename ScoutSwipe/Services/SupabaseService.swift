import Foundation
import Supabase

// MARK: - SupabaseService
// Singleton wrapper around the Supabase Swift client.
// Configuration is read from Info.plist (populated by Config.xcconfig).

final class SupabaseService: Sendable {
    static let shared = SupabaseService()

    let client: SupabaseClient

    private init() {
        guard
            let urlString = Bundle.main.infoDictionary?["SUPABASE_URL"] as? String,
            let url = URL(string: urlString),
            let anonKey = Bundle.main.infoDictionary?["SUPABASE_ANON_KEY"] as? String
        else {
            fatalError("""
            SupabaseService: Missing SUPABASE_URL or SUPABASE_ANON_KEY in Info.plist.
            Add these keys via Config.xcconfig.
            """)
        }

        client = SupabaseClient(
            supabaseURL: url,
            supabaseKey: anonKey
        )
    }
}

// MARK: - Convenience accessors

extension SupabaseService {
    var auth: AuthClient { client.auth }
    var database: PostgrestClient { client.from("") }  // use client.from("table") directly

    func from(_ table: String) -> PostgrestQueryBuilder {
        client.from(table)
    }

    func functions() -> FunctionsClient {
        client.functions
    }
}

// MARK: - Error handling

enum ScoutSwipeError: LocalizedError {
    case notAuthenticated
    case profileNotFound
    case uploadFailed(String)
    case networkError(Error)
    case serverError(String)
    case permissionDenied

    var errorDescription: String? {
        switch self {
        case .notAuthenticated:      return "You must be signed in to continue."
        case .profileNotFound:       return "Profile not found."
        case .uploadFailed(let msg): return "Upload failed: \(msg)"
        case .networkError(let e):   return "Network error: \(e.localizedDescription)"
        case .serverError(let msg):  return "Server error: \(msg)"
        case .permissionDenied:      return "You don't have permission to do that."
        }
    }
}
