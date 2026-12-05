import SwiftUI

enum JournalArchiveMode: Int, CaseIterable {
    case day, month, year

    func advanced(by step: Int) -> Self {
        Self.allCases[(rawValue + step + Self.allCases.count) % Self.allCases.count]
    }

    var title: String {
        switch self {
        case .day: AppLanguage.current.text("日视图")
        case .month: AppLanguage.current.text("月视图")
        case .year: AppLanguage.current.text("年视图")
        }
    }
}

struct JournalOrbit: View {
    let mode: JournalArchiveMode
    let destination: JournalArchiveMode
    let progress: CGFloat
    let onAdvance: () -> Void

    var body: some View {
        Button(action: onAdvance) {
            ZStack(alignment: .topLeading) {
                artwork("EarthTrack", width: 167, height: 56)
                    .position(x: 83.5, y: 28)
                    .opacity(weight(.day))
                artwork("MoonTrack", width: 93, height: 32)
                    .rotationEffect(.degrees(-14)).position(x: 91, y: 28)
                    .opacity(weight(.month))
                artwork("SunTrack", width: 124, height: 33)
                    .rotationEffect(.degrees(-8)).position(x: 82, y: 28)
                    .opacity(weight(.year))

                let moon = planet(from: Self.moon, at: mode)
                artwork("OrbitMoon", width: moon.size, height: moon.size)
                    .position(x: moon.x, y: moon.y).opacity(weight(.month))

                let sun = planet(from: Self.sun, at: mode)
                artwork("OrbitSun", width: sun.size, height: sun.size)
                    .position(x: sun.x, y: sun.y).opacity(weight(.year))

                let globe = planet(from: Self.globe, at: mode)
                earth(size: globe.size).position(x: globe.x, y: globe.y)
            }
            .frame(width: 167, height: 56)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("切换历史视图")
        .accessibilityValue(mode.title)
        .accessibilityIdentifier("journal-orbit")
    }

    private struct Planet {
        let x: CGFloat
        let y: CGFloat
        let size: CGFloat
    }

    private static let globe = [
        Planet(x: 114, y: 27, size: 34), Planet(x: 85, y: 30, size: 19), Planet(x: 140, y: 22, size: 12.5)
    ]
    private static let moon = [
        Planet(x: 117, y: 28, size: 12), Planet(x: 132, y: 23, size: 25), Planet(x: 144, y: 20, size: 9)
    ]
    private static let sun = [
        Planet(x: 99, y: 30, size: 18), Planet(x: 59, y: 34, size: 20), Planet(x: 77, y: 27, size: 42)
    ]

    private func planet(from poses: [Planet], at mode: JournalArchiveMode) -> Planet {
        let current = poses[mode.rawValue]
        let next = poses[destination.rawValue]
        return Planet(x: blend(current.x, next.x), y: blend(current.y, next.y), size: blend(current.size, next.size))
    }

    private func blend(_ current: CGFloat, _ next: CGFloat) -> CGFloat { current + (next - current) * progress }

    private func weight(_ target: JournalArchiveMode) -> Double {
        Double(blend(mode == target ? 1 : 0, destination == target ? 1 : 0))
    }

    private func artwork(_ name: String, width: CGFloat, height: CGFloat) -> some View {
        Image(decorative: name).resizable().frame(width: width, height: height)
    }

    private func earth(size: CGFloat) -> some View {
        ZStack(alignment: .topLeading) {
            artwork("EarthOcean", width: size, height: size)
            artwork("EarthLand", width: size * 1.016, height: size * 0.922)
                .offset(y: size * 0.078)
        }
        .frame(width: size, height: size)
        .clipShape(Circle())
    }
}

struct JournalHorizontalSwipe: ViewModifier {
    let onChange: (CGFloat) -> Void
    let onEnd: (CGFloat, Bool) -> Void

    func body(content: Content) -> some View {
        content.overlay {
            JournalPanRegion(onChange: onChange, onEnd: onEnd)
                .allowsHitTesting(false)
        }
    }
}

struct JournalArchiveFrames: PreferenceKey {
    static let defaultValue: [Date: CGRect] = [:]

    static func reduce(value: inout [Date: CGRect], nextValue: () -> [Date: CGRect]) {
        value.merge(nextValue(), uniquingKeysWith: { _, latest in latest })
    }
}

extension View {
    func journalArchiveAnchor(_ date: Date) -> some View {
        background {
            GeometryReader { geometry in
                Color.clear.preference(key: JournalArchiveFrames.self,
                                       value: [date: geometry.frame(in: .named("journal-scroll"))])
            }
        }
    }
}

struct JournalArchive: View {
    let mode: JournalArchiveMode
    let journal: JournalDays
    let store: MealStore
    let archiveDate: Date?
    let weekMonth: Date?
    let onSelectDay: (Date) -> Void
    let onSelectMonth: (Date) -> Void
    let onFollowUp: (Meal) -> Void
    let onShare: (Meal) -> Void
    let onDelete: (Meal) -> Void
    let onReturnToMonths: () -> Void

    private var calendar: Calendar { journal.calendar }

    var body: some View {
        LazyVStack(alignment: .leading, spacing: 13) {
            switch mode {
            case .day:
                let days = archiveDate.flatMap { journal.week(of: $0) }.map { interval in
                    journal.days.filter { interval.contains($0.date) && $0.date < interval.end }
                } ?? journal.precedingDays
                ForEach(journal.months(containing: days)) { month in
                    JournalDailySection(month: month, calendar: calendar, store: store, onFollowUp: onFollowUp,
                                        onShare: onShare, onDelete: onDelete)
                }
            case .month:
                if let weekMonth, let month = journal.months.first(where: { $0.date == weekMonth }) {
                    weeks(in: month)
                } else {
                    ForEach(journal.months) { month in
                        monthCard(month)
                    }
                }
            case .year:
                let grouped = Dictionary(grouping: journal.months) { calendar.component(.year, from: $0.date) }
                ForEach(grouped.keys.sorted(), id: \.self) { year in
                    yearSection(year, months: grouped[year, default: []])
                }
            }
        }
        .padding(.horizontal, 24)
        .padding(.top, 7)
        .padding(.bottom, 12)
        .frame(maxWidth: .infinity, alignment: .topLeading)
    }

    private func monthCard(_ month: JournalDays.Month) -> some View {
        let title = JournalDate.format(month.date, as: .dateTime.month(.wide), in: calendar.timeZone)
        return VStack(alignment: .leading, spacing: 7) {
            HStack {
                Text(title).font(.system(size: 27, weight: .semibold))
                Spacer()
                Image(systemName: "chevron.right").font(.footnote.weight(.semibold))
            }
            thumbnailStrip(sample(month.meals, count: 3), height: 63, slots: 3)
            JournalStatistics(meals: month.meals).frame(height: 6)
        }
        .padding(.horizontal, 13)
        .padding(.vertical, 10)
        .background(Palette.journalWash, in: RoundedRectangle(cornerRadius: 9))
        .contentShape(Rectangle())
        .onTapGesture { onSelectMonth(month.date) }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(title)
        .accessibilityAddTraits(.isButton)
        .accessibilityAction { onSelectMonth(month.date) }
        .accessibilityIdentifier("archive-month-\(month.date.timeIntervalSinceReferenceDate)")
        .journalArchiveAnchor(month.date)
        .id(month.date)
    }

    private func yearSection(_ year: Int, months: [JournalDays.Month]) -> some View {
        let maximum = max(1, months.map { $0.meals.filter { $0.fullness != nil }.count }.max() ?? 1)
        return VStack(alignment: .leading, spacing: 13) {
            Text(year.formatted(.number.grouping(.never)))
                .font(.system(size: 43, weight: .semibold))
                .accessibilityAddTraits(.isHeader)
            ForEach(months) { month in
                Button { onSelectMonth(month.date) } label: {
                    HStack(spacing: 12) {
                        Text(JournalDate.format(month.date, as: .dateTime.month(.abbreviated), in: calendar.timeZone))
                            .font(.footnote)
                            .foregroundStyle(Palette.journalMuted)
                            .frame(width: 36, alignment: .leading)
                        JournalStatistics(meals: month.meals, relativeTo: maximum)
                            .frame(height: 8)
                        thumbnailStrip(sample(month.meals, count: 2), height: 37, slots: 2)
                            .frame(width: 77)
                    }
                    .frame(minHeight: 53)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .journalArchiveAnchor(month.date)
                .id(month.date)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func weeks(in month: JournalDays.Month) -> some View {
        let weeks = Dictionary(grouping: month.days) { journal.week(of: $0.date)?.start ?? $0.date }
        return VStack(alignment: .leading, spacing: 13) {
            Button(action: onReturnToMonths) {
                Label(JournalDate.format(month.date, as: .dateTime.month(.wide), in: calendar.timeZone),
                      systemImage: "chevron.left")
                    .font(.headline)
                    .frame(minHeight: 34)
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("archive-back-to-months")
            ForEach(weeks.keys.sorted(), id: \.self) { start in
                let days = weeks[start, default: []]
                if start != weeks.keys.min() { Divider() }
                VStack(alignment: .leading, spacing: 9) {
                    Text(weekTitle(start, month: month.date)).font(.subheadline.bold())
                    ForEach(days) { day in
                        Button { onSelectDay(day.date) } label: {
                            HStack(spacing: 8) {
                                Text(JournalDate.format(day.date, as: .dateTime.day(), in: calendar.timeZone))
                                    .font(.footnote)
                                    .foregroundStyle(Palette.journalMuted)
                                    .frame(width: 36, alignment: .leading)
                                thumbnailStrip(Array(day.meals.prefix(3)), height: 59, slots: 3)
                                JournalStatistics(meals: day.meals, vertical: true)
                                    .frame(width: 7, height: 30)
                                    .padding(.leading, 6)
                            }
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("archive-day-\(day.date.timeIntervalSinceReferenceDate)")
                        .journalArchiveAnchor(day.date)
                    }
                }
            }
        }
    }

    private func weekTitle(_ start: Date, month: Date) -> String {
        let first = max(start, month)
        let nextMonth = calendar.date(byAdding: .month, value: 1, to: month) ?? month
        let nextWeek = calendar.date(byAdding: .day, value: 7, to: start) ?? start
        let last = calendar.date(byAdding: .day, value: -1, to: min(nextMonth, nextWeek)) ?? first
        func label(_ date: Date) -> String {
            "\(calendar.component(.month, from: date)).\(calendar.component(.day, from: date))"
        }
        return first == last ? label(first) : "\(label(first))–\(label(last))"
    }

    private func sample(_ meals: [Meal], count: Int) -> [Meal] {
        guard meals.count > count, count > 1 else { return Array(meals.prefix(count)) }
        return (0..<count).map { meals[$0 * (meals.count - 1) / (count - 1)] }
    }

    private func thumbnailStrip(_ meals: [Meal], height: CGFloat, slots: Int) -> some View {
        HStack(spacing: 5) {
            ForEach(meals) { meal in
                JournalThumbnail(asset: store.photoAsset(for: meal))
                    .frame(height: height)
                    .frame(maxWidth: .infinity)
                    .clipShape(.rect(cornerRadius: 6))
            }
            ForEach(0..<max(0, slots - meals.count), id: \.self) { _ in
                Color.clear.frame(height: height).frame(maxWidth: .infinity)
            }
        }
        .accessibilityHidden(true)
    }
}

struct JournalDailySection: View {
    let month: JournalDays.Month
    let calendar: Calendar
    let store: MealStore
    let onFollowUp: (Meal) -> Void
    let onShare: (Meal) -> Void
    let onDelete: (Meal) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 17) {
            HStack {
                Text(JournalDate.format(month.date, as: .dateTime.month(.wide), in: calendar.timeZone))
                    .font(.title3.bold())
                Spacer()
                Text(calendar.component(.year, from: month.date).formatted(.number.grouping(.never)))
                    .font(.footnote)
                    .foregroundStyle(Palette.journalMuted)
            }
            .accessibilityAddTraits(.isHeader)
            ForEach(month.days) { day in
                VStack(alignment: .leading, spacing: 6) {
                    Text(JournalDate.format(day.date, as: .dateTime.day(), in: calendar.timeZone))
                    .font(.system(size: 29, weight: .semibold))
                    .accessibilityElement(children: .combine)
                    .accessibilityAddTraits(.isHeader)
                    ForEach(day.tables, id: \.first?.id) { meals in
                        table(meals: meals)
                    }
                }
                .journalArchiveAnchor(day.date)
                .id(day.date)
            }
        }
        .id(month.date)
    }

    private func table(meals: [Meal]) -> some View {
        HStack(spacing: 0) {
            ForEach(meals) { meal in
                GeometryReader { geometry in
                    let asset = store.photoAsset(for: meal)
                    JournalThumbnail(asset: asset)
                        .frame(width: 68, height: 68)
                        .background(asset.vessel == nil ? Palette.journalWash : .clear, in: Circle())
                        .clipShape(Circle())
                        .position(x: geometry.size.width * (meal.id == meals.last?.id ? 0.36 : 0.5),
                                  y: geometry.size.height / 2)
                }
                .background { JournalCloth(kind: meal.kind) }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(AppLanguage.current.text("\(meal.kind.title)，\(meal.fullness?.title ?? AppLanguage.current.text("待补记"))"))
                .accessibilityIdentifier("meal-\(meal.shareDateLabel)-\(meal.kind.rawValue)")
                .id(meal.id)
            }
        }
        .aspectRatio(JournalCloth.aspectRatio, contentMode: .fit)
        .overlay(alignment: .trailing) {
            Group {
                if let fullness = meals.first?.fullness {
                    CatArt(fullness: fullness).frame(width: 68, height: 66)
                } else {
                    JournalPaw().frame(width: 42, height: 37)
                }
            }
            .padding(.trailing, 20)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
        }
        .overlay { JournalStitch() }
        .overlay(alignment: .topTrailing) { mealActions(meals) }
        .clipShape(.rect(cornerRadius: 5))
    }

    private func mealActions(_ meals: [Meal]) -> some View {
        Menu {
            if meals.count == 1, let meal = meals.first {
                actions(for: meal)
            } else {
                ForEach(meals) { meal in
                    Section {
                        actions(for: meal)
                    } header: {
                        Text("\(meal.kind.title) · \(meal.timeLabel)")
                    }
                }
            }
        } label: {
            Image(systemName: "ellipsis")
                .font(.footnote.weight(.semibold))
                .frame(width: 23, height: 23)
                .background(Palette.journalWash, in: Circle())
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("餐食操作")
        .accessibilityIdentifier("archive-meal-actions")
    }

    @ViewBuilder
    private func actions(for meal: Meal) -> some View {
        if meal.fullness == nil {
            Button("饭后补记", systemImage: "pawprint") { onFollowUp(meal) }
        }
        Button("分享这餐", systemImage: "square.and.arrow.up") { onShare(meal) }
        Button("删除这餐", systemImage: "trash", role: .destructive) { onDelete(meal) }
    }
}

struct JournalLegend: View {
    var body: some View {
        HStack(spacing: 15) {
            ForEach(Fullness.allCases) { state in
                HStack(spacing: 4) {
                    JournalStatisticFill(state: state).frame(width: 10, height: 3)
                    Text(state.title).font(.caption2)
                }
            }
        }
        .foregroundStyle(Palette.journalMuted)
        .accessibilityElement(children: .combine)
    }
}

private struct JournalStatistics: View {
    let meals: [Meal]
    var relativeTo: Int? = nil
    var vertical = false

    private var counts: [Int] {
        Fullness.allCases.map { state in meals.count(where: { $0.fullness == state }) }
    }

    var body: some View {
        GeometryReader { geometry in
            let values = counts
            let total = max(1, relativeTo ?? values.reduce(0, +))
            let axis = vertical ? geometry.size.height : geometry.size.width
            let layout = vertical ? AnyLayout(VStackLayout(spacing: 1)) : AnyLayout(HStackLayout(spacing: 2))
            layout {
                ForEach(Fullness.allCases) { state in
                    let count = values[state.carouselIndex]
                    if count > 0 {
                        let length = max(1, axis * CGFloat(count) / CGFloat(total) - 1.5)
                        JournalStatisticFill(state: state)
                            .frame(width: vertical ? geometry.size.width : length,
                                   height: vertical ? length : geometry.size.height)
                    }
                }
            }
            .clipShape(.rect(cornerRadius: 2))
        }
        .accessibilityLabel({
            let summaries = Fullness.allCases.map { fullness in
                let count = counts[fullness.carouselIndex].formatted()
                return AppLanguage.current.text("\(fullness.title) \(count) 餐")
            }
            return summaries.formatted(.list(type: .and).locale(JournalDate.locale))
        }())
    }
}

private struct JournalStatisticFill: View {
    let state: Fullness

    var body: some View {
        switch state {
        case .stillHungry: Palette.adaptive(0xA06A36, dark: 0xE7B27A)
        case .justRight: Palette.adaptive(0x48675A, dark: 0x99C6AF)
        case .tooFull:
            Canvas { context, size in
                let bounds = CGRect(origin: .zero, size: size)
                context.fill(Path(bounds), with: .color(Palette.adaptive(0x994E3D, dark: 0xEAA288)))
                var lines = Path()
                for x in stride(from: -size.height, through: size.width, by: 4) {
                    lines.move(to: CGPoint(x: x, y: size.height))
                    lines.addLine(to: CGPoint(x: x + size.height, y: 0))
                }
                context.stroke(lines, with: .color(Palette.archiveCanvas.opacity(0.45)), lineWidth: 1)
            }
        }
    }
}
