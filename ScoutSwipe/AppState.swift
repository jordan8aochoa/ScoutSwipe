import Foundation
import SwiftUI

enum AuthStatus: Sendable {
    case unknown          // Checking session on launch
    case unauthenticated  // No session
    case onboarding       // Auth done but role not set yet
    case authenticated    // Fully active — role set (app is free)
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
    var athleteHasSubscription: Bool { currentUser?.hasActiveSubscription == true }

    // MARK: - Bootstrap

    func bootstrap() async {
        await authService.restoreSession()

        if let user = authService.currentUser {
            NotificationService.shared.login(userId: user.id.uuidString)
            PurchaseService.shared.login(userId: user.id.uuidString)
            authStatus = .authenticated
            if user.role == .athlete {
                await NotificationService.shared.requestPermission()
            }
        } else {
            authStatus = .unauthenticated
        }
    }

    // MARK: - Auth Actions

    func signOut() async {
        NotificationService.shared.logout()
        PurchaseService.shared.logout()
        try? await authService.signOut()
        authStatus = .unauthenticated
    }

    func completeOnboarding() {
        authStatus = .authenticated
    }

    func refreshUser() async {
        await authService.refreshCurrentUser()
    }
}
