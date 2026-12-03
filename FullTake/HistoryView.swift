import SwiftUI

struct HistoryView: View {
    let store: MealStore

    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var path: [Route] = []
    @State private var showsCamera = false
    @State private var showsEarlier = false
    @State private var returningToToday = 0
    @State private var recordedMealID: Meal.ID?
    @State private var mode = JournalArchiveMode.day
    @State private var archiveDate: Date?
    @State private var weekMonth: Date?
    @State private var focusedDate: Date?
    @State private var datedFrames: [Date: CGRect] = [:]
    @State private var forwardDirection: Int?
    @State private var orbitDrag: CGFloat = 0
    @State private var dayBoundary: CGFloat?
    @State private var dayMomentumLimit: CGFloat?
    @State private var pastDayBoundary: Bool?
    @State private var dayBoundaryFeedback = 0
    @State private var scrollActivity = JournalScrollActivity()
    @State private var revealedMeal: Meal.ID?
    @State private var fullnessScrub: HomeFullnessScrub?
    @State private var fullnessFeedback = 0
    @State private var sharePreview: ShareImage?
    @State private var systemShare: ShareImage?
    @State private var archiveDeletion: Meal?
    @State private var undoableDeletion: MealStore.Deletion?
    @State private var issue: String?

    private enum Route: Hashable {
        case followUp(Meal.ID)
        case detail(Meal.ID)
    }

    private enum DiaryAnchor {
        case latest, archiveTop
    }

    private var journal: JournalDays {
        let now: Date
        #if DEBUG
        now = TestLaunch.journalDate ?? .now
        #else
        now = .now
        #endif
        return JournalDays(meals: store.meals, now: now)
    }

    private var archivesVisible: Bool { mode != .day || archiveDate != nil || showsEarlier }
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
                .accessibilityHidden(sharePreview != nil)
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
            }
            .coordinateSpace(name: JournalFullnessHandleSpace.name)
            .sensoryFeedback(.selection, trigger: fullnessFeedback)
            .foregroundStyle(Palette.journalInk)
            .background(canvas.ignoresSafeArea())
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: Route.self) { route in
                switch route {
                case let .followUp(id):
                    if let meal = store.meals.first(where: { $0.id == id }) {
                        FollowUpView(store: store, meal: meal)
                    }
                case let .detail(id):
                    if let meal = store.meals.first(where: { $0.id == id }) {
                        MealDetailView(store: store, meal: meal) { path.append(.followUp(meal.id)) }
                    }
                }
            }
            .onOpenURL(perform: openMeal)
            .fullScreenCover(isPresented: $showsCamera) {
                CameraScreen(journalColorScheme: colorScheme) { photo, date, timeZone in
                    let meal = try store.add(photo, capturedAt: date, timeZone: timeZone)
                    if !journal.recent.contains(where: { $0.meals.contains(where: { $0.id == meal.id }) }) {
                        openDay(containing: meal)
                    }
                    recordedMealID = meal.id
                    MealActivityCoordinator.start(meal, in: store)
                }
                .preferredColorScheme(.dark)
            }
            .sheet(item: $systemShare) { item in
                SystemShareSheet(item: item)
            }
            .confirmationDialog("删除这餐？", isPresented: Binding(
                get: { archiveDeletion != nil }, set: { if !$0 { archiveDeletion = nil } }
            ), titleVisibility: .visible, presenting: archiveDeletion) { meal in
                Button("删除这餐", role: .destructive) { delete(meal) }
            }
            .alert("操作失败", isPresented: Binding(get: { issue != nil }, set: { if !$0 { issue = nil } })) {
                Button("好", role: .cancel) {}
            } message: {
                Text(issue ?? "")
            }
            .onChange(of: archivesVisible) { _, visible in
                if !visible {
                    forwardDirection = nil
                    orbitDrag = 0
                }
                revealedMeal = nil
            }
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
        ZStack(alignment: .topLeading) {
            if archivesVisible {
                VStack(alignment: .leading, spacing: 0) {
                    Text("历史回顾")
                        .font(.title2.bold())
                        .accessibilityAddTraits(.isHeader)
                        .frame(height: 44, alignment: .center)
                    if mode != .day { JournalLegend() }
                }
                JournalOrbit(mode: mode, destination: mode.advanced(by: orbitStep(for: orbitDrag)),
                             progress: reduceMotion ? 0 : min(1, abs(orbitDrag) / 100)) { switchMode(by: 1) }
                    .modifier(archiveSwipe)
                    .frame(maxWidth: .infinity, alignment: .trailing)
            } else {
                Image(decorative: "JournalBrand")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 62, height: 55)
                    .padding(.top, 4)
            }
        }
        .frame(height: 68, alignment: .top)
        .padding(.horizontal, 24)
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
                                onOpenMeal: { path.append(.detail($0.id)) },
                                onShare: prepareShare, onDelete: { archiveDeletion = $0 },
                                onReturnToMonths: { weekMonth = nil }
                            )
                            .id(weekMonth)
                            Spacer(minLength: 1)
                                .frame(maxWidth: .infinity)
                                .modifier(archiveSwipe)
                        }
                    }
                    .frame(minHeight: geometry.size.height, alignment: .top)
                }
                .scrollIndicators(.hidden)
                .scrollTargetBehavior(JournalDayScrollBehavior(earliestTarget: atTimeline ? dayMomentumLimit : nil))
                .modifier(JournalInitialScrollAnchor(atLatest: atTimeline))
                .id(atTimeline)
                .coordinateSpace(name: "journal-scroll")
                .highPriorityGesture(MagnifyGesture(minimumScaleDelta: 0.07).onEnded { value in
                    let point = CGPoint(x: value.startAnchor.x * geometry.size.width,
                                        y: value.startAnchor.y * geometry.size.height)
                    zoomArchives(value.magnification, at: point)
                }, including: archivesVisible ? .all : .none)
                .onChange(of: returningToToday) {
                    withAnimation(animation) { proxy.scrollTo(DiaryAnchor.latest, anchor: .bottom) }
                }
                .onChange(of: recordedMealID, initial: true) { _, target in
                    guard let target else { return }
                    let today = journal.recent.first { $0.date == journal.today }
                    if today?.meals.contains(where: { $0.id == target }) == true {
                        proxy.scrollTo(DiaryAnchor.latest, anchor: .bottom)
                    } else {
                        withAnimation(animation) { proxy.scrollTo(target, anchor: .bottom) }
                    }
                    recordedMealID = nil
                }
                .onChange(of: mode) { _, _ in
                    if let focusedDate {
                        proxy.scrollTo(mode == .day ? focusedDate : journal.month(of: focusedDate), anchor: .top)
                    }
                }
                .onChange(of: weekMonth) { _, month in
                    if mode == .month {
                        if month != nil { proxy.scrollTo(DiaryAnchor.archiveTop, anchor: .top) }
                        else if let focusedDate { proxy.scrollTo(journal.month(of: focusedDate), anchor: .top) }
                    }
                }
                .onPreferenceChange(JournalDayBoundaryOffset.self, perform: updateDayBoundary)
                .onPreferenceChange(JournalArchiveFrames.self) { datedFrames = $0 }
                .sensoryFeedback(.impact(weight: .medium, intensity: 0.85), trigger: dayBoundaryFeedback)
            }
            .accessibilityIdentifier("meal-timeline")
        }
    }

    private func timeline(viewport: CGFloat) -> some View {
        let yesterday = journal.recent.first { $0.date == journal.yesterday }
        let hasEarlierMeals = journal.days.contains { $0.date < journal.today }
        return VStack(spacing: 0) {
            VStack(spacing: 0) {
                if journal.precedingDays.isEmpty, journal.days.count > journal.recent.count {
                    Color.clear.frame(height: 128).accessibilityHidden(true)
                }
                ForEach(journal.months(containing: journal.precedingDays)) { month in
                    JournalDailySection(month: month, calendar: journal.calendar, store: store,
                                        onOpenMeal: { path.append(.detail($0.id)) }, onShare: prepareShare,
                                        onDelete: { archiveDeletion = $0 })
                        .padding(.bottom, 22)
                }
            }
            .modifier(archiveSwipe)
            VStack(alignment: .leading, spacing: JournalDayDetent.daySpacing) {
                if let yesterday {
                    homeDay(yesterday).journalArchiveAnchor(yesterday.date)
                }
                VStack(alignment: .leading, spacing: 9) {
                    if let today = journal.recent.first(where: { $0.date == journal.today }) {
                        homeDay(today).journalArchiveAnchor(today.date)
                    } else {
                        Text("今天").font(.headline.weight(.semibold)).accessibilityAddTraits(.isHeader)
                        emptyDiary.frame(height: max(200, viewport - 80))
                    }
                }
                .frame(maxWidth: .infinity, minHeight: max(0, viewport - 6), alignment: .topLeading)
                .background {
                    if hasEarlierMeals {
                        GeometryReader { geometry in
                            Color.clear.preference(key: JournalDayBoundaryOffset.self, value: .init(
                                todayInContent: geometry.frame(in: .named("journal-content")).minY,
                                hasYesterday: yesterday != nil
                            ))
                        }
                    }
                }
                .padding(.bottom, 6)
                .id(DiaryAnchor.latest)
            }
        }
        .coordinateSpace(name: "journal-content")
        .padding(.horizontal, 24)
        .background(alignment: .topLeading) {
            if yesterday != nil {
                JournalScrollProbe(activity: scrollActivity)
                    .frame(width: 1, height: 1)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
        }
        .visualEffect { [dayBoundary, reduceMotion] content, geometry in
            let displacement = dayBoundary.map {
                JournalDayDetent.displacement(at: geometry.frame(in: .named("journal-scroll")).minY + $0)
            } ?? 0
            return content.offset(y: reduceMotion ? 0 : displacement)
        }
        // Measure the drag before applying its visual resistance.
        .background {
            if hasEarlierMeals {
                GeometryReader { geometry in
                    Color.clear.preference(key: JournalDayBoundaryOffset.self, value: .init(
                        contentTop: geometry.frame(in: .named("journal-scroll")).minY
                    ))
                }
            }
        }
        .accessibilityAction(named: Text("历史回顾")) { enterArchives() }
    }

    private func updateDayBoundary(_ offset: JournalDayBoundaryOffset.Measurement) {
        guard let todayInContent = offset.todayInContent, let contentTop = offset.contentTop else {
            dayBoundary = nil
            dayMomentumLimit = nil
            pastDayBoundary = nil
            if mode == .day, archiveDate == nil, showsEarlier {
                withAnimation(animation) { showsEarlier = false }
            }
            return
        }
        let todayTop = todayInContent + contentTop
        if mode == .day, archiveDate == nil {
            let next = JournalArchiveEntrance.isInHistory(todayTop: todayTop, wasInHistory: showsEarlier)
            if next != showsEarlier { withAnimation(animation) { showsEarlier = next } }
        }

        guard offset.hasYesterday else {
            dayBoundary = nil
            dayMomentumLimit = nil
            pastDayBoundary = nil
            return
        }
        dayBoundary = todayInContent
        dayMomentumLimit = reduceMotion ? nil : JournalDayDetent.earliestTarget(
            todayPosition: todayInContent, todayTop: todayTop
        )
        let previous = pastDayBoundary
        let next = JournalDayDetent.isPastBoundary(todayTop: todayTop, wasPast: previous ?? false,
                                                   usesResistance: !reduceMotion)
        pastDayBoundary = next
        if let previous, previous != next, scrollActivity.isUserScrolling, !showsCamera {
            dayBoundaryFeedback += 1
        }
    }

    private func homeDay(_ day: JournalDays.Day) -> some View {
        VStack(alignment: .leading, spacing: 9) {
            Text(day.date == journal.today ? "今天" : day.date == journal.yesterday ? "昨天" : shortDate(day.date))
                .font(.system(.headline, design: .default).weight(.semibold))
                .accessibilityAddTraits(.isHeader)
            ForEach(day.tables, id: \.first?.id) { meals in
                JournalHomeTable(meals: meals, store: store, revealedMeal: $revealedMeal,
                                 onFullness: handleFullness,
                                 onShare: prepareShare, onDelete: deleteFromHome)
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
                Button { showsCamera = true } label: {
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
        let parts = journal.calendar.dateComponents([.month, .day], from: date)
        return "\(parts.month ?? 1)月\(parts.day ?? 1)日"
    }

    private func returnToToday() {
        if mode == .day, archiveDate == nil {
            returningToToday += 1
            return
        }
        mode = .day
        archiveDate = nil
        weekMonth = nil
        focusedDate = nil
        showsEarlier = false
        orbitDrag = 0
    }

    private func enterArchives() {
        selectDay(journal.precedingDays.last?.date ?? journal.days.last?.date ?? journal.today)
    }

    private func zoomArchives(_ scale: CGFloat, at point: CGPoint) {
        if let date = nearestDate(to: point) { focusedDate = date }
        if scale < 0.87 {
            if weekMonth != nil { weekMonth = nil }
            else if mode != .year { switchMode(by: 1) }
        } else if scale > 1.14 {
            if let weekMonth { selectDay(nearestMealDay(to: focusedDate ?? weekMonth)) }
            else if mode != .day { switchMode(by: -1) }
        }
    }

    private func moveOrbit(_ distance: CGFloat) {
        if archivesVisible { orbitDrag = distance }
    }

    private func orbitStep(for distance: CGFloat) -> Int {
        guard distance != 0 else { return 0 }
        let direction = distance > 0 ? 1 : -1
        return direction == (forwardDirection ?? direction) ? 1 : -1
    }

    private func finishOrbit(_ distance: CGFloat, cancelled: Bool) {
        guard archivesVisible, !cancelled, abs(distance) >= 24 else {
            withAnimation(orbitSettle) { orbitDrag = 0 }
            return
        }
        if forwardDirection == nil { forwardDirection = distance > 0 ? 1 : -1 }
        switchMode(by: orbitStep(for: distance))
    }

    private func switchMode(by step: Int) {
        let next = mode.advanced(by: step)
        let anchor = focusedDate ?? journal.precedingDays.last?.date ?? journal.days.last?.date ?? journal.today
        let date = next == .day ? nearestMealDay(to: anchor) : anchor
        withAnimation(orbitSettle) {
            focusedDate = date
            weekMonth = nil
            archiveDate = next == .day ? date : nil
            mode = next
            orbitDrag = 0
        }
    }

    private func nearestDate(to point: CGPoint) -> Date? {
        if let match = datedFrames.first(where: { $0.value.contains(point) }) { return match.key }
        return datedFrames.min { abs($0.value.midY - point.y) < abs($1.value.midY - point.y) }?.key
    }

    private func nearestMealDay(to date: Date) -> Date {
        journal.days.min { abs($0.date.timeIntervalSince(date)) < abs($1.date.timeIntervalSince(date)) }?.date ?? date
    }

    private func selectMonth(_ date: Date) {
        withAnimation(animation) {
            focusedDate = journal.months.first(where: { $0.date == date })?.days.first?.date ?? date
            mode = .month
            weekMonth = date
        }
    }

    private func selectDay(_ date: Date) {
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
            withAnimation(orbitSettle) { fullnessScrub = nil }
            guard let translation else { return }
            let previous = scrub.fullness
            scrub.move(translation)
            if scrub.fullness != previous { fullnessFeedback += 1 }
            if scrub.hasSelected { updateFullness(scrub.meal, scrub.fullness) }
        case let .select(meal, fullness):
            updateFullness(meal, fullness)
        }
    }

    private func updateFullness(_ meal: Meal, _ fullness: Fullness) {
        do {
            try withAnimation(orbitSettle) { try store.updateFullness(fullness, for: meal.id) }
            Task { await MealActivityCoordinator.end(for: meal.id) }
        } catch {
            issue = "无法保存饱腹感，请重试。"
        }
    }

    private func prepareShare(_ meal: Meal) {
        do {
            sharePreview = try ShareImage.prepare(meal: meal, original: store.photoURL(for: meal),
                                                 artwork: store.photoAsset(for: meal))
        } catch {
            issue = "无法生成分享图片，请重试。"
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
                MealPhotoView(asset: MealPhotoAsset(original: item.fileURL, vessel: nil, framed: false),
                              maxPixels: 1180, originalOnly: true, onCloth: true)
                    .aspectRatio(1, contentMode: .fit)
                    .background(Palette.journalWash)
                    .clipShape(.rect(cornerRadius: 14))
                Button {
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

    private func closeShare(_ item: ShareImage) {
        sharePreview = nil
        item.discard()
    }

    private func deletionReceipt(for deletion: MealStore.Deletion) -> some View {
        HStack {
            Text("已删除\(deletion.meal.kind.title)记录")
                .font(.subheadline)
            Spacer(minLength: 12)
            Button("撤销") { undo(deletion) }
                .font(.subheadline.weight(.semibold))
                .frame(minWidth: 44, minHeight: 44)
                .buttonStyle(.plain)
                .accessibilityIdentifier("undo-meal-deletion")
        }
        .padding(.horizontal, 16)
        .foregroundStyle(Palette.journalInk)
        .background(Palette.journalWash, in: .rect(cornerRadius: 16))
        .shadow(color: .black.opacity(0.12), radius: 9, y: 3)
    }

    private func deleteFromHome(_ meal: Meal) -> Bool {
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
            issue = "无法删除用餐记录，请重试。"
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
            issue = "无法撤销删除，请重试。"
        }
    }

    private func delete(_ meal: Meal) {
        do {
            try withAnimation(orbitSettle) { try store.delete(meal.id) }
            Task { await MealActivityCoordinator.end(for: meal.id) }
            if store.meals.isEmpty { returnToToday() }
        } catch {
            issue = "无法删除用餐记录，请重试。"
        }
    }

    private func openMeal(_ url: URL) {
        guard url.scheme == "fulltake", url.host == "meal",
              let id = UUID(uuidString: url.lastPathComponent),
              let meal = store.meals.first(where: { $0.id == id }) else { return }
        path = [meal.fullness == nil ? .followUp(meal.id) : .detail(meal.id)]
    }
}

private struct JournalDayBoundaryOffset: PreferenceKey {
    struct Measurement: Equatable {
        var todayInContent: CGFloat?
        var contentTop: CGFloat?
        var hasYesterday = false
    }

    static let defaultValue = Measurement()

    static func reduce(value: inout Measurement, nextValue: () -> Measurement) {
        let next = nextValue()
        value.todayInContent = next.todayInContent ?? value.todayInContent
        value.contentTop = next.contentTop ?? value.contentTop
        value.hasYesterday = value.hasYesterday || next.hasYesterday
    }
}

enum JournalArchiveEntrance {
    static func isInHistory(todayTop: CGFloat, wasInHistory: Bool) -> Bool {
        wasInHistory ? todayTop > 6 : todayTop >= 10
    }
}

enum JournalDayDetent {
    static let daySpacing: CGFloat = 24

    static func isPastBoundary(todayTop: CGFloat, wasPast: Bool, usesResistance: Bool) -> Bool {
        let shownBoundary = todayTop + (usesResistance ? displacement(at: todayTop) : 0) - daySpacing / 2
        return wasPast ? shownBoundary > -2 : shownBoundary >= 2
    }

    static func displacement(at todayTop: CGFloat) -> CGFloat {
        let recoveryDistance: CGFloat = 210
        guard todayTop > 0, todayTop < recoveryDistance else { return 0 }
        let progress = todayTop / recoveryDistance
        let remaining = 1 - progress * progress
        return -todayTop * 0.90 * remaining * remaining
    }

    static func earliestTarget(todayPosition: CGFloat, todayTop: CGFloat) -> CGFloat? {
        guard todayTop > 0, todayTop < 92 else { return nil }
        let traveled = (todayTop / 4).rounded() * 4
        return max(0, todayPosition - traveled - 6)
    }
}

private struct JournalDayScrollBehavior: ScrollTargetBehavior {
    let earliestTarget: CGFloat?

    func updateTarget(_ target: inout ScrollTarget, context: TargetContext) {
        guard let earliestTarget, context.velocity.dy < 0 else { return }
        target.rect.origin.y = max(target.rect.minY, earliestTarget)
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
    let meals: [Meal]
    let store: MealStore
    @Binding var revealedMeal: Meal.ID?
    let onFullness: (JournalFullnessAction) -> Void
    let onShare: (Meal) -> Void
    let onDelete: (Meal) -> Bool

    var body: some View {
        VStack(spacing: 0) {
            ForEach(meals) { meal in
                JournalMealSwipe(
                    meal: meal, asset: store.photoAsset(for: meal), single: meals.count == 1,
                    revealedMeal: $revealedMeal, onFullness: onFullness,
                    onShare: { onShare(meal) }, onDelete: { onDelete(meal) }
                )
                .id(meal.id)
            }
        }
        .overlay {
            if meals.count > 1, let first = meals.first, let fullness = first.fullness {
                GeometryReader { geometry in
                    JournalFullnessHandle(label: "修改饱腹感，共桌，\(fullness.title)", identifier: "cat-\(first.id)",
                                          meals: meals, enabled: !isRevealed, onAction: onFullness) {
                        CatArt(fullness: fullness)
                            .frame(width: min(94, geometry.size.width * 0.24), height: 92)
                    }
                    .opacity(isRevealed ? 0 : 1)
                    .allowsHitTesting(!isRevealed)
                    .position(x: geometry.size.width * 0.79, y: geometry.size.height / 2)
                }
            }
        }
        .clipShape(.rect(cornerRadius: 5))
    }

    private var isRevealed: Bool { meals.contains { $0.id == revealedMeal } }
}

private enum JournalFullnessAction {
    case begin([Meal], CGRect)
    case move(CGSize)
    case end(CGSize?)
    case select(Meal, Fullness)
}

private enum JournalFullnessHandleSpace {
    static let name = "journal-fullness-overlay"
}

private struct JournalFullnessHandle<Artwork: View>: View {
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
                        let action = "设为\(fullness.title)"
                        Button(meals.count == 1 ? action : "\(meal.kind.title) · \(meal.timeLabel)，\(action)") {
                            onAction(.select(meal, fullness))
                        }
                    }
                }
            }
    }
}

private struct JournalMealSwipe: View {
    let meal: Meal
    let asset: MealPhotoAsset
    let single: Bool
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
    private var offset: CGFloat { min(152, max(-152, restingOffset + drag)) }
    private var progress: JournalSwipeProgress { .init(distance: offset) }
    private var isDeleting: Bool { departure != nil }
    private var swipeAnimation: Animation? { reduceMotion ? nil : .spring(response: 0.3, dampingFraction: 0.87) }

    var body: some View {
        JournalMealRowLayout(visibleFraction: collapsed ? 0 : 1) {
            GeometryReader { geometry in
                let width = geometry.size.width
                ZStack(alignment: offset < 0 || isDeleting ? .trailing : .leading) {
                    if offset != 0 || isDeleting { swipeAction(width: width) }
                    cloth(width: width)
                        .offset(x: departure ?? offset)
                }
                .clipShape(.rect(cornerRadius: single ? 5 : 0))
                .contentShape(Rectangle())
                .overlay {
                    JournalPanRegion { distance in
                        if !isDeleting { drag = distance }
                    } onEnd: { distance, cancelled in
                        guard !isDeleting else { return }
                        let final = restingOffset + distance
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
                .sensoryFeedback(.impact(weight: .light), trigger: progress.isArmed) { _, armed in armed }
            }
            .aspectRatio(382.0 / 142, contentMode: .fit)
        }
        .clipped()
        .allowsHitTesting(!isDeleting)
        .accessibilityHidden(isDeleting)
    }

    private func cloth(width: CGFloat) -> some View {
        ZStack {
            JournalCloth(kind: meal.kind)
            MealPhotoView(asset: asset, maxPixels: 440, onCloth: true)
                .frame(width: width * 0.31, height: width * 0.31)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
                .padding(.leading, width * 0.18)
                .contentShape(Rectangle())
                .onTapGesture { if restingOffset != 0 { close() } }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(meal.kind.title)，\(meal.fullness?.title ?? "待补记")")
                .accessibilityIdentifier("meal-\(meal.shareDateLabel)-\(meal.kind.rawValue)")
                .accessibilityAction(named: Text("分享")) { onShare() }
                .accessibilityAction(named: Text("显示删除")) { expose(-JournalSwipeProgress.revealDistance) }

            if single {
                let label = meal.fullness.map { "修改饱腹感，\(meal.kind.title)，\($0.title)" } ?? "饭后补记，\(meal.kind.title)"
                let identifier = meal.fullness == nil ? "paw-\(meal.id)" : "cat-\(meal.id)"
                JournalFullnessHandle(label: label, identifier: identifier, meals: [meal], onAction: onFullness) {
                    if let fullness = meal.fullness {
                        CatArt(fullness: fullness)
                            .frame(width: width * 0.23, height: width * 0.25)
                    } else {
                        JournalPaw().frame(width: 59, height: 53)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .trailing)
                .padding(.trailing, width * 0.10)
            }
        }
        .overlay { JournalStitch() }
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
            VStack(spacing: 4) {
                let lid = isDeleting ? 0 : reduceMotion ? (progress.isArmed ? 1.0 : 0) : progress.lid
                JournalTrash(progress: lid)
                    .opacity(isDeleting ? 0.34 : 1)
                    .animation(reduceMotion ? nil : .easeOut(duration: 0.18).delay(0.18), value: isDeleting)
                Text(progress.isArmed ? "松手删除" : "删除")
                    .font(.caption.weight(.semibold))
                    .fixedSize()
                    .opacity(isDeleting ? 0 : 1)
                    .animation(reduceMotion ? nil : .easeOut(duration: 0.13), value: isDeleting)
            }
            .foregroundStyle(progress.isArmed && !isDeleting ? ivory : ink)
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
