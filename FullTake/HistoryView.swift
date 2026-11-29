import SwiftUI

struct HistoryView: View {
    let store: MealStore

    @State private var path: [Route] = []
    @State private var showsCamera = false
    @State private var isSavingPhoto = false
    @State private var saveFailed = false
    @State private var unsavedPhoto: CapturedPhoto?

    private enum Route: Hashable {
        case followUp(Meal.ID)
        case detail(Meal.ID)

        var id: Meal.ID {
            switch self {
            case let .followUp(id), let .detail(id): id
            }
        }
    }

    private var showsEmptyDiary: Bool {
        store.meals.isEmpty && !store.loadFailed
    }

    private var backgroundColor: Color {
        showsEmptyDiary ? Palette.emptyDiaryCanvas : Palette.journalCanvas
    }

    var body: some View {
        NavigationStack(path: $path) {
            VStack(alignment: .leading, spacing: 0) {
                if showsEmptyDiary {
                    EmptyDiaryView()
                } else {
                    DiaryCat()
                        .padding(.bottom, 24)
                    if store.loadFailed {
                        ContentUnavailableView {
                            Label("无法读取记录", systemImage: "exclamationmark.circle")
                        } actions: {
                            Button("重试") { store.reload() }
                                .buttonStyle(.bordered)
                        }
                    } else {
                        history
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background(backgroundColor.ignoresSafeArea())
            .safeAreaInset(edge: .bottom, spacing: 0) { cameraBar }
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: Route.self) { route in
                if let meal = store.meals.first(where: { $0.id == route.id }) {
                    switch route {
                    case .followUp:
                        FollowUpView(store: store, meal: meal)
                    case .detail:
                        MealDetailView(store: store, meal: meal)
                    }
                }
            }
            .onOpenURL(perform: openMeal)
            .fullScreenCover(isPresented: $showsCamera, onDismiss: {
                saveFailed = unsavedPhoto != nil
            }) {
                CameraScreen { photo in
                    Task {
                        await save(photo)
                        showsCamera = false
                    }
                }
            }
            .alert("照片保存失败", isPresented: $saveFailed) {
                Button("重试") {
                    if let unsavedPhoto { Task { await save(unsavedPhoto) } }
                }
                Button("放弃照片", role: .cancel) { unsavedPhoto = nil }
            } message: {
                Text("这张餐照还未保存到本机。")
            }
        }
    }

    private var history: some View {
        ScrollViewReader { proxy in
            let timeline = ScrollView {
                LazyVStack(alignment: .leading, spacing: 0) {
                    ForEach(Array(store.meals.enumerated()), id: \.element.id) { index, meal in
                        let photoLeading = index.isMultiple(of: 2)
                        let isFirst = index == 0
                        let isLast = index == store.meals.count - 1
                        let startsDay = isFirst || store.meals[index - 1].dateLabel != meal.dateLabel
                        let endsDay = isLast || store.meals[index + 1].dateLabel != meal.dateLabel
                        if startsDay {
                            dateHeading(meal, continuesTimeline: !isFirst, photoLeading: photoLeading)
                        }
                        NavigationLink(value: route(for: meal)) {
                            TimelineMealRow(
                                meal: meal, asset: store.photoAsset(for: meal),
                                photoLeading: photoLeading,
                                top: isFirst ? .terminal : (startsDay ? .date : .meal),
                                bottom: isLast ? .terminal : (endsDay ? .date : .meal)
                            )
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("meal-\(meal.shareDateLabel)-\(meal.kind.rawValue)")
                        .contextMenu {
                            if meal.fullness == nil {
                                Button("用餐详情", systemImage: "info.circle") {
                                    path.append(.detail(meal.id))
                                }
                            }
                        }
                        .id(meal.id)
                    }
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 14)
            }

            if #available(iOS 18, *) {
                timeline.defaultScrollAnchor(.bottom, for: .initialOffset)
                    .onChange(of: store.meals.last?.id) { _, newest in
                        if let newest { proxy.scrollTo(newest, anchor: .bottom) }
                    }
            } else {
                timeline.onChange(of: store.meals.last?.id, initial: true) { _, newest in
                    if let newest { proxy.scrollTo(newest, anchor: .bottom) }
                }
            }
        }
        .accessibilityIdentifier("meal-timeline")
    }

    private func dateHeading(_ meal: Meal, continuesTimeline: Bool, photoLeading: Bool) -> some View {
        let relative = relativeDate(for: meal)
        let title = Text(relative ?? meal.dateLabel)
            .font(.title3.bold())
            .foregroundStyle(Palette.journalInk)
        let monthAndDay = Text(meal.capturedAt.formatted(Date.VerbatimFormatStyle(
            format: "\(month: .defaultDigits)月\(day: .defaultDigits)日",
            locale: Locale(identifier: "zh_CN"),
            timeZone: meal.captureTimeZone,
            calendar: Calendar(identifier: .gregorian)
        )))
        .font(.footnote)
        .foregroundStyle(Palette.journalMuted)

        let heading = Group {
            if relative != nil {
                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        title
                        monthAndDay
                    }
                    VStack(alignment: .leading, spacing: 4) {
                        title
                        monthAndDay
                    }
                }
                .fixedSize(horizontal: false, vertical: true)
            } else {
                title.fixedSize(horizontal: false, vertical: true)
            }
        }

        return Group {
            if continuesTimeline {
                TimelineColumns(leadingInset: TimelineStroke.dateOffset + 14, trailingInset: 0) {
                    heading
                    Color.clear.frame(height: 0).accessibilityHidden(true)
                }
                .padding(.vertical, 10)
                .background {
                    TimelineStroke(section: .date(direction: photoLeading ? -1 : 1))
                        .stroke(Palette.journalLine, style: TimelineStroke.style)
                        .accessibilityHidden(true)
                }
            } else {
                heading.padding(.vertical, 10).frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }

    private func relativeDate(for meal: Meal) -> String? {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = meal.captureTimeZone
        if calendar.isDateInToday(meal.capturedAt) { return "今天" }
        if calendar.isDateInYesterday(meal.capturedAt) { return "昨天" }
        return nil
    }

    private var cameraBar: some View {
        Button {
            showsCamera = true
        } label: {
            Label("记一餐", systemImage: "camera")
                .font(.headline)
                .frame(maxWidth: .infinity, minHeight: 58)
        }
        .buttonStyle(PrimaryButtonStyle(fill: Palette.emptyDiaryButton, cornerRadius: 29))
        .accessibilityIdentifier("record-meal")
        .disabled(store.loadFailed || isSavingPhoto)
        .padding(.horizontal, 24)
        .padding(.top, 12)
        .padding(.bottom, 4)
        .background(backgroundColor.ignoresSafeArea(edges: .bottom))
    }

    private func route(for meal: Meal) -> Route {
        meal.fullness == nil ? .followUp(meal.id) : .detail(meal.id)
    }

    private func openMeal(_ url: URL) {
        guard url.scheme == "fulltake", url.host == "meal",
              let id = UUID(uuidString: url.lastPathComponent),
              let meal = store.meals.first(where: { $0.id == id }) else { return }
        path = [route(for: meal)]
    }

    private func save(_ photo: CapturedPhoto) async {
        isSavingPhoto = true
        defer { isSavingPhoto = false }
        do {
            let prepared = try await Task.detached(priority: .userInitiated) {
                try MealPhotoProcessing.prepare(photo.jpeg)
            }.value
            let meal = try store.add(photo, prepared: prepared)
            unsavedPhoto = nil
            MealActivityCoordinator.start(meal, in: store)
        } catch {
            unsavedPhoto = photo
            if !showsCamera { saveFailed = true }
        }
    }
}

private struct DiaryCat: View {
    var body: some View {
        Image(decorative: "EmptyDiaryCat")
            .resizable()
            .scaledToFit()
            .frame(width: 103)
            .padding(.leading, 23)
            .padding(.top, 5)
    }
}

private struct EmptyDiaryView: View {
    var body: some View {
        GeometryReader { geometry in
            let size = geometry.size
            let plateWidth = min(size.width * 0.88, size.height * 0.76)

            ZStack(alignment: .topLeading) {
                Image(decorative: "EmptyDiaryPlate")
                    .resizable()
                    .scaledToFit()
                    .frame(width: plateWidth)
                    .position(x: size.width / 2, y: size.height * 0.44)
                DiaryCat()
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("还没有用餐记录")
        .accessibilityAddTraits(.isStaticText)
        .accessibilityIdentifier("empty-diary")
    }
}

private struct TimelineMealRow: View {
    let meal: Meal
    let asset: MealPhotoAsset
    let photoLeading: Bool
    let top: TimelineStroke.Join
    let bottom: TimelineStroke.Join

    private var catSize: CGSize {
        switch meal.fullness {
        case .stillHungry: CGSize(width: 44, height: 52)
        case .justRight: CGSize(width: 44, height: 55)
        case .tooFull: CGSize(width: 74, height: 36)
        case nil: .zero
        }
    }

    var body: some View {
        let layout = TimelineMealLayout(fullness: meal.fullness, photoLeading: photoLeading, top: top, bottom: bottom)

        layout {
            photo
            summary
        }
        .background {
            layout.stroke
                .stroke(Palette.journalLine, style: TimelineStroke.style)
                .overlay {
                    Circle()
                        .fill(Palette.journalInk)
                        .frame(width: TimelineMealLayout.dotRadius * 2, height: TimelineMealLayout.dotRadius * 2)
                        .padding(3)
                        .background(Palette.journalCanvas, in: Circle())
                        .offset(x: layout.dotOffset)
                }
                .accessibilityHidden(true)
        }
        .contentShape(Rectangle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(meal.dateLabel)，\(meal.timeLabel)，\(meal.kind.title)，\(meal.fullness?.title ?? "待补记")")
    }

    private var photo: some View {
        MealPhotoView(asset: asset, maxPixels: 590)
            .aspectRatio(1.35, contentMode: .fit)
            .clipShape(asset.framed ? AnyShape(RoundedRectangle(cornerRadius: 12)) : AnyShape(Ellipse()))
            .overlay {
                if !asset.framed { Ellipse().strokeBorder(Palette.journalLine.opacity(0.22), lineWidth: 1) }
            }
            .frame(maxWidth: .infinity)
    }

    private var summary: some View {
        let alignment: HorizontalAlignment = photoLeading ? .leading : .trailing

        return Group {
            if let fullness = meal.fullness {
                let cat = CatArt(fullness: fullness).frame(width: catSize.width, height: catSize.height)
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 6) {
                        if !photoLeading { cat }
                        words
                        if photoLeading { cat }
                    }
                    VStack(alignment: alignment, spacing: 4) {
                        words
                        cat
                    }
                }
            } else {
                words
            }
        }
        .frame(maxWidth: .infinity, alignment: photoLeading ? .leading : .trailing)
    }

    private var words: some View {
        VStack(alignment: photoLeading ? .leading : .trailing, spacing: 4) {
            Text(meal.timeLabel)
                .font(.subheadline.monospacedDigit())
                .foregroundStyle(Palette.journalMuted)
            if let fullness = meal.fullness {
                Text(fullness.title)
                    .font(.headline)
                    .foregroundStyle(Palette.journalInk)
            } else {
                Text("饭后补记")
                    .font(.footnote.bold())
                    .foregroundStyle(.white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(Palette.emptyDiaryButton, in: Capsule())
            }
        }
        .fixedSize(horizontal: false, vertical: true)
    }
}

struct TimelineMealLayout: Layout {
    static let contentGap: CGFloat = 14
    static let dotRadius: CGFloat = 4
    private static let curveClearance = TimelineStroke.style.lineWidth / 2 + contentGap

    let fullness: Fullness?
    let photoLeading: Bool
    let top: TimelineStroke.Join
    let bottom: TimelineStroke.Join

    private var bend: CGFloat {
        switch fullness {
        case nil: 14
        case .stillHungry: 16
        case .justRight: 20
        case .tooFull: 24
        }
    }

    private var summaryDirection: CGFloat { photoLeading ? 1 : -1 }
    private var dotClearance: CGFloat { Self.dotRadius + Self.contentGap }
    var dotOffset: CGFloat { -summaryDirection * bend }
    var stroke: TimelineStroke { TimelineStroke(section: .meal(bend: dotOffset, top: top, bottom: bottom)) }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let proposedWidth = proposal.width ?? .infinity
        let width = proposedWidth.isFinite ? proposedWidth : max(
            2 * (subviews[0].sizeThatFits(.unspecified).width + bend + dotClearance),
            2 * (subviews[1].sizeThatFits(.unspecified).width + Self.curveClearance)
        )
        let photo = subviews[0].sizeThatFits(ProposedViewSize(width: photoWidth(in: width), height: nil))
        let summary = subviews[1].sizeThatFits(ProposedViewSize(width: summaryWidth(in: width), height: nil))
        return CGSize(width: width, height: rowHeight(photo: photo.height, summary: summary.height))
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let photoProposal = ProposedViewSize(width: photoWidth(in: bounds.width), height: nil)
        let summaryProposal = ProposedViewSize(width: summaryWidth(in: bounds.width), height: nil)
        let summaryHeight = subviews[1].sizeThatFits(summaryProposal).height
        subviews[0].place(
            at: CGPoint(x: photoEdge(in: bounds), y: bounds.midY), anchor: photoLeading ? .trailing : .leading,
            proposal: photoProposal
        )
        subviews[1].place(
            at: CGPoint(x: summaryEdge(in: bounds, height: summaryHeight), y: bounds.midY),
            anchor: photoLeading ? .leading : .trailing, proposal: summaryProposal
        )
    }

    func rowHeight(photo: CGFloat, summary: CGFloat) -> CGFloat {
        // Give tall summaries room above and below so they stay near the bend instead of the joins.
        max(156, photo + 10, summary + 44)
    }

    func photoWidth(in width: CGFloat) -> CGFloat {
        max(0, width / 2 - bend - dotClearance)
    }

    func summaryWidth(in width: CGFloat) -> CGFloat {
        max(0, width / 2 - Self.curveClearance)
    }

    func photoEdge(in bounds: CGRect) -> CGFloat {
        bounds.midX + dotOffset - summaryDirection * dotClearance
    }

    func summaryEdge(in bounds: CGRect, height: CGFloat) -> CGFloat {
        let dotEdge = bounds.midX + dotOffset + summaryDirection * dotClearance
        let band = CGRect(x: bounds.minX, y: bounds.midY - height / 2, width: bounds.width, height: height)
        // Measure the same curve that is drawn, padded by the desired gap and clipped to the summary's height.
        let paddedCurve = stroke.path(in: bounds).cgPath.copy(
            strokingWithWidth: Self.curveClearance * 2, lineCap: .round, lineJoin: .round, miterLimit: 1
        )
        let clearance = paddedCurve.intersection(CGPath(rect: band, transform: nil)).boundingBoxOfPath
        guard !clearance.isNull else { return dotEdge }
        return photoLeading ? max(dotEdge, clearance.maxX) : min(dotEdge, clearance.minX)
    }
}

// The date heading stays on one side of the shared centerline.
private struct TimelineColumns: Layout {
    let leadingInset: CGFloat
    let trailingInset: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? 2 * max(
            subviews[0].sizeThatFits(.unspecified).width + leadingInset,
            subviews[1].sizeThatFits(.unspecified).width + trailingInset
        )
        let leading = subviews[0].sizeThatFits(columnProposal(width, inset: leadingInset))
        let trailing = subviews[1].sizeThatFits(columnProposal(width, inset: trailingInset))
        return CGSize(width: width, height: max(leading.height, trailing.height))
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        subviews[0].place(
            at: CGPoint(x: bounds.minX, y: bounds.midY), anchor: .leading,
            proposal: columnProposal(bounds.width, inset: leadingInset)
        )
        subviews[1].place(
            at: CGPoint(x: bounds.midX + trailingInset, y: bounds.midY), anchor: .leading,
            proposal: columnProposal(bounds.width, inset: trailingInset)
        )
    }

    private func columnProposal(_ totalWidth: CGFloat, inset: CGFloat) -> ProposedViewSize {
        ProposedViewSize(width: max(0, totalWidth / 2 - inset), height: nil)
    }
}

struct TimelineStroke: Shape {
    static let style = StrokeStyle(lineWidth: 2.5, lineCap: .round)
    static let dateOffset: CGFloat = 8

    enum Join {
        case terminal, meal, date

        var offset: CGFloat { self == .date ? TimelineStroke.dateOffset : 0 }
        var slope: CGFloat { self == .date ? 0.16 : 0.19 }
    }

    enum Section {
        case meal(bend: CGFloat, top: Join, bottom: Join)
        case date(direction: CGFloat)
    }

    let section: Section

    func path(in rect: CGRect) -> Path {
        switch section {
        case let .meal(bend, top, bottom):
            let direction: CGFloat = bend < 0 ? -1 : 1
            let terminalInset = min(10, rect.height / 10)
            let start = CGPoint(
                x: rect.midX + direction * top.offset,
                y: rect.minY + (top == .terminal ? terminalInset : 0)
            )
            let middle = CGPoint(x: rect.midX + bend, y: rect.midY)
            let end = CGPoint(
                x: rect.midX + direction * bottom.offset,
                y: rect.maxY - (bottom == .terminal ? terminalInset : 0)
            )
            return Path { path in
                path.move(to: start)
                connect(&path, from: start, to: middle, slopes: (direction * top.slope, 0))
                connect(&path, from: middle, to: end, slopes: (0, -direction * bottom.slope))
            }
        case let .date(direction):
            let start = CGPoint(x: rect.midX - direction * Self.dateOffset, y: rect.minY)
            let end = CGPoint(x: rect.midX + direction * Self.dateOffset, y: rect.maxY)
            let slope = direction * Join.date.slope
            return Path { path in
                path.move(to: start)
                connect(&path, from: start, to: end, slopes: (slope, slope))
            }
        }
    }

    // Each join has a shared dx/dy and zero curvature. The interior knots keep curvature continuous
    // across three cubic Béziers even when rows and date headings have different heights.
    private func connect(_ path: inout Path, from start: CGPoint, to end: CGPoint, slopes: (start: CGFloat, end: CGFloat)) {
        let step = (end.y - start.y) / 9
        let startHandle = step * slopes.start
        let endHandle = step * slopes.end
        let firstKnot = (5 * start.x + end.x) / 6 + 2 * startHandle - endHandle / 2
        let secondKnot = (start.x + 5 * end.x) / 6 + startHandle / 2 - 2 * endHandle
        let startControl = start.x + 2 * startHandle
        let endControl = end.x - 2 * endHandle

        func point(_ x: CGFloat, _ stepIndex: CGFloat) -> CGPoint {
            CGPoint(x: x, y: start.y + step * stepIndex)
        }

        path.addCurve(to: point(firstKnot, 3),
                      control1: point(start.x + startHandle, 1), control2: point(startControl, 2))
        path.addCurve(to: point(secondKnot, 6),
                      control1: point(2 * firstKnot - startControl, 4), control2: point(2 * secondKnot - endControl, 5))
        path.addCurve(to: end,
                      control1: point(endControl, 7), control2: point(end.x - endHandle, 8))
    }
}

struct PrimaryButtonStyle: ButtonStyle {
    var fill: Color = Palette.button
    var cornerRadius: CGFloat = 17

    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(isEnabled ? .white : Palette.muted)
            .background(isEnabled ? fill : Palette.blush, in: .rect(cornerRadius: cornerRadius))
            .opacity(configuration.isPressed ? 0.82 : 1)
    }
}
