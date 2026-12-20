import AVFoundation
import CoreMotion
import ImageIO
import PhotosUI
import SwiftUI
import UIKit

/// Back camera, in clockwise quarter turns from the sensor's native landscape.
struct MealCaptureOrientation {
    private(set) var angle: CGFloat?
    private var overhead = false
    private var turn = 0.0
    private var previous: (time: TimeInterval, rate: Double)?

    mutating func resume() {
        // Retaking from the same position keeps the last framing. Never integrate a pause.
        previous = nil
        turn = 0
    }

    mutating func update(x: Double, y: Double, rate: Double, time: TimeInterval, fallback: CGFloat) {
        let projection = hypot(x, y)
        // Separate entry and exit thresholds avoid switching modes at the edge of a flat lay.
        let enterThreshold = angle == nil ? 0.25 : 0.40
        overhead = projection < (overhead ? 0.55 : enterThreshold)
        defer { previous = (time, rate) }
        if overhead {
            let current = angle ?? fallback
            angle = current
            guard let previous, (0...0.2).contains(time - previous.time) else {
                turn = 0
                return
            }
            // While looking straight down, gravity cannot distinguish a turn around the lens.
            turn -= (previous.rate + rate) * 0.5 * (time - previous.time)
            if abs(turn) > 55 * .pi / 180 {
                let steps = (turn / (.pi / 2)).rounded()
                angle = Self.normalized(current + CGFloat(steps) * 90)
                turn -= steps * .pi / 2
            }
        } else {
            turn = 0
            let degrees = atan2(-y, -x) * 180 / .pi
            if let angle {
                let distance = Self.normalized(CGFloat(degrees) - angle)
                if min(distance, 360 - distance) < 55 { return }
            }
            angle = Self.normalized(CGFloat((degrees / 90).rounded() * 90))
        }
    }

    private static func normalized(_ degrees: CGFloat) -> CGFloat {
        let remainder = degrees.truncatingRemainder(dividingBy: 360)
        return remainder < 0 ? remainder + 360 : remainder
    }
}

// Session mutations run on queue. Capture results stay on the photo delegate's
// callback queue until they are delivered to the main actor.
final class Camera: NSObject, ObservableObject, @unchecked Sendable {
    enum State {
        case idle, starting, ready, capturing, unavailable, denied, failed
    }

    @MainActor @Published private(set) var state: State = .idle
    @MainActor @Published private(set) var exposureBias: Float = 0
    @MainActor private(set) var exposureRange: ClosedRange<Float>?
    let session = AVCaptureSession()

    private let queue = DispatchQueue(label: "FullTake.camera", qos: .userInitiated)
    private let output = AVCapturePhotoOutput()
    private var device: AVCaptureDevice?
    private var exposureChange: DispatchGroup?
    private var captureTime: (Date, TimeZone)?
    private var capturedJPEG: Data?
    @MainActor private var startRequest: UUID?
    @MainActor private var onPhoto: ((CapturedPhoto) -> Void)?
    @MainActor private let motion = CMMotionManager()
    @MainActor private var orientation = MealCaptureOrientation()
    @MainActor private var rotation: AVCaptureDevice.RotationCoordinator?

    @MainActor
    func prepare() {
        guard AVCaptureDevice.authorizationStatus(for: .video) == .authorized else { return }
        queue.async { [self] in
            if device == nil { try? configure() }
        }
    }

    @MainActor
    func start() {
        guard state != .starting, state != .ready, state != .capturing else { return }
        #if DEBUG
        if TestLaunch.cameraFixture != nil {
            state = .ready
            return
        }
        #endif
        #if targetEnvironment(simulator)
        state = .unavailable
        #else
        guard AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back) != nil else {
            state = .unavailable
            return
        }
        state = .starting
        let request = UUID()
        startRequest = request
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            startSession(request)
        case .notDetermined:
            Task {
                let allowed = await AVCaptureDevice.requestAccess(for: .video)
                guard startRequest == request else { return }
                if allowed {
                    startSession(request)
                } else {
                    state = .denied
                }
            }
        default:
            state = .denied
        }
        #endif
    }

    @MainActor
    private func startSession(_ request: UUID) {
        if let camera = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back) {
            rotation = AVCaptureDevice.RotationCoordinator(device: camera, previewLayer: nil)
        }
        motion.stopDeviceMotionUpdates()
        orientation.resume()
        if motion.isDeviceMotionAvailable {
            motion.deviceMotionUpdateInterval = 1.0 / 30
            motion.startDeviceMotionUpdates(using: .xArbitraryZVertical, to: .main) { [weak self] sample, _ in
                guard let self, self.startRequest == request, let sample else { return }
                let fallback = self.rotation?.videoRotationAngleForHorizonLevelCapture ?? 90
                self.orientation.update(x: sample.gravity.x, y: sample.gravity.y, rate: sample.rotationRate.z,
                                        time: sample.timestamp, fallback: fallback)
            }
        }
        queue.async { [self] in
            do {
                if device == nil { try configure() }
                session.startRunning()
                let running = session.isRunning
                exposureChange = nil
                let range = exposureRangeForDevice()
                configureRunningDevice { device in
                    setMetering(on: device, at: CGPoint(x: 0.5, y: 0.5), focusMode: .continuousAutoFocus)
                    if let range, range.contains(0), device.exposureTargetBias != 0 {
                        applyExposureBias(0, to: device)
                    }
                }
                DispatchQueue.main.async { [self] in
                    guard startRequest == request else { return }
                    exposureRange = range
                    exposureBias = 0
                    if !running { motion.stopDeviceMotionUpdates() }
                    state = running ? .ready : .failed
                }
            } catch {
                DispatchQueue.main.async { [self] in
                    if startRequest == request {
                        motion.stopDeviceMotionUpdates()
                        state = .failed
                    }
                }
            }
        }
    }

    @MainActor
    func stop(keepDirection: Bool = false) {
        startRequest = nil
        motion.stopDeviceMotionUpdates()
        rotation = nil
        if !keepDirection { orientation = MealCaptureOrientation() }
        onPhoto = nil
        state = .idle
        queue.async { [self] in
            if session.isRunning { session.stopRunning() }
        }
    }

    @MainActor
    func focus(at point: CGPoint) {
        guard state == .ready else { return }
        queue.async { [self] in
            configureRunningDevice { device in
                setMetering(on: device, at: point, focusMode: .autoFocus)
            }
        }
    }

    @MainActor
    func setExposureBias(_ requestedBias: Float) {
        guard state == .ready, let exposureRange else { return }
        let steppedBias = (requestedBias * 10).rounded() / 10
        let bias = min(max(steppedBias, exposureRange.lowerBound), exposureRange.upperBound)
        guard bias != exposureBias else { return }
        exposureBias = bias
        queue.async { [self] in
            configureRunningDevice { device in applyExposureBias(bias, to: device) }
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
        // Freeze at shutter press, even if exposure compensation delays the capture.
        let angle = orientation.angle ?? rotation?.videoRotationAngleForHorizonLevelCapture ?? 90
        queue.async { [self] in
            let takePhoto: @Sendable () -> Void = { [self] in
                guard session.isRunning else {
                    DispatchQueue.main.async { [self] in finishCapture(nil) }
                    return
                }
                if let connection = output.connection(with: .video), connection.isVideoRotationAngleSupported(angle) {
                    connection.videoRotationAngle = angle
                }
                let settings = Self.photoSettings()
                output.capturePhoto(with: settings, delegate: self)
            }
            if let exposureChange {
                exposureChange.notify(queue: queue, execute: takePhoto)
            } else {
                takePhoto()
            }
        }
    }

    private func configureRunningDevice(_ configure: (AVCaptureDevice) -> Void) {
        guard session.isRunning, let device else { return }
        do {
            try device.lockForConfiguration()
        } catch {
            return
        }
        defer { device.unlockForConfiguration() }
        configure(device)
    }

    private func setMetering(on device: AVCaptureDevice, at point: CGPoint, focusMode: AVCaptureDevice.FocusMode) {
        if device.isFocusPointOfInterestSupported, device.isFocusModeSupported(focusMode) {
            device.focusPointOfInterest = point
            device.focusMode = focusMode
        }
        if device.isExposurePointOfInterestSupported, device.isExposureModeSupported(.continuousAutoExposure) {
            device.exposurePointOfInterest = point
            device.exposureMode = .continuousAutoExposure
        }
    }

    private func exposureRangeForDevice() -> ClosedRange<Float>? {
        guard let device, device.isExposureModeSupported(.continuousAutoExposure) else { return nil }
        let lower = max(device.minExposureTargetBias, -3)
        let upper = min(device.maxExposureTargetBias, 3)
        return lower < upper ? lower...upper : nil
    }

    private func applyExposureBias(_ bias: Float, to device: AVCaptureDevice) {
        // The shutter waits for the frame where the latest compensation takes effect.
        let change = DispatchGroup()
        change.enter()
        exposureChange = change
        device.setExposureTargetBias(bias) { _ in change.leave() }
    }

    @MainActor
    private func finishCapture(_ photo: CapturedPhoto?) {
        guard let completion = onPhoto else { return }
        onPhoto = nil
        if let photo {
            completion(photo)
        } else {
            state = .failed
        }
    }

    private static func photoSettings() -> AVCapturePhotoSettings {
        AVCapturePhotoSettings(format: [AVVideoCodecKey: AVVideoCodecType.jpeg])
    }

    private func configure() throws {
        guard let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back) else {
            throw CocoaError(.featureUnsupported)
        }
        let input = try AVCaptureDeviceInput(device: device)
        session.beginConfiguration()
        session.sessionPreset = .photo
        guard session.canAddInput(input), session.canAddOutput(output) else {
            session.commitConfiguration()
            throw CocoaError(.featureUnsupported)
        }
        session.addInput(input)
        session.addOutput(output)
        session.commitConfiguration()
        output.setPreparedPhotoSettingsArray([Self.photoSettings()], completionHandler: nil)
        self.device = device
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
    let acceptsFocus: Bool
    let onFocus: (CGPoint, CGPoint) -> Void

    func makeUIView(context: Context) -> PreviewView {
        let view = PreviewView()
        view.preview.session = session
        view.preview.videoGravity = .resizeAspect
        view.addGestureRecognizer(UITapGestureRecognizer(target: view, action: #selector(PreviewView.focusOnTap(_:))))
        return view
    }

    func updateUIView(_ view: PreviewView, context: Context) {
        view.orientPreview()
        view.onFocus = acceptsFocus ? onFocus : nil
        view.isUserInteractionEnabled = acceptsFocus
        view.isAccessibilityElement = acceptsFocus
        view.accessibilityLabel = AppLanguage.current.text("取景画面")
        view.accessibilityHint = AppLanguage.current.text("轻点两下对焦到画面中央")
        view.accessibilityTraits = .button
    }

    final class PreviewView: UIView {
        override class var layerClass: AnyClass { AVCaptureVideoPreviewLayer.self }

        var preview: AVCaptureVideoPreviewLayer { layer as! AVCaptureVideoPreviewLayer }
        var onFocus: ((CGPoint, CGPoint) -> Void)?

        override func layoutSubviews() {
            super.layoutSubviews()
            orientPreview()
        }

        func orientPreview() {
            if let connection = preview.connection, connection.isVideoRotationAngleSupported(90) {
                connection.videoRotationAngle = 90
            }
        }

        @objc func focusOnTap(_ tap: UITapGestureRecognizer) {
            focus(at: tap.location(in: self))
        }

        override func accessibilityActivate() -> Bool {
            focus(at: CGPoint(x: bounds.midX, y: bounds.midY))
        }

        @discardableResult
        private func focus(at point: CGPoint) -> Bool {
            guard let onFocus, preview.connection != nil else { return false }
            let imageBounds = preview.layerRectConverted(fromMetadataOutputRect: CGRect(x: 0, y: 0, width: 1, height: 1))
            guard imageBounds.contains(point) else { return false }
            let devicePoint = preview.captureDevicePointConverted(fromLayerPoint: point)
            guard (0...1).contains(devicePoint.x), (0...1).contains(devicePoint.y) else { return false }
            onFocus(point, devicePoint)
            return true
        }
    }
}

private struct CameraFocusControls: View {
    let point: CGPoint
    let bias: Float
    let range: ClosedRange<Float>?
    let onAdjust: (Float) -> Void

    @GestureState private var isDragging = false
    @State private var dragStartBias: Float?

    var body: some View {
        GeometryReader { geometry in
            let x = min(max(point.x, 32), geometry.size.width - 32)
            let y = min(max(point.y, 32), geometry.size.height - 32)
            RoundedRectangle(cornerRadius: 4)
                .strokeBorder(.yellow, lineWidth: 1.5)
                .frame(width: 64, height: 64)
                .shadow(color: .black.opacity(0.65), radius: 2)
                .position(x: x, y: y)
                .allowsHitTesting(false)
                .accessibilityHidden(true)

            if let range {
                let sunX = x + (x + 72 <= geometry.size.width ? 50 : -50)
                let sunY = min(max(y - CGFloat(bias) * 18, 24), geometry.size.height - 24)
                Image(systemName: "sun.max")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(.yellow)
                    .frame(width: 28, height: 28)
                    .background(.black.opacity(0.55), in: Circle())
                    .frame(width: 44, height: 48)
                    .contentShape(Rectangle())
                    .gesture(exposureDrag)
                    .onChange(of: isDragging) { _, dragging in
                        if !dragging { dragStartBias = nil }
                    }
                    .accessibilityElement()
                    .accessibilityLabel("曝光补偿")
                    .accessibilityValue(Text(bias, format: .number.precision(.fractionLength(1))))
                    .accessibilityAdjustableAction { direction in
                        switch direction {
                        case .increment: onAdjust(min(range.upperBound, bias + 0.5))
                        case .decrement: onAdjust(max(range.lowerBound, bias - 0.5))
                        @unknown default: break
                        }
                    }
                    .position(x: sunX, y: sunY)
            }
        }
    }

    private var exposureDrag: some Gesture {
        DragGesture(minimumDistance: 3, coordinateSpace: .global)
            .updating($isDragging) { _, isDragging, _ in isDragging = true }
            .onChanged { drag in
                let start = dragStartBias ?? bias
                dragStartBias = start
                onAdjust(start - Float(drag.translation.height) / 36)
            }
    }
}

struct CameraScreen: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @Environment(\.scenePhase) private var scenePhase
    @ObservedObject var camera: Camera
    @State private var focusPoint: CGPoint?
    @State private var stage = Stage.camera
    @State private var showsPhotoLibrary = false
    @State private var selectedPhoto: PhotosPickerItem?
    @State private var preparedReview: ReviewedMealPhoto?
    @State private var previewFailed = false
    @State private var saveFailed = false
    @State private var didSave = false

    let journalColorScheme: ColorScheme
    let onSave: @MainActor (PreparedMealPhoto, Date, TimeZone, MealPhotoStyle) throws -> Void

    private enum Stage {
        case camera
        case processing(PhotoInput)
        case review(PhotoReviewSource, fromLibrary: Bool)
    }

    private enum PhotoInput {
        case capture(CapturedPhoto)
        case library(PhotosPickerItem)

        var isFromLibrary: Bool {
            if case .library = self { return true }
            return false
        }
    }

    private var capturedPhoto: CapturedPhoto? {
        guard case let .processing(.capture(photo)) = stage else { return nil }
        return photo
    }

    private var presentationColorScheme: ColorScheme {
        if case .review = stage { return journalColorScheme }
        return .dark
    }

    var body: some View {
        Group {
            switch stage {
            case .camera, .processing(.capture):
                viewfinder
                    .task(id: capturedPhoto?.date) {
                        if let capturedPhoto { await loadPreview(.capture(capturedPhoto)) }
                    }
                    .alert("无法预览餐照", isPresented: $previewFailed) {
                        Button("好", role: .cancel) {}
                    } message: {
                        Text("请重试，或换一张照片。")
                    }
            case let .processing(.library(item)):
                ZStack {
                    Color.black.ignoresSafeArea()
                    VStack(spacing: 20) {
                        ProgressView("正在导入餐照…")
                        Button("取消") { stage = .camera }
                            .buttonStyle(.bordered)
                    }
                    .tint(.white)
                    .foregroundStyle(.white)
                }
                .task { await loadPreview(.library(item)) }
            case let .review(source, fromLibrary):
                CaptureReviewView(
                    source: source, result: preparedReview, retryTitle: fromLibrary ? AppLanguage.current.text("重新选择照片") : AppLanguage.current.text("重拍"),
                    onClose: { dismiss() },
                    onRetry: {
                        preparedReview = nil
                        stage = .camera
                        showsPhotoLibrary = fromLibrary
                    },
                    onConfirm: { style in
                        if let preparedReview { save(preparedReview, source: source, style: style) }
                    }
                )
                .id(source.id)
                .task(id: source.id) { await finishReview(source, fromLibrary: fromLibrary) }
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
        .preferredColorScheme(presentationColorScheme)
        .photosPicker(isPresented: $showsPhotoLibrary, selection: $selectedPhoto,
                      matching: .images, preferredItemEncoding: .current)
        .onChange(of: selectedPhoto) { _, item in
            guard let item else { return }
            selectedPhoto = nil
            camera.stop()
            stage = .processing(.library(item))
        }
        .task {
            #if !targetEnvironment(simulator)
            #if DEBUG
            guard TestLaunch.cameraFixture == nil else { return }
            #endif
            await Task.detached(priority: .utility) {
                autoreleasepool { _ = MealPhotoProcessing.warmUp }
            }.value
            #endif
        }
        .onDisappear { camera.stop() }
    }

    private var viewfinder: some View {
        let showsPreview = camera.state == .starting || camera.state == .ready || camera.state == .capturing
        let cameraCanvas = Color(rgb: 0x151412)
        return VStack(spacing: 8) {
            HStack {
                Button { dismiss() } label: {
                    Image(decorative: "CameraClose").resizable().frame(width: 24, height: 24)
                        .frame(width: 44, height: 44)
                        .background(Color(rgb: 0xFFFAF2), in: Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("关闭相机")
                .disabled(camera.state == .capturing)
                Spacer()
            }
            .padding(.horizontal, 24)

            ZStack {
                cameraCanvas
                if showsPreview {
                    CameraPreview(session: camera.session, acceptsFocus: camera.state == .ready) { point, devicePoint in
                        focusPoint = point
                        camera.focus(at: devicePoint)
                    }
                }
                if camera.state == .ready, let focusPoint {
                    CameraFocusControls(point: focusPoint, bias: camera.exposureBias, range: camera.exposureRange,
                                        onAdjust: camera.setExposureBias)
                }

                switch camera.state {
                case .idle, .starting, .capturing, .ready:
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
                        Button("重试", action: camera.start)
                        .buttonStyle(.bordered)
                    }
                }
            }

            VStack(spacing: 24) {
                if showsPreview {
                    Text("退一点拍，把整餐和配菜都拍进去。")
                        .font(.footnote)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 12)
                        .foregroundStyle(Color(rgb: 0xF8EDDD))
                        .padding(.vertical, 4)
                }
                captureControls(showsShutter: showsPreview)
            }
            .padding(.horizontal, 20)
        }
        .padding(.top, 2)
        .padding(.bottom, 24)
        .background(cameraCanvas.ignoresSafeArea())
        .foregroundStyle(.white)
        .tint(.white)
        .onAppear { camera.start() }
        .onDisappear { focusPoint = nil }
        .onChange(of: camera.state) { _, state in
            if state != .ready { focusPoint = nil }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active, camera.state == .denied {
                camera.start()
            }
        }
    }

    private func captureControls(showsShutter: Bool) -> some View {
        HStack(spacing: 52) {
            Button {
                showsPhotoLibrary = true
            } label: {
                Image(decorative: "CameraAlbum").resizable().frame(width: 24, height: 24)
                    .frame(width: 44, height: 44)
                    .background(Color(rgb: 0xFFFAF2), in: .circle)
                    .contentShape(.circle)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("从相册导入")

            Group {
                if showsShutter {
                    Button {
                        camera.capture { photo in
                            stage = .processing(.capture(photo))
                        }
                    } label: {
                        Image(decorative: "CameraShutter").resizable().scaledToFit()
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("拍摄")
                    .disabled(camera.state != .ready)
                    .opacity(camera.state == .ready ? 1 : 0.5)
                } else {
                    Color.clear.accessibilityHidden(true)
                }
            }
            .frame(width: 82, height: 82)

            Spacer(minLength: 0).frame(width: 44)
        }
        .disabled(camera.state == .capturing)
    }

    private func loadPreview(_ input: PhotoInput) async {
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
            let source = try await Task.detached(priority: .userInitiated) {
                try autoreleasepool {
                    let (date, timeZone) = capture.map { ($0.date, $0.timeZone) }
                        ?? MealPhotoProcessing.captureTimestamp(in: data, fallbackDate: importTime, timeZone: importTimeZone)
                    return try PhotoReviewSource(data: data, date: date, timeZone: timeZone)
                }
            }.value
            guard !Task.isCancelled, case .processing = stage else { return }
            camera.stop(keepDirection: !input.isFromLibrary)
            stage = .review(source, fromLibrary: input.isFromLibrary)
        } catch {
            guard !Task.isCancelled, case .processing = stage else { return }
            camera.stop()
            stage = .camera
            camera.start()
            previewFailed = true
        }
    }

    private func finishReview(_ source: PhotoReviewSource, fromLibrary: Bool) async {
        #if DEBUG
        let fixture = fromLibrary ? nil : TestLaunch.cameraFixture
        let fixtureDelay = fixture == nil ? nil : TestLaunch.cameraReviewDelay
        #endif
        let worker = Task.detached(priority: .userInitiated) {
            #if DEBUG
            if let fixtureDelay { try await Task.sleep(for: fixtureDelay) }
            if let fixture {
                let prepared = try TestLaunch.prepareCapture(source.data, fixture: fixture)
                return ReviewedMealPhoto(prepared, original: source.original)
            }
            #endif
            async let original = autoreleasepool {
                try MealPhotoProcessing.prepareOriginal(source.data)
            }
            let presentation = try autoreleasepool { try MealPhotoProcessing.preparePresentation(source.data) }
            let photo = try await original
            try Task.checkCancellation()
            return autoreleasepool {
                let prepared = PreparedMealPhoto(original: photo.data, format: photo.format, presentation: presentation)
                return ReviewedMealPhoto(prepared, original: source.original)
            }
        }
        do {
            let result = try await withTaskCancellationHandler {
                try await worker.value
            } onCancel: {
                worker.cancel()
            }
            guard !Task.isCancelled, case let .review(active, _) = stage, active.id == source.id else { return }
            preparedReview = result
        } catch {
            guard !Task.isCancelled, case let .review(active, _) = stage, active.id == source.id else { return }
            stage = .camera
            previewFailed = true
        }
    }

    private func save(_ photo: ReviewedMealPhoto, source: PhotoReviewSource, style: MealPhotoStyle) {
        guard !didSave else { return }
        do {
            try onSave(photo.prepared, source.date, source.timeZone, style)
            didSave = true
            dismiss()
        } catch {
            saveFailed = true
        }
    }
}

private struct PhotoReviewSource: Sendable {
    let id = UUID()
    let data: Data
    let date: Date
    let timeZone: TimeZone
    let original: CGImage

    init(data: Data, date: Date, timeZone: TimeZone) throws {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              let image = MealPhotoProcessing.downsample(source, maxPixels: 1400) else {
            throw CocoaError(.fileReadCorruptFile)
        }
        self.data = data
        self.date = date
        self.timeZone = timeZone
        original = image
    }
}

private struct ReviewedMealPhoto: Sendable {
    let prepared: PreparedMealPhoto
    let foreground: MealForeground?

    init(_ prepared: PreparedMealPhoto, original: CGImage) {
        let foreground = prepared.cutout.flatMap { cutout -> MealForeground? in
            guard let source = CGImageSourceCreateWithData(cutout.mask as CFData, nil),
                  let mask = CGImageSourceCreateImageAtIndex(source, 0, nil) else { return nil }
            return MealPhotoProcessing.foreground(of: original, mask: mask, tracesOutline: cutout.vessel == .plate)
        }
        self.foreground = foreground
        self.prepared = prepared.cutout != nil && foreground == nil
            ? PreparedMealPhoto(original: prepared.original, format: prepared.format, cutout: nil)
            : prepared
    }
}

private struct CaptureReviewView: View {
    let source: PhotoReviewSource
    let result: ReviewedMealPhoto?
    let retryTitle: String
    let onClose: () -> Void
    let onRetry: () -> Void
    let onConfirm: (MealPhotoStyle) -> Void

    @State private var showsOriginal = false
    @AccessibilityFocusState private var headingFocused: Bool

    var body: some View {
        let canSave = result != nil
        VStack(spacing: 12) {
            header
            Group {
                if let result {
                    MealPhotoPager(showsOriginal: $showsOriginal, suggestion: result.prepared.presentation.style,
                                   aspectRatio: previewAspectRatio) {
                        MealPhotoArtwork(image: UIImage(cgImage: result.foreground?.image ?? source.original),
                                         vessel: result.prepared.cutout?.vessel, framed: true,
                                         foregroundOutline: result.foreground?.outline ?? [],
                                         style: result.prepared.presentation.style)
                            .onTablecloth()
                            .background { JournalCloth(kind: .suggested(at: source.date, in: source.timeZone)) }
                            .accessibilityHidden(true)
                    } original: {
                        originalPreview
                    }
                } else {
                    originalPreview
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            HStack(spacing: 37) {
                action(retryTitle, symbol: "ReviewRetry", fill: Color(rgb: 0xA92935), run: onRetry)
                action(AppLanguage.current.text("确认保存"), symbol: "ReviewCheck", fill: Color(rgb: 0x216748)) {
                    onConfirm(displayedStyle)
                }
                .disabled(!canSave)
                .opacity(canSave ? 1 : 0.42)
            }
        }
        .padding(.horizontal, 24)
        .padding(.bottom, 20)
        .foregroundStyle(Palette.journalInk)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Palette.journalCanvas.ignoresSafeArea())
        .task { headingFocused = true }
    }

    private var displayedStyle: MealPhotoStyle {
        showsOriginal ? .original : (result?.prepared.presentation.style ?? .original)
    }

    private var previewAspectRatio: CGFloat {
        min(1.4, max(0.75, CGFloat(source.original.width) / CGFloat(source.original.height)))
    }

    private var header: some View {
        Text(AppLanguage.current.text(result == nil ? "正在处理餐照…" : displayedStyle.title))
            .font(.title3.weight(.semibold))
            .accessibilityAddTraits(.isHeader)
            .accessibilityFocused($headingFocused)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 44)
            .frame(maxWidth: .infinity, minHeight: 48)
            .overlay(alignment: .leading) {
                Button(action: onClose) {
                    Image(systemName: "xmark")
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("关闭拍后预览")
            }
    }

    private var originalPreview: some View {
        Image(uiImage: UIImage(cgImage: source.original))
            .resizable()
            .scaledToFit()
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .clipShape(.rect(cornerRadius: 14))
            .accessibilityHidden(true)
    }

    private func action(_ title: String, symbol: String, fill: Color, run: @escaping () -> Void) -> some View {
        Button(action: run) {
            Image(decorative: symbol)
                .resizable()
                .frame(width: 24, height: 24)
                .frame(width: 52, height: 52)
                .background(fill, in: .circle)
                .contentShape(.circle)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
    }
}
