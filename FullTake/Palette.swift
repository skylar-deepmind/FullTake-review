import SwiftUI
import UIKit

enum Palette {
    static let canvas = adaptive(0xFCF6EC, dark: 0x211A16)
    static let surface = adaptive(0xFFFDF8, dark: 0x302521)
    static let ink = adaptive(0x34241D, dark: 0xFFF1E5)
    static let muted = adaptive(0x6F5146, dark: 0xD9BCAB)
    static let accent = adaptive(0xA13C24, dark: 0xFFAA8D)
    static let line = adaptive(0xE9D9CB, dark: 0x574138)
    static let blush = adaptive(0xF8E3D5, dark: 0x503126)
    static let button = Color(rgb: 0xA13C24)
    static let journalCanvas = adaptive(0xFAFAFA, dark: 0x211A16)
    static let journalInk = adaptive(0x282828, dark: 0xFFF1E5)
    static let journalMuted = adaptive(0x595959, dark: 0xD9BCAB)
    static let journalLine = adaptive(0xA2A2A2, dark: 0x806B60)
    static let emptyDiaryCanvas = adaptive(0xFFFFFF, dark: 0x211A16)
    static let emptyDiaryButton = adaptive(0x232323, dark: 0x433833)
    static let capturePreviewSurface = adaptive(0xFFFFFF, dark: 0x302521)

    private static func adaptive(_ light: UInt32, dark: UInt32) -> Color {
        Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ? UIColor(rgb: dark) : UIColor(rgb: light) })
    }
}

extension UIColor {
    convenience init(rgb: UInt32) {
        self.init(
            red: CGFloat((rgb >> 16) & 255) / 255,
            green: CGFloat((rgb >> 8) & 255) / 255,
            blue: CGFloat(rgb & 255) / 255,
            alpha: 1
        )
    }
}

extension Color {
    init(rgb: UInt32) { self.init(uiColor: UIColor(rgb: rgb)) }
}
