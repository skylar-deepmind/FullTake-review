import SwiftUI

struct CatArt: View {
    let fullness: Fullness

    var body: some View {
        Image(decorative: asset)
            .resizable()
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

// The ordinal identifies each copy of a cat, including the copies beyond either
// edge. Only the appearance wraps. Every surviving view moves by one slot.
struct FullnessTrack: View {
    enum Style {
        case screen
        case liveActivity
    }

    static let animation = Animation.easeOut(duration: 0.28)

    let position: Int
    let style: Style
    var drag: CGFloat = 0
    var showsNeighbors = true

    var body: some View {
        GeometryReader { bounds in
            let width = bounds.size.width
            let pitch = style == .liveActivity ? width / 3 : max(1, (width - 96) / 2)
            let displacement = min(pitch, max(-pitch, drag))

            ZStack {
                ForEach((position - 2)...(position + 2), id: \.self) { ordinal in
                    let relative = CGFloat(ordinal - position) + displacement / pitch
                    let focus = max(0, 1 - abs(relative))
                    let fullness = Fullness.atCarouselPosition(ordinal)
                    let size = artworkSize(for: fullness, focus: focus)
                    let baseline = bounds.size.height - (style == .screen ? 4 + (1 - focus) * 6 : 6)

                    CatArt(fullness: fullness)
                        .frame(width: size.width, height: size.height)
                        .position(x: width / 2 + relative * pitch, y: baseline - size.height / 2)
                        .opacity(opacity(focus: focus))
                        .transition(.identity)
                }
            }
        }
        .clipped()
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func artworkSize(for fullness: Fullness, focus: CGFloat) -> CGSize {
        if style == .screen {
            return CGSize(width: 88 + 84 * focus, height: 57 + 55 * focus)
        }

        let index = fullness.carouselIndex
        let centered = [CGSize(width: 50, height: 58), CGSize(width: 47, height: 57), CGSize(width: 68, height: 33)][index]
        let side = [CGSize(width: 38, height: 46), CGSize(width: 37, height: 45), CGSize(width: 54, height: 26)][index]
        return CGSize(
            width: side.width + (centered.width - side.width) * focus,
            height: side.height + (centered.height - side.height) * focus
        )
    }

    private func opacity(focus: CGFloat) -> Double {
        let edge = showsNeighbors ? (style == .liveActivity ? 0.6 : 0.44) : 0
        return edge + (1 - edge) * Double(focus)
    }
}
