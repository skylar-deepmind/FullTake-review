import Foundation
import Observation

@MainActor
@Observable
final class MealStore {
    static let application = MealStore(root: defaultDirectory)

    private(set) var meals: [Meal] = []
    private(set) var loadFailed = false
    let root: URL

    private let files = FileManager.default

    init(root: URL) {
        self.root = root
        reload()
    }

    static var defaultDirectory: URL {
        URL.applicationSupportDirectory.appending(path: "Meals", directoryHint: .isDirectory)
    }

    func reload() {
        do {
            try files.createDirectory(at: root, withIntermediateDirectories: true)
            let directories = try files.contentsOfDirectory(at: root, includingPropertiesForKeys: nil)
            meals = try directories.compactMap { directory in
                let name = directory.lastPathComponent
                if [".capture-", ".deleted-"].contains(where: { name.hasPrefix($0) }) {
                    try? files.removeItem(at: directory)
                    return nil
                }
                guard let id = UUID(uuidString: name) else { return nil }
                let data = try Data(contentsOf: metadataURL(in: directory))
                let meal = try JSONDecoder().decode(Meal.self, from: data)
                guard meal.id == id, files.fileExists(atPath: photoURL(for: meal).path) else {
                    throw CocoaError(.fileReadCorruptFile)
                }
                return meal
            }.sorted(by: Self.isOlder)
            loadFailed = false
        } catch {
            loadFailed = true
        }
    }

    @discardableResult
    func add(_ photo: CapturedPhoto) throws -> Meal {
        try requireLoaded()
        let meal = Meal(capturedAt: photo.date, captureTimeZone: photo.timeZone)
        let staging = root.appending(path: ".capture-\(meal.id)", directoryHint: .isDirectory)
        try files.createDirectory(at: staging, withIntermediateDirectories: false)
        defer { try? files.removeItem(at: staging) }
        try photo.jpeg.write(to: staging.appending(path: "photo.jpg"), options: .atomic)
        try write(meal, in: staging)
        try files.moveItem(at: staging, to: directory(for: meal))
        meals.append(meal)
        meals.sort(by: Self.isOlder)
        return meal
    }

    func update(_ id: Meal.ID, fullness: Fullness, kind: MealKind? = nil) throws {
        try requireLoaded()
        guard let index = meals.firstIndex(where: { $0.id == id }) else {
            throw CocoaError(.fileNoSuchFile)
        }
        var meal = meals[index]
        meal.fullness = fullness
        if let kind { meal.kind = kind }
        try write(meal, in: directory(for: meal))
        meals[index] = meal
    }

    func delete(_ id: Meal.ID) throws {
        try requireLoaded()
        guard let index = meals.firstIndex(where: { $0.id == id }) else {
            throw CocoaError(.fileNoSuchFile)
        }
        let meal = meals[index]
        let trash = root.appending(path: ".deleted-\(UUID())", directoryHint: .isDirectory)
        try files.moveItem(at: directory(for: meal), to: trash)
        meals.remove(at: index)
        try? files.removeItem(at: trash)
    }

    func photoURL(for meal: Meal) -> URL {
        directory(for: meal).appending(path: "photo.jpg")
    }

    private func requireLoaded() throws {
        if loadFailed { throw CocoaError(.fileReadUnknown) }
    }

    private func directory(for meal: Meal) -> URL {
        root.appending(path: meal.id.uuidString, directoryHint: .isDirectory)
    }

    private func metadataURL(in directory: URL) -> URL {
        directory.appending(path: "meal.json")
    }

    private func write(_ meal: Meal, in directory: URL) throws {
        try JSONEncoder().encode(meal).write(to: metadataURL(in: directory), options: .atomic)
    }

    nonisolated private static func isOlder(_ lhs: Meal, _ rhs: Meal) -> Bool {
        if lhs.capturedAt == rhs.capturedAt { return lhs.id.uuidString < rhs.id.uuidString }
        return lhs.capturedAt < rhs.capturedAt
    }
}
