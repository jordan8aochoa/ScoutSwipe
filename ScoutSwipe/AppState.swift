import Foundation
import SwiftUI

enum AuthStatus: Sendable {
    case unknown          // Checking session on launch
    case unauthenticated  // No session
    case authenticated    // Session exists, user loaded
    case onboarding       // Auth done but role not set yet
}

@MainActor
@Observable
final class AppState {
    static let shared = AppState()

    var authStatus: AuthStatus = .unknown

    private let authService = AuthService.shared

    private init() {}

    var currentUser: AppUser? { authService.currentUser }

    var userRole: UserRole? { currentUser?.role }

    var isAthlete: Bool { userRole == .athlete }
    var isScout:   Bool { userRole == .scout   }

    var athleteHasSubscription: Bool { currentUser?.hasActiveSubscription ?? false }

    // MARK: - Bootstrap

    func bootstrap() async {
        await authService.restoreSession()

        if authService.currentUser != nil {
            authStatus = .authenticated
        } else {
            authStatus = .unauthenticated
        }
    }

    // MARK: - Auth Actions

    func signOut() async {
        try? await authService.signOut()
        authStatus = .unauthenticated
    }

    func completeOnboarding() {
        authStatus = .authenticated
    }

    func refreshUser() async {
        await authService.restoreSession()
    }
}
