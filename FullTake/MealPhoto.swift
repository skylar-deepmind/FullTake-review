import ImageIO
import SwiftUI
import UIKit

enum MealPhoto {
    static func thumbnail(at url: URL, maxPixels: Int) -> UIImage? {
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
              let image = MealPhotoProcessing.downsample(source, maxPixels: maxPixels) else { return nil }
        return UIImage(cgImage: image)
    }
}

struct MealPhotoAsset: Hashable, Sendable {
    static let maskFilename = "mask.png"

    let original: URL
    let vessel: MealVessel?
    let framed: Bool

    func artwork(maxPixels: Int, originalOnly: Bool) -> MealPhotoArtwork? {
        guard let photo = MealPhoto.thumbnail(at: original, maxPixels: maxPixels) else { return nil }
        if !originalOnly, let vessel, let cgImage = photo.cgImage {
            let maskURL = original.deletingLastPathComponent().appending(path: Self.maskFilename)
            if let source = CGImageSourceCreateWithURL(maskURL as CFURL, nil),
               let mask = CGImageSourceCreateImageAtIndex(source, 0, nil),
               let foreground = MealPhotoProcessing.foreground(of: cgImage, mask: mask) {
                return MealPhotoArtwork(image: UIImage(cgImage: foreground), vessel: vessel, framed: true)
            }
        }
        return MealPhotoArtwork(image: photo, vessel: nil, framed: framed)
    }
}

struct MealPhotoView: View {
    let asset: MealPhotoAsset
    let maxPixels: Int
    var originalOnly = false
    var showsAtFullHeight = false

    private struct Load: Equatable {
        let asset: MealPhotoAsset
        let maxPixels: Int
        let originalOnly: Bool
    }

    @State private var artwork: MealPhotoArtwork?

    var body: some View {
        let load = Load(asset: asset, maxPixels: maxPixels, originalOnly: originalOnly)
        Group {
            if showsAtFullHeight {
                display.aspectRatio(detailAspectRatio, contentMode: .fit)
            } else {
                display
            }
        }
        .accessibilityHidden(true)
        .task(id: load) {
            let result = await Task.detached(priority: .userInitiated) {
                load.asset.artwork(maxPixels: load.maxPixels, originalOnly: load.originalOnly)
            }.value
            if !Task.isCancelled { artwork = result }
        }
    }

    private var detailAspectRatio: CGFloat {
        guard let artwork, artwork.vessel == nil, artwork.image.size.height > 0 else { return 1.35 }
        return max(0.78, min(1.60, artwork.image.size.width / artwork.image.size.height))
    }

    @ViewBuilder
    private var display: some View {
        if let artwork {
            artwork
        } else {
            Palette.blush.overlay {
                Image(systemName: "photo").foregroundStyle(Palette.muted)
            }
        }
    }
}

struct MealPhotoArtwork: View {
    let image: UIImage
    let vessel: MealVessel?
    let framed: Bool
    var surface = Palette.surface
    var frameColor = Palette.line

    var body: some View {
        GeometryReader { geometry in
            let size = geometry.size
            let unit = min(size.width, size.height)
            let photo = Image(uiImage: image).resizable()
            if let vessel {
                ZStack {
                    surface
                    dish(vessel, unit: unit)
                        .offset(y: unit * 0.09)
                    photo
                        .scaledToFit()
                        .frame(width: min(size.width * 0.76, unit * 1.03), height: unit * 0.72)
                        .shadow(color: .black.opacity(0.20), radius: unit * 0.024, y: unit * 0.017)
                        .offset(y: -unit * 0.045)
                }
            } else if framed {
                ZStack {
                    surface
                    photo.scaledToFit()
                        .clipShape(.rect(cornerRadius: unit * 0.045))
                        .padding(max(3, unit * 0.046))
                }
                .overlay { RoundedRectangle(cornerRadius: unit * 0.09).strokeBorder(frameColor, lineWidth: 1) }
            } else {
                photo.scaledToFill()
                    .frame(width: size.width, height: size.height)
                    .clipped()
            }
        }
    }

    @ViewBuilder
    private func dish(_ vessel: MealVessel, unit: CGFloat) -> some View {
        switch vessel {
        case .plate:
            Ellipse()
                .fill(Color(rgb: 0xFAF1E4))
                .overlay { Ellipse().strokeBorder(Color(rgb: 0xB56545), lineWidth: unit * 0.025) }
                .overlay { Ellipse().strokeBorder(Color(rgb: 0xD5A488), lineWidth: max(1, unit * 0.006)).padding(unit * 0.065) }
                .frame(width: unit * 0.98, height: unit * 0.57)
                .shadow(color: .black.opacity(0.13), radius: unit * 0.03, y: unit * 0.024)
        case .bowl:
            ZStack(alignment: .top) {
                UnevenRoundedRectangle(bottomLeadingRadius: unit * 0.24, bottomTrailingRadius: unit * 0.24)
                    .fill(LinearGradient(colors: [Color(rgb: 0x738F8A), Color(rgb: 0x365A56)],
                                         startPoint: .top, endPoint: .bottom))
                    .padding(.horizontal, unit * 0.04)
                    .padding(.top, unit * 0.11)
                Ellipse()
                    .fill(Color(rgb: 0xE8F0E9))
                    .overlay { Ellipse().strokeBorder(Color(rgb: 0x6A8B83), lineWidth: unit * 0.024) }
                    .frame(height: unit * 0.38)
            }
            .frame(width: unit * 0.78, height: unit * 0.61)
            .shadow(color: .black.opacity(0.14), radius: unit * 0.025, y: unit * 0.026)
        case .board:
            RoundedRectangle(cornerRadius: unit * 0.12)
                .fill(LinearGradient(colors: [Color(rgb: 0xF1D6A9), Color(rgb: 0xD5A06F)],
                                     startPoint: .top, endPoint: .bottom))
                .overlay {
                    RoundedRectangle(cornerRadius: unit * 0.12)
                        .strokeBorder(Color(rgb: 0xAD754E), lineWidth: unit * 0.014)
                }
                .frame(width: unit * 1.17, height: unit * 0.53)
                .shadow(color: .black.opacity(0.15), radius: unit * 0.032, y: unit * 0.027)
        case .coaster:
            Ellipse()
                .fill(Color(rgb: 0xCB976F))
                .overlay { Ellipse().strokeBorder(Color(rgb: 0x966049), lineWidth: unit * 0.016) }
                .overlay { Ellipse().strokeBorder(Color(rgb: 0xE5B791), lineWidth: max(1, unit * 0.006)).padding(unit * 0.05) }
                .frame(width: unit * 0.53, height: unit * 0.22)
                .offset(y: unit * 0.20)
                .shadow(color: .black.opacity(0.15), radius: unit * 0.025, y: unit * 0.017)
        }
    }
}
