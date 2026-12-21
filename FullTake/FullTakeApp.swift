import SwiftUI

@main
struct FullTakeApp: App {
    @State private var store: MealStore
    @State private var settings = AppSettings()
    @Environment(\.scenePhase) private var scenePhase

    init() {
        #if DEBUG
        if let fixture = TestLaunch.makeStore() {
            MealActivityCoordinator.testStore = fixture
            _store = State(initialValue: fixture)
            return
        }
        #endif
        _store = State(initialValue: MealStore.application)
    }

    var body: some Scene {
        WindowGroup {
            HistoryView(store: store, settings: settings)
                .tint(Palette.accent)
                .preferredColorScheme(settings.appearance.colorScheme)
                .environment(\.locale, settings.language.locale)
                .environment(\.satietyArtwork, settings.artwork)
                .environment(\.journalHaptics, settings.haptics)
                .task { await settings.observePurchases() }
                .onChange(of: scenePhase) { _, phase in
                    if phase == .active {
                        settings.refreshIcon()
                        Task { await settings.refreshEntitlement() }
                    } else if phase == .background {
                        MealActivityCoordinator.refreshNewIslandIfNeeded()
                    }
                }
                .task { await Task.detached(priority: .utility) { ShareImage.discardExpired() }.value }
        }
    }
}
