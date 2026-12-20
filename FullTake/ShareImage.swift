import SwiftUI
import UIKit

struct ShareImage: Identifiable {
    let fileURL: URL
    let mealID: Meal.ID
    var id: URL { fileURL }
    private static let cache = URL.temporaryDirectory.appending(path: "MealShares", directoryHint: .isDirectory)
    private enum PreparationError: Error { case fullnessRequired }

    @MainActor
    static func prepare(meal: Meal, original: URL, artwork: MealPhotoAsset? = nil,
                        in directory: URL = cache, satietyArtwork: [Fullness: UIImage] = [:]) throws -> Self {
        guard let fullness = meal.fullness else { throw PreparationError.fullnessRequired }
        let files = FileManager.default
        let folder = directory.appending(path: "FullTake-\(UUID())", directoryHint: .isDirectory)
        try files.createDirectory(at: folder, withIntermediateDirectories: true)
        let file = folder.appending(path: "FullTake-\(meal.shareDateLabel).jpg")
        do {
            let preview = artwork?.artwork(maxPixels: 1280, originalOnly: false)
            guard let photo = preview?.image ?? MealPhoto.thumbnail(at: original, maxPixels: 1280) else {
                throw CocoaError(.fileReadCorruptFile)
            }
            let image = try compose(photo: photo, artwork: preview?.hasTreatment == true ? preview : nil,
                                    meal: meal, fullness: fullness, satietyArtwork: satietyArtwork)
            try image.write(to: file, options: .atomic)
            return Self(fileURL: file, mealID: meal.id)
        } catch {
            try? files.removeItem(at: folder)
            throw error
        }
    }

    func discard() {
        try? FileManager.default.removeItem(at: fileURL.deletingLastPathComponent())
    }

    static func discardExpired() {
        let files = FileManager.default
        let keys: Set<URLResourceKey> = [.contentModificationDateKey]
        let folders = try? files.contentsOfDirectory(at: cache, includingPropertiesForKeys: Array(keys))
        let expiry = Date.now.addingTimeInterval(-86_400)
        for folder in folders ?? [] {
            if let date = try? folder.resourceValues(forKeys: keys).contentModificationDate, date < expiry {
                try? files.removeItem(at: folder)
            }
        }
    }

    @MainActor
    private static func compose(photo: UIImage, artwork: MealPhotoArtwork?, meal: Meal, fullness: Fullness,
                                satietyArtwork: [Fullness: UIImage]) throws -> Data {
        let date = meal.monthAndDayLabel
        let canvas = ZStack(alignment: .topLeading) {
            JournalCloth(kind: meal.kind, tiled: true)
            Group {
                if let artwork {
                    artwork.onTablecloth()
                } else {
                    Image(uiImage: photo).resizable().scaledToFit()
                        .clipShape(.rect(cornerRadius: 10))
                }
            }
            .frame(width: 208, height: 208)
            .position(x: 124, y: 187)
            CatArt(fullness: fullness)
                .frame(width: 88, height: 109)
                .position(x: 277, y: 213)
            Text(date)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(Color(rgb: 0x2D2823))
                .frame(width: 85, height: 28)
                .background(Color(rgb: 0xFFFAF2), in: RoundedRectangle(cornerRadius: 9))
                .position(x: 285.5, y: 32)
        }
        .frame(width: 346, height: 350)
        .background(Color(rgb: 0xFAF6ED))
        .environment(\.colorScheme, .light)
        .environment(\.satietyArtwork, satietyArtwork)
        .environment(\.dynamicTypeSize, .large)
        let renderer = ImageRenderer(content: canvas)
        renderer.scale = 3
        renderer.isOpaque = true
        guard let data = renderer.uiImage?.jpegData(compressionQuality: 0.93) else {
            throw CocoaError(.fileWriteUnknown)
        }
        return data
    }
}

struct SystemShareSheet: UIViewControllerRepresentable {
    let item: ShareImage

    func makeUIViewController(context: Context) -> UIActivityViewController {
        let controller = UIActivityViewController(activityItems: [item.fileURL], applicationActivities: nil)
        controller.excludedActivityTypes = [.saveToCameraRoll]
        controller.completionWithItemsHandler = { [item] _, _, _, _ in item.discard() }
        return controller
    }

    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}
