import AVFoundation
import ImageIO
import PhotosUI
import SwiftUI
import UIKit

// Session mutations run on queue. Capture results stay on the photo delegate's
// callback queue until they are delivered to the main actor.
final class Camera: NSObject, ObservableObject, @unchecked Sendable {
    enum State {
        case starting, ready, capturing, unavailable, denied, failed
    }

    @MainActor @Published private(set) var state: State = .starting
    let session = AVCaptureSession()

    private let queue = DispatchQueue(label: "FullTake.camera", qos: .userInitiated)
    private let output = AVCapturePhotoOutput()
    private var configured = false
    private var captureTime: (Date, TimeZone)?
    private var capturedJPEG: Data?
    @MainActor private var onPhoto: ((CapturedPhoto) -> Void)?

    @MainActor
    func start() async {
        #if DEBUG
        if TestLaunch.cameraFixture != nil {
            state = .ready
            return
        }
        #endif
        guard AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back) != nil else {
            state = .unavailable
            return
        }
        state = .starting
        let allowed: Bool
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized: allowed = true
        case .notDetermined: allowed = await AVCaptureDevice.requestAccess(for: .video)
        default: allowed = false
        }
        guard !Task.isCancelled else { return }
        guard allowed else {
            state = .denied
            return
        }
        queue.async { [self] in
            do {
                if !configured { try configure() }
                session.startRunning()
                let running = session.isRunning
                DispatchQueue.main.async { [self] in state = running ? .ready : .failed }
            } catch {
                DispatchQueue.main.async { [self] in state = .failed }
            }
        }
    }

    func stop() {
        queue.async { [self] in
            if session.isRunning { session.stopRunning() }
        }
    }

    @MainActor
    func capture(onPhoto: @escaping (CapturedPhoto) -> Void) {
        guard state == .ready else { return }
        state = .capturing
        self.onPhoto = onPhoto
        #if DEBUG
        if let fixture = TestLaunch.cameraFixture {
            finishCapture(TestLaunch.capture(fixture))
            return
        }
        #endif
        queue.async { [self] in
            guard session.isRunning else {
                DispatchQueue.main.async { [self] in finishCapture(nil) }
                return
            }
            let settings = AVCapturePhotoSettings(format: [AVVideoCodecKey: AVVideoCodecType.jpeg])
            output.capturePhoto(with: settings, delegate: self)
        }
    }

    @MainActor
    private func finishCapture(_ photo: CapturedPhoto?) {
        let completion = onPhoto
        onPhoto = nil
        if let photo {
            completion?(photo)
        } else {
            state = .failed
        }
    }

    private func configure() throws {
        guard let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back) else {
            throw CocoaError(.featureUnsupported)
        }
        let input = try AVCaptureDeviceInput(device: device)
        session.beginConfiguration()
        defer { session.commitConfiguration() }
        session.sessionPreset = .photo
        guard session.canAddInput(input), session.canAddOutput(output) else {
            throw CocoaError(.featureUnsupported)
        }
        session.addInput(input)
        session.addOutput(output)
        if let connection = output.connection(with: .video), connection.isVideoRotationAngleSupported(90) {
            connection.videoRotationAngle = 90
        }
        configured = true
    }
}

extension Camera: AVCapturePhotoCaptureDelegate {
    func photoOutput(
        _ output: AVCapturePhotoOutput, willCapturePhotoFor resolvedSettings: AVCaptureResolvedPhotoSettings
    ) {
        captureTime = (.now, .current)
    }

    func photoOutput(
        _ output: AVCapturePhotoOutput, didFinishProcessingPhoto photo: AVCapturePhoto, error: (any Error)?
    ) {
        capturedJPEG = error == nil ? photo.fileDataRepresentation() : nil
    }

    func photoOutput(
        _ output: AVCapturePhotoOutput,
        didFinishCaptureFor resolvedSettings: AVCaptureResolvedPhotoSettings,
        error: (any Error)?
    ) {
        defer {
            capturedJPEG = nil
            captureTime = nil
        }
        guard error == nil, let jpeg = capturedJPEG else {
            DispatchQueue.main.async { [self] in finishCapture(nil) }
            return
        }
        let (date, timeZone) = captureTime ?? (.now, .current)
        DispatchQueue.main.async { [self] in
            finishCapture(CapturedPhoto(jpeg: jpeg, date: date, timeZone: timeZone))
        }
    }
}

private struct CameraPreview: UIViewRepresentable {
    let session: AVCaptureSession

    func makeUIView(context: Context) -> PreviewView {
        let view = PreviewView()
        view.preview.session = session
        view.preview.videoGravity = .resizeAspect
        return view
    }

    func updateUIView(_ view: PreviewView, context: Context) {}

    final class PreviewView: UIView {
        override class var layerClass: AnyClass { AVCaptureVideoPreviewLayer.self }

        var preview: AVCaptureVideoPreviewLayer { layer as! AVCaptureVideoPreviewLayer }

        override func layoutSubviews() {
            super.layoutSubviews()
            if let connection = preview.connection, connection.isVideoRotationAngleSupported(90) {
                connection.videoRotationAngle = 90
            }
        }
    }
}

struct CameraScreen: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var camera = Camera()
    @State private var stage = Stage.camera
    @State private var showsPhotoLibrary = false
    @State private var selectedPhoto: PhotosPickerItem?
    @State private var previewFailed = false
    @State private var saveFailed = false
    @State private var didSave = false

    let journalColorScheme: ColorScheme
    let onSave: @MainActor (PreparedMealPhoto, Date, TimeZone) throws -> Void

    private enum Stage {
        case camera
        case processing(PhotoInput)
        case review(ReviewedMealPhoto, fromLibrary: Bool)
    }

    private enum PhotoInput {
        case capture(CapturedPhoto)
        case library(PhotosPickerItem)

        var isFromLibrary: Bool {
            if case .library = self { return true }
            return false
        }
    }

    var body: some View {
        Group {
            switch stage {
            case .camera:
                viewfinder
                    .alert("无法预览餐照", isPresented: $previewFailed) {
                        Button("好", role: .cancel) {}
                    } message: {
                        Text("请重试，或换一张照片。")
                    }
            case let .processing(input):
                ZStack {
                    Color.black.ignoresSafeArea()
                    VStack(spacing: 20) {
                        ProgressView(input.isFromLibrary ? "正在导入餐照…" : "正在处理餐照…")
                        if input.isFromLibrary {
                            Button("取消") { stage = .camera }
                                .buttonStyle(.bordered)
                        }
                    }
                    .tint(.white)
                    .foregroundStyle(.white)
                }
                .task { await prepare(input) }
            case let .review(photo, fromLibrary):
                CaptureReviewView(
                    photo: photo, retryTitle: fromLibrary ? "重新选择照片" : "重拍",
                    onRetry: {
                        stage = .camera
                        showsPhotoLibrary = fromLibrary
                    },
                    onConfirm: { save(photo) }
                )
                .environment(\.colorScheme, journalColorScheme)
                .disabled(didSave)
                .alert("照片保存失败", isPresented: $saveFailed) {
                    Button("好", role: .cancel) {}
                } message: {
                    if fromLibrary {
                        Text("请再次确认保存，或重新选择照片。")
                    } else {
                        Text("请再次确认保存，或重拍。")
                    }
                }
            }
        }
        .photosPicker(isPresented: $showsPhotoLibrary, selection: $selectedPhoto,
                      matching: .images, preferredItemEncoding: .current)
        .onChange(of: selectedPhoto) { _, item in
            guard let item else { return }
            selectedPhoto = nil
            camera.stop()
            stage = .processing(.library(item))
        }
        .onDisappear { camera.stop() }
    }

    private var viewfinder: some View {
        let showsPreview = camera.state == .ready || camera.state == .capturing
        return VStack(spacing: 12) {
            HStack {
                Button { dismiss() } label: {
                    Image(systemName: "xmark")
                        .font(.headline)
                        .frame(width: 48, height: 48)
                        .background(.black.opacity(0.6), in: Circle())
                }
                .accessibilityLabel("关闭相机")
                .disabled(camera.state == .capturing)
                Spacer()
            }
            .padding(.horizontal, 20)

            ZStack {
                Color.black
                if showsPreview {
                    CameraPreview(session: camera.session)
                        .accessibilityHidden(true)
                }

                switch camera.state {
                case .starting, .capturing:
                    ProgressView()
                case .ready:
                    EmptyView()
                case .unavailable:
                    Text("当前设备无法使用相机")
                case .denied:
                    VStack(spacing: 16) {
                        Text("请在设置中允许 FullTake 使用相机")
                        Button("打开设置") {
                            if let url = URL(string: UIApplication.openSettingsURLString) {
                                openURL(url)
                            }
                        }
                        .buttonStyle(.bordered)
                    }
                case .failed:
                    VStack(spacing: 16) {
                        Text("拍摄失败")
                        Button("重试") {
                            Task { await camera.start() }
                        }
                        .buttonStyle(.bordered)
                    }
                }
            }

            VStack(spacing: 16) {
                if showsPreview {
                    Text("退一点拍，把整餐和配菜都拍进去。")
                        .font(.footnote)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 7)
                }
                captureControls(showsShutter: showsPreview)
            }
            .padding(.horizontal, 20)
        }
        .padding(.vertical, 20)
        .background(.black)
        .foregroundStyle(.white)
        .tint(.white)
        .task { await camera.start() }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active, camera.state == .denied {
                Task { await camera.start() }
            }
        }
    }

    private func captureControls(showsShutter: Bool) -> some View {
        HStack(spacing: 24) {
            Button {
                showsPhotoLibrary = true
            } label: {
                Image(systemName: "photo.on.rectangle.angled")
                    .font(.system(size: 23, weight: .semibold))
                    .frame(width: 52, height: 52)
                    .background(.white.opacity(0.15), in: .circle)
                    .contentShape(.circle)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("从相册导入")

            Group {
                if showsShutter {
                    Button {
                        camera.capture { photo in
                            camera.stop()
                            stage = .processing(.capture(photo))
                        }
                    } label: {
                        Circle()
                            .strokeBorder(.white, lineWidth: 3)
                            .overlay { Circle().fill(.white).padding(7) }
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("拍摄")
                } else {
                    Color.clear.accessibilityHidden(true)
                }
            }
            .frame(width: 70, height: 70)

            Spacer(minLength: 0).frame(width: 52)
        }
        .disabled(camera.state == .capturing)
    }

    private func prepare(_ input: PhotoInput) async {
        let importTime = Date.now
        let importTimeZone = TimeZone.current
        do {
            let data: Data
            let capture: CapturedPhoto?
            switch input {
            case let .capture(photo):
                data = photo.jpeg
                capture = photo
            case let .library(item):
                guard let photo = try await item.loadTransferable(type: Data.self) else {
                    throw CocoaError(.fileReadUnknown)
                }
                data = photo
                capture = nil
            }
            try Task.checkCancellation()
            #if DEBUG
            let fixture = input.isFromLibrary ? nil : TestLaunch.cameraFixture
            #endif
            let review = try await Task.detached(priority: .userInitiated) {
                try autoreleasepool {
                    let prepared: PreparedMealPhoto
                    #if DEBUG
                    if let fixture {
                        prepared = try TestLaunch.prepareCapture(data, fixture: fixture)
                    } else {
                        prepared = try MealPhotoProcessing.prepare(data)
                    }
                    #else
                    prepared = try MealPhotoProcessing.prepare(data)
                    #endif
                    let (date, timeZone) = capture.map { ($0.date, $0.timeZone) }
                        ?? MealPhotoProcessing.captureTimestamp(in: data, fallbackDate: importTime, timeZone: importTimeZone)
                    return try ReviewedMealPhoto(prepared, date: date, timeZone: timeZone)
                }
            }.value
            guard !Task.isCancelled, case .processing = stage else { return }
            stage = .review(review, fromLibrary: input.isFromLibrary)
        } catch {
            guard !Task.isCancelled, case .processing = stage else { return }
            stage = .camera
            previewFailed = true
        }
    }

    private func save(_ photo: ReviewedMealPhoto) {
        guard !didSave else { return }
        do {
            try onSave(photo.prepared, photo.date, photo.timeZone)
            didSave = true
            dismiss()
        } catch {
            saveFailed = true
        }
    }
}

private struct ReviewedMealPhoto: Sendable {
    let date: Date
    let timeZone: TimeZone
    let prepared: PreparedMealPhoto
    let original: CGImage
    let foreground: MealForeground?

    init(_ prepared: PreparedMealPhoto, date: Date, timeZone: TimeZone) throws {
        guard let source = CGImageSourceCreateWithData(prepared.original as CFData, nil),
              let image = MealPhotoProcessing.downsample(source, maxPixels: 1400) else {
            throw CocoaError(.fileReadCorruptFile)
        }
        let foreground = prepared.cutout.flatMap { cutout -> MealForeground? in
            guard let source = CGImageSourceCreateWithData(cutout.mask as CFData, nil),
                  let mask = CGImageSourceCreateImageAtIndex(source, 0, nil) else { return nil }
            return MealPhotoProcessing.foreground(of: image, mask: mask, tracesOutline: cutout.vessel == .plate)
        }
        self.date = date
        self.timeZone = timeZone
        original = image
        self.foreground = foreground
        self.prepared = foreground == nil
            ? PreparedMealPhoto(original: prepared.original, format: prepared.format, cutout: nil)
            : prepared
    }
}

private struct CaptureReviewView: View {
    let photo: ReviewedMealPhoto
    let retryTitle: String
    let onRetry: () -> Void
    let onConfirm: () -> Void

    @AccessibilityFocusState private var headingFocused: Bool

    var body: some View {
        GeometryReader { geometry in
            let panelHeight = geometry.size.height * 0.63
            VStack(spacing: 0) {
                Image(uiImage: UIImage(cgImage: photo.original))
                    .resizable()
                    .scaledToFit()
                    .frame(width: geometry.size.width, height: geometry.size.height - panelHeight)
                    .accessibilityHidden(true)
                panel.frame(height: panelHeight)
            }
        }
        .background(.black)
    }

    private var panel: some View {
        VStack(spacing: 12) {
            Text(photo.foreground == nil ? "原图预览" : "装盘预览")
                .font(.title3.weight(.semibold))
                .accessibilityAddTraits(.isHeader)
                .accessibilityFocused($headingFocused)
            MealPhotoArtwork(
                image: UIImage(cgImage: photo.foreground?.image ?? photo.original),
                vessel: photo.prepared.cutout?.vessel, framed: true,
                foregroundOutline: photo.foreground?.outline ?? [],
                surface: Palette.capturePreviewSurface, frameColor: .clear
            )
            .clipShape(.rect(cornerRadius: 18))
            .overlay {
                RoundedRectangle(cornerRadius: 18).strokeBorder(Palette.journalLine.opacity(0.30), lineWidth: 1)
            }
            .accessibilityHidden(true)

            HStack(spacing: 24) {
                action(retryTitle, symbol: "arrow.counterclockwise", fill: Color(rgb: 0xAA303A), run: onRetry)
                action("确认保存", symbol: "checkmark", fill: Color(rgb: 0x246747), run: onConfirm)
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 15)
        .padding(.bottom, 12)
        .foregroundStyle(Palette.journalInk)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background {
            UnevenRoundedRectangle(topLeadingRadius: 25, topTrailingRadius: 25)
                .fill(Palette.journalCanvas)
                .shadow(color: .black.opacity(0.18), radius: 14, y: -6)
                .ignoresSafeArea(edges: .bottom)
        }
        .task { headingFocused = true }
    }

    private func action(_ title: String, symbol: String, fill: Color, run: @escaping () -> Void) -> some View {
        Button(action: run) {
            Image(systemName: symbol)
                .font(.system(size: 28, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: 52, height: 52)
                .background(fill, in: .circle)
                .contentShape(.circle)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
    }
}
