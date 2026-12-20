import ImageIO
import StoreKitTest
import SwiftUI
import UIKit
import UniformTypeIdentifiers
import Vision
import XCTest
@testable import FullTake

final class MealTests: XCTestCase {
    private let timeZone = TimeZone(identifier: "Asia/Shanghai")!

    func testCaptureDirectionFollowsGripAndHoldsWhenLowered() {
        var camera = MealCaptureOrientation()
        for (x, y, expected): (Double, Double, CGFloat) in [(0, -1, 90), (-1, 0, 0), (0, 1, 270), (1, 0, 180)] {
            camera.update(x: x, y: y, rate: 0, time: 0, fallback: 90)
            XCTAssertEqual(camera.angle, expected)
            // Diagonals and a slight opposite tilt while flat must not flip a stable shot.
            camera.update(x: (x - y) * 0.7, y: (x + y) * 0.7, rate: 0, time: 0.03, fallback: 90)
            camera.update(x: 0.01, y: -0.01, rate: 0, time: 0.06, fallback: 90)
            camera.update(x: -x * 0.48, y: -y * 0.48, rate: 0, time: 0.09, fallback: 90)
            XCTAssertEqual(camera.angle, expected)
        }
    }

    func testOverheadTurnsAndRetakeKeepTheIntendedDirection() {
        for direction in [-1.0, 1.0] {
            var camera = MealCaptureOrientation()
            camera.update(x: 0, y: -1, rate: 0, time: 0, fallback: 90)
            for i in 1...16 {
                camera.update(x: 0, y: 0, rate: direction * .pi, time: Double(i) / 30, fallback: 90)
                if i == 8 { XCTAssertEqual(camera.angle, 90) }
            }
            let horizontal: CGFloat = direction > 0 ? 0 : 180
            XCTAssertEqual(camera.angle, horizontal)
            camera.resume()
            camera.update(x: 0, y: 0, rate: 0, time: 12, fallback: 90)
            XCTAssertEqual(camera.angle, horizontal)
            for i in 1...16 {
                camera.update(x: 0.02, y: 0.03, rate: -direction * .pi, time: 12 + Double(i) / 30, fallback: 90)
            }
            XCTAssertEqual(camera.angle, 90)
        }
    }

    func testFlatStartUsesCameraFallbackAndIgnoresSensorGaps() {
        var camera = MealCaptureOrientation()
        XCTAssertNil(camera.angle)
        camera.update(x: 0.01, y: 0, rate: .pi, time: 0, fallback: 180)
        camera.update(x: 0, y: 0, rate: .pi, time: 0.5, fallback: 90)
        XCTAssertEqual(camera.angle, 180)
        camera.update(x: 0, y: -0.6, rate: 0, time: 0.53, fallback: 180)
        XCTAssertEqual(camera.angle, 90)
    }

    @MainActor
    func testCameraExifDirectionSurvivesPreviewAndStorage() throws {
        let source = try XCTUnwrap(CGImageSourceCreateWithData(jpeg() as CFData, nil))
        let image = try XCTUnwrap(CGImageSourceCreateImageAtIndex(source, 0, nil))
        for orientation in [1, 3, 6, 8] {
            let data = NSMutableData()
            let destination = try XCTUnwrap(CGImageDestinationCreateWithData(
                data, UTType.jpeg.identifier as CFString, 1, nil))
            CGImageDestinationAddImage(destination, image, [kCGImagePropertyOrientation: orientation] as CFDictionary)
            XCTAssertTrue(CGImageDestinationFinalize(destination))
            let original = try MealPhotoProcessing.prepareOriginal(data as Data)
            for input in [data as Data, original.data] {
                let source = try XCTUnwrap(CGImageSourceCreateWithData(input as CFData, nil))
                let photo = try XCTUnwrap(MealPhotoProcessing.downsample(source, maxPixels: 300))
                XCTAssertEqual(photo.width > photo.height, orientation == 1 || orientation == 3)
            }
        }
    }

    func testOrbitHandoffsMoveAllBodiesWithTheGestureAndReshapeTheTrackInPlace() throws {
        let modes = JournalArchiveMode.allCases
        let viewport = CGRect(x: 0, y: 0, width: 167, height: 56)
        for from in modes {
            for to in modes where from != to {
                let source = JournalOrbitTransition(from: from, to: from, direction: 0)
                let target = JournalOrbitTransition(from: to, to: to, direction: 0)
                let sourceWidth = source.track(at: 0).upper.boundingRect.width
                let targetWidth = target.track(at: 0).upper.boundingRect.width
                for direction: CGFloat in [-1, 1] {
                    let transition = JournalOrbitTransition(from: from, to: to, direction: direction)
                    let first = transition.planets(at: 0)
                    let last = transition.planets(at: 1)
                    XCTAssertEqual(Set(first.map(\.id)).count, first.count)
                    for rest in source.planets(at: 0) + target.planets(at: 0) {
                        let endpoint = rest.mode == from ? first : last
                        let body = try XCTUnwrap(endpoint.first { $0.id == rest.id })
                        XCTAssertEqual(body.center, rest.center)
                        XCTAssertEqual(body.size, rest.size, accuracy: 0.001)
                        XCTAssertEqual(body.opacity, 1, accuracy: 0.001)
                    }
                    for (start, end) in zip(first, last) {
                        let travel = (end.center.x - start.center.x) * direction
                        XCTAssertGreaterThanOrEqual(travel, 9)
                        XCTAssertLessThanOrEqual(travel, 20)
                    }

                    var previous = first
                    for frame in 1...20 {
                        let progress = CGFloat(frame) / 20
                        let current = transition.planets(at: progress)
                        for (old, new) in zip(previous, current) {
                            XCTAssertGreaterThanOrEqual((new.center.x - old.center.x) * direction, -0.001)
                        }
                        let visibleEarths = current.filter { $0.body == .earth && $0.opacity > 0.07 }
                        XCTAssertLessThanOrEqual(visibleEarths.count, 1)
                        let track = transition.track(at: progress)
                        XCTAssertTrue(viewport.contains(track.upper.boundingRect.union(track.lower.boundingRect)))
                        if frame == 10 {
                            XCTAssertGreaterThan(abs(track.upper.boundingRect.width - sourceWidth), 3)
                            XCTAssertGreaterThan(abs(track.upper.boundingRect.width - targetWidth), 3)
                        }
                        previous = current
                    }
                    XCTAssertEqual(transition.track(at: 0).upper.boundingRect.width, sourceWidth, accuracy: 0.001)
                    XCTAssertEqual(transition.track(at: 1).upper.boundingRect.width, targetWidth, accuracy: 0.001)
                }
            }
        }
    }

    func testOrbitReleaseContinuesFromTheScrubbedFrameOrReturnsToTheSource() throws {
        let transition = JournalOrbitTransition(from: .month, to: .year, direction: -1)
        let drag = JournalOrbitMotion(transition: transition, initialProgress: 0.43)
        let releasedAt = Date(timeIntervalSinceReferenceDate: 100)
        for shouldCommit in [true, false] {
            let motion = try XCTUnwrap(drag.settling(at: releasedAt, shouldCommit: shouldCommit))
            let settlement = try XCTUnwrap(motion.settlement)
            let target: CGFloat = shouldCommit ? 1 : 0
            XCTAssertEqual(motion.transition, transition)
            XCTAssertEqual(motion.progress(at: releasedAt), 0.43, accuracy: 0.001)
            XCTAssertEqual(motion.progress(at: releasedAt + settlement.duration / 2), (0.43 + target) / 2, accuracy: 0.001)
            XCTAssertEqual(motion.progress(at: releasedAt + settlement.duration + 1), target, accuracy: 0.001)
        }
    }

    @MainActor
    func testPlatedFoodUsesItsSilhouetteAndStaysInsideTheRim() throws {
        let canvas = CGRect(x: 0, y: 0, width: 270, height: 200)
        let plateCenter = CGPoint(x: 135, y: 118)
        let photos = [CGSize(width: 140, height: 60), CGSize(width: 100, height: 100), CGSize(width: 60, height: 140)]

        for size in photos {
            let bounds = CGRect(origin: .zero, size: size)
            let photo = UIGraphicsImageRenderer(size: size).image { context in
                UIColor.blue.setFill()
                context.fill(bounds)
            }
            let source = try XCTUnwrap(photo.cgImage)
            let mask = try XCTUnwrap(CGContext(
                data: nil, width: Int(size.width), height: Int(size.height), bitsPerComponent: 8,
                bytesPerRow: Int(size.width), space: CGColorSpaceCreateDeviceGray(),
                bitmapInfo: CGImageAlphaInfo.none.rawValue
            ))
            var rectangleWidth: CGFloat = 0
            for rounded in [false, true] {
                mask.setFillColor(gray: 0, alpha: 1)
                mask.fill(bounds)
                mask.setFillColor(gray: 1, alpha: 1)
                if rounded { mask.fillEllipse(in: bounds) } else { mask.fill(bounds) }
                let foreground = try XCTUnwrap(MealPhotoProcessing.foreground(
                    of: source, mask: try XCTUnwrap(mask.makeImage()), tracesOutline: true
                ))
                let renderer = ImageRenderer(content: MealPhotoArtwork(
                    image: UIImage(cgImage: foreground.image), vessel: .plate, framed: true,
                    foregroundOutline: foreground.outline
                ).frame(width: canvas.width, height: canvas.height))
                let image = try XCTUnwrap(renderer.cgImage)
                let bytes = pixels(image, in: canvas)
                var food = CGRect.null
                var farthest: CGFloat = 0
                for y in 0..<image.height {
                    for x in 0..<image.width {
                        let index = (y * image.width + x) * 4
                        if bytes[index + 2] > 200 && bytes[index] < 30 {
                            food = food.union(CGRect(x: x, y: y, width: 1, height: 1))
                            farthest = max(farthest, hypot((CGFloat(x) + 0.5 - plateCenter.x) / 83,
                                                         (CGFloat(y) + 0.5 - plateCenter.y) / 55))
                        }
                    }
                }

                XCTAssertFalse(food.isEmpty, "\(size)")
                XCTAssertEqual(food.midX, plateCenter.x, accuracy: 1, "\(size)")
                XCTAssertEqual(food.midY, plateCenter.y, accuracy: 1, "\(size)")
                let expectedHeight = food.width * size.height / size.width * 0.92
                XCTAssertEqual(food.height, expectedHeight, accuracy: 4, "\(size)")
                XCTAssertLessThanOrEqual(farthest, 1.02, "\(size)")
                if rounded {
                    XCTAssertGreaterThan(food.width, rectangleWidth * 1.02, "\(size)")
                } else {
                    rectangleWidth = food.width
                }
            }
        }
    }

    func testJournalGroupsAdjacentFullnessAndLimitsEarlierDays() throws {
        var meals = try [
            "2026-11-20T02:00:00Z", "2026-11-23T02:00:00Z", "2026-11-27T11:00:00Z",
            "2026-11-28T00:00:00Z", "2026-11-28T04:00:00Z", "2026-11-28T11:00:00Z",
            "2026-11-28T12:00:00Z"
        ].map { Meal(capturedAt: try date($0), captureTimeZone: timeZone) }
        for index in [2, 3, 4, 6] { meals[index].fullness = .justRight }
        let journal = JournalDays(meals: meals, now: try date("2026-11-28T13:00:00Z"), timeZone: timeZone)

        XCTAssertEqual(journal.recent.count, 2)
        XCTAssertEqual(journal.recent[0].tables.map(\.count), [1])
        XCTAssertEqual(journal.recent[1].tables.map(\.count), [2, 1, 1])
        XCTAssertEqual(journal.precedingDays.flatMap(\.meals).map(\.id), [meals[1].id])
        XCTAssertEqual(journal.months.flatMap(\.meals).map(\.id), meals.map(\.id))
    }

    func testJournalGestureProgressAndHistoryDetent() {
        let steps: [CGFloat] = [0, 30, 76, 105, 132]
        let progress = steps.map { JournalSwipeProgress(distance: -$0) }
        XCTAssertEqual(progress.map(\.isArmed), [false, false, false, false, true])
        XCTAssertEqual(progress.first?.lid, 0)
        XCTAssertEqual(progress.last?.lid, 1)
        XCTAssertTrue(zip(progress, progress.dropFirst()).allSatisfy { $0.tint < $1.tint && $0.lid < $1.lid })
        XCTAssertEqual(progress[2].tint, JournalSwipeProgress(distance: 76).tint)

        let rest = JournalHistoryPull(distance: 0)
        let short = JournalHistoryPull(distance: 64)
        let near = JournalHistoryPull(distance: 144)
        let armed = JournalHistoryPull(distance: 145)
        XCTAssertEqual(rest.cueOpacity, 0)
        XCTAssertEqual(rest.travel, 0)
        XCTAssertFalse(short.isArmed)
        XCTAssertFalse(near.isArmed)
        XCTAssertGreaterThan(short.cueOpacity, 0)
        XCTAssertLessThan(short.travel, 24)
        XCTAssertGreaterThan(near.travel, short.travel)
        XCTAssertTrue(armed.isArmed)
        XCTAssertEqual(armed.travel, 57, accuracy: 0.1)
        XCTAssertEqual(JournalHistoryPull(distance: 400).travel, 70.6, accuracy: 0.1)
    }

    func testHomeFullnessScrubChangesAtEachStepAndKeepsTheChosenMeal() {
        var breakfast = Meal(capturedAt: .distantPast, captureTimeZone: timeZone)
        var lunch = Meal(capturedAt: .now, captureTimeZone: timeZone)
        breakfast.fullness = .justRight
        lunch.fullness = .justRight
        var scrub = HomeFullnessScrub(meals: [breakfast, lunch], anchor: .zero)
        XCTAssertEqual(scrub.meal.id, lunch.id)
        XCTAssertFalse(scrub.hasSelected)

        scrub.move(CGSize(width: 0, height: -42))
        XCTAssertEqual(scrub.meal.id, breakfast.id)
        XCTAssertFalse(scrub.hasSelected)
        scrub.move(CGSize(width: -48, height: -42))
        XCTAssertEqual(scrub.fullness, .tooFull)
        scrub.move(CGSize(width: -96, height: 0))
        XCTAssertEqual(scrub.fullness, .stillHungry)
        scrub.move(CGSize(width: -48, height: 0))
        XCTAssertEqual(scrub.fullness, .tooFull)
        scrub.move(CGSize(width: 48, height: 0))
        XCTAssertEqual(scrub.fullness, .stillHungry)
        XCTAssertEqual(scrub.meal.id, breakfast.id)
        XCTAssertTrue(scrub.hasSelected)
    }

    func testMealKindBoundariesUseCaptureTimeZone() throws {
        let cases: [(String, MealKind)] = [
            ("2026-11-27T20:59:00Z", .dinner),
            ("2026-11-27T21:00:00Z", .breakfast),
            ("2026-11-28T02:59:00Z", .breakfast),
            ("2026-11-28T03:00:00Z", .lunch),
            ("2026-11-28T07:59:00Z", .lunch),
            ("2026-11-28T08:00:00Z", .dinner),
            ("2026-11-28T16:00:00Z", .dinner),
        ]
        for (timestamp, expected) in cases {
            XCTAssertEqual(MealKind.suggested(at: try date(timestamp), in: timeZone), expected)
        }
    }

    @MainActor
    func testHistoryPersistsCaptureInOrderAndUpdatesTheSameMeal() throws {
        let root = temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: root) }
        let store = MealStore(root: root)
        let photo = jpeg()
        let latest = try store.add(CapturedPhoto(
            jpeg: photo, date: try date("2026-11-28T10:00:00Z"), timeZone: timeZone
        ))
        let oldest = try store.add(CapturedPhoto(
            jpeg: photo, date: try date("2026-11-27T23:35:00Z"), timeZone: timeZone
        ))
        let reopened = MealStore(root: root)
        XCTAssertEqual(reopened.meals, [oldest, latest])
        XCTAssertNil(reopened.meals.first?.fullness)
        XCTAssertEqual(oldest.kind, .breakfast)
        XCTAssertEqual(oldest.shareDateLabel, "2026.11.28")
        XCTAssertEqual(oldest.timeLabel, "07:35")
        XCTAssertEqual(try Data(contentsOf: reopened.photoURL(for: oldest)), photo)

        try reopened.recordFullness(.justRight, for: oldest.id)
        try reopened.recordFullness(.tooFull, for: oldest.id)
        XCTAssertEqual(reopened.meals.first?.fullness, .justRight)
        try reopened.updateFullness(.tooFull, for: oldest.id)
        let reversible = try reopened.deleteForUndo(latest.id)
        reopened.reload()
        XCTAssertEqual(reopened.meals.map(\.id), [oldest.id])
        XCTAssertFalse(FileManager.default.fileExists(atPath: reopened.photoURL(for: latest).path))
        try reopened.restore(reversible)
        XCTAssertEqual(reopened.meals.map(\.id), [oldest.id, latest.id])
        XCTAssertEqual(try Data(contentsOf: reopened.photoURL(for: latest)), photo)
        _ = try reopened.deleteForUndo(latest.id)

        let final = MealStore(root: root)
        let updated = try XCTUnwrap(final.meals.first)
        XCTAssertEqual(final.meals.count, 1)
        XCTAssertEqual(updated.id, oldest.id)
        XCTAssertEqual(updated.capturedAt, oldest.capturedAt)
        XCTAssertEqual(updated.captureTimeZone, timeZone)
        XCTAssertEqual(updated.fullness, .tooFull)
        XCTAssertEqual(updated.kind, .breakfast)
        XCTAssertFalse(FileManager.default.fileExists(atPath: final.photoURL(for: latest).path))
        XCTAssertEqual(try Data(contentsOf: final.photoURL(for: updated)), photo)
    }

    @MainActor
    func testShareRequiresFullnessAndRendersCaptureDay() throws {
        let root = temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: root) }
        let store = MealStore(root: root)
        let photo = jpeg()
        let original = try store.add(CapturedPhoto(
            jpeg: photo, date: try date("2024-07-04T23:35:00Z"), timeZone: timeZone
        ))
        let photoURL = store.photoURL(for: original)

        let beforeShare = try Set(FileManager.default.contentsOfDirectory(atPath: root.path))
        XCTAssertThrowsError(try ShareImage.prepare(meal: original, original: photoURL, in: root))
        XCTAssertEqual(try Set(FileManager.default.contentsOfDirectory(atPath: root.path)), beforeShare)
        XCTAssertEqual(try Data(contentsOf: photoURL), photo)

        try store.recordFullness(.tooFull, for: original.id)
        let meal = try XCTUnwrap(MealStore(root: root).meals.first)
        let completed = try ShareImage.prepare(meal: meal, original: photoURL, in: root)
        XCTAssertEqual(completed.mealID, meal.id)
        XCTAssertEqual(completed.fileURL.lastPathComponent, "FullTake-2024.07.05.jpg")

        let output = try XCTUnwrap(UIImage(contentsOfFile: completed.fileURL.path)?.cgImage)
        XCTAssertEqual(output.width, 1038)
        XCTAssertEqual(output.height, 1050)

        let dateRegion = try XCTUnwrap(output.cropping(to: CGRect(x: 725, y: 52, width: 260, height: 89)))
        let request = VNRecognizeTextRequest()
        request.recognitionLanguages = ["zh-Hans", "en-US"]
        try VNImageRequestHandler(cgImage: dateRegion).perform([request])
        let recognizedDates = request.results?.compactMap { $0.topCandidates(1).first?.string.filter { !$0.isWhitespace } }
        XCTAssertEqual(recognizedDates, [meal.monthAndDayLabel.filter { !$0.isWhitespace }])

        var lunch = Meal(capturedAt: try date("2024-07-05T04:15:00Z"), captureTimeZone: timeZone)
        lunch.fullness = meal.fullness
        let differentKind = try ShareImage.prepare(meal: lunch, original: photoURL, in: root)
        var stillHungry = meal
        stillHungry.fullness = .stillHungry
        let differentFullness = try ShareImage.prepare(meal: stillHungry, original: photoURL, in: root)

        let changedKind = try XCTUnwrap(UIImage(contentsOfFile: differentKind.fileURL.path)?.cgImage)
        let changedFullness = try XCTUnwrap(UIImage(contentsOfFile: differentFullness.fileURL.path)?.cgImage)
        let photoRegion = CGRect(x: 280, y: 460, width: 160, height: 120)
        let kindRegion = CGRect(x: 52, y: 80, width: 120, height: 100)
        let catRegion = CGRect(x: 710, y: 490, width: 270, height: 295)
        XCTAssertEqual(pixels(output, in: photoRegion), pixels(changedKind, in: photoRegion))
        XCTAssertEqual(pixels(output, in: photoRegion), pixels(changedFullness, in: photoRegion))
        let middle = pixels(output, in: CGRect(x: 370, y: 530, width: 1, height: 1))
        XCTAssertGreaterThan(Int(middle[2]), Int(middle[0]) + 100)
        XCTAssertNotEqual(pixels(output, in: kindRegion), pixels(changedKind, in: kindRegion))
        XCTAssertEqual(pixels(output, in: kindRegion), pixels(changedFullness, in: kindRegion))
        XCTAssertNotEqual(pixels(output, in: catRegion), pixels(changedFullness, in: catRegion))
    }

    func testJournalActionsFollowTheDisplayedCaptureDayAndExpireAtMidnight() throws {
        let now = try date("2026-11-28T04:00:00Z")
        let pending = Meal(capturedAt: try date("2026-11-27T23:35:00Z"), captureTimeZone: timeZone)
        var completed = pending
        completed.fullness = .justRight
        var yesterday = Meal(capturedAt: try date("2026-11-28T03:00:00Z"),
                             captureTimeZone: try XCTUnwrap(TimeZone(identifier: "America/Los_Angeles")))
        yesterday.fullness = .justRight
        let future = Meal(capturedAt: try date("2026-11-29T04:00:00Z"), captureTimeZone: timeZone)
        let journal = JournalDays(meals: [pending, yesterday, future], now: now, timeZone: timeZone)
        XCTAssertEqual(journal.recent.first { $0.date == journal.today }?.meals, [pending])
        XCTAssertEqual(journal.recent.first { $0.date == journal.yesterday }?.meals, [yesterday])

        let pendingActions = journal.actions(for: pending, now: now)
        XCTAssertTrue(pendingActions.canDelete)
        XCTAssertFalse(pendingActions.canShare)
        XCTAssertEqual(pendingActions.clampedOffset(160), 0)
        XCTAssertEqual(pendingActions.clampedOffset(-160), -152)

        let completedActions = journal.actions(for: completed, now: now)
        XCTAssertTrue(completedActions.canDelete)
        XCTAssertTrue(completedActions.canShare)
        XCTAssertEqual(completedActions.clampedOffset(160), 152)

        let nextMidnight = try date("2026-11-28T16:00:00Z")
        XCTAssertTrue(journal.actions(for: completed, now: nextMidnight - 1).canShare)
        for actions in [journal.actions(for: yesterday, now: now), journal.actions(for: future, now: now),
                        journal.actions(for: completed, now: nextMidnight)] {
            XCTAssertFalse(actions.canDelete)
            XCTAssertFalse(actions.canShare)
            XCTAssertEqual(actions.clampedOffset(-160), 0)
            XCTAssertEqual(actions.clampedOffset(160), 0)
        }
    }

    @MainActor
    func testShareClothRepeatsFourRowsWithoutDuplicatingTheSeam() throws {
        for kind in [MealKind.breakfast, .lunch, .dinner] {
            let renderer = ImageRenderer(content: JournalCloth(kind: kind, tiled: true).frame(width: 382, height: 384))
            renderer.scale = 2
            let image = try XCTUnwrap(renderer.uiImage?.cgImage)
            let repeatArea = CGRect(x: 0, y: 0, width: 764, height: 256)
            let first = pixels(image, in: repeatArea)
            XCTAssertTrue(first.contains { $0 != 0 })
            XCTAssertTrue(first == pixels(image, in: repeatArea.offsetBy(dx: 0, dy: 256)), "\(kind) first seam")
            XCTAssertTrue(first == pixels(image, in: repeatArea.offsetBy(dx: 0, dy: 512)), "\(kind) second seam")
        }
    }

    @MainActor
    func testCompactPhotoAndOptionalMaskPersistAndDeleteTogether() throws {
        let root = temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: root) }
        let source = try XCTUnwrap(UIImage(data: jpeg())?.cgImage)
        let original = try XCTUnwrap(MealPhotoProcessing.encode(source, as: .heic, quality: 0.88))
        let width = 65
        let height = 49
        let bitmap = try XCTUnwrap(CGContext(data: nil, width: width, height: height, bitsPerComponent: 8,
                                             bytesPerRow: 0, space: CGColorSpaceCreateDeviceGray(), bitmapInfo: 0))
        bitmap.setFillColor(gray: 1, alpha: 1)
        bitmap.fill(CGRect(x: 12, y: 9, width: 42, height: 30))
        bitmap.setFillColor(gray: 0, alpha: 1)
        bitmap.fill(CGRect(x: 25, y: 16, width: 12, height: 12))
        let mask = try XCTUnwrap(MealPhotoProcessing.encode(try XCTUnwrap(bitmap.makeImage()), as: .png))
        let capture = CapturedPhoto(jpeg: jpeg(), date: .now, timeZone: timeZone)
        let store = MealStore(root: root)
        let meal = try store.add(capture, prepared: PreparedMealPhoto(
            original: original, format: .heic, cutout: .init(mask: mask, vessel: .bowl)
        ))
        let reopened = MealStore(root: root)
        XCTAssertFalse(reopened.loadFailed)
        XCTAssertEqual(reopened.meals, [meal])
        let asset = reopened.photoAsset(for: meal)
        XCTAssertEqual(asset.original.pathExtension, "heic")
        XCTAssertEqual(try Data(contentsOf: asset.original), original)
        let directory = asset.original.deletingLastPathComponent()
        let maskURL = directory.appending(path: MealPhotoAsset.maskFilename)
        XCTAssertEqual(Set(try FileManager.default.contentsOfDirectory(atPath: directory.path)),
                       ["photo.heic", "mask.png", "meal.json"])

        let plated = try XCTUnwrap(asset.artwork(maxPixels: 400, originalOnly: false))
        XCTAssertEqual(plated.vessel, .bowl)
        let cutout = try XCTUnwrap(plated.image.cgImage)
        let center = CGRect(x: cutout.width / 2, y: cutout.height / 2, width: 1, height: 1)
        XCTAssertEqual(pixels(cutout, in: center)[3], 0)
        XCTAssertTrue(pixels(cutout, in: CGRect(x: 20, y: 20, width: 1, height: 1))[3] > 240)
        let whole = try XCTUnwrap(asset.artwork(maxPixels: 400, originalOnly: true))
        XCTAssertEqual(whole.image.cgImage?.width, 400)
        XCTAssertNil(whole.vessel)

        XCTAssertThrowsError(try ShareImage.prepare(meal: meal, original: asset.original, in: root))

        XCTAssertEqual(meal.photoStyle, .plated)
        XCTAssertNil(meal.prefersOriginalPhoto)
        let choseOriginal = try reopened.add(
            PreparedMealPhoto(original: original, format: .heic, cutout: .init(mask: mask, vessel: .bowl)),
            capturedAt: meal.capturedAt, timeZone: meal.captureTimeZone, photoStyle: .original
        )
        try reopened.recordFullness(.justRight, for: meal.id)
        try reopened.recordFullness(.justRight, for: choseOriginal.id)
        let reopenedAgain = MealStore(root: root)
        let originalStyle = try XCTUnwrap(reopenedAgain.meals.first(where: { $0.id == choseOriginal.id }))
        XCTAssertEqual(originalStyle.photoStyle, .original)
        XCTAssertEqual(originalStyle.fullness, .justRight)
        XCTAssertEqual(originalStyle.vessel, .bowl)
        let originalAsset = reopenedAgain.photoAsset(for: originalStyle)
        XCTAssertNil(originalAsset.vessel)
        XCTAssertEqual(try Data(contentsOf: originalAsset.original), original)
        let originalMaskURL = originalAsset.original.deletingLastPathComponent().appending(path: MealPhotoAsset.maskFilename)
        XCTAssertEqual(try Data(contentsOf: originalMaskURL), mask)
        let originalShare = try ShareImage.prepare(meal: originalStyle, original: originalAsset.original,
                                                   artwork: originalAsset, in: root)
        let platedStyle = try XCTUnwrap(reopenedAgain.meals.first(where: { $0.id == meal.id }))
        XCTAssertEqual(platedStyle.photoStyle, .plated)
        XCTAssertEqual(platedStyle.fullness, .justRight)
        let platedShare = try ShareImage.prepare(meal: platedStyle, original: asset.original,
                                                 artwork: reopenedAgain.photoAsset(for: platedStyle), in: root)
        XCTAssertNotEqual(try Data(contentsOf: originalShare.fileURL), try Data(contentsOf: platedShare.fileURL))
        try reopened.delete(choseOriginal.id)

        try FileManager.default.removeItem(at: maskURL)
        XCTAssertNil(asset.artwork(maxPixels: 400, originalOnly: false)?.vessel)
        XCTAssertEqual(asset.artwork(maxPixels: 400, originalOnly: false)?.framed, true)
        try mask.write(to: maskURL)
        try reopened.delete(meal.id)
        XCTAssertFalse(FileManager.default.fileExists(atPath: directory.path))
        XCTAssertTrue(MealStore(root: root).meals.isEmpty)
    }

    func testPrepareIsolatesFullTakeSampleAndRejectsUnreadableData() throws {
        XCTAssertThrowsError(try MealPhotoProcessing.prepare(Data()))
        let bundle = Bundle(for: Self.self)
        let url = try XCTUnwrap(bundle.url(forResource: "meal", withExtension: "jpg"))
        let input = try Data(contentsOf: url)
        let foodModel = try XCTUnwrap(FoodCoverageModel.bundled)
        let image = try XCTUnwrap(UIImage(data: input)?.cgImage)
        XCTAssertNotNil(try foodModel.coverage(for: image))
        let prepared = try MealPhotoProcessing.prepare(input)
        XCTAssertLessThanOrEqual(prepared.original.count, input.count)
        #if targetEnvironment(simulator)
        XCTAssertNotNil(MealSubjectModel.bundled)
        #else
        let secondary = try XCTUnwrap(MealSubjectModel.bundled)
        let cutout = try XCTUnwrap(prepared.cutout)
        XCTAssertEqual(cutout.vessel, .bowl)
        XCTAssertLessThan(cutout.mask.count, 30_000)
        XCTAssertNotNil(try secondary.mask(for: image))
        #endif
    }

    @MainActor
    func testImportedPhotoUsesCaptureDateAndOffsetWhenAvailable() throws {
        let image = try XCTUnwrap(UIImage(data: jpeg())?.cgImage)
        let encoded = NSMutableData()
        let destination = try XCTUnwrap(CGImageDestinationCreateWithData(
            encoded, UTType.jpeg.identifier as CFString, 1, nil
        ))
        CGImageDestinationAddImage(destination, image, [
            kCGImagePropertyExifDictionary: [
                kCGImagePropertyExifDateTimeOriginal: "2024:07:04 22:40:00",
                kCGImagePropertyExifOffsetTimeOriginal: "-03:30"
            ]
        ] as CFDictionary)
        XCTAssertTrue(CGImageDestinationFinalize(destination))

        let importedAt = try date("2026-12-01T12:00:00Z")
        let (capturedAt, captureZone) = MealPhotoProcessing.captureTimestamp(
            in: encoded as Data, fallbackDate: importedAt, timeZone: timeZone
        )
        XCTAssertEqual(capturedAt, try date("2024-07-05T02:10:00Z"))
        XCTAssertEqual(captureZone.secondsFromGMT(for: capturedAt), -12_600)
        let meal = Meal(capturedAt: capturedAt, captureTimeZone: captureZone)
        XCTAssertEqual(meal.shareDateLabel, "2024.07.04")
        XCTAssertEqual(meal.kind, .dinner)

        let (fallbackDate, fallbackZone) = MealPhotoProcessing.captureTimestamp(
            in: jpeg(), fallbackDate: importedAt, timeZone: timeZone
        )
        XCTAssertEqual(fallbackDate, importedAt)
        XCTAssertEqual(fallbackZone, timeZone)
    }

    @MainActor
    func testImportedHEICAndPNGProduceMatchingStoredFormats() throws {
        let image = try XCTUnwrap(UIImage(data: jpeg())?.cgImage)
        for type in [UTType.heic, .png] {
            let input = try XCTUnwrap(MealPhotoProcessing.encode(image, as: type))
            let prepared = try MealPhotoProcessing.prepare(input, model: { nil }, foodModel: { nil })
            let source = try XCTUnwrap(CGImageSourceCreateWithData(prepared.original as CFData, nil))
            let expectedType = prepared.format == .heic ? UTType.heic : .jpeg
            XCTAssertEqual(CGImageSourceGetType(source) as String?, expectedType.identifier)
            XCTAssertNotNil(MealPhotoProcessing.downsample(source, maxPixels: 400))
        }
    }

    @MainActor
    func testLargeImportedPhotoUsesSmallerStorageDimensions() throws {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let size = CGSize(width: 1800, height: 2400)
        let input = UIGraphicsImageRenderer(size: size, format: format).pngData { context in
            UIColor.systemBlue.setFill()
            context.fill(CGRect(origin: .zero, size: size))
        }
        let prepared = try MealPhotoProcessing.prepare(input, model: { nil }, foodModel: { nil })
        let source = try XCTUnwrap(CGImageSourceCreateWithData(prepared.original as CFData, nil))
        let stored = try XCTUnwrap(CGImageSourceCreateImageAtIndex(source, 0, nil))

        XCTAssertEqual(stored.width, 1440)
        XCTAssertEqual(stored.height, 1920)
    }

    func testSoupNeedsNoodleEvidenceAndASingleCenteredMeal() {
        let side = FoodCoverageEvidence.side
        var mask = Array(repeating: UInt8(0), count: side * side)
        for y in 18..<78 {
            for x in 18..<78 { mask[y * side + x] = 255 }
        }
        let centered = FoodCoverageEvidence(normal: mask, mirrored: mask)
        let noodles: [String: Float] = ["soup": 0.86, "bowl": 0.9, "ramen": 0.7]
        func style(_ labels: [String: Float], coverage: FoodCoverageEvidence?, multiple: Bool = false,
                   aspect: Double = 1) -> MealPhotoStyle? {
            MealPhotoProcessing.fullPhotoPresentation(labels: labels, aspect: aspect, coverage: coverage,
                                                       multipleSubjects: multiple)?.style
        }
        XCTAssertEqual(style(noodles, coverage: centered), .porcelain)
        XCTAssertEqual(style(noodles, coverage: nil), .paper)
        XCTAssertEqual(style(noodles, coverage: centered, multiple: true), .paper)
        XCTAssertEqual(style(noodles, coverage: centered, aspect: 1.8), .paper)
        XCTAssertEqual(style(["soup": 0.8, "bowl": 0.9], coverage: centered), .paper)
        XCTAssertEqual(style(["soup": 0.8, "ramen": 0.7, "cookware": 0.6], coverage: centered), .paper)
        XCTAssertNil(style(["food": 0.9, "plate": 0.8], coverage: centered))

        func group(offset: Int) -> FoodCoverageEvidence {
            var dishes = Array(repeating: UInt8(0), count: side * side)
            for x in [offset, side - offset - 14] {
                for y in [offset, side - offset - 14] {
                    for row in y..<(y + 14) {
                        for column in x..<(x + 14) { dishes[row * side + column] = 255 }
                    }
                }
            }
            return FoodCoverageEvidence(normal: dishes, mirrored: dishes)
        }
        XCTAssertTrue(group(offset: 3).hasDistributedDishes(aspect: 1))
        XCTAssertFalse(group(offset: 23).hasDistributedDishes(aspect: 1))
        XCTAssertEqual(style(noodles, coverage: group(offset: 3)), .paper)
    }

    @MainActor
    func testPaperAndPorcelainSurviveReloadAndShareWithoutChangingOriginals() throws {
        let root = temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: root) }
        let data = jpeg()
        let store = MealStore(root: root)
        let legacy = try store.add(CapturedPhoto(jpeg: data, date: .now, timeZone: timeZone))
        XCTAssertFalse(String(decoding: try JSONEncoder().encode(legacy), as: UTF8.self).contains("photoFinish"))
        for presentation in [PreparedMealPhoto.Presentation.paper, .porcelain] {
            let prepared = PreparedMealPhoto(original: data, format: .jpeg, presentation: presentation)
            let meal = try store.add(prepared, capturedAt: legacy.capturedAt, timeZone: timeZone)
            let raw = try store.add(prepared, capturedAt: legacy.capturedAt, timeZone: timeZone, photoStyle: .original)
            try store.recordFullness(.justRight, for: meal.id)
            try store.recordFullness(.justRight, for: raw.id)
            let reopened = MealStore(root: root)
            XCTAssertFalse(reopened.loadFailed)
            XCTAssertEqual(reopened.meals.first { $0.id == legacy.id }?.photoStyle, .original)
            let styled = try XCTUnwrap(reopened.meals.first { $0.id == meal.id })
            let original = try XCTUnwrap(reopened.meals.first { $0.id == raw.id })
            XCTAssertEqual(styled.photoStyle, presentation.style)
            XCTAssertEqual(original.photoStyle, .original)
            let asset = reopened.photoAsset(for: styled)
            XCTAssertEqual(try Data(contentsOf: asset.original), data)
            XCTAssertEqual(asset.artwork(maxPixels: 300, originalOnly: true)?.style, .original)
            XCTAssertEqual(asset.artwork(maxPixels: 300, originalOnly: false)?.style, presentation.style)
            XCTAssertEqual(try FileManager.default.contentsOfDirectory(
                atPath: asset.original.deletingLastPathComponent().path).count, 2)
            let decorated = try ShareImage.prepare(meal: styled, original: asset.original, artwork: asset, in: root)
            let plain = try ShareImage.prepare(meal: original, original: reopened.photoURL(for: original),
                                               artwork: reopened.photoAsset(for: original), in: root)
            XCTAssertNotEqual(try Data(contentsOf: decorated.fileURL), try Data(contentsOf: plain.fileURL))
            let deletion = try reopened.deleteForUndo(styled.id)
            try reopened.restore(deletion)
            XCTAssertEqual(reopened.meals.first { $0.id == meal.id }?.photoStyle, presentation.style)
        }
    }

    @MainActor
    func testJournalPhotoSizesLeaveTheStitchVisible() {
        for aspect: CGFloat in [4 / 3, 1.5, 16 / 9] {
            XCTAssertEqual(JournalPhotoFinish.journalScale(style: .paper, aspect: aspect), 1.43)
        }
        for aspect: CGFloat in [0.67, 0.75, 1] {
            XCTAssertEqual(JournalPhotoFinish.journalScale(style: .paper, aspect: aspect), 1.09)
        }
        XCTAssertEqual(JournalPhotoFinish.journalScale(style: .porcelain, aspect: 1), 1.18)
        for aspect: CGFloat in [0.5, 0.9, 1, 1.01, 1.25, 4 / 3, 1.5, 2] {
            let scale = JournalPhotoFinish.journalScale(style: .paper, aspect: aspect)
            let width = 241 * min(1, aspect) + 16
            let height = 241 * min(1, 1 / aspect) + 34
            let lift: CGFloat = aspect > 1 ? 3 : 0
            let projected = height * cos(CGFloat.pi / 45) + width * sin(CGFloat.pi / 45) - 2 * lift
            XCTAssertLessThan(projected / 300 * scale * 382 * 0.31, 132)
        }
    }

    func testFoodCoverageRejectsOmittedSideAndClippedSubject() {
        let side = FoodCoverageEvidence.side
        var main = Array(repeating: UInt8(0), count: side * side)
        for y in 26..<61 {
            for x in 20..<55 { main[y * side + x] = 255 }
        }
        var complete = main
        for y in 37..<44 {
            for x in 66..<73 { complete[y * side + x] = 255 }
        }

        let meal = FoodCoverageEvidence(normal: complete, mirrored: complete)
        XCTAssertTrue(meal.canRecover)
        XCTAssertTrue(meal.preservesMeal(complete))
        XCTAssertFalse(meal.preservesMeal(main))

        var clipped = complete
        for x in 20..<40 { clipped[x] = 255 }
        let edge = FoodCoverageEvidence(normal: clipped, mirrored: clipped)
        XCTAssertFalse(edge.canRecover)
        XCTAssertFalse(edge.preservesMeal(clipped))

        var croppedInset = complete
        for y in 5..<13 {
            for x in 20..<55 { croppedInset[y * side + x] = 255 }
        }
        var insetSource = croppedInset
        for x in 20..<55 { insetSource[3 * side + x] = 255 }
        let insetEdge = FoodCoverageEvidence(normal: insetSource, mirrored: insetSource)
        XCTAssertFalse(insetEdge.preservesMeal(croppedInset))
    }

    func testCarouselKeepsAnUnwrappedPositionAndLoadsOldActivities() throws {
        let payload = Data(#"{"fullness":"stillHungry","saved":false}"#.utf8)
        var state = try JSONDecoder().decode(MealActivityAttributes.ContentState.self, from: payload)
        XCTAssertTrue(state.matchesSelection(.stillHungry, revision: 0))
        for (offset, fullness) in [Fullness.tooFull, .justRight, .stillHungry].enumerated() {
            state.shift(.previous)
            XCTAssertEqual(state.position, -1 - offset)
            XCTAssertEqual(state.fullness, fullness)
        }
        for (offset, fullness) in [Fullness.justRight, .tooFull, .stillHungry, .justRight].enumerated() {
            state.shift(.next)
            XCTAssertEqual(state.position, -2 + offset)
            XCTAssertEqual(state.fullness, fullness)
        }
        state.shift(.previous)
        XCTAssertEqual(state.position, 0)
        XCTAssertEqual(state.fullness, .stillHungry)
        XCTAssertEqual(state.revision, 8)
        XCTAssertFalse(state.matchesSelection(.stillHungry, revision: 0))
        XCTAssertFalse(state.matchesSelection(.justRight, revision: state.revision))
        XCTAssertTrue(state.matchesSelection(.stillHungry, revision: state.revision))
        let encoded = try JSONEncoder().encode(state)
        XCTAssertEqual(try JSONDecoder().decode(MealActivityAttributes.ContentState.self, from: encoded), state)
    }

    private func date(_ value: String) throws -> Date {
        try XCTUnwrap(ISO8601DateFormatter().date(from: value))
    }

    private func temporaryDirectory() -> URL {
        FileManager.default.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
    }

    @MainActor
    private func jpeg() -> Data {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        return UIGraphicsImageRenderer(size: CGSize(width: 400, height: 300), format: format)
            .jpegData(withCompressionQuality: 0.9) { context in
                UIColor.systemBlue.setFill()
                context.fill(CGRect(x: 0, y: 0, width: 400, height: 300))
            }
    }

    private func pixels(_ image: CGImage, in rect: CGRect) -> [UInt8] {
        let width = Int(rect.width)
        let height = Int(rect.height)
        var bytes = [UInt8](repeating: 0, count: width * height * 4)
        if let crop = image.cropping(to: rect) {
            bytes.withUnsafeMutableBytes { buffer in
                let context = CGContext(
                    data: buffer.baseAddress, width: width, height: height, bitsPerComponent: 8,
                    bytesPerRow: width * 4, space: CGColorSpaceCreateDeviceRGB(),
                    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
                )
                context?.draw(crop, in: CGRect(origin: .zero, size: rect.size))
            }
        }
        return bytes
    }
}

extension MealTests {
    @MainActor
    func testSatietySheetUsesOneScaleAndKeepsAllThreeStatesInOrder() throws {
        let png = sheetFixture()
        let sheet = try SatietySheet.read(png)
        XCTAssertEqual(sheet.tiles.count, 3)
        let images = try sheet.tiles.map { tile in try XCTUnwrap(UIImage(data: tile)?.cgImage) }
        let samples = images.map { centerRGBA($0) }
        XCTAssertGreaterThan(samples[0][0], 180)
        XCTAssertGreaterThan(samples[1][1], 180)
        XCTAssertGreaterThan(samples[2][2], 180)
        for image in images {
            XCTAssertEqual(image.width, 384)
            XCTAssertEqual(image.height, 384)
            XCTAssertEqual(pixelRGBA(image, x: 0, y: 0)[3], 0)
        }
        XCTAssertGreaterThan(pixelRGBA(images[0], x: 110, y: 192)[3], 0)
        XCTAssertEqual(pixelRGBA(images[2], x: 110, y: 192)[3], 0)
    }

    @MainActor
    func testSatietySheetRejectsInvalidFilesAndMissingOrCrossingPanels() throws {
        let cases: [(Data, SatietySheet.ImportError)] = [
            (Data([1, 2, 3]), .png),
            (sheetFixture(size: CGSize(width: 600, height: 200)), .size),
            (sheetFixture(opaque: true), .opaque),
            (sheetFixture(omitted: 1), .empty(.justRight)),
            (sheetFixture(crosses: true), .edges(.stillHungry))
        ]
        for (data, expected) in cases {
            XCTAssertThrowsError(try SatietySheet.read(data)) { error in
                XCTAssertEqual(error as? SatietySheet.ImportError, expected)
            }
        }
    }

    @MainActor
    private func sheetFixture(size: CGSize = CGSize(width: 768, height: 256),
                              opaque: Bool = false, omitted: Int? = nil, crosses: Bool = false) -> Data {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = opaque
        return UIGraphicsImageRenderer(size: size, format: format).pngData { context in
            let colors: [UIColor] = [.red, .green, .blue]
            for (index, color) in colors.enumerated() where index != omitted {
                color.setFill()
                let x = crosses && index == 0 ? 239 : CGFloat(index) * 256 + 42
                context.fill(CGRect(x: x, y: 38 + CGFloat(index) * 16, width: 170 - CGFloat(index) * 56, height: 140))
            }
        }
    }

    private func centerRGBA(_ image: CGImage) -> [UInt8] {
        pixelRGBA(image, x: image.width / 2, y: image.height / 2)
    }

    private func pixelRGBA(_ image: CGImage, x: Int, y: Int) -> [UInt8] {
        guard let pixel = image.cropping(to: CGRect(x: x, y: y, width: 1, height: 1)) else { return [] }
        var rgba = [UInt8](repeating: 0, count: 4)
        rgba.withUnsafeMutableBytes { bytes in
            let context = CGContext(data: bytes.baseAddress, width: 1, height: 1, bitsPerComponent: 8,
                                    bytesPerRow: 4, space: CGColorSpaceCreateDeviceRGB(),
                                    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
            context?.draw(pixel, in: CGRect(x: 0, y: 0, width: 1, height: 1))
        }
        return rgba
    }
}


extension MealTests {
    @MainActor
    func testStoreKitPurchasePersistsWholeStyleSetAndResetsIt() async throws {
        let config = try XCTUnwrap(Bundle(for: Self.self).url(forResource: "Personalization", withExtension: "storekit"))
        let session = try SKTestSession(contentsOf: config)
        session.disableDialogs = true
        session.clearTransactions()
        defer { session.clearTransactions() }

        let suite = "FullTake.Settings." + UUID().uuidString
        let preferences = try XCTUnwrap(UserDefaults(suiteName: suite))
        let location = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
            .appending(path: "Styles.plist")
        defer {
            preferences.removePersistentDomain(forName: suite)
            try? FileManager.default.removeItem(at: location.deletingLastPathComponent())
        }

        let app = AppSettings(preferences: preferences, styleURL: location)
        await app.refreshEntitlement()
        XCTAssertFalse(app.hasPersonalization)
        let sheet = try SatietySheet.read(sheetFixture())
        XCTAssertThrowsError(try app.apply(sheet))

        let result = try await app.buyPersonalization()
        XCTAssertEqual(result, .completed)
        try app.apply(sheet)
        XCTAssertEqual(app.artwork.count, 3)
        let saved = try Data(contentsOf: location)
        XCTAssertThrowsError(try app.apply(SatietySheet(tiles: [Data()])))
        XCTAssertEqual(try Data(contentsOf: location), saved)
        XCTAssertEqual(app.artwork.count, 3)

        let relaunched = AppSettings(preferences: preferences, styleURL: location)
        await relaunched.refreshEntitlement()
        XCTAssertTrue(relaunched.hasPersonalization)
        XCTAssertEqual(relaunched.artwork.count, 3)
        try relaunched.resetArtwork()
        try relaunched.resetArtwork()
        XCTAssertTrue(relaunched.artwork.isEmpty)
        XCTAssertFalse(FileManager.default.fileExists(atPath: location.path))
    }
}
