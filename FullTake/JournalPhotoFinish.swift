import SwiftUI
import UIKit

/// A 300-point design space shared by review, journal, follow-up and export.
struct JournalPhotoFinish: View {
    let image: UIImage
    let style: MealPhotoStyle
    let homeSize: Bool

    // Balance the deeper bottom border against the tape on the 300-point canvas.
    private static let landscapeLift: CGFloat = 3

    static func journalScale(style: MealPhotoStyle, aspect: CGFloat) -> CGFloat {
        switch style {
        case .porcelain: return 1.18
        case .paper:
            guard aspect > 1 else { return 1.09 }
            // Near-square prints need room for the bottom corner after a four-degree rotation.
            let height = (241 / aspect + 34) * cos(CGFloat.pi / 45) + 257 * sin(CGFloat.pi / 45) - 2 * landscapeLift
            let available = (142 - 12) * 300 / (382 * 0.31)
            return min(1.43, available / height)
        default: return 1
        }
    }

    var body: some View {
        Canvas { context, size in
            let scale = min(size.width, size.height) / 300
            context.translateBy(x: size.width / 2, y: size.height / 2)
            context.scaleBy(x: scale, y: scale)
            if style == .paper {
                drawPrint(in: &context)
            } else {
                drawBowl(in: &context)
            }
        }
        .scaleEffect(homeSize ? Self.journalScale(style: style, aspect: image.size.width / image.size.height) : 1)
    }

    private func drawPrint(in context: inout GraphicsContext) {
        let scale = 241 / max(image.size.width, image.size.height)
        let width = image.size.width * scale
        let height = image.size.height * scale
        let photo = CGRect(x: -width / 2, y: -height / 2, width: width, height: height)
        let paper = Path(roundedRect: CGRect(x: photo.minX - 8, y: photo.minY - 8,
                                             width: width + 16, height: height + 25), cornerRadius: 2)
        if homeSize && width > height {
            context.translateBy(x: 0, y: -Self.landscapeLift)
        }
        context.rotate(by: .degrees(-4))
        var sheet = context
        sheet.addFilter(.shadow(color: .black.opacity(0.33), radius: 4, x: 1, y: 5))
        sheet.fill(paper, with: .color(Color(rgb: 0xFFFBED)))
        context.stroke(paper, with: .color(Color(rgb: 0xE8DCC7)), lineWidth: 0.7)
        context.draw(Image(uiImage: image), in: photo)

        context.translateBy(x: -6, y: photo.minY - 6)
        context.rotate(by: .degrees(7))
        context.scaleBy(x: 0.92, y: 0.92)
        context.opacity = 0.91
        context.drawLayer { tape in
            var edge = Path()
            edge.move(to: CGPoint(x: -46, y: -11))
            for i in 0...6 {
                edge.addLine(to: CGPoint(x: i.isMultiple(of: 2) ? 46 : 43, y: -11 + CGFloat(i) * 22 / 6))
            }
            for i in 0...6 {
                edge.addLine(to: CGPoint(x: i.isMultiple(of: 2) ? -46 : -43, y: 11 - CGFloat(i) * 22 / 6))
            }
            edge.closeSubpath()
            tape.clip(to: edge)
            tape.fill(edge, with: .color(Color(rgb: 0xECA965)))
            let cream = GraphicsContext.Shading.color(Color(rgb: 0xFFFFE2).opacity(0.44))
            for x in stride(from: -44, through: 36, by: 10) {
                tape.fill(Path(CGRect(x: x, y: -11, width: 5, height: 22)), with: cream)
            }
            for y in [-8, 2] {
                tape.fill(Path(CGRect(x: -46, y: y, width: 92, height: 5)), with: cream)
            }
        }
    }

    private func drawBowl(in context: inout GraphicsContext) {
        func circle(_ radius: CGFloat) -> Path {
            Path(ellipseIn: CGRect(x: -radius, y: -radius, width: 2 * radius, height: 2 * radius))
        }
        let blue = GraphicsContext.Shading.color(Color(rgb: 0x305675))
        var base = context
        base.translateBy(x: 0, y: 3)
        base.addFilter(.shadow(color: .black.opacity(0.32), radius: 4, x: 1, y: 4))
        base.fill(circle(128), with: .color(Color(rgb: 0xAB9574)))
        context.fill(circle(128), with: .linearGradient(
            Gradient(colors: [Color(rgb: 0xFFFEF8), Color(rgb: 0xFCF5DF), Color(rgb: 0xE7D7BA), Color(rgb: 0xFFFBE9)]),
            startPoint: CGPoint(x: -50, y: -128), endPoint: CGPoint(x: 50, y: 128)))
        context.stroke(circle(124), with: blue, lineWidth: 1.7)
        context.stroke(circle(116), with: blue, lineWidth: 1.8)
        var pattern = context
        for _ in 0..<44 {
            pattern.fill(Path(ellipseIn: CGRect(x: -1.6, y: -121.5, width: 3.2, height: 3.6)), with: blue)
            pattern.rotate(by: .degrees(360 / 44))
        }

        context.clip(to: circle(114))
        let shortSide = min(image.size.width, image.size.height)
        let longSide = max(image.size.width, image.size.height)
        // Keep more of the narrow axis in a tall or wide original.
        let diameter = min(shortSide, 0.87 * longSide)
        let width = image.size.width * 228 / diameter
        let height = image.size.height * 228 / diameter
        context.draw(Image(uiImage: image), in: CGRect(x: -width / 2, y: -height / 2, width: width, height: height))
        context.stroke(circle(113), with: .color(Color(rgb: 0x411D12).opacity(0.24)), lineWidth: 2.5)
    }
}
