import SwiftUI

private struct SatietyArtworkKey: EnvironmentKey {
    static let defaultValue: [Fullness: UIImage] = [:]
}

extension EnvironmentValues {
    var satietyArtwork: [Fullness: UIImage] {
        get { self[SatietyArtworkKey.self] }
        set { self[SatietyArtworkKey.self] = newValue }
    }
}

struct CatArt: View {
    let fullness: Fullness
    @Environment(\.satietyArtwork) private var artwork

    var body: some View {
        Group {
            if let image = artwork[fullness] { Image(uiImage: image).resizable() }
            else { Image(decorative: asset).resizable() }
        }
            .scaledToFit()
            .accessibilityHidden(true)
    }

    private var asset: String {
        switch fullness {
        case .stillHungry: "CatStillHungry"
        case .justRight: "CatJustRight"
        case .tooFull: "CatTooFull"
        }
    }
}

struct JournalCatArt: View {
    let fullness: Fullness
    let width: CGFloat
    @Environment(\.satietyArtwork) private var artwork

    var body: some View {
        // The reclining cat needs more width to match the visible area of the upright poses.
        let isUprightDefault = artwork[fullness] == nil && fullness != .tooFull
        CatArt(fullness: fullness)
            .frame(width: width * (isUprightDefault ? 0.60 : 1), height: width * 0.90)
            .frame(width: width)
    }
}

enum ExpandedIslandCats {
    static let horizontalOffset: CGFloat = 18
    static let verticalOffset: CGFloat = -6
    static let scale: CGFloat = 1.12
    static let pitch: CGFloat = 78
    static let height: CGFloat = 88
    static let baselineOffset: CGFloat = 28 + verticalOffset
    static let widestNeighbor: CGFloat = 54

    static func centerX(in width: CGFloat) -> CGFloat {
        // The system already insets the expanded content from the island's edge.
        width - 132 + horizontalOffset
    }

    static func photoWidth(in width: CGFloat) -> CGFloat {
        let leftCatEdge = centerX(in: width) - pitch - widestNeighbor * scale / 2
        return min(128, max(0, leftCatEdge - 14))
    }
}

// The ordinal identifies each copy of a cat, including the copies beyond either
// edge. Only the appearance wraps. Every surviving view moves by one slot.
struct FullnessTrack: View, Animatable {
    enum Style {
        case screen
        case journalPicker
        case liveActivity
        case expandedIsland
    }

    private var position: CGFloat
    let style: Style
    var drag: CGFloat
    var showsNeighbors: Bool

    init(position: Int, style: Style, drag: CGFloat = 0, showsNeighbors: Bool = true) {
        self.position = CGFloat(position)
        self.style = style
        self.drag = drag
        self.showsNeighbors = showsNeighbors
    }

    var animatableData: AnimatablePair<CGFloat, CGFloat> {
        get { AnimatablePair(position, drag) }
        set { (position, drag) = (newValue.first, newValue.second) }
    }

    var body: some View {
        GeometryReader { bounds in
            let width = bounds.size.width
            let pitch = pitch(in: width)
            let center = position - min(pitch, max(-pitch, drag)) / pitch
            let ordinalCenter = Int(center.rounded())
            let centerX = style == .expandedIsland ? ExpandedIslandCats.centerX(in: width) : width / 2

            ZStack {
                ForEach((ordinalCenter - 2)...(ordinalCenter + 2), id: \.self) { ordinal in
                    let relative = CGFloat(ordinal) - center
                    let focus = max(0, 1 - abs(relative))
                    let fullness = Fullness.atCarouselPosition(ordinal)
                    let x = centerX + relative * pitch
                    let isOutsideIsland = style == .expandedIsland && abs(relative) >= 2

                    Group {
                        if style == .journalPicker {
                            JournalCatArt(fullness: fullness, width: pitch * (0.88 + 0.28 * focus))
                                .position(x: x, y: bounds.size.height / 2)
                        } else {
                            let size = artworkSize(for: fullness, focus: focus)
                            let baseline = baseline(in: bounds.size.height, focus: focus)
                            CatArt(fullness: fullness)
                                .frame(width: size.width, height: size.height)
                                .position(x: x, y: baseline - size.height / 2)
                        }
                    }
                    .opacity(isOutsideIsland ? 0 : opacity(focus: focus))
                    .transition(.identity)
                }
            }
        }
        .clipped()
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func pitch(in width: CGFloat) -> CGFloat {
        switch style {
        case .screen: max(1, (width - 96) / 2)
        case .journalPicker, .liveActivity: width / 3
        case .expandedIsland: ExpandedIslandCats.pitch
        }
    }

    private func baseline(in height: CGFloat, focus: CGFloat) -> CGFloat {
        switch style {
        case .screen: height - 4 - (1 - focus) * 6
        case .journalPicker, .liveActivity: height - 6
        case .expandedIsland: height / 2 + ExpandedIslandCats.baselineOffset
        }
    }

    private func artworkSize(for fullness: Fullness, focus: CGFloat) -> CGSize {
        if style == .screen {
            return CGSize(width: 88 + 84 * focus, height: 57 + 111 * focus)
        }

        let index = fullness.carouselIndex
        let centered = [CGSize(width: 50, height: 58), CGSize(width: 47, height: 57), CGSize(width: 68, height: 33)][index]
        let side = [CGSize(width: 38, height: 46), CGSize(width: 37, height: 45), CGSize(width: ExpandedIslandCats.widestNeighbor, height: 26)][index]
        let scale = style == .expandedIsland ? ExpandedIslandCats.scale : 1
        return CGSize(
            width: (side.width + (centered.width - side.width) * focus) * scale,
            height: (side.height + (centered.height - side.height) * focus) * scale
        )
    }

    private func opacity(focus: CGFloat) -> Double {
        let edge = showsNeighbors ? (style == .screen ? 0.44 : 0.6) : 0
        return edge + (1 - edge) * Double(focus)
    }
}
