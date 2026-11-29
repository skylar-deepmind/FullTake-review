import Foundation

enum MealKind: String, Codable {
    case breakfast, lunch, dinner

    var title: String {
        switch self {
        case .breakfast: "早餐"
        case .lunch: "午餐"
        case .dinner: "晚餐"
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
        case .stillHungry: "还饿"
        case .justRight: "刚刚好"
        case .tooFull: "很撑"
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

    init(id: UUID = UUID(), capturedAt: Date, captureTimeZone: TimeZone,
         photoFormat: MealPhotoFormat? = nil, vessel: MealVessel? = nil) {
        self.id = id
        self.capturedAt = capturedAt
        self.captureTimeZone = captureTimeZone
        kind = .suggested(at: capturedAt, in: captureTimeZone)
        self.photoFormat = photoFormat
        self.vessel = vessel
    }

    var dateLabel: String {
        formatted("\(year: .defaultDigits)年\(month: .defaultDigits)月\(day: .defaultDigits)日")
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

struct CapturedPhoto: Sendable {
    let jpeg: Data
    let date: Date
    let timeZone: TimeZone
}
