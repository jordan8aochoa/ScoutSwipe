import SwiftUI
import ParadoxUI

enum ScoutTab: String, Hashable, Sendable {
    case discover
    case saved
    case settings
}

struct ScoutTabView: View {
    @State private var selectedTab: ScoutTab = .discover

    var body: some View {
        ZStack(alignment: .bottom) {
            VStack(spacing: 0) {
                switch selectedTab {
                case .discover: SwipeFeedView()
                case .saved:    SavedAthletesView()
                case .settings: ScoutSettingsView()
                }
            }

            ParadoxTabBar(selection: $selectedTab, items: [
                .init(tag: .discover, systemImage: "rectangle.stack.fill", title: "Discover"),
                .init(tag: .saved,    systemImage: "star.fill",             title: "Saved"),
                .init(tag: .settings, systemImage: "gearshape.fill",        title: "Settings"),
            ])
        }
        .ignoresSafeArea(.keyboard)
    }
}
