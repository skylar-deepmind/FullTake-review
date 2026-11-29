import SwiftUI

@main
struct FullTakeApp: App {
    @State private var store: MealStore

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
            HistoryView(store: store)
                .tint(Palette.accent)
                .task { await Task.detached(priority: .utility) { ShareImage.discardExpired() }.value }
        }
    }
}
