import ActivityKit
import AppIntents
import Foundation
import UIKit
import os

struct MealActivityAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        var fullness: Fullness = .stillHungry
        var saved = false
        private var carouselPosition: Int?
        private var selectionRevision: Int?

        var position: Int { carouselPosition ?? fullness.carouselIndex }
        var revision: Int { selectionRevision ?? 0 }

        mutating func shift(_ direction: Fullness.Direction) {
            let next = position + direction.rawValue
            carouselPosition = next
            fullness = .atCarouselPosition(next)
            selectionRevision = revision + 1
        }

        func matchesSelection(_ option: Fullness, revision displayedRevision: Int) -> Bool {
            fullness == option && revision == displayedRevision
        }
    }

    let mealID: UUID
    let timeLabel: String
    let photo: Data?
    #if DEBUG
    var testStoreID: UUID?
    #endif

    var mealURL: URL? {
        URL(string: "fulltake://meal/\(mealID.uuidString)")
    }
}

@MainActor
enum MealActivityCoordinator {
    private static let logger = Logger(subsystem: "FullTake", category: "MealActivity")
    private static var newIslandID: String?
    private static var initialRefreshes: [String: Task<Void, Never>] = [:]
    private static var pendingSelections: [String: Task<Void, Never>] = [:]
    private static var saving: Set<String> = []
    #if DEBUG
    static weak var testStore: MealStore?
    #endif

    static func start(_ meal: Meal, in store: MealStore) {
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }

        let prior = Activity<MealActivityAttributes>.activities
        var attributes = MealActivityAttributes(
            mealID: meal.id, timeLabel: meal.timeLabel, photo: thumbnail(for: store.photoURL(for: meal))
        )
        #if DEBUG
        if store !== MealStore.application, store.root.lastPathComponent.hasPrefix("UITest-") {
            attributes.testStoreID = UUID(uuidString: String(store.root.lastPathComponent.dropFirst("UITest-".count)))
        }
        #endif

        do {
            let activity = try Activity.request(
                attributes: attributes,
                content: ActivityContent(state: MealActivityAttributes.ContentState(), staleDate: nil)
            )
            if #available(iOS 27.2, *) {
                newIslandID = activity.id
            }
            Task {
                for activity in prior {
                    await activity.end(nil, dismissalPolicy: .immediate)
                }
            }
        } catch {
            logger.error("Unable to start meal activity: \(String(describing: error), privacy: .public)")
        }
    }

    // On iOS 27.2 the first update can resize the compact island and close an
    // expanded one. Let the system settle its size once, as the app backgrounds.
    static func refreshNewIslandIfNeeded() {
        guard let id = newIslandID else { return }
        newIslandID = nil
        guard let activity = active(id), activity.content.state.revision == 0,
              pendingSelections[id] == nil, !saving.contains(id) else { return }

        let content = activity.content
        initialRefreshes[id] = Task {
            defer { initialRefreshes.removeValue(forKey: id) }
            await activity.update(content)
        }
    }

    static func end(for id: UUID) async {
        for activity in Activity<MealActivityAttributes>.activities where activity.attributes.mealID == id {
            await activity.end(nil, dismissalPolicy: .immediate)
        }
    }

    static func shift(_ direction: Fullness.Direction, in id: String, revision: Int) async {
        // A refresh must finish before a real change, without consuming the tap.
        if let refresh = initialRefreshes[id] { await refresh.value }
        if let pending = pendingSelections[id] {
            await pending.value
            return
        }
        guard let activity = active(id), activity.content.state.revision == revision,
              !saving.contains(id) else { return }
        var state = activity.content.state
        state.shift(direction)
        let content = ActivityContent(state: state, staleDate: nil)
        let pending = Task {
            #if DEBUG
            if activity.attributes.testStoreID != nil,
               ProcessInfo.processInfo.arguments.contains("--ui-test-delay-island-update") {
                try? await Task.sleep(for: .seconds(3))
            }
            #endif
            await activity.update(content)
        }
        pendingSelections[id] = pending
        defer { pendingSelections.removeValue(forKey: id) }
        await pending.value
    }

    static func save(_ fullness: Fullness, in id: String, revision: Int) async throws {
        if let refresh = initialRefreshes[id] { await refresh.value }
        if let pending = pendingSelections[id] {
            // Returning during the update can make WidgetKit re-render the old selection.
            await pending.value
            return
        }
        guard let activity = active(id), activity.content.state.matchesSelection(fullness, revision: revision),
              saving.insert(id).inserted else { return }
        defer { saving.remove(id) }
        let store = storage(for: activity.attributes)
        let mealID = activity.attributes.mealID
        guard let meal = store.meals.first(where: { $0.id == mealID }), meal.fullness == nil else {
            await activity.end(nil, dismissalPolicy: .immediate)
            return
        }

        try store.recordFullness(fullness, for: mealID)
        var state = activity.content.state
        state.saved = true
        let content = ActivityContent(state: state, staleDate: nil)
        await activity.update(content)
        try? await Task.sleep(for: .milliseconds(850))
        await activity.end(content, dismissalPolicy: .immediate)
    }

    private static func active(_ id: String) -> Activity<MealActivityAttributes>? {
        Activity<MealActivityAttributes>.activities.first {
            $0.id == id && !$0.content.state.saved && ($0.activityState == .active || $0.activityState == .stale)
        }
    }

    private static func storage(for attributes: MealActivityAttributes) -> MealStore {
        #if DEBUG
        if let id = attributes.testStoreID {
            let root = URL.temporaryDirectory.appending(path: "UITest-\(id.uuidString)", directoryHint: .isDirectory)
            if let testStore, testStore.root == root { return testStore }
            return MealStore(root: root)
        }
        #endif
        return MealStore.application
    }

    private static func thumbnail(for photo: URL) -> Data? {
        // ActivityKit caps attributes plus content state at 4 KB. Leave room for Base64 and metadata.
        for size in [112, 80, 52] {
            guard let image = MealPhoto.thumbnail(at: photo, maxPixels: size) else { return nil }
            for quality in [0.66, 0.45, 0.25] {
                if let data = image.jpegData(compressionQuality: quality), data.count <= 2_400 {
                    return data
                }
            }
        }
        return nil
    }
}

struct ShiftMealCatIntent: LiveActivityIntent {
    static let title: LocalizedStringResource = "切换饱腹感"
    static let openAppWhenRun = false

    @Parameter(title: "活动") var activityID: String
    @Parameter(title: "方向") var step: Int
    @Parameter(title: "画面版本", default: 0) var revision: Int

    init() {}

    init(activityID: String, direction: Fullness.Direction, revision: Int) {
        self.activityID = activityID
        self.step = direction.rawValue
        self.revision = revision
    }

    func perform() async throws -> some IntentResult {
        if let direction = Fullness.Direction(rawValue: step) {
            await MealActivityCoordinator.shift(direction, in: activityID, revision: revision)
        }
        return .result()
    }
}

struct SaveMealCatIntent: LiveActivityIntent {
    static let title: LocalizedStringResource = "保存饱腹感"
    static let openAppWhenRun = false

    @Parameter(title: "活动") var activityID: String
    @Parameter(title: "饱腹感") var option: String
    @Parameter(title: "画面版本", default: 0) var revision: Int

    init() {}

    init(activityID: String, fullness: Fullness, revision: Int) {
        self.activityID = activityID
        self.option = fullness.rawValue
        self.revision = revision
    }

    func perform() async throws -> some IntentResult {
        if let fullness = Fullness(rawValue: option) {
            try await MealActivityCoordinator.save(fullness, in: activityID, revision: revision)
        }
        return .result()
    }
}
