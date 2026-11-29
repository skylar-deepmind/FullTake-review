import SwiftUI
import UIKit

struct ShareImage: Identifiable {
    let fileURL: URL
    var id: URL { fileURL }
    private static let cache = URL.temporaryDirectory.appending(path: "MealShares", directoryHint: .isDirectory)

    @MainActor
    static func prepare(meal: Meal, original: URL, artwork: MealPhotoAsset? = nil,
                        in directory: URL = cache) throws -> Self {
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
                                        meal: meal, fullness: fullness)
                try image.write(to: file, options: .atomic)
            } else if original.pathExtension == MealPhotoFormat.heic.filenameSuffix {
                guard let photo = MealPhoto.thumbnail(at: original, maxPixels: MealPhotoProcessing.storedMaxPixels),
                      let data = photo.jpegData(compressionQuality: 0.96) else {
                    throw CocoaError(.fileReadCorruptFile)
                }
                try data.write(to: file, options: .atomic)
            } else {
                try files.copyItem(at: original, to: file)
            }
            return Self(fileURL: file)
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
    private static func compose(photo: UIImage, plated: MealPhotoArtwork?, meal: Meal, fullness: Fullness) throws -> Data {
        let width: CGFloat = 1080
        let inset: CGFloat = 40
        let photoWidth = width - 2 * inset
        let photoHeight = plated != nil ? photoWidth / 1.35 : min(1350, photoWidth * photo.size.height / photo.size.width)
        let footerHeight: CGFloat = 244
        let height = inset + photoHeight + footerHeight
        let canvas = VStack(spacing: 0) {
            Group {
                if let plated { plated }
                else { Image(uiImage: photo).resizable().scaledToFit() }
            }
            .frame(width: photoWidth, height: photoHeight)
            .clipShape(.rect(cornerRadius: 24))
            HStack {
                HStack(spacing: 24) {
                    Image(systemName: meal.kind.symbol)
                        .font(.system(size: 52, weight: .medium))
                        .foregroundStyle(Color(rgb: 0xA13C24))
                    Text(meal.shareDateLabel)
                        .font(.system(size: 52, weight: .medium, design: .monospaced))
                        .foregroundStyle(Color(rgb: 0x34241D))
                }
                Spacer()
                CatArt(fullness: fullness)
                    .frame(width: 270, height: 216)
            }
            .padding(.horizontal, 14)
            .frame(width: photoWidth, height: footerHeight)
        }
        .padding(.top, inset)
        .frame(width: width, height: height)
        .background(Color(rgb: 0xFCF6EC))
        .environment(\.colorScheme, .light)
        .environment(\.dynamicTypeSize, .large)
        let renderer = ImageRenderer(content: canvas)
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
