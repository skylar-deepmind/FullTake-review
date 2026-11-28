import ImageIO
import SwiftUI
import UIKit

enum MealPhoto {
    static func thumbnail(at url: URL, maxPixels: Int) -> UIImage? {
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
              let image = CGImageSourceCreateThumbnailAtIndex(source, 0, [
                kCGImageSourceCreateThumbnailFromImageAlways: true,
                kCGImageSourceCreateThumbnailWithTransform: true,
                kCGImageSourceShouldCacheImmediately: true,
                kCGImageSourceThumbnailMaxPixelSize: maxPixels
              ] as CFDictionary) else { return nil }
        return UIImage(cgImage: image)
    }
}

struct MealPhotoView: View {
    let url: URL
    let maxPixels: Int
    @State private var image: UIImage?

    var body: some View {
        GeometryReader { geometry in
            if let image {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
                    .frame(width: geometry.size.width, height: geometry.size.height)
                    .clipped()
            } else {
                Palette.blush.overlay {
                    Image(systemName: "photo").foregroundStyle(Palette.muted)
                }
            }
        }
        .accessibilityHidden(true)
        .task(id: url) {
            let thumbnail = await Task.detached(priority: .userInitiated) {
                MealPhoto.thumbnail(at: url, maxPixels: maxPixels)
            }.value
            if !Task.isCancelled { image = thumbnail }
        }
    }
}
