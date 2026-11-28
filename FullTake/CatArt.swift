import SwiftUI

struct CatArt: View {
    let fullness: Fullness

    var body: some View {
        Canvas { original, size in
            var context = original
            let scale = min(size.width / 160, size.height / 128)
            context.translateBy(x: (size.width - 160 * scale) / 2, y: (size.height - 128 * scale) / 2)
            context.scaleBy(x: scale, y: scale)
            let cat = CatDrawing(context: context)
            switch fullness {
            case .stillHungry: cat.hungry()
            case .justRight: cat.satisfied()
            case .tooFull: cat.full()
            }
        }
        .accessibilityHidden(true)
    }
}

private struct CatDrawing {
    let context: GraphicsContext

    private let outline = Color(rgb: 0x583729)
    private let fur = Color(rgb: 0xECA76A)
    private let stripe = Color(rgb: 0xBC673E)
    private let cream = Color(rgb: 0xFFE5BA)
    private let pink = Color(rgb: 0xD98176)

    func hungry() {
        shadow(x: 27, y: 108, width: 106)
        line { p in
            p.move(to: CGPoint(x: 99, y: 100))
            p.addQuadCurve(to: CGPoint(x: 129, y: 88), control: CGPoint(x: 126, y: 108))
            p.addQuadCurve(to: CGPoint(x: 129, y: 70), control: CGPoint(x: 132, y: 77))
        }
        shape(fur) { p in
            p.move(to: CGPoint(x: 50, y: 69))
            p.addCurve(to: CGPoint(x: 107, y: 102), control1: CGPoint(x: 98, y: 56), control2: CGPoint(x: 103, y: 87))
            p.addQuadCurve(to: CGPoint(x: 49, y: 108), control: CGPoint(x: 106, y: 114))
            p.addQuadCurve(to: CGPoint(x: 50, y: 69), control: CGPoint(x: 38, y: 104))
            p.closeSubpath()
        }
        ellipse(cream, 60, 77, 36, 31)
        head(x: 31, y: 18, face: .stillHungry)
        shape(cream) { p in
            p.move(to: CGPoint(x: 49, y: 101))
            p.addQuadCurve(to: CGPoint(x: 51, y: 75), control: CGPoint(x: 49, y: 86))
            p.addQuadCurve(to: CGPoint(x: 64, y: 81), control: CGPoint(x: 62, y: 71))
            p.addQuadCurve(to: CGPoint(x: 61, y: 104), control: CGPoint(x: 65, y: 95))
            p.addQuadCurve(to: CGPoint(x: 49, y: 101), control: CGPoint(x: 52, y: 112))
            p.closeSubpath()
        }
        line(color: stripe) { p in
            p.move(to: CGPoint(x: 19, y: 54))
            p.addLine(to: CGPoint(x: 12, y: 49))
            p.move(to: CGPoint(x: 19, y: 64))
            p.addLine(to: CGPoint(x: 9, y: 64))
        }
    }

    func satisfied() {
        shadow(x: 23, y: 107, width: 114)
        shape(fur) { p in
            p.move(to: CGPoint(x: 63, y: 68))
            p.addCurve(to: CGPoint(x: 121, y: 87), control1: CGPoint(x: 89, y: 51), control2: CGPoint(x: 113, y: 63))
            p.addQuadCurve(to: CGPoint(x: 139, y: 73), control: CGPoint(x: 142, y: 90))
            p.addQuadCurve(to: CGPoint(x: 149, y: 72), control: CGPoint(x: 143, y: 66))
            p.addQuadCurve(to: CGPoint(x: 119, y: 105), control: CGPoint(x: 159, y: 99))
            p.addQuadCurve(to: CGPoint(x: 35, y: 100), control: CGPoint(x: 80, y: 114))
            p.addQuadCurve(to: CGPoint(x: 63, y: 68), control: CGPoint(x: 29, y: 81))
            p.closeSubpath()
        }
        ellipse(cream, 61, 82, 49, 22)
        head(x: 25, y: 24, face: .justRight)
        shape(cream) { p in
            p.move(to: CGPoint(x: 39, y: 91))
            p.addQuadCurve(to: CGPoint(x: 64, y: 98), control: CGPoint(x: 57, y: 89))
            p.addQuadCurve(to: CGPoint(x: 56, y: 108), control: CGPoint(x: 68, y: 106))
            p.addLine(to: CGPoint(x: 30, y: 108))
            p.addQuadCurve(to: CGPoint(x: 39, y: 91), control: CGPoint(x: 19, y: 100))
            p.closeSubpath()
        }
        line(color: stripe) { p in
            p.move(to: CGPoint(x: 109, y: 36))
            p.addLine(to: CGPoint(x: 109, y: 52))
            p.move(to: CGPoint(x: 101, y: 44))
            p.addLine(to: CGPoint(x: 117, y: 44))
            p.move(to: CGPoint(x: 126, y: 54))
            p.addLine(to: CGPoint(x: 126, y: 62))
            p.move(to: CGPoint(x: 122, y: 58))
            p.addLine(to: CGPoint(x: 130, y: 58))
        }
    }

    func full() {
        shadow(x: 9, y: 108, width: 142)
        shape(fur) { p in
            p.move(to: CGPoint(x: 50, y: 90))
            p.addCurve(to: CGPoint(x: 132, y: 80), control1: CGPoint(x: 63, y: 52), control2: CGPoint(x: 115, y: 55))
            p.addQuadCurve(to: CGPoint(x: 139, y: 71), control: CGPoint(x: 134, y: 75))
            p.addQuadCurve(to: CGPoint(x: 151, y: 77), control: CGPoint(x: 148, y: 64))
            p.addQuadCurve(to: CGPoint(x: 144, y: 104), control: CGPoint(x: 152, y: 93))
            p.addQuadCurve(to: CGPoint(x: 50, y: 106), control: CGPoint(x: 112, y: 116))
            p.addQuadCurve(to: CGPoint(x: 50, y: 90), control: CGPoint(x: 42, y: 101))
            p.closeSubpath()
        }
        ellipse(cream, 67, 69, 62, 36)
        ellipse(stripe, 98, 87, 4, 4)
        head(x: 9, y: 49, face: .tooFull)
        shape(cream) { p in
            p.move(to: CGPoint(x: 71, y: 75))
            p.addQuadCurve(to: CGPoint(x: 65, y: 54), control: CGPoint(x: 62, y: 64))
            p.addQuadCurve(to: CGPoint(x: 79, y: 59), control: CGPoint(x: 71, y: 46))
            p.addQuadCurve(to: CGPoint(x: 84, y: 74), control: CGPoint(x: 84, y: 69))
            p.addQuadCurve(to: CGPoint(x: 71, y: 75), control: CGPoint(x: 79, y: 83))
            p.closeSubpath()
        }
        shape(fur) { p in
            p.move(to: CGPoint(x: 117, y: 78))
            p.addQuadCurve(to: CGPoint(x: 118, y: 57), control: CGPoint(x: 113, y: 65))
            p.addQuadCurve(to: CGPoint(x: 132, y: 59), control: CGPoint(x: 125, y: 47))
            p.addQuadCurve(to: CGPoint(x: 130, y: 79), control: CGPoint(x: 136, y: 69))
            p.addQuadCurve(to: CGPoint(x: 117, y: 78), control: CGPoint(x: 123, y: 86))
            p.closeSubpath()
        }
        line(color: stripe) { p in
            p.move(to: CGPoint(x: 92, y: 41))
            p.addQuadCurve(to: CGPoint(x: 87, y: 32), control: CGPoint(x: 88, y: 39))
            p.move(to: CGPoint(x: 101, y: 37))
            p.addQuadCurve(to: CGPoint(x: 102, y: 27), control: CGPoint(x: 100, y: 32))
            p.move(to: CGPoint(x: 110, y: 42))
            p.addLine(to: CGPoint(x: 117, y: 35))
        }
    }

    private func head(x: CGFloat, y: CGFloat, face: Fullness) {
        var translated = context
        translated.translateBy(x: x, y: y)
        if face == .tooFull {
            translated.rotate(by: .degrees(-11))
            translated.scaleBy(x: 0.90, y: 0.90)
        }
        let cat = CatDrawing(context: translated)
        cat.shape(fur) { p in
            p.move(to: CGPoint(x: 7, y: 30))
            p.addQuadCurve(to: CGPoint(x: 10, y: 3), control: CGPoint(x: 3, y: 15))
            p.addQuadCurve(to: CGPoint(x: 26, y: 15), control: CGPoint(x: 15, y: 1))
            p.addQuadCurve(to: CGPoint(x: 47, y: 15), control: CGPoint(x: 36, y: 12))
            p.addQuadCurve(to: CGPoint(x: 64, y: 3), control: CGPoint(x: 59, y: 1))
            p.addQuadCurve(to: CGPoint(x: 67, y: 30), control: CGPoint(x: 71, y: 13))
            p.addCurve(to: CGPoint(x: 38, y: 63), control1: CGPoint(x: 80, y: 55), control2: CGPoint(x: 58, y: 65))
            p.addCurve(to: CGPoint(x: 7, y: 30), control1: CGPoint(x: 17, y: 64), control2: CGPoint(x: -3, y: 55))
            p.closeSubpath()
        }
        cat.ellipse(cream, 15, 39, 44, 22)
        cat.ellipse(pink, 12, 42, 10, 5)
        cat.ellipse(pink, 52, 42, 10, 5)
        cat.ellipse(outline, 34, 44, 6, 4)
        cat.line(color: stripe) { p in
            p.move(to: CGPoint(x: 31, y: 19))
            p.addLine(to: CGPoint(x: 33, y: 25))
            p.move(to: CGPoint(x: 40, y: 19))
            p.addLine(to: CGPoint(x: 39, y: 27))
            p.move(to: CGPoint(x: 48, y: 21))
            p.addLine(to: CGPoint(x: 45, y: 26))
        }
        switch face {
        case .stillHungry:
            cat.ellipse(outline, 19, 32, 7, 10)
            cat.ellipse(outline, 48, 32, 7, 10)
            cat.ellipse(.white, 20, 33, 2.5, 3.5)
            cat.ellipse(.white, 49, 33, 2.5, 3.5)
            cat.ellipse(outline, 34, 51, 6, 7)
        case .justRight:
            cat.line { p in
                p.move(to: CGPoint(x: 17, y: 38))
                p.addQuadCurve(to: CGPoint(x: 27, y: 38), control: CGPoint(x: 22, y: 30))
                p.move(to: CGPoint(x: 47, y: 38))
                p.addQuadCurve(to: CGPoint(x: 57, y: 38), control: CGPoint(x: 52, y: 30))
                p.move(to: CGPoint(x: 29, y: 49))
                p.addQuadCurve(to: CGPoint(x: 45, y: 49), control: CGPoint(x: 37, y: 61))
            }
        case .tooFull:
            cat.line { p in
                p.move(to: CGPoint(x: 17, y: 35))
                p.addQuadCurve(to: CGPoint(x: 27, y: 35), control: CGPoint(x: 22, y: 44))
                p.move(to: CGPoint(x: 47, y: 35))
                p.addQuadCurve(to: CGPoint(x: 57, y: 35), control: CGPoint(x: 52, y: 44))
            }
            cat.ellipse(outline, 33, 49, 8, 9)
            cat.ellipse(pink, 35, 54, 4, 2)
        }
    }

    private func shadow(x: CGFloat, y: CGFloat, width: CGFloat) {
        ellipse(outline.opacity(0.17), x, y, width, 10)
    }

    private func ellipse(_ color: Color, _ x: CGFloat, _ y: CGFloat, _ width: CGFloat, _ height: CGFloat) {
        let rect = CGRect(x: x, y: y, width: width, height: height)
        context.fill(Path(ellipseIn: rect), with: .color(color))
    }

    private func shape(_ color: Color, _ draw: (inout Path) -> Void) {
        let path = Path(draw)
        context.fill(path, with: .color(color))
        context.stroke(path, with: .color(outline), style: StrokeStyle(lineWidth: 2.4, lineCap: .round, lineJoin: .round))
    }

    private func line(color: Color? = nil, _ draw: (inout Path) -> Void) {
        context.stroke(Path(draw), with: .color(color ?? outline), style: StrokeStyle(lineWidth: 2.4, lineCap: .round))
    }
}
