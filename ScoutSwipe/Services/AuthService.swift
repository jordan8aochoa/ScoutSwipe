import Foundation
import Supabase

@MainActor
@Observable
final class AuthService {
    static let shared = AuthService()

    var currentUser: AppUser?
    var isLoading = false
    var error: String?

    private let supabase = SupabaseService.shared.client

    private init() {}

    // MARK: - Session Restore

    func restoreSession() async {
        do {
            let session = try await supabase.auth.session
            await fetchAppUser(userId: session.user.id)
        } catch {
            // No active session — user needs to sign in
            currentUser = nil
        }
    }

    // MARK: - Sign Up

    func signUp(email: String, password: String) async throws {
        isLoading = true
        defer { isLoading = false }

        let response = try await supabase.auth.signUp(
            email: email,
            password: password
        )

        // User row is created in the `users` table after role selection
        // Store the user id in auth session
        _ = response.user
    }

    // MARK: - Create User Record (after role selection)

    func createUserRecord(userId: UUID, email: String, role: UserRole) async throws {
        let record: [String: AnyJSON] = [
            "id": .string(userId.uuidString),
            "email": .string(email),
            "role": .string(role.rawValue),
        ]
        try await supabase.from("users").insert(record).execute()
        await fetchAppUser(userId: userId)
    }

    // MARK: - Sign In

    func signIn(email: String, password: String) async throws {
        isLoading = true
        defer { isLoading = false }

        let session = try await supabase.auth.signIn(
            email: email,
            password: password
        )
        await fetchAppUser(userId: session.user.id)
    }

    // MARK: - Sign Out

    func signOut() async throws {
        try await supabase.auth.signOut()
        currentUser = nil
    }

    // MARK: - Current Auth User ID

    var currentUserId: UUID? {
        // Access synchronously from cached session
        // For async access, use supabase.auth.session
        currentUser?.id
    }

    // MARK: - Private

    private func fetchAppUser(userId: UUID) async {
        do {
            let user: AppUser = try await supabase
                .from("users")
                .select()
                .eq("id", value: userId.uuidString)
                .single()
                .execute()
                .value
            currentUser = user
        } catch {
            currentUser = nil
        }
    }
}
