import AVFoundation
import ImageIO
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
        view.preview.videoGravity = .resizeAspectFill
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
    @State private var previewFailed = false
    @State private var saveFailed = false
    @State private var didSave = false

    let journalColorScheme: ColorScheme
    let onSave: @MainActor (PreparedMealPhoto, Date, TimeZone) throws -> Void

    private enum Stage {
        case camera
        case processing(CapturedPhoto)
        case review(ReviewedMealPhoto)
    }

    var body: some View {
        Group {
            switch stage {
            case .camera:
                viewfinder
                    .alert("无法预览餐照", isPresented: $previewFailed) {
                        Button("好", role: .cancel) {}
                    } message: {
                        Text("请重新拍摄。")
                    }
            case let .processing(photo):
                ZStack {
                    Color.black.ignoresSafeArea()
                    ProgressView("正在处理餐照…")
                        .tint(.white)
                        .foregroundStyle(.white)
                }
                .task { await prepare(photo) }
            case let .review(photo):
                CaptureReviewView(photo: photo, onRetake: { stage = .camera }, onConfirm: { save(photo) })
                    .environment(\.colorScheme, journalColorScheme)
                    .disabled(didSave)
                    .alert("照片保存失败", isPresented: $saveFailed) {
                        Button("好", role: .cancel) {}
                    } message: {
                        Text("请再次确认保存，或重拍。")
                    }
            }
        }
        .onDisappear { camera.stop() }
    }

    private var viewfinder: some View {
        ZStack {
            Color.black
            if camera.state == .ready || camera.state == .capturing {
                CameraPreview(session: camera.session)
                    .ignoresSafeArea()
                    .accessibilityHidden(true)
            }
            switch camera.state {
            case .starting, .capturing:
                ProgressView().tint(.white)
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

            VStack {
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
                Spacer()
                if camera.state == .ready || camera.state == .capturing {
                    VStack(spacing: 16) {
                        Text("退一点拍，把整餐和配菜都拍进去。")
                            .font(.footnote)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 7)
                            .background(.black.opacity(0.72), in: .capsule)
                        Button {
                            camera.capture { photo in
                                camera.stop()
                                stage = .processing(photo)
                            }
                        } label: {
                            Circle()
                                .strokeBorder(.white, lineWidth: 3)
                                .overlay { Circle().fill(.white).padding(7) }
                                .frame(width: 70, height: 70)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("拍摄")
                        .disabled(camera.state == .capturing)
                    }
                }
            }
            .padding(20)
        }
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

    private func prepare(_ photo: CapturedPhoto) async {
        #if DEBUG
        let fixture = TestLaunch.cameraFixture
        #endif
        do {
            let review = try await Task.detached(priority: .userInitiated) {
                try autoreleasepool {
                    let prepared: PreparedMealPhoto
                    #if DEBUG
                    if let fixture {
                        prepared = try TestLaunch.prepareCapture(photo.jpeg, fixture: fixture)
                    } else {
                        prepared = try MealPhotoProcessing.prepare(photo.jpeg)
                    }
                    #else
                    prepared = try MealPhotoProcessing.prepare(photo.jpeg)
                    #endif
                    return try ReviewedMealPhoto(photo, prepared: prepared)
                }
            }.value
            guard !Task.isCancelled else { return }
            stage = .review(review)
        } catch {
            guard !Task.isCancelled else { return }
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
    let foreground: CGImage?

    init(_ capture: CapturedPhoto, prepared: PreparedMealPhoto) throws {
        guard let source = CGImageSourceCreateWithData(prepared.original as CFData, nil),
              let image = MealPhotoProcessing.downsample(source, maxPixels: 1400) else {
            throw CocoaError(.fileReadCorruptFile)
        }
        let foreground = prepared.cutout.flatMap { cutout -> CGImage? in
            guard let source = CGImageSourceCreateWithData(cutout.mask as CFData, nil),
                  let mask = CGImageSourceCreateImageAtIndex(source, 0, nil) else { return nil }
            return MealPhotoProcessing.foreground(of: image, mask: mask)
        }
        date = capture.date
        timeZone = capture.timeZone
        original = image
        self.foreground = foreground
        self.prepared = foreground == nil
            ? PreparedMealPhoto(original: prepared.original, format: prepared.format, cutout: nil)
            : prepared
    }
}

private struct CaptureReviewView: View {
    let photo: ReviewedMealPhoto
    let onRetake: () -> Void
    let onConfirm: () -> Void

    @AccessibilityFocusState private var headingFocused: Bool

    var body: some View {
        GeometryReader { geometry in
            ZStack(alignment: .bottom) {
                Color.black.ignoresSafeArea()
                VStack(spacing: 0) {
                    Image(uiImage: UIImage(cgImage: photo.original))
                        .resizable()
                        .scaledToFill()
                        .frame(width: geometry.size.width, height: geometry.size.height * 0.49)
                        .clipped()
                        .overlay { Color.black.opacity(0.27) }
                        .accessibilityHidden(true)
                    Spacer(minLength: 0)
                }
                panel.frame(height: geometry.size.height * 0.63)
            }
        }
        .ignoresSafeArea(edges: .top)
    }

    private var panel: some View {
        VStack(spacing: 12) {
            Text(photo.foreground == nil ? "原图预览" : "装盘预览")
                .font(.title3.weight(.semibold))
                .accessibilityAddTraits(.isHeader)
                .accessibilityFocused($headingFocused)
            MealPhotoArtwork(
                image: UIImage(cgImage: photo.foreground ?? photo.original),
                vessel: photo.prepared.cutout?.vessel, framed: true,
                surface: Palette.capturePreviewSurface, frameColor: .clear
            )
            .clipShape(.rect(cornerRadius: 18))
            .overlay {
                RoundedRectangle(cornerRadius: 18).strokeBorder(Palette.journalLine.opacity(0.30), lineWidth: 1)
            }
            .accessibilityHidden(true)

            HStack(spacing: 24) {
                action("重拍", symbol: "arrow.counterclockwise", fill: Color(rgb: 0xAA303A), run: onRetake)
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
