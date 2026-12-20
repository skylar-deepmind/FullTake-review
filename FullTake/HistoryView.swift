import SwiftUI

struct HistoryView: View {
    let store: MealStore
    let settings: AppSettings

    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.satietyArtwork) private var satietyArtwork
    @State private var path: [Meal.ID] = []
    @State private var showsCamera = false
    @State private var camera = Camera()
    @State private var settingsOpen = false
    @State private var settingsTransitioning = false
    @State private var settingsProgress: CGFloat = 0
    @State private var showsEarlier = false
    @State private var returningToToday = 0
    @State private var isWaitingForToday = false
    @State private var fixedTodayTop: CGFloat?
    @State private var historyEntry: HistoryEntry?
    @State private var historyPull = JournalHistoryPull(distance: 0)
    @State private var hasSeenEarlier = false
    @State private var recordedMealID: Meal.ID?
    @State private var mode = JournalArchiveMode.day
    @State private var archiveDate: Date?
    @State private var weekMonth: Date?
    @State private var focusedDate: Date?
    @State private var datedFrames: [Date: CGRect] = [:]
    @State private var forwardDirection: Int?
    @State private var orbitMotion: JournalOrbitMotion?
    @State private var pastDayBoundary: Bool?
    @State private var dayBoundaryFeedback = 0
    @State private var scrollActivity = JournalScrollActivity()
    @State private var revealedMeal: Meal.ID?
    @State private var fullnessScrub: HomeFullnessScrub?
    @State private var fullnessFeedback = 0
    @State private var sharePreview: ShareImage?
    @State private var systemShare: ShareImage?
    @State private var undoableDeletion: MealStore.Deletion?
    @State private var issue: String?
    @State private var journalDate = Date.now

    private enum DiaryAnchor {
        case latest, archiveTop
    }

    private enum HistoryScrollTarget: Equatable {
        case day(Date), meal(Meal.ID)
    }

    private struct HistoryEntry: Equatable {
        let id = UUID()
        let target: HistoryScrollTarget
    }

    private struct JournalScrollIdentity: Hashable {
        let atTimeline: Bool
        let returnCount: Int
    }

    private struct ArchiveContentIdentity: Hashable {
        let mode: JournalArchiveMode
        let day: Date?
        let weekMonth: Date?
    }

    private var journal: JournalDays {
        JournalDays(meals: store.meals, now: journalTime(journalDate))
    }

    private func journalTime(_ date: Date) -> Date {
        #if DEBUG
        TestLaunch.journalDate ?? date
        #else
        date
        #endif
    }

    private var archivesVisible: Bool { mode != .day || archiveDate != nil || showsEarlier }
    private var hasEarlierMeals: Bool { journal.days.contains { $0.date < journal.today } }
    private var canvas: Color { archivesVisible ? Palette.archiveCanvas : Palette.journalCanvas }
    private var animation: Animation? { reduceMotion ? nil : .easeInOut(duration: 0.22) }
    private var orbitSettle: Animation? { reduceMotion ? nil : .spring(response: 0.38, dampingFraction: 0.88) }
    private var archiveSwipe: JournalHorizontalSwipe {
        JournalHorizontalSwipe(onChange: moveOrbit, onEnd: finishOrbit)
    }

    var body: some View {
        NavigationStack(path: $path) {
            ZStack {
                VStack(spacing: 0) {
                    header
                    if store.loadFailed {
                        ContentUnavailableView {
                            Label("无法读取记录", systemImage: "exclamationmark.circle")
                        } actions: {
                            Button("重试") { store.reload() }.buttonStyle(.bordered)
                        }
                        .frame(maxHeight: .infinity)
                    } else if store.meals.isEmpty {
                        emptyDiary
                    } else {
                        records
                    }
                    footer
                }
                .accessibilityHidden(sharePreview != nil || settingsOpen || settingsTransitioning)
                .allowsHitTesting(!settingsOpen && !settingsTransitioning)
                if let undoableDeletion, sharePreview == nil, fullnessScrub == nil {
                    deletionReceipt(for: undoableDeletion)
                        .frame(maxHeight: .infinity, alignment: .bottom)
                        .padding(.bottom, 83)
                        .padding(.horizontal, 24)
                        .transition(.opacity)
                }
                if let sharePreview {
                    shareCard(sharePreview)
                }
                if let fullnessScrub {
                    HomeFullnessPicker(scrub: fullnessScrub)
                        .transition(reduceMotion ? .opacity : .scale(scale: 0.96, anchor: .trailing).combined(with: .opacity))
                }
                SettingsView(settings: settings, iconProgress: reduceMotion ? 1 : settingsProgress) {
                    setSettingsOpen(false)
                }
                .opacity(settingsProgress)
                .offset(y: reduceMotion ? 0 : 9 * (1 - settingsProgress))
                .allowsHitTesting(settingsOpen && !settingsTransitioning)
                .accessibilityHidden(!settingsOpen || settingsTransitioning)
            }
            .overlayPreferenceValue(SettingsAnchors.self) { anchors in
                if settingsTransitioning && !reduceMotion, let from = anchors[.homeCat], let to = anchors[.icon] {
                    GeometryReader { geometry in
                        SettingsCatFlight(progress: settingsProgress, from: geometry[from], to: geometry[to])
                    }
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
                }
            }
            .coordinateSpace(name: JournalFullnessHandleSpace.name)
            .sensoryFeedback(.selection, trigger: fullnessFeedback) { _, _ in settings.haptics }
            .foregroundStyle(Palette.journalInk)
            .background(canvas.ignoresSafeArea())
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: Meal.ID.self) { id in
                if let meal = store.meals.first(where: { $0.id == id }) {
                    FollowUpView(store: store, meal: meal)
                }
            }
            .onOpenURL(perform: openMeal)
            .task { camera.prepare() }
            .fullScreenCover(isPresented: $showsCamera) {
                CameraScreen(camera: camera, journalColorScheme: colorScheme) { photo, date, timeZone, style in
                    let meal = try store.add(photo, capturedAt: date, timeZone: timeZone, photoStyle: style)
                    if !journal.recent.contains(where: { $0.meals.contains(where: { $0.id == meal.id }) }) {
                        openDay(containing: meal)
                    }
                    recordedMealID = meal.id
                    MealActivityCoordinator.start(meal, in: store)
                }
            }
            .sheet(item: $systemShare) { item in
                SystemShareSheet(item: item)
            }
            .onReceive(NotificationCenter.default.publisher(for: UIApplication.significantTimeChangeNotification)) { _ in
                refreshJournalDate()
            }
            .onChange(of: scenePhase) { _, phase in
                if phase == .active { refreshJournalDate() }
            }
            .alert("操作失败", isPresented: Binding(get: { issue != nil }, set: { if !$0 { issue = nil } })) {
                Button("好", role: .cancel) {}
            } message: {
                Text(issue ?? "")
            }
            .onChange(of: archivesVisible) { _, visible in
                if !visible {
                    forwardDirection = nil
                    orbitMotion = nil
                }
                revealedMeal = nil
            }
        }
        .task(id: orbitMotion?.settlement) {
            guard let settlement = orbitMotion?.settlement else { return }
            do { try await Task.sleep(for: .seconds(settlement.duration)) } catch { return }
            guard orbitMotion?.settlement == settlement else { return }
            orbitMotion = nil
        }
        .task(id: undoableDeletion?.meal.id) {
            guard let deletion = undoableDeletion else { return }
            do { try await Task.sleep(for: .seconds(6)) } catch { return }
            guard undoableDeletion?.meal.id == deletion.meal.id else { return }
            store.discard(deletion)
            withAnimation(animation) { undoableDeletion = nil }
        }
    }

    private var header: some View {
        let spacesEnglishLegend = mode != .day && settings.language == .english
        return ZStack(alignment: .topLeading) {
            if archivesVisible {
                VStack(alignment: .leading, spacing: 0) {
                    Text("历史回顾")
                        .font(.title2.bold())
                        .accessibilityAddTraits(.isHeader)
                        .frame(height: 44, alignment: .center)
                    if mode != .day {
                        JournalLegend()
                            .padding(.top, spacesEnglishLegend ? 7 : 0)
                    }
                }
                JournalOrbit(mode: mode, motion: reduceMotion ? nil : orbitMotion) { switchMode(by: 1) }
                    .modifier(archiveSwipe)
                    .frame(maxWidth: .infinity, alignment: .trailing)
            } else {
                settingsEntry
            }
        }
        .frame(height: spacesEnglishLegend ? 74 : 68, alignment: .top)
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 24)
        .animation(animation, value: archivesVisible)
    }

    private var settingsEntry: some View {
        Button {
            setSettingsOpen(true)
        } label: {
            Image(decorative: "JournalBrand")
                .resizable()
                .scaledToFit()
                .frame(width: 62, height: 56)
                .opacity(settingsTransitioning && !reduceMotion ? 0 : 1)
                .anchorPreference(key: SettingsAnchors.self, value: .bounds) { [.homeCat: $0] }
                .overlay(alignment: .bottomTrailing) {
                    SettingsGlyph("SettingsGear", size: 13)
                        .foregroundStyle(Palette.settingsAccent)
                        .frame(width: 23, height: 23)
                        .background(Palette.settingsPaper, in: Circle())
                        .overlay { Circle().strokeBorder(Palette.settingsBorder, lineWidth: 1) }
                        .opacity(settingsTransitioning && !reduceMotion ? 0 : 1)
                        .offset(x: 2, y: 1)
                }
                .padding(.horizontal, 6)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("打开设置")
        .accessibilityIdentifier("open-settings")
        .padding(.top, 4)
        .frame(maxWidth: .infinity)
    }

    private func setSettingsOpen(_ open: Bool) {
        guard !settingsTransitioning, settingsOpen != open else { return }
        settingsOpen = open
        settingsTransitioning = true
        let motion: Animation = if reduceMotion {
            .easeOut(duration: 0.095)
        } else if open {
            .timingCurve(0.28, 0.55, 0.42, 1, duration: 0.270)
        } else {
            .timingCurve(0.22, 0.74, 0.2, 1, duration: 0.238)
        }
        // Mount the shared cat at the current endpoint before animating towards the other anchor.
        Task { @MainActor in
            await Task.yield()
            withAnimation(motion, completionCriteria: .logicallyComplete) {
                settingsProgress = open ? 1 : 0
            } completion: {
                settingsTransitioning = false
            }
        }
    }

    private var emptyDiary: some View {
        GeometryReader { geometry in
            let width = min(geometry.size.width * 0.70, geometry.size.height * 0.72)
            Image(decorative: "JournalEmptyPlate")
                .resizable()
                .scaledToFit()
                .frame(width: width)
                .position(x: geometry.size.width / 2, y: geometry.size.height * 0.37)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("还没有用餐记录")
        .accessibilityAddTraits(.isStaticText)
        .accessibilityIdentifier("empty-diary")
    }

    private var records: some View {
        GeometryReader { geometry in
            let atTimeline = mode == .day && archiveDate == nil
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(spacing: 0) {
                        if atTimeline {
                            timeline(viewport: geometry.size.height)
                        } else {
                            Color.clear.frame(height: 0).id(DiaryAnchor.archiveTop)
                            JournalArchive(
                                mode: mode, journal: journal, store: store,
                                archiveDate: archiveDate, weekMonth: weekMonth,
                                onSelectDay: selectDay, onSelectMonth: selectMonth,
                                revealedMeal: $revealedMeal, onFullness: handleFullness,
                                onShare: prepareShare, onDelete: deleteMeal,
                                onReturnToMonths: { weekMonth = nil }
                            )
                            .id(ArchiveContentIdentity(mode: mode, day: archiveDate, weekMonth: weekMonth))
                            Spacer(minLength: 1)
                        }
                    }
                    .frame(minHeight: geometry.size.height, alignment: .top)
                }
                .scrollIndicators(.hidden)
                .modifier(JournalInitialScrollAnchor(atLatest: atTimeline && returningToToday == 0))
                .id(JournalScrollIdentity(atTimeline: atTimeline, returnCount: returningToToday))
                .coordinateSpace(name: "journal-scroll")
                .highPriorityGesture(MagnifyGesture(minimumScaleDelta: 0.07).onEnded { value in
                    let point = CGPoint(x: value.startAnchor.x * geometry.size.width,
                                        y: value.startAnchor.y * geometry.size.height)
                    zoomArchives(value.magnification, at: point)
                }, including: archivesVisible ? .all : .none)
                .onChange(of: recordedMealID, initial: true) { _, target in
                    guard let target else { return }
                    let today = journal.recent.first { $0.date == journal.today }
                    if today?.meals.contains(where: { $0.id == target }) == true {
                        proxy.scrollTo(DiaryAnchor.latest, anchor: .bottom)
                    } else if atTimeline, !showsEarlier {
                        showTimelineHistory(at: .meal(target))
                    } else {
                        withAnimation(animation) { proxy.scrollTo(target, anchor: .bottom) }
                    }
                    recordedMealID = nil
                }
                .onChange(of: mode) { _, _ in
                    if !atTimeline, let focusedDate {
                        proxy.scrollTo(mode == .day ? focusedDate : journal.month(of: focusedDate), anchor: .top)
                    }
                }
                .onChange(of: weekMonth) { _, month in
                    if mode == .month {
                        if month != nil { proxy.scrollTo(DiaryAnchor.archiveTop, anchor: .top) }
                        else if let focusedDate { proxy.scrollTo(journal.month(of: focusedDate), anchor: .top) }
                    }
                }
                .onPreferenceChange(JournalTodayOffset.self, perform: updateDayBoundary)
                .onPreferenceChange(JournalArchiveFrames.self) { frames in
                    datedFrames = frames
                }
                .onChange(of: atTimeline) { _, isTimeline in
                    if !isTimeline { historyEntry = nil }
                }
                .task(id: atTimeline ? historyEntry : nil) {
                    if atTimeline, let historyEntry { await placeHistoryEntry(historyEntry, using: proxy) }
                }
                .sensoryFeedback(.impact(weight: .medium, intensity: 0.85), trigger: dayBoundaryFeedback) { _, _ in settings.haptics }
            }
            .accessibilityIdentifier("meal-timeline")
            .task(id: isWaitingForToday) {
                if isWaitingForToday { await closeHistoryAfterScrolling() }
            }
        }
    }

    private func timeline(viewport: CGFloat) -> some View {
        let yesterday = journal.recent.first { $0.date == journal.yesterday }
        return VStack(spacing: 0) {
            VStack(spacing: 0) {
                if showsEarlier {
                    ForEach(journal.months(containing: journal.precedingDays)) { month in
                        JournalDailySection(month: month, calendar: journal.calendar, today: journal.today, store: store,
                                            revealedMeal: $revealedMeal, onFullness: handleFullness,
                                            onShare: prepareShare, onDelete: deleteMeal)
                            .padding(.bottom, 22)
                    }
                    if let yesterday {
                        homeDay(yesterday)
                            .journalArchiveAnchor(yesterday.date)
                            .padding(.bottom, 24)
                            .id(yesterday.date)
                    }
                }
            }
            .opacity(historyEntry == nil ? 1 : 0)
            VStack(alignment: .leading, spacing: 9) {
                if let today = journal.recent.first(where: { $0.date == journal.today }) {
                    homeDay(today).journalArchiveAnchor(today.date)
                } else {
                    Text("今天").font(.headline.weight(.semibold)).accessibilityAddTraits(.isHeader)
                    emptyDiary.frame(height: max(200, viewport - 80))
                }
            }
            .frame(maxWidth: .infinity, minHeight: max(0, viewport - 6), alignment: .topLeading)
            .padding(.bottom, 6)
            .contentShape(Rectangle())
            .background {
                Color.clear.contentShape(Rectangle())
                if showsEarlier {
                    GeometryReader { geometry in
                        Color.clear.preference(key: JournalTodayOffset.self,
                                               value: geometry.frame(in: .named("journal-scroll")).minY)
                    }
                }
            }
            .id(DiaryAnchor.latest)
            .offset(y: reduceMotion ? 0 : historyPull.travel)
            .visualEffect { [fixedTodayTop] content, geometry in
                let correction = fixedTodayTop.map { $0 - geometry.frame(in: .named("journal-scroll")).minY } ?? 0
                return content.offset(y: correction)
            }
            .overlay(alignment: .top) {
                if !showsEarlier {
                    JournalHistoryStitch(pull: historyPull)
                        .offset(y: reduceMotion ? 0 : max(1, historyPull.travel - 29))
                }
            }
        }
        .padding(.horizontal, 24)
        .background(alignment: .topLeading) {
            JournalHistoryPullRegion(activity: scrollActivity,
                                     enabled: hasEarlierMeals && !archivesVisible && !showsCamera && path.isEmpty &&
                                        fixedTodayTop == nil && sharePreview == nil && fullnessScrub == nil && issue == nil,
                                     onChange: updateHistoryPull, onEnd: finishHistoryPull)
                .frame(width: 1, height: 1)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        }
        .accessibilityActions {
            if hasEarlierMeals, !showsEarlier {
                Button("历史回顾", action: enterArchives)
            }
        }
    }

    private func updateHistoryPull(_ distance: CGFloat) {
        let next = JournalHistoryPull(distance: distance)
        if next.isArmed, !historyPull.isArmed { dayBoundaryFeedback += 1 }
        historyPull = next
    }

    private func finishHistoryPull(_ distance: CGFloat?) {
        guard let distance, JournalHistoryPull(distance: distance).isArmed else {
            withAnimation(orbitSettle) { historyPull = .init(distance: 0) }
            return
        }
        updateHistoryPull(distance)
        enterArchives()
    }

    private func updateDayBoundary(_ todayTop: CGFloat?) {
        scrollActivity.todayTop = todayTop
        guard showsEarlier, let todayTop else {
            hasSeenEarlier = false
            pastDayBoundary = nil
            return
        }
        guard historyEntry == nil else { return }
        let wasPast = pastDayBoundary == true
        let isPast = todayTop > (wasPast ? 10 : 14)
        pastDayBoundary = isPast
        hasSeenEarlier = hasSeenEarlier || isPast
        guard !showsCamera else { return }
        if wasPast, !isPast, scrollActivity.isUserScrolling { dayBoundaryFeedback += 1 }
        if hasSeenEarlier, todayTop <= 6 {
            isWaitingForToday = true
        }
    }

    private func closeHistoryAfterScrolling() async {
        defer {
            if !Task.isCancelled {
                fixedTodayTop = nil
                isWaitingForToday = false
            }
        }
        do {
            while scrollActivity.isTrackingOrScrolling {
                try await Task.sleep(for: .milliseconds(16))
            }
            try Task.checkCancellation()
            guard mode == .day, archiveDate == nil, showsEarlier, historyEntry == nil,
                  let viewport = scrollActivity.viewport, let todayTop = scrollActivity.todayTop,
                  todayTop <= 6 else { return }

            let offset = max(-viewport.adjustedContentInset.top, -todayTop)
            let earlierHeight = max(0, viewport.contentOffset.y + todayTop)
            let todayHeight = viewport.contentSize.height - earlierHeight
            // Keep today's screen position while SwiftUI removes the offscreen history and UIKit updates its offset.
            fixedTodayTop = -offset
            withTransaction(Transaction(animation: nil)) { showsEarlier = false }
            for _ in 0..<12 {
                viewport.layoutIfNeeded()
                if viewport.contentSize.height <= todayHeight + 2 { break }
                try await Task.sleep(for: .milliseconds(16))
            }
            try Task.checkCancellation()
            guard scrollActivity.viewport === viewport else { return }
            viewport.setContentOffset(CGPoint(x: viewport.contentOffset.x, y: offset), animated: false)
            try await Task.sleep(for: .milliseconds(16))
        } catch {
            // A new navigation request owns the scroll position after cancelling this task.
        }
    }

    private func placeHistoryEntry(_ entry: HistoryEntry, using proxy: ScrollViewProxy) async {
        do {
            switch entry.target {
            case .day(let date):
                try await alignHistoryDay(date, entry: entry, using: proxy)
            case .meal(let id):
                for _ in 0..<12 {
                    guard historyEntry == entry else { return }
                    if journal.recent.contains(where: { day in
                        datedFrames[day.date] != nil && day.meals.contains(where: { $0.id == id })
                    }) { break }
                    try await Task.sleep(for: .milliseconds(16))
                }
                try Task.checkCancellation()
                guard historyEntry == entry else { return }
                proxy.scrollTo(id, anchor: .bottom)
                try await Task.sleep(for: .milliseconds(16))
            }
            guard historyEntry == entry else { return }
            withAnimation(animation) { historyEntry = nil }
            updateDayBoundary(scrollActivity.todayTop)
        } catch {
            // A newer navigation request takes over the viewport.
        }
    }

    private func alignHistoryDay(_ date: Date, entry: HistoryEntry, using proxy: ScrollViewProxy) async throws {
        var proposedOffset: CGFloat?
        for _ in 0..<12 {
            try Task.checkCancellation()
            guard historyEntry == entry else { return }
            if let viewport = scrollActivity.viewport {
                viewport.layoutIfNeeded()
                if let frame = datedFrames[date] {
                    let currentOffset = viewport.contentOffset.y
                    if let proposedOffset, abs(currentOffset - proposedOffset) <= 1 {
                        if abs(frame.minY) <= 1 { return }
                    } else {
                        let offset = currentOffset + frame.minY
                        let maximum = viewport.contentSize.height - viewport.bounds.height + viewport.adjustedContentInset.bottom
                        if offset <= maximum + 1 {
                            proposedOffset = offset
                            viewport.setContentOffset(CGPoint(x: viewport.contentOffset.x, y: offset), animated: false)
                        }
                    }
                }
            }
            // SwiftUI may publish frames before laying out the inserted days and adjusting the offset.
            try await Task.sleep(for: .milliseconds(16))
        }
        guard historyEntry == entry else { return }
        proxy.scrollTo(date, anchor: .top)
        try await Task.sleep(for: .milliseconds(16))
    }

    private func homeDay(_ day: JournalDays.Day) -> some View {
        VStack(alignment: .leading, spacing: 9) {
            Text(day.date == journal.today ? AppLanguage.current.text("今天") : day.date == journal.yesterday ? AppLanguage.current.text("昨天") : shortDate(day.date))
                .font(.system(.headline, design: .default).weight(.semibold))
                .accessibilityAddTraits(.isHeader)
            ForEach(day.tables, id: \.first?.id) { meals in
                JournalHomeTable(meals: meals, isToday: day.date == journal.today, store: store, revealedMeal: $revealedMeal,
                                 onFullness: handleFullness,
                                 onShare: prepareShare, onDelete: deleteMeal)
            }
        }
    }

    private var footer: some View {
        Group {
            if archivesVisible {
                Button(action: returnToToday) {
                    Label("回到今天", systemImage: "arrow.down.to.line")
                        .frame(maxWidth: .infinity, minHeight: 60)
                        .foregroundStyle(Palette.journalInk)
                        .background(Palette.journalWash, in: Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("back-to-today")
            } else {
                Button {
                    camera.start()
                    showsCamera = true
                } label: {
                    HStack(spacing: 10) {
                        Image(decorative: "JournalCamera").resizable().frame(width: 24, height: 24)
                        Text("记一餐")
                    }
                    .frame(maxWidth: .infinity, minHeight: 60)
                    .foregroundStyle(Color(rgb: 0xFFFAF2))
                    .background(Palette.emptyDiaryButton, in: Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("record-meal")
                .disabled(store.loadFailed)
            }
        }
        .font(.headline)
        .padding(.horizontal, 24)
        .padding(.top, 9)
        .padding(.bottom, 4)
        .background(canvas)
    }

    private func shortDate(_ date: Date) -> String {
        JournalDate.format(date, as: .dateTime.month(.abbreviated).day(), in: journal.calendar.timeZone)
    }

    private func returnToToday() {
        mode = .day
        archiveDate = nil
        weekMonth = nil
        focusedDate = nil
        showsEarlier = false
        orbitMotion = nil
        historyEntry = nil
        historyPull = .init(distance: 0)
        isWaitingForToday = false
        fixedTodayTop = nil
        resetDayBoundary()
        returningToToday += 1
    }

    private func resetDayBoundary() {
        hasSeenEarlier = false
        pastDayBoundary = nil
        scrollActivity.todayTop = nil
        datedFrames = [:]
    }

    private func showTimelineHistory(at target: HistoryScrollTarget) {
        resetDayBoundary()
        historyEntry = HistoryEntry(target: target)
        showsEarlier = true
    }

    private func enterArchives() {
        historyPull = .init(distance: 0)
        displayLatestHistoryDay()
    }

    private func displayLatestHistoryDay(fallback: Date? = nil) {
        let days = journal
        guard let date = days.days.last(where: { $0.date < days.today })?.date ?? fallback else { return }
        mode = .day
        focusedDate = date
        weekMonth = nil
        if date == days.yesterday || days.precedingDays.contains(where: { $0.date == date }) {
            archiveDate = nil
            showTimelineHistory(at: .day(date))
        } else {
            archiveDate = date
        }
    }

    private func zoomArchives(_ scale: CGFloat, at point: CGPoint) {
        if let date = nearestDate(to: point) { focusedDate = date }
        if scale < 0.87 {
            if weekMonth != nil { weekMonth = nil }
            else if mode != .year { switchMode(by: 1) }
        } else if scale > 1.14 {
            if let weekMonth { selectDay(nearestMealDay(to: focusedDate ?? weekMonth)) }
            else if mode == .month { selectDay(nearestMealDay(to: archiveFocus)) }
            else if mode == .year { switchMode(by: -1) }
        }
    }

    private func moveOrbit(_ distance: CGFloat) {
        guard archivesVisible, !reduceMotion else { return }
        orbitMotion = dragMotion(for: distance)
    }

    private func orbitStep(for direction: Int) -> Int {
        return direction == (forwardDirection ?? direction) ? 1 : -1
    }

    private func dragMotion(for distance: CGFloat) -> JournalOrbitMotion? {
        guard distance != 0 else { return nil }
        let direction = distance > 0 ? 1 : -1
        let transition = JournalOrbitTransition(from: mode, to: mode.advanced(by: orbitStep(for: direction)),
                                                direction: CGFloat(direction))
        return JournalOrbitMotion(transition: transition, initialProgress: min(1, abs(distance) / 100))
    }

    private func finishOrbit(_ distance: CGFloat, cancelled: Bool) {
        guard archivesVisible else { return }
        let now = Date.now
        guard !cancelled, abs(distance) >= 24 else {
            if let motion = orbitMotion, motion.settlement == nil {
                orbitMotion = motion.settling(at: now, shouldCommit: false)
            }
            return
        }
        guard let motion = dragMotion(for: distance) else { return }
        if forwardDirection == nil { forwardDirection = distance > 0 ? 1 : -1 }
        orbitMotion = reduceMotion ? nil : motion.settling(at: now, shouldCommit: true)
        displayMode(motion.transition.to)
    }

    private func switchMode(by step: Int) {
        let next = mode.advanced(by: step)
        animateOrbit(to: next, direction: step * (forwardDirection ?? 1))
        displayMode(next)
    }

    private func animateOrbit(to next: JournalArchiveMode, direction: Int) {
        guard archivesVisible, !reduceMotion, next != mode else {
            orbitMotion = nil
            return
        }
        let transition = JournalOrbitTransition(from: mode, to: next, direction: CGFloat(direction))
        let motion = JournalOrbitMotion(transition: transition, initialProgress: 0)
        orbitMotion = motion.settling(at: .now, shouldCommit: true)
    }

    private func displayMode(_ next: JournalArchiveMode) {
        withAnimation(orbitSettle) {
            if next == .day {
                displayLatestHistoryDay(fallback: nearestMealDay(to: archiveFocus))
            } else {
                focusedDate = archiveFocus
                weekMonth = nil
                archiveDate = nil
                mode = next
            }
        }
    }

    private var archiveFocus: Date {
        focusedDate ?? journal.precedingDays.last?.date ?? journal.days.last?.date ?? journal.today
    }

    private func nearestDate(to point: CGPoint) -> Date? {
        if let match = datedFrames.first(where: { $0.value.contains(point) }) { return match.key }
        return datedFrames.min { abs($0.value.midY - point.y) < abs($1.value.midY - point.y) }?.key
    }

    private func nearestMealDay(to date: Date) -> Date {
        journal.days.min { abs($0.date.timeIntervalSince(date)) < abs($1.date.timeIntervalSince(date)) }?.date ?? date
    }

    private func selectMonth(_ date: Date) {
        animateOrbit(to: .month, direction: -(forwardDirection ?? 1))
        withAnimation(animation) {
            focusedDate = journal.months.first(where: { $0.date == date })?.days.first?.date ?? date
            mode = .month
            weekMonth = date
        }
    }

    private func selectDay(_ date: Date) {
        animateOrbit(to: .day, direction: -(forwardDirection ?? 1))
        withAnimation(animation) {
            focusedDate = date
            mode = .day
            weekMonth = nil
            archiveDate = date
        }
    }

    private func openDay(containing meal: Meal) {
        if let day = journal.days.first(where: { $0.meals.contains(where: { $0.id == meal.id }) }) {
            selectDay(day.date)
        }
    }

    private func handleFullness(_ action: JournalFullnessAction) {
        switch action {
        case let .begin(meals, anchor):
            revealedMeal = nil
            withAnimation(orbitSettle) { fullnessScrub = .init(meals: meals, anchor: anchor) }
        case let .move(translation):
            guard var scrub = fullnessScrub else { return }
            let previous = scrub.fullness
            scrub.move(translation)
            fullnessScrub = scrub
            if scrub.fullness != previous { fullnessFeedback += 1 }
        case let .end(translation):
            guard var scrub = fullnessScrub else { return }
            guard let translation else {
                finishFullnessSelection(nil)
                return
            }
            let previous = scrub.fullness
            scrub.move(translation)
            if scrub.fullness != previous { fullnessFeedback += 1 }
            finishFullnessSelection(scrub.hasSelected ? (scrub.meal, scrub.fullness) : nil)
        case let .select(meal, fullness):
            finishFullnessSelection((meal, fullness))
        }
    }

    private func finishFullnessSelection(_ selection: (meal: Meal, fullness: Fullness)?) {
        // Replacing the picker and regrouping the meals in one frame avoids drawing the old cats over the new table.
        var transaction = Transaction(animation: nil)
        transaction.disablesAnimations = true
        withTransaction(transaction) {
            fullnessScrub = nil
            if let selection { updateFullness(selection.meal, selection.fullness) }
        }
    }

    private func updateFullness(_ meal: Meal, _ fullness: Fullness) {
        do {
            try store.updateFullness(fullness, for: meal.id)
            Task { await MealActivityCoordinator.end(for: meal.id) }
        } catch {
            issue = AppLanguage.current.text("无法保存饱腹感，请重试。")
        }
    }

    private func prepareShare(_ meal: Meal) {
        guard let meal = store.meals.first(where: { $0.id == meal.id }), canShare(meal) else { return }
        do {
            sharePreview = try ShareImage.prepare(meal: meal, original: store.photoURL(for: meal),
                                                 artwork: store.photoAsset(for: meal), satietyArtwork: satietyArtwork)
        } catch {
            issue = AppLanguage.current.text("无法生成分享图片，请重试。")
        }
    }

    private func shareCard(_ item: ShareImage) -> some View {
        return ZStack {
            Color.black.opacity(0.44).ignoresSafeArea().onTapGesture { closeShare(item) }
                .accessibilityHidden(true)
            VStack(spacing: 14) {
                Text("分享这餐").font(.title3.bold()).frame(maxWidth: .infinity, minHeight: 28)
                    .overlay(alignment: .trailing) {
                        Button { closeShare(item) } label: {
                            Image(systemName: "xmark").frame(width: 44, height: 44)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("关闭分享预览")
                    }
                shareArtwork(item)
                Button {
                    guard canShare(item.mealID) else {
                        closeShare(item)
                        return
                    }
                    systemShare = item
                    sharePreview = nil
                } label: {
                    HStack(spacing: 8) {
                        Image(decorative: "JournalShareWhite").resizable().frame(width: 20, height: 20)
                        Text("分享")
                    }
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .foregroundStyle(Color(rgb: 0xFFFAF2))
                    .background(Palette.emptyDiaryButton, in: Capsule())
                }
                .buttonStyle(.plain)
                .font(.headline)
                .accessibilityIdentifier("share-meal")
            }
            .padding(18)
            .background(Palette.journalCanvas, in: RoundedRectangle(cornerRadius: 26))
            .padding(.horizontal, 24)
            .accessibilityAddTraits(.isModal)
        }
    }

    private func shareArtwork(_ item: ShareImage) -> some View {
        Color.clear
            .aspectRatio(1, contentMode: .fit)
            .overlay {
                MealPhotoView(asset: MealPhotoAsset(original: item.fileURL, vessel: nil, framed: false),
                              maxPixels: 1180, originalOnly: true, onCloth: true)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .background(Palette.journalWash)
            .clipShape(.rect(cornerRadius: 14))
    }

    private func closeShare(_ item: ShareImage) {
        sharePreview = nil
        item.discard()
    }

    private func canShare(_ meal: Meal) -> Bool {
        journal.actions(for: meal, now: journalTime(.now)).canShare
    }

    private func canShare(_ id: Meal.ID) -> Bool {
        store.meals.first(where: { $0.id == id }).map(canShare) ?? false
    }

    private func refreshJournalDate() {
        journalDate = .now
        if let sharePreview, !canShare(sharePreview.mealID) { closeShare(sharePreview) }
        if let systemShare, !canShare(systemShare.mealID) {
            self.systemShare = nil
            systemShare.discard()
        }
    }

    private func deletionReceipt(for deletion: MealStore.Deletion) -> some View {
        Button { undo(deletion) } label: {
            Text("撤销")
                .font(.subheadline.weight(.semibold))
                .padding(.horizontal, 16)
                .frame(minHeight: 44)
                .foregroundStyle(Palette.journalInk)
                .background(Palette.journalWash, in: Capsule())
        }
        .buttonStyle(.plain)
        .shadow(color: .black.opacity(0.12), radius: 9, y: 3)
        .accessibilityLabel("撤销删除\(deletion.meal.kind.title)")
        .accessibilityIdentifier("undo-meal-deletion")
        .frame(maxWidth: .infinity, alignment: .trailing)
    }

    private func deleteMeal(_ meal: Meal) -> Bool {
        guard let meal = store.meals.first(where: { $0.id == meal.id }),
              journal.actions(for: meal, now: journalTime(.now)).canDelete else { return false }
        do {
            let previous = undoableDeletion
            try withAnimation(animation) {
                undoableDeletion = try store.deleteForUndo(meal.id)
                if revealedMeal == meal.id { revealedMeal = nil }
                if store.meals.isEmpty { returnToToday() }
            }
            if let previous { store.discard(previous) }
            Task { await MealActivityCoordinator.end(for: meal.id) }
            return true
        } catch {
            issue = AppLanguage.current.text("无法删除用餐记录，请重试。")
            return false
        }
    }

    private func undo(_ deletion: MealStore.Deletion) {
        do {
            try withAnimation(orbitSettle) {
                try store.restore(deletion)
                undoableDeletion = nil
            }
        } catch {
            issue = AppLanguage.current.text("无法撤销删除，请重试。")
        }
    }

    private func openMeal(_ url: URL) {
        guard url.scheme == "fulltake", url.host == "meal",
              let id = UUID(uuidString: url.lastPathComponent),
              let meal = store.meals.first(where: { $0.id == id }) else { return }
        if meal.fullness == nil {
            path = [meal.id]
        } else {
            path = []
            openDay(containing: meal)
        }
    }
}

private struct JournalTodayOffset: PreferenceKey {
    static let defaultValue: CGFloat? = nil

    static func reduce(value: inout CGFloat?, nextValue: () -> CGFloat?) {
        value = nextValue() ?? value
    }
}

private struct JournalInitialScrollAnchor: ViewModifier {
    let atLatest: Bool

    func body(content: Content) -> some View {
        if #available(iOS 18, *) {
            content.defaultScrollAnchor(atLatest ? .bottom : .top, for: .initialOffset)
        } else {
            content.defaultScrollAnchor(atLatest ? .bottom : .top)
        }
    }
}

private struct JournalHomeTable: View {
    static let catWidthRatio: CGFloat = 0.32
    static let catCenterRatio: CGFloat = 0.79

    let meals: [Meal]
    let isToday: Bool
    let store: MealStore
    @Binding var revealedMeal: Meal.ID?
    let onFullness: (JournalFullnessAction) -> Void
    let onShare: (Meal) -> Void
    let onDelete: (Meal) -> Bool

    var body: some View {
        VStack(spacing: 0) {
            ForEach(meals) { meal in
                JournalMealSwipe(
                    meal: meal, asset: store.photoAsset(for: meal), placement: .home(single: meals.count == 1),
                    actions: JournalMealActions(meal: meal, isToday: isToday),
                    revealedMeal: $revealedMeal, onFullness: onFullness,
                    onShare: { onShare(meal) }, onDelete: { onDelete(meal) }
                )
                .id(meal.id)
            }
        }
        .overlay {
            if meals.count > 1, let first = meals.first, let fullness = first.fullness {
                GeometryReader { geometry in
                    JournalFullnessHandle(label: AppLanguage.current.text("修改饱腹感，共桌，\(fullness.title)"), identifier: "cat-\(first.id)",
                                          meals: meals, enabled: !isRevealed, onAction: onFullness) {
                        JournalCatArt(fullness: fullness, width: geometry.size.width * Self.catWidthRatio)
                    }
                    .opacity(isRevealed ? 0 : 1)
                    .allowsHitTesting(!isRevealed)
                    .position(x: geometry.size.width * Self.catCenterRatio, y: geometry.size.height / 2)
                }
            }
        }
        .clipShape(.rect(cornerRadius: 5))
    }

    private var isRevealed: Bool { meals.contains { $0.id == revealedMeal } }
}

enum JournalFullnessAction {
    case begin([Meal], CGRect)
    case move(CGSize)
    case end(CGSize?)
    case select(Meal, Fullness)
}

private enum JournalFullnessHandleSpace {
    static let name = "journal-fullness-overlay"
}

struct JournalFullnessHandle<Artwork: View>: View {
    let label: String
    let identifier: String
    let meals: [Meal]
    var enabled = true
    let onAction: (JournalFullnessAction) -> Void
    @ViewBuilder let artwork: () -> Artwork

    var body: some View {
        artwork()
            .frame(minWidth: 58, minHeight: 48)
            .background {
                if enabled {
                    GeometryReader { geometry in
                        JournalFullnessPress {
                            let anchor = geometry.frame(in: .named(JournalFullnessHandleSpace.name))
                            onAction(.begin(meals, anchor))
                        } onChange: {
                            onAction(.move($0))
                        } onEnd: {
                            onAction(.end($0))
                        }
                    }
                    .allowsHitTesting(false)
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(label)
            .accessibilityHint("长按后左右滑动，或使用操作菜单")
            .accessibilityIdentifier(identifier)
            .accessibilityAddTraits(.isButton)
            .accessibilityActions {
                ForEach(meals) { meal in
                    ForEach(Fullness.allCases) { fullness in
                        let action = AppLanguage.current.text("设为\(fullness.title)")
                        Button(meals.count == 1 ? action : AppLanguage.current.text("\(meal.kind.title) · \(meal.timeLabel)，\(action)")) {
                            onAction(.select(meal, fullness))
                        }
                    }
                }
            }
    }
}

struct JournalMealSwipe: View {
    enum Placement {
        case home(single: Bool)
        case archive(mealCount: Int, last: Bool)
    }

    @Environment(\.journalHaptics) private var haptics
    let meal: Meal
    let asset: MealPhotoAsset
    let placement: Placement
    let actions: JournalMealActions
    @Binding var revealedMeal: Meal.ID?
    let onFullness: (JournalFullnessAction) -> Void
    let onShare: () -> Void
    let onDelete: () -> Bool

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var drag: CGFloat = 0
    @State private var reveal: CGFloat = 0
    @State private var departure: CGFloat?
    @State private var collapsed = false

    private var restingOffset: CGFloat { revealedMeal == meal.id ? reveal : 0 }
    private var offset: CGFloat { actions.clampedOffset(restingOffset + drag) }
    private var progress: JournalSwipeProgress { .init(distance: offset) }
    private var isDeleting: Bool { departure != nil }
    private var swipeAnimation: Animation? { reduceMotion ? nil : .spring(response: 0.3, dampingFraction: 0.87) }
    private var aspectRatio: CGFloat {
        switch placement {
        case .home: JournalCloth.aspectRatio
        case let .archive(mealCount, _): JournalCloth.aspectRatio / CGFloat(mealCount)
        }
    }

    private var roundsCorners: Bool {
        if case .home(single: true) = placement { return true }
        return false
    }

    var body: some View {
        JournalMealRowLayout(visibleFraction: collapsed ? 0 : 1) {
            GeometryReader { geometry in
                let width = geometry.size.width
                ZStack(alignment: offset < 0 || isDeleting ? .trailing : .leading) {
                    if offset != 0 || isDeleting { swipeAction(width: width) }
                    cloth(width: width)
                        .offset(x: departure ?? offset)
                }
                .clipShape(.rect(cornerRadius: roundsCorners ? 5 : 0))
                .contentShape(Rectangle())
                .overlay {
                    if actions.canDelete {
                        JournalPanRegion { distance in
                            if !isDeleting { drag = distance }
                        } onEnd: { distance, cancelled in
                            guard !isDeleting else { return }
                            let final = actions.clampedOffset(restingOffset + distance)
                            if cancelled {
                                withAnimation(swipeAnimation) { drag = 0 }
                            } else if JournalSwipeProgress(distance: final).isArmed {
                                finish(removes: final < 0, width: width)
                            } else if abs(final) > 38 {
                                expose(final < 0 ? -JournalSwipeProgress.revealDistance : JournalSwipeProgress.revealDistance)
                            } else {
                                close()
                            }
                        }
                        .allowsHitTesting(false)
                    }
                }
                .sensoryFeedback(.impact(weight: .light), trigger: progress.isArmed) { _, armed in armed && haptics }
            }
            .aspectRatio(aspectRatio, contentMode: .fit)
        }
        .clipped()
        .allowsHitTesting(!isDeleting)
        .accessibilityHidden(isDeleting)
        .onChange(of: actions) { close() }
    }

    private func cloth(width: CGFloat) -> some View {
        ZStack {
            JournalCloth(kind: meal.kind)
            photo(width: width)
                .contentShape(Rectangle())
                .onTapGesture { if restingOffset != 0 { close() } }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(AppLanguage.current.text("\(meal.kind.title)，\(meal.fullness?.title ?? AppLanguage.current.text("待补记"))"))
                .accessibilityValue(Text(AppLanguage.current.text(meal.photoStyle.title)))
                .accessibilityRemoveTraits(.isButton)
                .accessibilityIdentifier("meal-\(meal.shareDateLabel)-\(meal.kind.rawValue)")
                .accessibilityActions {
                    if actions.canShare { Button("分享", action: onShare) }
                    if actions.canDelete { Button("显示删除") { expose(-JournalSwipeProgress.revealDistance) } }
                }

            if case .home(single: true) = placement {
                let catWidth = width * JournalHomeTable.catWidthRatio
                let label = meal.fullness.map { AppLanguage.current.text("修改饱腹感，\(meal.kind.title)，\($0.title)") } ?? AppLanguage.current.text("饭后补记，\(meal.kind.title)")
                let identifier = meal.fullness == nil ? "paw-\(meal.id)" : "cat-\(meal.id)"
                JournalFullnessHandle(label: label, identifier: identifier, meals: [meal], onAction: onFullness) {
                    if let fullness = meal.fullness {
                        JournalCatArt(fullness: fullness, width: catWidth)
                    } else {
                        JournalPaw().frame(width: 59, height: 53)
                    }
                }
                .frame(width: catWidth)
                .frame(maxWidth: .infinity, alignment: .trailing)
                .padding(.trailing, width * (1 - JournalHomeTable.catCenterRatio) - catWidth / 2)
            }
        }
        .overlay {
            if case .home = placement { JournalStitch() }
        }
    }

    @ViewBuilder private func photo(width: CGFloat) -> some View {
        switch placement {
        case .home:
            MealPhotoView(asset: asset, maxPixels: 560, onCloth: true, outlinesOriginal: true, homeSize: true)
                .frame(width: width * 0.31, height: width * 0.31)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
                .padding(.leading, width * 0.18)
        case let .archive(_, last):
            GeometryReader { geometry in
                MealPhotoView(asset: asset, maxPixels: 360, onCloth: true,
                              outlinesOriginal: true, clipsPlatedToCircle: true)
                    .frame(width: 68, height: 68)
                    .position(x: geometry.size.width * (last ? 0.36 : 0.5), y: geometry.size.height / 2)
            }
        }
    }

    @ViewBuilder private func swipeAction(width: CGFloat) -> some View {
        if offset < 0 || isDeleting { deleteAction(width: width) }
        else { shareAction(width: width) }
    }

    private func deleteAction(width: CGFloat) -> some View {
        let distance = min(width, abs(departure ?? offset))
        let tint = progress.isArmed ? 1 : progress.tint * 0.44
        let ink = Palette.adaptive(0x803B32, dark: 0xFFD6C7)
        let ivory = Color(rgb: 0xFFF6E9)
        return Button {
            finish(removes: true, width: width)
        } label: {
            let lid = isDeleting ? 0 : reduceMotion ? (progress.isArmed ? 1.0 : 0) : progress.lid
            JournalTrash(progress: lid, ink: progress.isArmed && !isDeleting ? ivory : ink)
                .opacity(isDeleting ? 0.34 : 1)
                .animation(reduceMotion ? nil : .easeOut(duration: 0.18).delay(0.18), value: isDeleting)
                .opacity(min(1, Double(distance) / 46))
                .frame(width: min(140, distance))
                .frame(maxHeight: .infinity)
                .frame(width: distance, alignment: .trailing)
                .background {
                    ZStack {
                        Palette.adaptive(0xF5E5D8, dark: 0x50312B)
                        Palette.adaptive(0x983F35, dark: 0xAC5246)
                            .opacity(isDeleting ? 0 : tint)
                            .animation(reduceMotion ? nil : .easeOut(duration: 0.30), value: isDeleting)
                    }
                }
        }
        .buttonStyle(.plain)
        .accessibilityLabel("删除这餐")
        .accessibilityIdentifier("delete-meal")
    }

    private func shareAction(width: CGFloat) -> some View {
        return Button {
            finish(removes: false, width: width)
        } label: {
            Image(decorative: "JournalShare").resizable().frame(width: 20, height: 20)
            .scaleEffect(reduceMotion ? 1 : 0.80 + 0.27 * progress.tint)
            .opacity(min(1.0, Double(abs(offset)) / 46))
            .frame(width: min(abs(offset), JournalSwipeProgress.revealDistance))
            .frame(maxHeight: .infinity)
            .frame(width: abs(offset), alignment: .leading)
            .background {
                ZStack {
                    Palette.adaptive(0xEAF1E4, dark: 0x2B4132)
                    Palette.adaptive(0xA9CC9E, dark: 0x4F8357).opacity(progress.tint)
                }
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel("分享这餐")
        .accessibilityIdentifier("preview-share")
    }

    private func expose(_ distance: CGFloat) {
        withAnimation(swipeAnimation) {
            drag = 0
            reveal = distance
            revealedMeal = meal.id
        }
    }

    private func finish(removes: Bool, width: CGFloat) {
        guard !isDeleting else { return }
        guard removes ? actions.canDelete : actions.canShare else {
            close()
            return
        }
        if !removes {
            close()
            onShare()
        } else if reduceMotion {
            if !onDelete() { close() }
        } else {
            withAnimation(.timingCurve(0.29, 0.47, 0.28, 1, duration: 0.36)) {
                departure = -width - 10
            } completion: {
                withAnimation(.timingCurve(0.36, 0, 0.20, 1, duration: 0.32)) {
                    collapsed = true
                } completion: {
                    if !onDelete() {
                        withAnimation(swipeAnimation) {
                            collapsed = false
                            departure = nil
                            close()
                        }
                    }
                }
            }
        }
    }

    private func close() {
        withAnimation(swipeAnimation) {
            drag = 0
            if revealedMeal == meal.id { revealedMeal = nil }
            reveal = 0
        }
    }
}

private struct JournalMealRowLayout: Layout {
    var visibleFraction: CGFloat

    var animatableData: CGFloat {
        get { visibleFraction }
        set { visibleFraction = newValue }
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let size = subviews[0].sizeThatFits(.init(width: proposal.width, height: nil))
        return CGSize(width: size.width, height: size.height * visibleFraction)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        subviews[0].place(at: bounds.origin, proposal: .init(width: bounds.width, height: nil))
    }
}
