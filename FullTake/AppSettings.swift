import Foundation
import Observation
import StoreKit
import SwiftUI

enum AppAppearance: String, CaseIterable {
    case system, light, dark

    var colorScheme: ColorScheme? {
        switch self {
        case .system: nil
        case .light: .light
        case .dark: .dark
        }
    }

    var icon: String {
        switch self {
        case .system: "SettingsAppearanceAuto"
        case .light: "SettingsAppearanceLight"
        case .dark: "SettingsAppearanceDark"
        }
    }

    var title: LocalizedStringKey {
        switch self {
        case .system: "跟随系统"
        case .light: "浅色"
        case .dark: "深色"
        }
    }

    var next: Self {
        switch self {
        case .system: .light
        case .light: .dark
        case .dark: .system
        }
    }
}

enum AppIconPreset: String, CaseIterable, Identifiable {
    case classic, print, crayon

    var id: Self { self }

    var iconName: String? {
        switch self {
        case .classic: nil
        case .print: "AppIconPrint"
        case .crayon: "AppIconCrayon"
        }
    }

    var artwork: String {
        switch self {
        case .classic: "SettingsIconClassic"
        case .print: "SettingsIconPrint"
        case .crayon: "SettingsIconCrayon"
        }
    }

    var title: LocalizedStringKey {
        switch self {
        case .classic: "经典橘猫"
        case .print: "印章"
        case .crayon: "蜡笔"
        }
    }

    @MainActor static var installed: Self {
        Self.allCases.first { $0.iconName == UIApplication.shared.alternateIconName } ?? .classic
    }
}

@MainActor @Observable
final class AppSettings {
    static let productID = "com.fulltake.app.personalization"

    var appearance: AppAppearance {
        didSet { preferences.set(appearance.rawValue, forKey: "fulltake.appearance") }
    }
    var language: AppLanguage {
        didSet { preferences.set(language.rawValue, forKey: AppLanguage.preferenceKey) }
    }
    var haptics: Bool {
        didSet { preferences.set(haptics, forKey: "fulltake.haptics") }
    }
    private(set) var icon = AppIconPreset.installed
    private(set) var hasPersonalization = false
    private(set) var checkingEntitlement = true
    private(set) var storedArtwork: [Fullness: UIImage]
    var artwork: [Fullness: UIImage] { hasPersonalization ? storedArtwork : [:] }

    private let preferences: UserDefaults
    private let styleURL: URL

    init(preferences: UserDefaults = AppLanguage.preferences, styleURL: URL? = nil) {
        self.preferences = preferences
        appearance = AppAppearance(rawValue: preferences.string(forKey: "fulltake.appearance") ?? "") ?? .system
        language = AppLanguage.effective(in: preferences)
        haptics = preferences.object(forKey: "fulltake.haptics") as? Bool ?? true
        let support = URL.applicationSupportDirectory
        #if DEBUG
        let fixture = AppLanguage.testStoreID.map { support.appending(path: "SettingsTests").appending(path: $0) }
        let folder = fixture ?? support
        #else
        let folder = support
        #endif
        self.styleURL = styleURL ?? folder.appending(path: "SatietyStyles.plist")
        storedArtwork = Self.loadArtwork(at: self.styleURL)
    }

    func observePurchases() async {
        await refreshEntitlement()
        for await result in StoreKit.Transaction.updates {
            guard case let .verified(transaction) = result, transaction.productID == Self.productID else { continue }
            await refreshEntitlement()
            await transaction.finish()
        }
    }

    func refreshEntitlement() async {
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("--ui-test-purchased") {
            hasPersonalization = true
            checkingEntitlement = false
            return
        }
        #endif
        let result = await StoreKit.Transaction.currentEntitlement(for: Self.productID)
        if case let .verified(transaction) = result, transaction.revocationDate == nil {
            hasPersonalization = true
        } else {
            hasPersonalization = false
        }
        checkingEntitlement = false
    }

    enum PurchaseOutcome {
        case completed, pending, cancelled
    }

    func buyPersonalization() async throws -> PurchaseOutcome {
        guard let product = try await Product.products(for: [Self.productID]).first else {
            throw SettingsError.productUnavailable
        }
        switch try await product.purchase() {
        case let .success(result):
            guard case let .verified(transaction) = result,
                  transaction.productID == Self.productID, transaction.revocationDate == nil else {
                throw SettingsError.unverifiedPurchase
            }
            hasPersonalization = true
            await transaction.finish()
            return .completed
        case .pending: return .pending
        case .userCancelled: return .cancelled
        @unknown default: throw SettingsError.productUnavailable
        }
    }

    @discardableResult
    func restorePurchases() async throws -> Bool {
        try await AppStore.sync()
        await refreshEntitlement()
        return hasPersonalization
    }

    func selectIcon(_ preset: AppIconPreset) async throws {
        guard hasPersonalization else { throw SettingsError.locked }
        refreshIcon()
        guard preset != icon else { return }
        guard UIApplication.shared.supportsAlternateIcons else { throw SettingsError.iconUnavailable }
        defer { refreshIcon() }
        do {
            try await UIApplication.shared.setAlternateIconName(preset.iconName)
        } catch {
            // Launch Services can apply the icon before its confirmation alert fails to appear.
            guard AppIconPreset.installed == preset else { throw error }
        }
    }

    func refreshIcon() { icon = .installed }

    func apply(_ sheet: SatietySheet) throws {
        guard hasPersonalization else { throw SettingsError.locked }
        let decoded = Self.decodeArtwork(sheet.tiles)
        guard decoded.count == Fullness.allCases.count else { throw SatietySheet.ImportError.unreadable }
        try FileManager.default.createDirectory(at: styleURL.deletingLastPathComponent(), withIntermediateDirectories: true)
        try PropertyListEncoder().encode(sheet.tiles).write(to: styleURL, options: .atomic)
        storedArtwork = decoded
    }

    func resetArtwork() throws {
        guard hasPersonalization else { throw SettingsError.locked }
        do { try FileManager.default.removeItem(at: styleURL) }
        catch let error as CocoaError where error.code == .fileNoSuchFile {}
        storedArtwork = [:]
    }

    private static func loadArtwork(at url: URL) -> [Fullness: UIImage] {
        guard let data = try? Data(contentsOf: url),
              let tiles = try? PropertyListDecoder().decode([Data].self, from: data) else { return [:] }
        return decodeArtwork(tiles)
    }

    private static func decodeArtwork(_ tiles: [Data]) -> [Fullness: UIImage] {
        guard tiles.count == Fullness.allCases.count else { return [:] }
        let images = tiles.compactMap { UIImage(data: $0, scale: 1) }
        guard images.count == tiles.count else { return [:] }
        return Dictionary(uniqueKeysWithValues: zip(Fullness.allCases, images))
    }
}

enum SettingsError: Error {
    case locked, productUnavailable, unverifiedPurchase, iconUnavailable
}

private struct JournalHapticsKey: EnvironmentKey {
    static let defaultValue = true
}

extension EnvironmentValues {
    var journalHaptics: Bool {
        get { self[JournalHapticsKey.self] }
        set { self[JournalHapticsKey.self] = newValue }
    }
}
