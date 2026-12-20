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
    var style: MealPhotoStyle = .original

    func artwork(maxPixels: Int, originalOnly: Bool) -> MealPhotoArtwork? {
        guard let photo = MealPhoto.thumbnail(at: original, maxPixels: maxPixels) else { return nil }
        if !originalOnly, let vessel, let cgImage = photo.cgImage {
            let maskURL = original.deletingLastPathComponent().appending(path: Self.maskFilename)
            if let source = CGImageSourceCreateWithURL(maskURL as CFURL, nil),
               let mask = CGImageSourceCreateImageAtIndex(source, 0, nil),
               let foreground = MealPhotoProcessing.foreground(of: cgImage, mask: mask, tracesOutline: vessel == .plate) {
                return MealPhotoArtwork(image: UIImage(cgImage: foreground.image), vessel: vessel, framed: true,
                                        foregroundOutline: foreground.outline)
            }
        }
        return MealPhotoArtwork(image: photo, vessel: nil, framed: framed, style: originalOnly ? .original : style)
    }
}

struct MealPhotoView: View {
    let asset: MealPhotoAsset
    let maxPixels: Int
    var originalOnly = false
    var showsAtFullHeight = false
    var onCloth = false
    var outlinesOriginal = false
    var clipsPlatedToCircle = false
    var homeSize = false

    private struct Load: Equatable {
        let asset: MealPhotoAsset
        let maxPixels: Int
        let originalOnly: Bool

        var cacheKey: NSString {
            let vessel = asset.vessel?.rawValue ?? "none"
            return "\(maxPixels):\(originalOnly):\(asset.framed):\(asset.style.rawValue):\(vessel):\(asset.original.absoluteString)" as NSString
        }
    }

    private final class CachedArtwork {
        let value: MealPhotoArtwork

        init(_ value: MealPhotoArtwork) { self.value = value }
    }

    // Regrouping tablecloths can re-create views for meal photos already on screen.
    @MainActor private static let cache: NSCache<NSString, CachedArtwork> = {
        let cache = NSCache<NSString, CachedArtwork>()
        cache.totalCostLimit = 32 * 1_024 * 1_024
        cache.countLimit = 64
        return cache
    }()

    @State private var loaded: (load: Load, artwork: MealPhotoArtwork)?

    var body: some View {
        let load = Load(asset: asset, maxPixels: maxPixels, originalOnly: originalOnly)
        let key = load.cacheKey
        let artwork = loaded?.load == load ? loaded?.artwork : Self.cache.object(forKey: key)?.value
        Group {
            if showsAtFullHeight {
                display(artwork).aspectRatio(detailAspectRatio(for: artwork), contentMode: .fit)
            } else {
                display(artwork)
            }
        }
        .accessibilityHidden(true)
        .task(id: load) {
            if let cached = Self.cache.object(forKey: key) {
                loaded = (load, cached.value)
                return
            }
            let result = await Task.detached(priority: .userInitiated) {
                load.asset.artwork(maxPixels: load.maxPixels, originalOnly: load.originalOnly)
            }.value
            guard let result, !Task.isCancelled else { return }
            let cost = result.image.cgImage.map { $0.bytesPerRow * $0.height } ?? 0
            Self.cache.setObject(CachedArtwork(result), forKey: key, cost: cost)
            loaded = (load, result)
        }
    }

    private func detailAspectRatio(for artwork: MealPhotoArtwork?) -> CGFloat {
        guard let artwork, artwork.vessel == nil, artwork.image.size.height > 0 else { return 1.35 }
        return max(0.78, min(1.60, artwork.image.size.width / artwork.image.size.height))
    }

    @ViewBuilder
    private func display(_ artwork: MealPhotoArtwork?) -> some View {
        if let artwork {
            if onCloth {
                if clipsPlatedToCircle, artwork.vessel != nil {
                    artwork.onTablecloth().clipShape(Circle())
                } else {
                    artwork.onTablecloth(outlinesOriginal: outlinesOriginal, homeSize: homeSize)
                }
            } else { artwork }
        } else {
            Palette.blush.overlay {
                Image(systemName: "photo").foregroundStyle(Palette.muted)
            }
        }
    }
}

struct MealPhotoPager<Plated: View, Original: View>: View {
    @Binding var showsOriginal: Bool
    let suggestion: MealPhotoStyle
    let aspectRatio: CGFloat
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ViewBuilder let plated: () -> Plated
    @ViewBuilder let original: () -> Original

    var body: some View {
        VStack(spacing: 0) {
            TabView(selection: $showsOriginal) {
                plated().tag(false)
                original().tag(true)
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .aspectRatio(aspectRatio, contentMode: .fit)
            .clipShape(.rect(cornerRadius: 14))
            .accessibilityIdentifier("meal-photo-pager")

            HStack(spacing: 0) {
                ForEach([suggestion, .original], id: \.self) { option in
                    let selected = showsOriginal == (option == .original)
                    Button {
                        withAnimation(reduceMotion ? nil : .easeOut(duration: 0.18)) { showsOriginal = option == .original }
                    } label: {
                        Capsule()
                            .fill(Palette.journalInk.opacity(selected ? 1 : 0.30))
                            .frame(width: selected ? 16 : 7, height: 7)
                            .frame(width: 44, height: 44)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(AppLanguage.current.text(option.title))
                    .accessibilityAddTraits(selected ? .isSelected : [])
                    .accessibilityIdentifier("photo-page-\(option.rawValue)")
                }
            }
        }
    }
}

struct MealPhotoArtwork: View {
    let image: UIImage
    let vessel: MealVessel?
    let framed: Bool
    var foregroundOutline: [CGSize] = []
    var surface = Palette.surface
    var frameColor = Palette.line
    var overhead = false
    var style: MealPhotoStyle = .original

    var hasTreatment: Bool { vessel != nil || style == .paper || style == .porcelain }

    @ViewBuilder
    func onTablecloth(outlinesOriginal: Bool = false, homeSize: Bool = false) -> some View {
        if style == .paper || style == .porcelain {
            JournalPhotoFinish(image: image, style: style, homeSize: homeSize)
        } else if vessel == nil {
            Image(uiImage: image).resizable().scaledToFit()
                .clipShape(.rect(cornerRadius: 8))
                .overlay {
                    if outlinesOriginal {
                        RoundedRectangle(cornerRadius: 8).strokeBorder(frameColor, lineWidth: 1)
                    }
                }
        } else {
            MealPhotoArtwork(image: image, vessel: vessel, framed: framed, foregroundOutline: foregroundOutline,
                             surface: .clear, frameColor: frameColor, overhead: true)
        }
    }

    var body: some View {
        GeometryReader { geometry in
            let size = geometry.size
            let unit = min(size.width, size.height)
            let photo = Image(uiImage: image).resizable()
            if let vessel, unit > 0, image.size.width > 0, image.size.height > 0 {
                let serving = MealServingLayout(vessel: vessel, photo: image.size, outline: foregroundOutline,
                                                canvas: size, overhead: overhead)
                ZStack {
                    surface
                    dish(vessel, size: serving.dishSize, unit: unit)
                        .offset(y: serving.dishCenterY)
                    photo
                        .frame(width: serving.photoSize.width, height: serving.photoSize.height)
                        .shadow(color: .black.opacity(0.18), radius: unit * 0.015, y: unit * 0.010)
                        .offset(y: serving.photoCenterY)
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
    private func dish(_ vessel: MealVessel, size: CGSize, unit: CGFloat) -> some View {
        switch vessel {
        case .plate:
            Ellipse()
                .fill(Color(rgb: 0xFAF1E4))
                .overlay { Ellipse().strokeBorder(Color(rgb: 0xB56545), lineWidth: unit * 0.025) }
                .overlay { Ellipse().strokeBorder(Color(rgb: 0xD5A488), lineWidth: max(1, unit * 0.006)).padding(unit * 0.065) }
                .frame(width: size.width, height: size.height)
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
                    .frame(height: size.width * MealServingLayout.bowlOpeningRatio)
            }
            .frame(width: size.width, height: size.height)
            .shadow(color: .black.opacity(0.14), radius: unit * 0.025, y: unit * 0.026)
        case .board:
            RoundedRectangle(cornerRadius: unit * 0.12)
                .fill(LinearGradient(colors: [Color(rgb: 0xF1D6A9), Color(rgb: 0xD5A06F)],
                                     startPoint: .top, endPoint: .bottom))
                .overlay {
                    RoundedRectangle(cornerRadius: unit * 0.12)
                        .strokeBorder(Color(rgb: 0xAD754E), lineWidth: unit * 0.014)
                }
                .frame(width: size.width, height: size.height)
                .shadow(color: .black.opacity(0.15), radius: unit * 0.032, y: unit * 0.027)
        case .coaster:
            Ellipse()
                .fill(Color(rgb: 0xCB976F))
                .overlay { Ellipse().strokeBorder(Color(rgb: 0x966049), lineWidth: unit * 0.016) }
                .overlay { Ellipse().strokeBorder(Color(rgb: 0xE5B791), lineWidth: max(1, unit * 0.006)).padding(unit * 0.05) }
                .frame(width: size.width, height: size.height)
                .shadow(color: .black.opacity(0.15), radius: unit * 0.025, y: unit * 0.017)
        }
    }
}

private struct MealServingLayout {
    static let bowlOpeningRatio: CGFloat = 0.38 / 0.78

    let dishSize: CGSize
    let dishCenterY: CGFloat
    let photoSize: CGSize
    let photoCenterY: CGFloat

    init(vessel: MealVessel, photo: CGSize, outline: [CGSize], canvas: CGSize, overhead: Bool) {
        let unit = min(canvas.width, canvas.height)
        switch vessel {
        case .plate:
            let plate = CGSize(width: unit * 0.98, height: unit * (overhead ? 0.98 : 0.70))
            let rimInset = unit * 0.075
            let projectedHeight = photo.height * (overhead ? 1 : 0.92)
            let relativeWidth = photo.width / (plate.width / 2 - rimInset)
            let relativeHeight = projectedHeight / (plate.height / 2 - rimInset)
            // Transparent corners leave more room for the food itself.
            let radius = outline.isEmpty ? hypot(relativeWidth / 2, relativeHeight / 2) : outline.reduce(CGFloat.zero) {
                max($0, hypot($1.width * relativeWidth, $1.height * relativeHeight))
            }
            let scale = 1 / radius
            dishSize = plate
            dishCenterY = overhead ? 0 : unit * 0.09
            photoSize = CGSize(width: photo.width * scale, height: projectedHeight * scale)
            photoCenterY = dishCenterY
        case .bowl:
            let bowl = CGSize(width: unit * 0.78, height: unit * 0.61)
            let openingHeight = bowl.width * Self.bowlOpeningRatio
            dishSize = bowl
            dishCenterY = unit * 0.09
            photoSize = Self.fit(photo, width: bowl.width * 0.86, height: bowl.height * 0.82)
            photoCenterY = dishCenterY + (openingHeight - bowl.height) / 2 + unit * 0.035
        case .board:
            let board = CGSize(width: min(unit * 1.17, canvas.width * 0.94), height: unit * 0.53)
            // Project a board whose unforeshortened top has a 3:2 aspect ratio.
            let projectedPhoto = CGSize(width: photo.width, height: photo.height * board.height / board.width * 1.5)
            dishSize = board
            dishCenterY = unit * 0.09
            photoSize = Self.fit(projectedPhoto, width: board.width - unit * 0.14, height: board.height - unit * 0.14)
            photoCenterY = dishCenterY
        case .coaster:
            let coaster = CGSize(width: unit * 0.53, height: unit * 0.22)
            dishSize = coaster
            dishCenterY = unit * 0.29
            photoSize = Self.fit(photo, width: coaster.width * 0.92, height: unit * 0.66)
            photoCenterY = dishCenterY - photoSize.height / 2
        }
    }

    private static func fit(_ photo: CGSize, width: CGFloat, height: CGFloat) -> CGSize {
        let scale = min(width / photo.width, height / photo.height)
        return CGSize(width: photo.width * scale, height: photo.height * scale)
    }
}
