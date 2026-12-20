import Foundation

enum MealKind: String, Codable {
    case breakfast, lunch, dinner

    var title: String {
        switch self {
        case .breakfast: AppLanguage.current.text("早餐")
        case .lunch: AppLanguage.current.text("午餐")
        case .dinner: AppLanguage.current.text("晚餐")
        }
    }

    var symbol: String {
        switch self {
        case .breakfast: "sunrise.fill"
        case .lunch: "sun.max.fill"
        case .dinner: "moon.stars.fill"
        }
    }

    static func suggested(at date: Date, in timeZone: TimeZone) -> Self {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        switch calendar.component(.hour, from: date) {
        case 5..<11: return .breakfast
        case 11..<16: return .lunch
        default: return .dinner
        }
    }
}

enum Fullness: String, CaseIterable, Codable, Identifiable {
    case stillHungry, justRight, tooFull

    var id: Self { self }

    var carouselIndex: Int {
        Self.allCases.firstIndex(of: self) ?? 0
    }

    static func atCarouselPosition(_ position: Int) -> Self {
        let states = Self.allCases
        let index = position % states.count
        return states[index < 0 ? index + states.count : index]
    }

    func adjacent(_ direction: Direction) -> Self {
        Self.atCarouselPosition(carouselIndex + direction.rawValue)
    }

    enum Direction: Int, Codable {
        case previous = -1
        case next = 1
    }

    var title: String {
        switch self {
        case .stillHungry: AppLanguage.current.text("还饿")
        case .justRight: AppLanguage.current.text("刚刚好")
        case .tooFull: AppLanguage.current.text("很撑")
        }
    }
}

extension MealPhotoStyle {
    var title: LocalizedStringResource {
        switch self {
        case .plated: "装盘"
        case .paper: "手账相纸"
        case .porcelain: "青花碗"
        case .original: "原图"
        }
    }
}

struct Meal: Codable, Equatable, Identifiable {
    let id: UUID
    let capturedAt: Date
    let captureTimeZone: TimeZone
    let kind: MealKind
    let photoFormat: MealPhotoFormat?
    let vessel: MealVessel?
    var fullness: Fullness?
    let prefersOriginalPhoto: Bool?
    // Absent in older records. Never infer a paper frame from a missing mask.
    private let photoFinish: String?

    init(id: UUID = UUID(), capturedAt: Date, captureTimeZone: TimeZone,
         photoFormat: MealPhotoFormat? = nil, vessel: MealVessel? = nil, photoStyle: MealPhotoStyle = .plated) {
        self.id = id
        self.capturedAt = capturedAt
        self.captureTimeZone = captureTimeZone
        kind = .suggested(at: capturedAt, in: captureTimeZone)
        self.photoFormat = photoFormat
        self.vessel = vessel
        photoFinish = photoStyle == .paper || photoStyle == .porcelain ? photoStyle.rawValue : nil
        prefersOriginalPhoto = vessel != nil && photoStyle == .original ? true : nil
    }

    var photoStyle: MealPhotoStyle {
        if let photoFinish, let style = MealPhotoStyle(rawValue: photoFinish),
           style == .paper || style == .porcelain { return style }
        return vessel == nil || prefersOriginalPhoto == true ? .original : .plated
    }

    var monthAndDayLabel: String {
        JournalDate.format(capturedAt, as: .dateTime.month(.abbreviated).day(), in: captureTimeZone)
    }

    var timeLabel: String {
        formatted("\(hour: .twoDigits(clock: .twentyFourHour, hourCycle: .zeroBased)):\(minute: .twoDigits)")
    }

    var shareDateLabel: String {
        formatted("\(year: .defaultDigits).\(month: .twoDigits).\(day: .twoDigits)")
    }

    private func formatted(_ format: Date.FormatString) -> String {
        capturedAt.formatted(Date.VerbatimFormatStyle(
            format: format,
            locale: Locale(identifier: "en_US_POSIX"),
            timeZone: captureTimeZone,
            calendar: Calendar(identifier: .gregorian)
        ))
    }
}

enum JournalDate {
    static var locale: Locale {
        AppLanguage.current.locale
    }

    static func format(_ date: Date, as style: Date.FormatStyle, in timeZone: TimeZone) -> String {
        var format = style.locale(locale)
        format.calendar = Calendar(identifier: .gregorian)
        format.timeZone = timeZone
        return date.formatted(format)
    }
}

struct CapturedPhoto: Sendable {
    let jpeg: Data
    let date: Date
    let timeZone: TimeZone
}

enum AppLanguage: String, CaseIterable, Identifiable {
    case simplified = "zh-Hans"
    case traditional = "zh-Hant"
    case english = "en"

    static let preferenceKey = "fulltake.language"

    var id: Self { self }
    var locale: Locale { Locale(identifier: rawValue) }

    var segment: String {
        switch self {
        case .simplified: "简"
        case .traditional: "繁"
        case .english: "En"
        }
    }

    var name: String {
        switch self {
        case .simplified: "简体中文"
        case .traditional: "繁體中文"
        case .english: "English"
        }
    }

    var bundle: Bundle {
        guard let url = Bundle.main.url(forResource: rawValue, withExtension: "lproj") else { return .main }
        return Bundle(url: url) ?? .main
    }

    static var current: Self {
        #if FULLTAKE_APP
        effective(in: preferences)
        #else
        Self(rawValue: Bundle.main.preferredLocalizations.first ?? "") ?? .english
        #endif
    }

    static func effective(in defaults: UserDefaults) -> Self {
        if let value = defaults.string(forKey: preferenceKey), let language = Self(rawValue: value) { return language }
        return Self(rawValue: Bundle.main.preferredLocalizations.first ?? "") ?? .english
    }

    func text(_ resource: LocalizedStringResource) -> String {
        var resource = resource
        resource.locale = locale
        return String(localized: resource)
    }

    static var preferences: UserDefaults {
        #if DEBUG
        if let id = testStoreID, let suite = UserDefaults(suiteName: "com.fulltake.app.settings-test." + id) {
            return suite
        }
        #endif
        return .standard
    }

    #if DEBUG
    static var testStoreID: String? {
        let arguments = ProcessInfo.processInfo.arguments
        guard let offset = arguments.firstIndex(of: "--ui-test-store"),
              arguments.indices.contains(offset + 1),
              let id = UUID(uuidString: arguments[offset + 1]) else { return nil }
        return id.uuidString
    }
    #endif
}
