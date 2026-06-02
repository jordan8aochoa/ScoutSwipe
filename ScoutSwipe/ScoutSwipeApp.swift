import SwiftUI
import ParadoxUI

@main
struct ScoutSwipeApp: App {
    @State private var appState = AppState.shared

    init() {
        // OneSignal — push notifications
        let oneSignalAppId = Bundle.main.object(forInfoDictionaryKey: "ONESIGNAL_APP_ID") as? String ?? ""
        NotificationService.initialize(appId: oneSignalAppId)

        // RevenueCat — in-app purchases
        let revenueCatKey = Bundle.main.object(forInfoDictionaryKey: "REVENUECAT_API_KEY") as? String ?? ""
        PurchaseService.initialize(apiKey: revenueCatKey, userId: nil)
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(appState)
                .paradoxTheme(ParadoxDefaultTheme())
                .task {
                    await appState.bootstrap()
                }
        }
    }
}

// MARK: - Root Router

struct RootView: View {
    @Environment(AppState.self) var appState

    var body: some View {
        switch appState.authStatus {
        case .unknown:
            LaunchView()

        case .unauthenticated:
            NavigationStack {
                AuthRootView()
            }

        case .onboarding:
            RoleSelectionView()

        case .authenticated:
            if appState.isAthlete {
                AthleteTabView()
            } else if appState.isScout {
                ScoutTabView()
            } else {
                RoleSelectionView()
            }
        }
    }
}

// MARK: - Launch Screen

struct LaunchView: View {
    @Environment(\.paradoxTheme) var theme

    var body: some View {
        ZStack {
            theme.color.background.primary
                .ignoresSafeArea()
            VStack(spacing: theme.spacing.lg) {
                Image(systemName: "figure.run.circle.fill")
                    .font(.system(size: 72))
                    .foregroundStyle(theme.color.accent.primary)
                Text("ScoutSwipe")
                    .paradoxText(theme.typography.titleLarge)
                    .foregroundStyle(theme.color.text.primary)
                ProgressView()
                    .tint(theme.color.accent.primary)
            }
        }
    }
}
