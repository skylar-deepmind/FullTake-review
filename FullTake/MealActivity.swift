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

        var position: Int { carouselPosition ?? fullness.carouselIndex }

        mutating func shift(_ direction: Fullness.Direction) {
            let next = position + direction.rawValue
            carouselPosition = next
            fullness = .atCarouselPosition(next)
        }

        mutating func select(_ option: Fullness) {
            guard option != fullness else { return }
            shift(fullness.adjacent(.next) == option ? .next : .previous)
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
    private static var handling: Set<String> = []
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
            _ = try Activity.request(
                attributes: attributes,
                content: ActivityContent(state: MealActivityAttributes.ContentState(), staleDate: nil)
            )
            Task {
                for activity in prior {
                    await activity.end(nil, dismissalPolicy: .immediate)
                }
            }
        } catch {
            logger.error("Unable to start meal activity: \(String(describing: error), privacy: .public)")
        }
    }

    static func end(for id: UUID) async {
        for activity in Activity<MealActivityAttributes>.activities where activity.attributes.mealID == id {
            await activity.end(nil, dismissalPolicy: .immediate)
        }
    }

    static func shift(_ direction: Fullness.Direction, in id: String) async {
        guard let activity = active(id), handling.insert(id).inserted else { return }
        defer { handling.remove(id) }
        var state = activity.content.state
        state.shift(direction)
        await activity.update(ActivityContent(state: state, staleDate: nil))
    }

    static func save(_ fullness: Fullness, in id: String) async throws {
        guard let activity = active(id), handling.insert(id).inserted else { return }
        defer { handling.remove(id) }
        let store = storage(for: activity.attributes)
        let mealID = activity.attributes.mealID
        guard let meal = store.meals.first(where: { $0.id == mealID }), meal.fullness == nil else {
            await activity.end(nil, dismissalPolicy: .immediate)
            return
        }

        try store.recordFullness(fullness, for: mealID)
        var state = activity.content.state
        state.select(fullness)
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

    init() {}

    init(activityID: String, direction: Fullness.Direction) {
        self.activityID = activityID
        self.step = direction.rawValue
    }

    func perform() async throws -> some IntentResult {
        if let direction = Fullness.Direction(rawValue: step) {
            await MealActivityCoordinator.shift(direction, in: activityID)
        }
        return .result()
    }
}

struct SaveMealCatIntent: LiveActivityIntent {
    static let title: LocalizedStringResource = "保存饱腹感"
    static let openAppWhenRun = false

    @Parameter(title: "活动") var activityID: String
    @Parameter(title: "饱腹感") var option: String

    init() {}

    init(activityID: String, fullness: Fullness) {
        self.activityID = activityID
        self.option = fullness.rawValue
    }

    func perform() async throws -> some IntentResult {
        if let fullness = Fullness(rawValue: option) {
            try await MealActivityCoordinator.save(fullness, in: activityID)
        }
        return .result()
    }
}
