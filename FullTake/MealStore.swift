import Foundation
import Observation

@MainActor
@Observable
final class MealStore {
    static let application = MealStore(root: defaultDirectory)

    struct Deletion {
        let meal: Meal
        fileprivate let directory: URL
    }

    private(set) var meals: [Meal] = []
    private(set) var loadFailed = false
    let root: URL

    private let files = FileManager.default
    @ObservationIgnored private var retainedDeletions: Set<String> = []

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
                    if !retainedDeletions.contains(name) { try? files.removeItem(at: directory) }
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
    func add(_ photo: CapturedPhoto, prepared: PreparedMealPhoto? = nil) throws -> Meal {
        try add(original: prepared?.original ?? photo.jpeg, format: prepared?.format, cutout: prepared?.cutout,
                capturedAt: photo.date, timeZone: photo.timeZone, photoStyle: .plated)
    }

    func add(_ photo: PreparedMealPhoto, capturedAt: Date, timeZone: TimeZone,
             photoStyle: MealPhotoStyle = .plated) throws -> Meal {
        try add(original: photo.original, format: photo.format, cutout: photo.cutout,
                capturedAt: capturedAt, timeZone: timeZone, photoStyle: photoStyle)
    }

    private func add(original: Data, format: MealPhotoFormat?, cutout: PreparedMealPhoto.Cutout?,
                     capturedAt: Date, timeZone: TimeZone, photoStyle: MealPhotoStyle) throws -> Meal {
        try requireLoaded()
        let id = UUID()
        let staging = root.appending(path: ".capture-\(id)", directoryHint: .isDirectory)
        try files.createDirectory(at: staging, withIntermediateDirectories: false)
        defer { try? files.removeItem(at: staging) }
        try original.write(to: staging.appending(path: (format ?? .jpeg).filename), options: .atomic)
        var vessel: MealVessel?
        if let cutout {
            do {
                try cutout.mask.write(to: staging.appending(path: MealPhotoAsset.maskFilename), options: .atomic)
                vessel = cutout.vessel
            } catch {
                // The complete photo can still be saved if the optional mask can't be written.
            }
        }
        let meal = Meal(id: id, capturedAt: capturedAt, captureTimeZone: timeZone,
                        photoFormat: format, vessel: vessel, photoStyle: photoStyle)
        try write(meal, in: staging)
        try files.moveItem(at: staging, to: directory(for: meal))
        meals.append(meal)
        meals.sort(by: Self.isOlder)
        return meal
    }

    func recordFullness(_ fullness: Fullness, for id: Meal.ID) throws {
        try persistFullness(fullness, for: id, onlyIfPending: true)
    }

    func updateFullness(_ fullness: Fullness, for id: Meal.ID) throws {
        try persistFullness(fullness, for: id, onlyIfPending: false)
    }

    func updatePhotoStyle(_ style: MealPhotoStyle, for id: Meal.ID) throws {
        try requireLoaded()
        guard let index = meals.firstIndex(where: { $0.id == id }) else {
            throw CocoaError(.fileNoSuchFile)
        }
        var meal = meals[index]
        guard meal.photoStyle != style else { return }
        if style == .plated, !hasPlatedPhoto(for: meal) { throw CocoaError(.fileNoSuchFile) }
        meal.prefersOriginalPhoto = style == .original ? true : nil
        try write(meal, in: directory(for: meal))
        meals[index] = meal
    }

    private func persistFullness(_ fullness: Fullness, for id: Meal.ID, onlyIfPending: Bool) throws {
        try requireLoaded()
        guard let index = meals.firstIndex(where: { $0.id == id }) else {
            throw CocoaError(.fileNoSuchFile)
        }
        var meal = meals[index]
        guard meal.fullness != fullness, !onlyIfPending || meal.fullness == nil else { return }
        meal.fullness = fullness
        try write(meal, in: directory(for: meal))
        meals[index] = meal
    }

    func delete(_ id: Meal.ID) throws {
        discard(try deleteForUndo(id))
    }

    func deleteForUndo(_ id: Meal.ID) throws -> Deletion {
        try requireLoaded()
        guard let index = meals.firstIndex(where: { $0.id == id }) else {
            throw CocoaError(.fileNoSuchFile)
        }
        let meal = meals[index]
        let trash = root.appending(path: ".deleted-\(UUID())", directoryHint: .isDirectory)
        try files.moveItem(at: directory(for: meal), to: trash)
        retainedDeletions.insert(trash.lastPathComponent)
        meals.remove(at: index)
        return Deletion(meal: meal, directory: trash)
    }

    func restore(_ deletion: Deletion) throws {
        try requireLoaded()
        try files.moveItem(at: deletion.directory, to: directory(for: deletion.meal))
        retainedDeletions.remove(deletion.directory.lastPathComponent)
        meals.append(deletion.meal)
        meals.sort(by: Self.isOlder)
    }

    func discard(_ deletion: Deletion) {
        retainedDeletions.remove(deletion.directory.lastPathComponent)
        try? files.removeItem(at: deletion.directory)
    }

    func photoURL(for meal: Meal) -> URL {
        directory(for: meal).appending(path: (meal.photoFormat ?? .jpeg).filename)
    }

    func hasPlatedPhoto(for meal: Meal) -> Bool {
        meal.vessel != nil && files.fileExists(atPath: directory(for: meal).appending(path: MealPhotoAsset.maskFilename).path)
    }

    func photoAsset(for meal: Meal, style: MealPhotoStyle? = nil) -> MealPhotoAsset {
        let vessel = (style ?? meal.photoStyle) == .plated ? meal.vessel : nil
        return MealPhotoAsset(original: photoURL(for: meal), vessel: vessel, framed: meal.photoFormat != nil)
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
