import SwiftUI

@main
struct FullTakeApp: App {
    @State private var store: MealStore

    init() {
        #if DEBUG
        if let fixture = TestLaunch.makeStore() {
            _store = State(initialValue: fixture)
            return
        }
        #endif
        _store = State(initialValue: MealStore(root: MealStore.defaultDirectory))
    }

    var body: some Scene {
        WindowGroup {
            HistoryView(store: store)
                .tint(Palette.accent)
        }
    }
}
