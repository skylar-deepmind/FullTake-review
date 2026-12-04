import PhotosUI
import SwiftUI
import UniformTypeIdentifiers

struct PersonalizationView: View {
    let settings: AppSettings

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorScheme) private var colorScheme
    @State private var showsSource = false
    @State private var showsPhotos = false
    @State private var showsFiles = false
    @State private var needsOriginalFile = false
    @State private var selectedPhoto: NSItemProvider?
    @State private var request: Task<Void, Never>?
    @State private var importing = false
    @State private var pending: SatietySheet?
    @State private var previewArtwork: [Fullness: UIImage] = [:]
    @State private var darkPreview = false
    @State private var purchasing = false
    @State private var changingIcon = false
    @State private var toast: Toast?

    private struct Toast: Identifiable {
        let id = UUID()
        let message: String
        let seconds: Double
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 23) {
                if pending != nil {
                    preview
                } else {
                    presets
                    styles
                    if !settings.hasPersonalization, !settings.checkingEntitlement { unlock }
                }
            }
            .padding(.horizontal, 31)
            .padding(.top, 7)
            .padding(.bottom, 92)
        }
        .scrollIndicators(.hidden)
        .overlay(alignment: .bottom) {
            if let toast {
                Text(verbatim: toast.message)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(Palette.settingsPaper)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 11)
                    .background(Palette.settingsInk, in: RoundedRectangle(cornerRadius: 15))
                    .padding(.horizontal, 16)
                    .padding(.bottom, 15)
                    .allowsHitTesting(false)
                    .transition(.opacity)
                    .accessibilityIdentifier("settings-toast")
            }
        }
        .confirmationDialog("导入饱腹样式", isPresented: $showsSource, titleVisibility: .visible) {
            Button("从照片选择") { showsPhotos = true }
            Button("从文件选择") { showsFiles = true }
        }
        .sheet(isPresented: $showsPhotos, onDismiss: importSelectedPhoto) {
            SatietyPhotoPicker { provider in
                selectedPhoto = provider
                showsPhotos = false
            }
            .ignoresSafeArea()
        }
        .alert("需要原始透明 PNG", isPresented: $needsOriginalFile) {
            Button("从文件选择") { showsFiles = true }
            Button("取消", role: .cancel) {}
        } message: {
            Text("照片未提供原始 PNG。")
        }
        .fileImporter(isPresented: $showsFiles, allowedContentTypes: [.png]) { result in
            switch result {
            case let .success(file):
                startImport { try SatietySheet.readInput(from: file) }
            case let .failure(error):
                if (error as? CocoaError)?.code != .userCancelled {
                    notify("读取图片失败，请重新导出 PNG。")
                }
            }
        }
        .onChange(of: settings.hasPersonalization) { _, unlocked in
            if !unlocked { cancelImport() }
        }
        .onDisappear { request?.cancel() }
        .task(id: toast?.id) {
            guard let toast else { return }
            UIAccessibility.post(notification: .announcement, argument: toast.message)
            do { try await Task.sleep(for: .seconds(toast.seconds)) } catch { return }
            if self.toast?.id == toast.id { withAnimation(.easeOut(duration: 0.12)) { self.toast = nil } }
        }
    }

    private var presets: some View {
        VStack(alignment: .leading, spacing: 15) {
            heading("应用图标")
            HStack(spacing: 7) {
                ForEach(AppIconPreset.allCases) { icon in
                    Button {
                        changeIcon(to: icon)
                    } label: {
                        PresetIcon(icon: icon, size: 70)
                            .padding(4)
                            .overlay {
                                if icon == settings.icon {
                                    RoundedRectangle(cornerRadius: 20).strokeBorder(Palette.settingsAccent, lineWidth: 2)
                                }
                            }
                            .frame(maxWidth: .infinity, minHeight: 92)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .disabled(!settings.hasPersonalization || changingIcon)
                    .accessibilityLabel(Text(icon.title))
                    .accessibilityAddTraits(icon == settings.icon ? .isSelected : [])
                    .accessibilityIdentifier("settings-icon-" + icon.rawValue)
                }
            }
            .padding(.horizontal, 11)
        }
    }

    private var styles: some View {
        VStack(spacing: 10) {
            HStack {
                heading("饱腹样式")
                Spacer()
                if importing {
                    ProgressView().frame(width: 44, height: 44).accessibilityLabel("正在读取图片…")
                } else {
                    iconButton("SettingsImport", label: "导入饱腹样式", id: "settings-import") { showsSource = true }
                        .disabled(!settings.hasPersonalization)
                }
            }
            catRow(artwork: settings.artwork, ink: Palette.settingsMuted)
                .frame(minHeight: 99, alignment: .top)
            HStack(spacing: 20) {
                roundButton("SettingsCopy", label: "复制提示词", id: "settings-copy") {
                    let text = settings.language.text("settings.generation.prompt")
                    UIPasteboard.general.setItems([[UTType.utf8PlainText.identifier: text]],
                                                  options: [.localOnly: true])
                    notify("提示词已复制")
                }
                roundButton("SettingsReset", label: "恢复默认样式", id: "settings-reset", action: reset)
                    .disabled(!settings.hasPersonalization)
            }
            .frame(maxWidth: .infinity)
        }
    }

    private var preview: some View {
        VStack(alignment: .leading, spacing: 18) {
            heading("预览饱腹样式")
                .accessibilityIdentifier("settings-import-preview")
                .padding(.top, 12)
                .padding(.bottom, 16)
            catRow(artwork: previewArtwork, ink: Color(rgb: darkPreview ? 0xF5EADD : 0x6D5C49))
                .padding(.horizontal, 11)
                .frame(minHeight: 184)
                .background(Color(rgb: darkPreview ? 0x24201C : 0xFFFAF2), in: RoundedRectangle(cornerRadius: 17))
            ZStack(alignment: .leading) {
                Group {
                    iconButton("SettingsContrast", label: "切换预览背景", id: "settings-preview-surface") {
                        darkPreview.toggle()
                    }
                    .accessibilityValue(Text(darkPreview ? "深色" : "浅色"))
                }
                .padding(.leading, 9)
                HStack(spacing: 20) {
                    iconButton("SettingsCancel", label: "取消导入", id: "settings-import-cancel", action: cancelImport)
                    iconButton("SettingsConfirm", label: "应用整组样式", id: "settings-import-apply", action: apply)
                }
                .frame(maxWidth: .infinity)
            }
            .padding(.top, 12)
        }
    }

    private var unlock: some View {
        Button {
            purchase()
        } label: {
            HStack(spacing: 8) {
                if purchasing { ProgressView().tint(Palette.settingsOnAccent) }
                else { SettingsGlyph("SettingsLock", size: 17) }
                Text("解锁个性化").font(.body.bold())
            }
            .padding(.horizontal, 19)
            .frame(minHeight: 46)
            .foregroundStyle(Palette.settingsOnAccent)
            .background(Palette.settingsAccent, in: Capsule())
        }
        .disabled(purchasing)
        .buttonStyle(.plain)
        .frame(maxWidth: .infinity)
        .accessibilityIdentifier("settings-unlock")
    }

    private func heading(_ title: LocalizedStringKey) -> some View {
        Text(title).font(.system(.headline, design: .default, weight: .bold))
            .accessibilityAddTraits(.isHeader)
    }

    private func catRow(artwork: [Fullness: UIImage], ink: Color) -> some View {
        HStack(alignment: .top, spacing: 7) {
            ForEach(Fullness.allCases) { fullness in
                VStack(spacing: 6) {
                    CatArt(fullness: fullness)
                        .environment(\.satietyArtwork, artwork)
                        .frame(width: 62, height: 62)
                    Text(verbatim: fullness.title)
                        .font(.subheadline.weight(.medium))
                        .multilineTextAlignment(.center)
                        .foregroundStyle(ink)
                }
                .frame(maxWidth: .infinity)
            }
        }
    }

    private func iconButton(_ name: String, label: LocalizedStringKey, id: String,
                            action: @escaping () -> Void) -> some View {
        Button(action: action) {
            SettingsGlyph(name, size: 22)
                .foregroundStyle(Palette.settingsAccent)
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(label))
        .accessibilityIdentifier(id)
    }

    private func roundButton(_ asset: String, label: LocalizedStringKey, id: String,
                             action: @escaping () -> Void) -> some View {
        Button(action: action) {
            SettingsGlyph(asset, size: 24)
                .foregroundStyle(Palette.settingsAccent)
                .frame(width: 44, height: 44)
                .background(Palette.settingsPaper, in: Circle())
                .overlay { Circle().strokeBorder(Palette.settingsBorder, lineWidth: 1) }
                .contentShape(Circle())
        }
        .buttonStyle(SettingsPressStyle(reduceMotion: reduceMotion))
        .accessibilityLabel(Text(label))
        .accessibilityIdentifier(id)
    }

    private func changeIcon(to icon: AppIconPreset) {
        guard !changingIcon else { return }
        changingIcon = true
        Task {
            defer { changingIcon = false }
            do { try await settings.selectIcon(icon) }
            catch { notify("暂时无法更换应用图标，请重试。") }
        }
    }

    private func purchase() {
        guard !purchasing else { return }
        purchasing = true
        Task {
            defer { purchasing = false }
            do {
                if try await settings.buyPersonalization() == .pending { notify("购买正在等待批准。") }
            } catch {
                notify("暂时无法完成购买，请稍后重试。")
            }
        }
    }

    private func startImport(_ load: @escaping @Sendable () async throws -> Data) {
        request?.cancel()
        importing = true
        request = Task {
            do {
                let work = Task.detached(priority: .userInitiated) { try await SatietySheet.read(load()) }
                let sheet = try await withTaskCancellationHandler {
                    try await work.value
                } onCancel: { work.cancel() }
                try Task.checkCancellation()
                previewArtwork = Dictionary(uniqueKeysWithValues: zip(Fullness.allCases, sheet.tiles.compactMap { UIImage(data: $0) }))
                darkPreview = colorScheme == .dark
                pending = sheet
            } catch is CancellationError {
                return
            } catch {
                guard !Task.isCancelled else { return }
                importIssue(error)
            }
            importing = false
        }
    }

    private func importSelectedPhoto() {
        guard let provider = selectedPhoto else { return }
        selectedPhoto = nil
        startImport { try await provider.loadPNG() }
    }

    private func cancelImport() {
        request?.cancel()
        importing = false
        pending = nil
        previewArtwork = [:]
    }

    private func apply() {
        guard let pending else { return }
        do {
            try settings.apply(pending)
            cancelImport()
            notify("已应用整组样式")
        } catch {
            notify("无法保存饱腹样式，请重试。")
        }
    }

    private func reset() {
        do {
            try settings.resetArtwork()
            notify("已恢复默认样式")
        } catch {
            notify("无法恢复默认样式，请重试。")
        }
    }

    private func importIssue(_ error: Error) {
        let message: LocalizedStringResource
        switch error as? SatietySheet.ImportError {
        case .photoNeedsOriginal:
            needsOriginalFile = true
            return
        case .png: message = "请选择一张横向透明 PNG。"
        case .size: message = "图片需为横向，至少 768 × 256 像素。"
        case .opaque: message = "图片背景需要是真透明，请重新导出 PNG。"
        case let .empty(state): message = "「\(state.title)」这一格的主体为空或太小，请重新生成。"
        case let .edges(state): message = "「\(state.title)」的图形太靠近裁切线或画布边缘，请留出透明边距。"
        case .tooLarge: message = "图片过大，请导出小于 30 MB 的 PNG。"
        case .unreadable, nil: message = "读取图片失败，请重新导出 PNG。"
        }
        notify(message, seconds: 5.2)
    }

    private func notify(_ message: LocalizedStringResource, seconds: Double = 2.6) {
        withAnimation(.easeOut(duration: 0.12)) {
            toast = Toast(message: settings.language.text(message), seconds: seconds)
        }
    }
}

private struct SatietyPhotoPicker: UIViewControllerRepresentable {
    let onSelection: (NSItemProvider?) -> Void

    func makeUIViewController(context: Context) -> PHPickerViewController {
        var options = PHPickerConfiguration()
        options.filter = .images
        options.preferredAssetRepresentationMode = .current
        let picker = PHPickerViewController(configuration: options)
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ controller: PHPickerViewController, context: Context) {}
    func makeCoordinator() -> Coordinator { Coordinator(onSelection: onSelection) }

    final class Coordinator: NSObject, PHPickerViewControllerDelegate {
        let onSelection: (NSItemProvider?) -> Void

        init(onSelection: @escaping (NSItemProvider?) -> Void) {
            self.onSelection = onSelection
        }

        func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
            onSelection(results.first?.itemProvider)
        }
    }
}

private extension NSItemProvider {
    func loadPNG() async throws -> Data {
        let type = UTType.png.identifier
        guard hasItemConformingToTypeIdentifier(type) else { throw SatietySheet.ImportError.photoNeedsOriginal }
        return try await withCheckedThrowingContinuation { continuation in
            _ = loadFileRepresentation(forTypeIdentifier: type) { url, error in
                continuation.resume(with: Result {
                    if let error { throw error }
                    guard let url else { throw SatietySheet.ImportError.unreadable }
                    let data = try SatietySheet.readInput(from: url)
                    guard SatietySheet.hasPNGSignature(data) else { throw SatietySheet.ImportError.photoNeedsOriginal }
                    return data
                })
            }
        }
    }
}

private struct SettingsPressStyle: ButtonStyle {
    let reduceMotion: Bool

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.9 : 1)
            .opacity(configuration.isPressed && reduceMotion ? 0.72 : 1)
            .animation(configuration.isPressed || reduceMotion ? nil : .timingCurve(0.2, 0.9, 0.4, 1.12, duration: 0.1),
                       value: configuration.isPressed)
    }
}
