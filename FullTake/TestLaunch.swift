#if DEBUG
import UniformTypeIdentifiers
import UIKit

@MainActor
enum TestLaunch {
    static var journalDate: Date? {
        guard ProcessInfo.processInfo.arguments.contains("--ui-test-seed") else { return nil }
        return ISO8601DateFormatter().date(from: "2026-11-28T11:00:00Z")
    }

    enum CameraFixture: String, Sendable {
        case plated, original, porcelain
    }

    static var cameraFixture: CameraFixture? {
        let arguments = ProcessInfo.processInfo.arguments
        guard arguments.contains("--ui-test-store"),
              let index = arguments.firstIndex(of: "--ui-test-camera"),
              arguments.indices.contains(index + 1) else { return nil }
        return CameraFixture(rawValue: arguments[index + 1])
    }

    static var cameraReviewDelay: Duration? {
        ProcessInfo.processInfo.arguments.contains("--ui-test-delay-camera-review") ? .seconds(6) : nil
    }

    static func capture(_ fixture: CameraFixture) -> CapturedPhoto? {
        guard let jpeg = fixtureImage(index: fixture == .plated ? 0 : 1, portrait: fixture == .original)
            .jpegData(compressionQuality: 0.94)
        else { return nil }
        return CapturedPhoto(jpeg: jpeg, date: .now, timeZone: .current)
    }

    nonisolated static func prepareCapture(_ jpeg: Data, fixture: CameraFixture) throws -> PreparedMealPhoto {
        if fixture == .porcelain {
            return PreparedMealPhoto(original: jpeg, format: .jpeg, presentation: .porcelain)
        }
        var cutout: PreparedMealPhoto.Cutout?
        if fixture == .plated {
            guard let context = CGContext(data: nil, width: 250, height: 180, bitsPerComponent: 8, bytesPerRow: 250,
                                          space: CGColorSpaceCreateDeviceGray(),
                                          bitmapInfo: CGImageAlphaInfo.none.rawValue) else {
                throw CocoaError(.fileWriteUnknown)
            }
            context.setFillColor(gray: 0, alpha: 1)
            context.fill(CGRect(x: 0, y: 0, width: 250, height: 180))
            context.setFillColor(gray: 1, alpha: 1)
            context.fillEllipse(in: CGRect(x: 57, y: 23, width: 138, height: 140))
            guard let image = context.makeImage(), let mask = MealPhotoProcessing.encode(image, as: .png) else {
                throw CocoaError(.fileWriteUnknown)
            }
            cutout = PreparedMealPhoto.Cutout(mask: mask, vessel: .plate)
        }
        return PreparedMealPhoto(original: jpeg, format: .jpeg, cutout: cutout)
    }

    static func makeStore(arguments: [String] = ProcessInfo.processInfo.arguments) -> MealStore? {
        guard let index = arguments.firstIndex(of: "--ui-test-store"),
              arguments.indices.contains(index + 1),
              let id = UUID(uuidString: arguments[index + 1]) else { return nil }
        let root = URL.temporaryDirectory.appending(path: "UITest-\(id.uuidString)", directoryHint: .isDirectory)
        let marker = root.appending(path: ".seeded")
        let store = MealStore(root: root)
        if !FileManager.default.fileExists(atPath: marker.path) {
            if arguments.contains("--ui-test-seed") {
                seed(store)
                if arguments.contains("--ui-test-archive") { seedArchive(store) }
                try? Data().write(to: marker)
            } else if arguments.contains("--ui-test-yesterday-only") {
                seedYesterday(store)
                try? Data().write(to: marker)
            }
        }
        return store
    }

    private static func seedYesterday(_ store: MealStore) {
        let calendar = Calendar.current
        guard let yesterday = calendar.date(byAdding: .day, value: -1, to: .now),
              let lunch = calendar.date(bySettingHour: 12, minute: 0, second: 0, of: yesterday),
              let jpeg = fixtureImage(index: 0).jpegData(compressionQuality: 0.94),
              let meal = try? store.add(CapturedPhoto(jpeg: jpeg, date: lunch, timeZone: calendar.timeZone)) else { return }
        try? store.recordFullness(.justRight, for: meal.id)
    }

    private static func seedArchive(_ store: MealStore) {
        let timestamps = ["2026-10-03T05:00:00Z", "2026-11-14T09:00:00Z", "2026-11-24T04:00:00Z", "2026-11-27T04:00:00Z"]
        let timeZone = TimeZone(secondsFromGMT: 28_800) ?? .current
        let formatter = ISO8601DateFormatter()
        for (index, timestamp) in timestamps.enumerated() {
            guard let date = formatter.date(from: timestamp),
                  let jpeg = fixtureImage(index: index % Fullness.allCases.count).jpegData(compressionQuality: 0.94),
                  let meal = try? store.add(CapturedPhoto(jpeg: jpeg, date: date, timeZone: timeZone)) else { continue }
            try? store.recordFullness(Fullness.atCarouselPosition(index), for: meal.id)
        }
    }

    private static func seed(_ store: MealStore) {
        let timeZone = TimeZone(identifier: "Asia/Shanghai")!
        let dates = ["2026-11-28T13:50:00Z", "2026-11-27T23:35:00Z", "2026-11-28T04:15:00Z"]
        for (index, value) in dates.enumerated() {
            guard let date = ISO8601DateFormatter().date(from: value),
                  let jpeg = fixtureImage(index: index).jpegData(compressionQuality: 0.94),
                  let meal = try? store.add(CapturedPhoto(jpeg: jpeg, date: date, timeZone: timeZone)) else {
                continue
            }
            if index == 2 { try? store.recordFullness(.justRight, for: meal.id) }
        }
    }

    private static func fixtureImage(index: Int, portrait: Bool = false) -> UIImage {
        let size = portrait ? CGSize(width: 360, height: 500) : CGSize(width: 500, height: 360)
        return UIGraphicsImageRenderer(size: size).image { context in
            let background: [UInt32] = [0xD1A186, 0xDFBF97, 0xABAE8C]
            UIColor(rgb: background[index]).setFill()
            context.fill(CGRect(origin: .zero, size: size))
            context.cgContext.translateBy(x: (size.width - 500) / 2, y: (size.height - 360) / 2)
            let plate = CGRect(x: 107, y: 25, width: 290, height: 294)
            UIColor(rgb: 0xFDF4DE).setFill()
            UIBezierPath(ovalIn: plate).fill()
            UIColor(rgb: 0xE1D0B1).setStroke()
            let rim = UIBezierPath(ovalIn: plate.insetBy(dx: 14, dy: 14))
            rim.lineWidth = 2
            rim.stroke()
            let food: [UInt32] = [0xAA4F26, 0xD58B3C, 0x627745]
            for piece in 0..<21 {
                let column = piece % 5
                let row = piece / 5
                let x = 166 + column * 37 + row * 5
                let y = 83 + row * 35 + column * 4
                UIColor(rgb: food[(piece + index) % food.count]).setFill()
                UIBezierPath(ovalIn: CGRect(x: x, y: y, width: 39, height: 35)).fill()
            }
        }
    }
}
#endif
