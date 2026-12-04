import SwiftUI
import UIKit

struct ShareImage: Identifiable {
    let fileURL: URL
    let pendingCloth: MealKind?
    var id: URL { fileURL }
    private static let cache = URL.temporaryDirectory.appending(path: "MealShares", directoryHint: .isDirectory)

    @MainActor
    static func prepare(meal: Meal, original: URL, artwork: MealPhotoAsset? = nil,
                        in directory: URL = cache, satietyArtwork: [Fullness: UIImage] = [:]) throws -> Self {
        let files = FileManager.default
        let folder = directory.appending(path: "FullTake-\(UUID())", directoryHint: .isDirectory)
        try files.createDirectory(at: folder, withIntermediateDirectories: true)
        let file = folder.appending(path: "FullTake-\(meal.shareDateLabel).jpg")
        do {
            if let fullness = meal.fullness {
                let preview = artwork?.artwork(maxPixels: 1280, originalOnly: false)
                guard let photo = preview?.image ?? MealPhoto.thumbnail(at: original, maxPixels: 1280) else {
                    throw CocoaError(.fileReadCorruptFile)
                }
                let image = try compose(photo: photo, plated: preview?.vessel == nil ? nil : preview,
                                        meal: meal, fullness: fullness, satietyArtwork: satietyArtwork)
                try image.write(to: file, options: .atomic)
            } else if original.pathExtension == MealPhotoFormat.heic.filenameSuffix {
                guard let photo = MealPhoto.thumbnail(at: original, maxPixels: 2560),
                      let data = photo.jpegData(compressionQuality: 0.96) else {
                    throw CocoaError(.fileReadCorruptFile)
                }
                try data.write(to: file, options: .atomic)
            } else {
                try files.copyItem(at: original, to: file)
            }
            return Self(fileURL: file, pendingCloth: meal.fullness == nil ? meal.kind : nil)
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
    private static func compose(photo: UIImage, plated: MealPhotoArtwork?, meal: Meal, fullness: Fullness,
                                satietyArtwork: [Fullness: UIImage]) throws -> Data {
        let date = meal.monthAndDayLabel
        let canvas = ZStack(alignment: .topLeading) {
            JournalCloth(kind: meal.kind, tiled: true)
            Group {
                if let plated {
                    plated.onTablecloth()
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
