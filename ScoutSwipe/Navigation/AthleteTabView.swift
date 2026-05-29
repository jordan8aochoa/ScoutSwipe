import SwiftUI
import ParadoxUI

enum AthleteTab: String, Hashable, Sendable {
    case profile
    case discover
    case engagement
    case settings
}

struct AthleteTabView: View {
    @State private var selectedTab: AthleteTab = .profile

    var body: some View {
        ZStack(alignment: .bottom) {
            VStack(spacing: 0) {
                switch selectedTab {
                case .profile:    AthleteHomeView()
                case .discover:   AthleteDiscoverView()
                case .engagement: EngagementView()
                case .settings:   AthleteSettingsView()
                }
            }

            ParadoxTabBar(selection: $selectedTab, items: [
                .init(tag: .profile,    systemImage: "person.fill",         title: "Profile"),
                .init(tag: .discover,   systemImage: "flame.fill",          title: "Discover"),
                .init(tag: .engagement, systemImage: "chart.bar.fill",       title: "Activity"),
                .init(tag: .settings,   systemImage: "gearshape.fill",       title: "Settings"),
            ])
        }
        .ignoresSafeArea(.keyboard)
    }
}
