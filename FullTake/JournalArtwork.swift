import SwiftUI
import UIKit
import UIKit.UIGestureRecognizerSubclass

struct JournalCloth: View {
    static let aspectRatio: CGFloat = 382.0 / 142
    // The 764 × 284 assets contain four complete staggered rows, followed by a partial repeat.
    private static let repeatHeightFraction: CGFloat = 256.0 / 284

    let kind: MealKind
    var tiled = false

    var body: some View {
        GeometryReader { geometry in
            if tiled, geometry.size.width > 0 {
                let imageHeight = geometry.size.width / Self.aspectRatio
                let repeatHeight = imageHeight * Self.repeatHeightFraction
                let count = max(1, Int(ceil(geometry.size.height / repeatHeight)))
                VStack(spacing: 0) {
                    ForEach(0..<count, id: \.self) { _ in
                        Image(decorative: asset)
                            .resizable()
                            .frame(width: geometry.size.width, height: imageHeight)
                            .frame(height: repeatHeight, alignment: .top)
                            .clipped()
                    }
                }
                .frame(height: geometry.size.height, alignment: .top)
                .clipped()
            } else {
                Image(decorative: asset)
                    .resizable()
                    .scaledToFill()
                    .frame(width: geometry.size.width, height: geometry.size.height)
                    .clipped()
            }
        }
        .accessibilityHidden(true)
    }

    private var asset: String {
        switch kind {
        case .breakfast: "BreakfastCloth"
        case .lunch: "LunchCloth"
        case .dinner: "DinnerCloth"
        }
    }
}

struct JournalStitch: View {
    var body: some View {
        RoundedRectangle(cornerRadius: 3)
            .strokeBorder(Color(rgb: 0xFFF9DF).opacity(0.58),
                          style: StrokeStyle(lineWidth: 1, dash: [3, 2]))
            .padding(5)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}

struct JournalPaw: View {
    var body: some View {
        Image(decorative: "JournalPaw")
            .resizable()
            .scaledToFit()
    }
}

struct JournalDays {
    struct Day: Identifiable {
        let date: Date
        let meals: [Meal]

        var id: Date { date }

        var tables: [[Meal]] {
            var tables: [[Meal]] = []
            for meal in meals {
                if let fullness = meal.fullness, tables.last?.last?.fullness == fullness {
                    tables[tables.count - 1].append(meal)
                } else {
                    tables.append([meal])
                }
            }
            return tables
        }
    }

    struct Month: Identifiable {
        let date: Date
        let days: [Day]

        var id: Date { date }
        var meals: [Meal] { days.flatMap(\.meals) }
    }

    let days: [Day]
    let calendar: Calendar
    let today: Date

    init(meals: [Meal], now: Date, timeZone: TimeZone = .current) {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        calendar.firstWeekday = 2
        calendar.minimumDaysInFirstWeek = 4
        self.calendar = calendar
        today = calendar.startOfDay(for: now)

        let grouped = Dictionary(grouping: meals) { Self.day(of: $0, in: calendar) }
        days = grouped.keys.sorted().map { Day(date: $0, meals: grouped[$0, default: []]) }
    }

    func actions(for meal: Meal, now: Date) -> JournalMealActions {
        let isToday = Self.day(of: meal, in: calendar) == calendar.startOfDay(for: now)
        return JournalMealActions(meal: meal, isToday: isToday)
    }

    private static func day(of meal: Meal, in calendar: Calendar) -> Date {
        var captureCalendar = calendar
        captureCalendar.timeZone = meal.captureTimeZone
        let dateParts = captureCalendar.dateComponents([.year, .month, .day], from: meal.capturedAt)
        return calendar.date(from: dateParts) ?? calendar.startOfDay(for: meal.capturedAt)
    }

    var yesterday: Date { calendar.date(byAdding: .day, value: -1, to: today) ?? today }
    var recent: [Day] { days.filter { (yesterday...today).contains($0.date) } }

    var precedingDays: [Day] {
        let boundary = calendar.date(byAdding: .day, value: -6, to: today) ?? yesterday
        return days.filter { (boundary..<yesterday).contains($0.date) }
    }

    var months: [Month] {
        months(containing: days)
    }

    func months(containing days: [Day]) -> [Month] {
        let grouped = Dictionary(grouping: days) { month(of: $0.date) }
        return grouped.keys.sorted().map { Month(date: $0, days: grouped[$0, default: []]) }
    }

    func month(of date: Date) -> Date {
        calendar.dateInterval(of: .month, for: date)?.start ?? date
    }

    func week(of date: Date) -> DateInterval? {
        calendar.dateInterval(of: .weekOfYear, for: date)
    }
}

struct JournalMealActions: Equatable {
    let canDelete: Bool
    let canShare: Bool

    init(meal: Meal, isToday: Bool) {
        canDelete = isToday
        canShare = isToday && meal.fullness != nil
    }

    func clampedOffset(_ distance: CGFloat) -> CGFloat {
        min(canShare ? 152 : 0, max(canDelete ? -152 : 0, distance))
    }
}

struct JournalThumbnail: View {
    let asset: MealPhotoAsset
    var plated = true

    var body: some View {
        if plated, asset.style != .original {
            MealPhotoView(asset: asset, maxPixels: 360, onCloth: true)
        } else {
            MealPhotoView(asset: asset, maxPixels: 360, originalOnly: true)
        }
    }
}

struct JournalSwipeProgress {
    static let revealDistance: CGFloat = 76
    static let confirmDistance: CGFloat = 132

    let distance: CGFloat

    var isArmed: Bool { abs(distance) >= Self.confirmDistance }
    var tint: CGFloat { eased(from: 0, to: Self.confirmDistance) }
    var lid: CGFloat { eased(from: 18, to: Self.confirmDistance) }

    private func eased(from start: CGFloat, to end: CGFloat) -> CGFloat {
        let t = min(1, max(0, (abs(distance) - start) / (end - start)))
        return t * t * (3 - 2 * t)
    }
}

struct JournalTrash: View {
    let progress: CGFloat
    let ink: Color

    var body: some View {
        ZStack(alignment: .topLeading) {
            let body = UnevenRoundedRectangle(topLeadingRadius: 3, bottomLeadingRadius: 10,
                                              bottomTrailingRadius: 10, topTrailingRadius: 3)
            body.fill(Palette.adaptive(0xFFFBF1, dark: 0xF5D7C9).opacity(0.19))
                .overlay(alignment: .bottom) {
                    body.strokeBorder(ink.opacity(0.12), lineWidth: 5)
                        .mask(alignment: .bottom) { Rectangle().frame(height: 5) }
                }
                .overlay { body.strokeBorder(ink, lineWidth: 2) }
                .overlay {
                    HStack(spacing: 10) {
                        Capsule().frame(width: 1)
                        Capsule().frame(width: 1)
                    }
                    .frame(height: 12)
                    .foregroundStyle(ink.opacity(0.64))
                }
                .frame(width: 28, height: 25)
                .offset(x: 10, y: 17)
            ZStack(alignment: .topLeading) {
                UnevenRoundedRectangle(topLeadingRadius: 3, topTrailingRadius: 3)
                    .strokeBorder(ink, lineWidth: 1.5)
                    .frame(width: 11, height: 7)
                    .frame(height: 5, alignment: .top)
                    .clipped()
                    .offset(x: 11, y: 1)
                Capsule()
                    .fill(Palette.adaptive(0xF9E9D8, dark: 0x754136))
                    .overlay { Capsule().strokeBorder(ink, lineWidth: 2) }
                    .frame(width: 34, height: 6)
                    .offset(y: 6)
                Circle().fill(ink).frame(width: 3, height: 3).offset(x: 30, y: 8)
            }
            .frame(width: 34, height: 12, alignment: .topLeading)
            .rotationEffect(.degrees(35 * progress), anchor: UnitPoint(x: 31.0 / 34, y: 0.90))
            .offset(x: 7, y: 7)
        }
        .frame(width: 48, height: 43, alignment: .topLeading)
        .accessibilityHidden(true)
    }
}

@MainActor
final class JournalScrollActivity {
    weak var viewport: UIScrollView?
    var todayTop: CGFloat?

    var isUserScrolling: Bool {
        guard let viewport else { return false }
        return viewport.isDragging || viewport.isDecelerating
    }

    var isTrackingOrScrolling: Bool {
        viewport?.isTracking == true || isUserScrolling
    }
}

struct JournalHistoryPullRegion: UIViewRepresentable {
    let activity: JournalScrollActivity
    let enabled: Bool
    let onChange: (CGFloat) -> Void
    let onEnd: (CGFloat?) -> Void

    func makeUIView(context: Context) -> ProbeView {
        let view = ProbeView()
        view.activity = activity
        view.isUserInteractionEnabled = false
        return view
    }

    func updateUIView(_ view: ProbeView, context: Context) {
        view.enabled = enabled
        view.onChange = onChange
        view.onEnd = onEnd
        view.bindViewport()
    }

    final class ProbeView: UIView, UIGestureRecognizerDelegate {
        weak var activity: JournalScrollActivity?
        var enabled = false
        var onChange: ((CGFloat) -> Void)?
        var onEnd: ((CGFloat?) -> Void)?
        private weak var viewport: UIScrollView?
        private lazy var pull: DownwardPull = {
            let recognizer = DownwardPull(target: self, action: #selector(didPull(_:)))
            recognizer.delegate = self
            return recognizer
        }()

        override func didMoveToWindow() {
            super.didMoveToWindow()
            bindViewport()
        }

        func bindViewport() {
            let next = window == nil ? nil : enclosingJournalScrollView
            let host = next == nil ? nil : window
            guard viewport !== next || pull.view !== host else { return }
            if activity?.viewport === viewport { activity?.viewport = nil }
            pull.view?.removeGestureRecognizer(pull)
            viewport = next
            if let viewport, let host {
                activity?.viewport = viewport
                host.addGestureRecognizer(pull)
                viewport.panGestureRecognizer.require(toFail: pull)
            }
        }

        func gestureRecognizer(_ recognizer: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
            guard enabled, let viewport, viewport.bounds.contains(touch.location(in: viewport)) else { return false }
            let insets = viewport.adjustedContentInset
            let canScrollToday = viewport.contentSize.height + insets.top + insets.bottom > viewport.bounds.height + 8
            return !canScrollToday || viewport.contentOffset.y <= -insets.top + 8
        }

        @objc private func didPull(_ recognizer: DownwardPull) {
            let distance = recognizer.distance
            switch recognizer.state {
            case .began, .changed: onChange?(distance)
            case .ended: onEnd?(distance)
            case .cancelled, .failed: onEnd?(nil)
            default: break
            }
        }
    }

    // Decide from actual touch movement so the scroll view can still take every other direction.
    final class DownwardPull: UIGestureRecognizer {
        private var finger: UITouch?
        private var origin = CGPoint.zero
        private(set) var distance: CGFloat = 0

        override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent) {
            guard finger == nil, touches.count == 1, let touch = touches.first else {
                state = state == .possible ? .failed : .cancelled
                return
            }
            finger = touch
            origin = touch.location(in: view)
        }

        override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent) {
            guard let finger, touches.contains(finger) else { return }
            let point = finger.location(in: view)
            let horizontal = abs(point.x - origin.x)
            let vertical = point.y - origin.y
            distance = max(0, vertical)
            if state == .possible {
                guard max(horizontal, abs(vertical)) >= 8 else { return }
                state = vertical > horizontal * 1.25 ? .began : .failed
            } else {
                state = .changed
            }
        }

        override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent) {
            guard let finger, touches.contains(finger) else { return }
            distance = max(0, finger.location(in: view).y - origin.y)
            state = state == .possible ? .failed : .ended
        }

        override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent) {
            state = state == .possible ? .failed : .cancelled
        }

        override func reset() {
            super.reset()
            finger = nil
            distance = 0
        }
    }
}

struct JournalHistoryPull {
    static let threshold: CGFloat = 145

    let distance: CGFloat

    var isArmed: Bool { distance >= Self.threshold }
    var progress: CGFloat { min(1, max(0, distance / Self.threshold)) }
    var cueOpacity: Double { Double(min(1, max(0, (progress - 0.1) * 2.7))) }

    var travel: CGFloat {
        let preview = 57 * progress * (0.78 + 0.22 * progress)
        let overshoot = min(68, max(0, distance - Self.threshold))
        return preview + overshoot * 0.20
    }
}

struct JournalHistoryStitch: View {
    let pull: JournalHistoryPull

    private let ink = Palette.adaptive(0x855638, dark: 0xF6C59D)
    private let thread = Palette.adaptive(0xB0825E, dark: 0xD1A183)

    var body: some View {
        HStack(spacing: 7) {
            seam(anchor: .trailing)
            Image(systemName: "chevron.up")
                .font(.system(size: 8, weight: .semibold))
                .foregroundStyle(pull.isArmed ? Palette.journalCanvas : ink)
                .frame(width: 23, height: 22)
                .background(pull.isArmed ? ink : Palette.journalWash, in: Capsule())
            seam(anchor: .leading)
        }
        .opacity(pull.cueOpacity)
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }

    private func seam(anchor: UnitPoint) -> some View {
        Path { path in
            path.move(to: CGPoint(x: 0, y: 1))
            path.addLine(to: CGPoint(x: 54, y: 1))
        }
        .stroke(thread, style: StrokeStyle(lineWidth: 1, dash: [2, 2]))
        .frame(width: 54, height: 2)
        .scaleEffect(x: 0.3 + 0.7 * pull.progress, y: 1, anchor: anchor)
    }
}

private extension UIView {
    var enclosingJournalScrollView: UIScrollView? {
        sequence(first: self, next: { $0.superview }).first { $0 is UIScrollView } as? UIScrollView
    }
}

struct JournalFullnessPress: UIViewRepresentable {
    let onBegin: () -> Void
    let onChange: (CGSize) -> Void
    let onEnd: (CGSize?) -> Void

    func makeUIView(context: Context) -> RegionView {
        let view = RegionView()
        view.isUserInteractionEnabled = false
        return view
    }

    func updateUIView(_ view: RegionView, context: Context) {
        view.onBegin = onBegin
        view.onChange = onChange
        view.onEnd = onEnd
    }

    final class RegionView: UIView, UIGestureRecognizerDelegate {
        var onBegin: (() -> Void)?
        var onChange: ((CGSize) -> Void)?
        var onEnd: ((CGSize?) -> Void)?

        private var origin = CGPoint.zero
        private lazy var press: UILongPressGestureRecognizer = {
            let recognizer = UILongPressGestureRecognizer(target: self, action: #selector(didPress(_:)))
            recognizer.minimumPressDuration = 0.4
            recognizer.allowableMovement = 14
            recognizer.delegate = self
            return recognizer
        }()

        override func didMoveToWindow() {
            super.didMoveToWindow()
            press.view?.removeGestureRecognizer(press)
            if let window { ((enclosingJournalScrollView as UIView?) ?? window).addGestureRecognizer(press) }
        }

        func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
            guard bounds.contains(touch.location(in: self)), let window,
                  window.bounds.contains(touch.location(in: window)) else { return false }
            return enclosingJournalScrollView.map { $0.bounds.contains(touch.location(in: $0)) } ?? true
        }

        @objc private func didPress(_ recognizer: UILongPressGestureRecognizer) {
            let point = recognizer.location(in: window)
            let translation = CGSize(width: point.x - origin.x, height: point.y - origin.y)
            switch recognizer.state {
            case .began:
                origin = point
                onBegin?()
            case .changed: onChange?(translation)
            case .ended: onEnd?(translation)
            case .cancelled: onEnd?(nil)
            default: break
            }
        }
    }
}

// Listen on the scroll view so a vertical pan keeps scrolling and a horizontal
// pan can start on either the tablecloth or a button inside it.
struct JournalPanRegion: UIViewRepresentable {
    let onChange: (CGFloat) -> Void
    let onEnd: (CGFloat, Bool) -> Void

    func makeUIView(context: Context) -> RegionView {
        let view = RegionView()
        view.isUserInteractionEnabled = false
        return view
    }

    func updateUIView(_ view: RegionView, context: Context) {
        view.onChange = onChange
        view.onEnd = onEnd
    }

    final class RegionView: UIView, UIGestureRecognizerDelegate {
        var onChange: ((CGFloat) -> Void)?
        var onEnd: ((CGFloat, Bool) -> Void)?

        private weak var viewport: UIScrollView?
        private lazy var pan: UIPanGestureRecognizer = {
            let recognizer = UIPanGestureRecognizer(target: self, action: #selector(didPan(_:)))
            recognizer.maximumNumberOfTouches = 1
            recognizer.delegate = self
            return recognizer
        }()

        override func didMoveToWindow() {
            super.didMoveToWindow()
            pan.view?.removeGestureRecognizer(pan)
            viewport = enclosingJournalScrollView
            if let window { ((viewport as UIView?) ?? window).addGestureRecognizer(pan) }
        }

        func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
            guard bounds.contains(touch.location(in: self)), window?.bounds.contains(touch.location(in: window)) == true else {
                return false
            }
            return viewport.map { $0.bounds.contains(touch.location(in: $0)) } ?? true
        }

        override func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
            let velocity = pan.velocity(in: pan.view)
            return abs(velocity.x) > abs(velocity.y) * 1.25
        }

        func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer,
                               shouldRecognizeSimultaneouslyWith otherGestureRecognizer: UIGestureRecognizer) -> Bool {
            otherGestureRecognizer === viewport?.panGestureRecognizer
        }

        @objc private func didPan(_ recognizer: UIPanGestureRecognizer) {
            let offset = recognizer.translation(in: recognizer.view).x
            switch recognizer.state {
            case .began, .changed: onChange?(offset)
            case .ended: onEnd?(offset, false)
            case .cancelled, .failed: onEnd?(offset, true)
            default: break
            }
        }
    }
}
