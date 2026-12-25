import SwiftUI

enum SettingsAnchor: Hashable {
    case homeCat, icon
}

struct SettingsAnchors: PreferenceKey {
    static let defaultValue: [SettingsAnchor: Anchor<CGRect>] = [:]
    static func reduce(value: inout [SettingsAnchor: Anchor<CGRect>],
                       nextValue: () -> [SettingsAnchor: Anchor<CGRect>]) {
        value.merge(nextValue(), uniquingKeysWith: { _, last in last })
    }
}

extension Palette {
    static let settingsPaper = adaptive(0xFBF7EF, dark: 0x24201C)
    static let settingsSurface = adaptive(0xFFFAF2, dark: 0x302821)
    static let settingsInk = adaptive(0x302820, dark: 0xF5EADD)
    static let settingsMuted = adaptive(0x6D5C49, dark: 0xCEBDAB)
    static let settingsWell = adaptive(0xF7EDDF, dark: 0x342A23)
    static let settingsBorder = adaptive(0xD8C8B4, dark: 0x665442)
    static let settingsAccent = adaptive(0x934222, dark: 0xFFB69A)
    static let settingsOnAccent = adaptive(0xFFFAF4, dark: 0x361A11)
}

struct SettingsCatFlight: View, Animatable {
    var progress: CGFloat
    let from: CGRect
    let to: CGRect

    var animatableData: CGFloat {
        get { progress }
        set { progress = newValue }
    }

    var body: some View {
        let travel = min(1, progress / 0.86)
        let width = from.width + (to.width - from.width) * travel
        let height = from.height * width / max(1, from.width)
        Image(decorative: "JournalBrand")
            .resizable()
            .scaledToFit()
            .frame(width: width, height: height)
            .position(x: from.midX + (to.midX - from.midX) * travel,
                      y: from.midY + (to.midY - from.midY) * travel)
            .opacity(min(1, (1 - progress) / 0.14))
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}

private struct SettingsReveal: AnimatableModifier {
    var progress: CGFloat

    var animatableData: CGFloat {
        get { progress }
        set { progress = newValue }
    }

    func body(content: Content) -> some View {
        content.opacity(max(0, (progress - 0.65) / 0.35))
    }
}

private enum SettingsRoute: Equatable {
    case personal, privacy, help, releaseNotes

    var title: LocalizedStringKey {
        switch self {
        case .personal: "个性化"
        case .privacy: "隐私政策"
        case .help: "帮助与反馈"
        case .releaseNotes: "更新日志"
        }
    }
}

struct SettingsView: View {
    @Bindable var settings: AppSettings
    var iconProgress: CGFloat
    let close: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var route: SettingsRoute?
    @State private var restore: RestorePhase?
    @State private var restoreRequest: UUID?

    private enum RestorePhase {
        case checking, empty, restored, failed

        var message: LocalizedStringKey {
            switch self {
            case .checking: "正在检查可恢复的购买…"
            case .empty: "没有找到可恢复的购买。"
            case .restored: "购买已恢复，个性化现已解锁。"
            case .failed: "暂时无法恢复购买，请稍后重试。"
            }
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            navigation
            if let route {
                switch route {
                case .personal:
                    PersonalizationView(settings: settings)
                case .privacy, .help, .releaseNotes:
                    SettingsDocumentView(document: route, language: settings.language)
                }
            } else {
                overview
            }
        }
        .foregroundStyle(Palette.settingsInk)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(Palette.settingsPaper.ignoresSafeArea())
        .accessibilityHidden(restore != nil)
        .allowsHitTesting(restore == nil)
        .overlay {
            if let restore {
                restoreDialog(restore)
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityAction(.escape) {
            if restore != nil { cancelRestore() }
            else if route != nil { go(nil) }
            else { close() }
        }
        .task(id: restoreRequest) {
            guard let request = restoreRequest else { return }
            do {
                let restored = try await settings.restorePurchases()
                if restoreRequest == request { restore = restored ? .restored : .empty }
            } catch {
                if restoreRequest == request { restore = .failed }
            }
        }
    }

    private var navigation: some View {
        ZStack {
            Text(route?.title ?? "设置")
                .font(.title2.bold())
                .accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier("settings-title")
                .multilineTextAlignment(.center)
                .padding(.horizontal, 88)
                .frame(minHeight: 52)

            HStack {
                if route != nil {
                    Button { go(nil) } label: {
                        HStack(spacing: 1) {
                            SettingsGlyph("SettingsBack", size: 22)
                            Text("设置").font(.subheadline.weight(.medium))
                        }
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                    }
                    .accessibilityIdentifier("settings-back")
                }
                Spacer()
                if route == nil {
                    Button(action: close) {
                        Text("完成")
                            .font(.subheadline.weight(.medium))
                            .frame(minWidth: 44, minHeight: 44)
                            .contentShape(Rectangle())
                    }
                    .accessibilityIdentifier("settings-done")
                }
            }
            .buttonStyle(.plain)
            .foregroundStyle(Palette.settingsAccent)
            .padding(.horizontal, 20)
        }
    }

    private var overview: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                navigationRow(.personal, identifier: "settings-personalization") {
                    HStack(spacing: 2) {
                        PresetIcon(icon: settings.icon, size: 34)
                            .modifier(SettingsReveal(progress: iconProgress))
                            .anchorPreference(key: SettingsAnchors.self, value: .bounds) { [.icon: $0] }
                        SettingsGlyph("SettingsPersonalChevron", size: 18)
                            .foregroundStyle(Palette.settingsMuted)
                    }
                }
                .settingsGroup()

                group("偏好") {
                    preferenceRow("外观") {
                        Button {
                            settings.appearance = settings.appearance.next
                        } label: {
                            SettingsGlyph(settings.appearance.icon, size: 22)
                                .frame(width: 44, height: 44)
                                .contentShape(Rectangle())
                        }
                        .foregroundStyle(Palette.settingsAccent)
                        .buttonStyle(.plain)
                        .accessibilityLabel("外观")
                        .accessibilityValue(Text(settings.appearance.title))
                        .accessibilityIdentifier("settings-appearance")
                    }
                    preferenceRow("语言") { languages }
                    Toggle(isOn: $settings.haptics) {
                        Text("触感反馈").font(.body.weight(.medium))
                    }
                    .tint(Palette.settingsAccent)
                    .frame(minHeight: 54)
                    .padding(.horizontal, 16)
                    .accessibilityIdentifier("settings-haptics")
                }

                group("支持") {
                    supportRow(.privacy, id: "settings-privacy")
                    supportRow(.help, id: "settings-help")
                    supportRow(.releaseNotes, id: "settings-release-notes")
                    Button(action: beginRestore) {
                        labelRow("恢复购买") { supportChevron }
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("settings-restore")
                }
            }
            .padding(.horizontal, 24)
            .padding(.top, 13)
            .padding(.bottom, 24)
        }
        .scrollIndicators(.hidden)
    }

    private var languages: some View {
        HStack(spacing: 0) {
            ForEach(AppLanguage.allCases) { language in
                let selected = settings.language == language
                Button {
                    settings.language = language
                } label: {
                    Text(verbatim: language.segment)
                        .font(.subheadline.weight(selected ? .semibold : .medium))
                        .foregroundStyle(selected ? Palette.settingsAccent : Palette.settingsMuted)
                        .padding(.horizontal, 4)
                        .frame(minWidth: 36, minHeight: 44)
                        .background {
                            if selected {
                                RoundedRectangle(cornerRadius: 7).fill(Palette.settingsSurface)
                                    .padding(.horizontal, 3).padding(.vertical, 7)
                            }
                        }
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text(verbatim: language.name))
                .accessibilityAddTraits(selected ? .isSelected : [])
                .accessibilityIdentifier("settings-language-" + language.rawValue)
            }
        }
        .background { RoundedRectangle(cornerRadius: 10).fill(Palette.settingsWell).padding(.vertical, 4) }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("语言")
    }

    private var supportChevron: some View {
        SettingsGlyph("SettingsChevronRight", size: 20).foregroundStyle(Palette.settingsMuted)
    }

    private func group<Content: View>(_ title: LocalizedStringKey, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Palette.settingsMuted)
                .padding(.leading, 16)
                .accessibilityAddTraits(.isHeader)
            VStack(spacing: 0, content: content).settingsGroup()
        }
    }

    private func supportRow(_ page: SettingsRoute, id: String) -> some View {
        navigationRow(page, identifier: id) { supportChevron }
    }

    private func navigationRow<Tail: View>(_ page: SettingsRoute, identifier: String,
                                           @ViewBuilder tail: () -> Tail) -> some View {
        Button { go(page) } label: {
            labelRow(page.title, height: page == .personal ? 62 : 54, tail: tail)
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(identifier)
    }

    private func preferenceRow<Tail: View>(_ title: LocalizedStringKey, @ViewBuilder tail: () -> Tail) -> some View {
        labelRow(title, tail: tail)
    }

    private func labelRow<Tail: View>(_ title: LocalizedStringKey, height: CGFloat = 54,
                                      @ViewBuilder tail: () -> Tail) -> some View {
        HStack(spacing: 8) {
            Text(title).font(.body.weight(.medium))
            Spacer(minLength: 6)
            tail()
        }
        .padding(.horizontal, 16)
        .frame(minHeight: height)
        .contentShape(Rectangle())
    }

    private func go(_ page: SettingsRoute?) {
        withAnimation(.easeInOut(duration: reduceMotion ? 0.095 : 0.18)) { route = page }
    }

    private func beginRestore() {
        restore = .checking
        restoreRequest = UUID()
    }

    private func cancelRestore() {
        restoreRequest = nil
        restore = nil
    }

    private func restoreDialog(_ phase: RestorePhase) -> some View {
        ZStack {
            Color.black.opacity(0.25).ignoresSafeArea().accessibilityHidden(true)
            VStack(spacing: 16) {
                Text("恢复购买").font(.headline)
                Group {
                    if phase == .checking {
                        HStack(spacing: 9) {
                            ProgressView().controlSize(.small)
                            Text(phase.message)
                        }
                    } else {
                        Text(phase.message)
                    }
                }
                .foregroundStyle(Palette.settingsMuted)
                .font(.subheadline)
                .multilineTextAlignment(.center)
                HStack {
                    if phase == .failed {
                        Button("重试", action: beginRestore)
                            .frame(maxWidth: .infinity, minHeight: 44)
                    }
                    Button(phase == .checking ? "取消" : "好", action: cancelRestore)
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
                .tint(Palette.settingsAccent)
            }
            .padding(.horizontal, 24)
            .padding(.top, 20)
            .padding(.bottom, 8)
            .frame(maxWidth: 328)
            .background(Palette.settingsSurface, in: RoundedRectangle(cornerRadius: 24))
            .padding(.horizontal, 24)
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("settings-restore-dialog")
        }
    }
}

struct SettingsGlyph: View {
    let asset: String
    let size: CGFloat

    init(_ asset: String, size: CGFloat) {
        self.asset = asset
        self.size = size
    }

    var body: some View {
        Image(decorative: asset)
            .renderingMode(.template)
            .resizable()
            .scaledToFit()
            .frame(width: size, height: size)
            .accessibilityHidden(true)
    }
}

struct PresetIcon: View {
    let icon: AppIconPreset
    let size: CGFloat

    var body: some View {
        Image(decorative: icon.artwork)
            .resizable()
            .scaledToFit()
            .frame(width: size, height: size)
            .clipShape(.rect(cornerRadius: size * 0.23))
            .accessibilityHidden(true)
    }
}

private extension View {
    func settingsGroup() -> some View {
        background(Palette.settingsSurface, in: RoundedRectangle(cornerRadius: 17))
    }
}

private struct SettingsDocumentView: View {
    let document: SettingsRoute
    let language: AppLanguage

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                if document == .releaseNotes {
                    ForEach(ReleaseNote.entries) { note in
                        VStack(alignment: .leading, spacing: 8) {
                            Text(language.text(note.heading))
                                .font(.headline)
                                .accessibilityAddTraits(.isHeader)
                            Text(language.text(note.summary))
                                .foregroundStyle(Palette.settingsMuted)
                        }
                    }
                } else {
                    let privacy = document == .privacy
                    let sections = readDocument(privacy ? privacyURL : helpURL)
                    ForEach(sections.indices, id: \.self) { index in
                        let section = sections[index]
                        VStack(alignment: .leading, spacing: 8) {
                            Text(section.title).font(.headline).accessibilityAddTraits(.isHeader)
                            Text(section.body).foregroundStyle(Palette.settingsMuted)
                        }
                    }
                    if privacy, let url = publicURL("FullTakePrivacyPolicyURL") {
                        Link("网页隐私政策", destination: url)
                    } else if !privacy {
                        if let email = URL(string: "mailto:forlibertyever@163.com?subject=FullTake%20feedback") {
                            Link("发送反馈邮件", destination: email)
                        }
                        if let url = publicURL("FullTakeSupportURL") {
                            Link("打开帮助网站", destination: url)
                        }
                    }
                }
            }
            .tint(Palette.settingsAccent)
            .lineSpacing(3)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 31)
            .padding(.top, 14)
            .padding(.bottom, 30)
        }
    }

    private var privacyURL: URL? { language.bundle.url(forResource: "PrivacyPolicy", withExtension: "md") }

    private var helpURL: URL? {
        let name: String = switch language {
        case .simplified: "Support"
        case .traditional: "Support.zh-Hant"
        case .english: "Support.en"
        }
        return Bundle.main.url(forResource: name, withExtension: "md")
    }

    private func readDocument(_ url: URL?) -> [(title: String, body: AttributedString)] {
        guard let url,
              let content = try? String(contentsOf: url, encoding: .utf8) else {
            return [("", AttributedString(language.text("暂时无法读取文档。")))]
        }
        let parsing = AttributedString.MarkdownParsingOptions(interpretedSyntax: .inlineOnlyPreservingWhitespace)
        var sections: [(String, AttributedString)] = []
        var heading = ""
        var body: [String] = []
        func appendSection() {
            let text = body.joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines)
            guard !text.isEmpty else { return }
            sections.append((heading, (try? AttributedString(markdown: text, options: parsing)) ?? AttributedString(text)))
        }
        for line in content.components(separatedBy: .newlines) {
            if line.hasPrefix("**"), line.hasSuffix("**"), line.count > 4 {
                appendSection()
                heading = String(line.dropFirst(2).dropLast(2))
                body = []
            } else {
                body.append(line)
            }
        }
        appendSection()
        return sections
    }

    private func publicURL(_ key: String) -> URL? {
        guard let value = Bundle.main.object(forInfoDictionaryKey: key) as? String,
              var url = URLComponents(string: value), url.scheme == "https", url.host != nil else { return nil }
        url.queryItems = [URLQueryItem(name: "lang", value: language.rawValue)]
        return url.url
    }
}

private struct ReleaseNote: Identifiable {
    let id: String
    let heading: LocalizedStringResource
    let summary: LocalizedStringResource

    static let entries: [Self] = [
        Self(id: "1.2", heading: "1.2 · 餐照新样式", summary: "release.1.2.summary"),
        Self(id: "1.1", heading: "1.1 · 设置与日记改进", summary: "release.1.1.summary"),
        Self(id: "1.0", heading: "1.0 · 首个版本", summary: "release.1.0.summary")
    ].sorted { $0.id.compare($1.id, options: .numeric) == .orderedDescending }
}
