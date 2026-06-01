import Foundation
import UserNotifications

// ─────────────────────────────────────────────────────────────────────────────
// NotificationService
//
// XCODE SETUP REQUIRED (one-time, ~10 min):
//
// 1. Add OneSignal Swift Package:
//    File → Add Package Dependencies →
//    URL: https://github.com/OneSignal/OneSignal-iOS-SDK
//    Version: Up to Next Major from 5.0.0
//
// 2. Enable Push Notifications capability:
//    Select ScoutSwipe target → Signing & Capabilities →
//    + Capability → Push Notifications
//
// 3. Enable Background Modes:
//    Same screen → + Capability → Background Modes →
//    Check "Remote notifications"
//
// 4. Get your OneSignal App ID from:
//    onesignal.com → your app → Settings → Keys & IDs
//    Paste it into Config.xcconfig as ONESIGNAL_APP_ID
//
// 5. Uncomment the OneSignal lines below (marked with // ◀︎ UNCOMMENT)
// ─────────────────────────────────────────────────────────────────────────────

// import OneSignalFramework  // ◀︎ UNCOMMENT after adding the package

@MainActor
final class NotificationService {
    static let shared = NotificationService()
    private init() {}

    // MARK: - App Launch Init
    // Call this from ScoutSwipeApp before the window opens.

    static func initialize(appId: String) {
        // OneSignal.initialize(appId, withLaunchOptions: nil)  // ◀︎ UNCOMMENT
        // OneSignal.Notifications.requestPermission({ _ in }, fallbackToSettings: true)  // ◀︎ UNCOMMENT
    }

    // MARK: - User Lifecycle
    // Links this device to the signed-in user so OneSignal knows who to notify.

    func login(userId: String) {
        // OneSignal.login(userId)  // ◀︎ UNCOMMENT
    }

    func logout() {
        // OneSignal.logout()  // ◀︎ UNCOMMENT
    }

    // MARK: - Permission Request
    // Call this for athletes after they complete onboarding.
    // Returns true if the user granted permission.

    @discardableResult
    func requestPermission() async -> Bool {
        let center = UNUserNotificationCenter.current()
        let current = await center.notificationSettings()
        guard current.authorizationStatus == .notDetermined else {
            return current.authorizationStatus == .authorized
        }
        do {
            return try await center.requestAuthorization(options: [.alert, .sound, .badge])
        } catch {
            return false
        }
    }
}
