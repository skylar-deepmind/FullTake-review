import AVFoundation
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
    private let onPhoto: @MainActor (CapturedPhoto) -> Void

    init(onPhoto: @escaping @MainActor (CapturedPhoto) -> Void) {
        self.onPhoto = onPhoto
    }

    @MainActor
    func start() async {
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
    func capture() {
        guard state == .ready else { return }
        state = .capturing
        queue.async { [self] in
            guard session.isRunning else {
                DispatchQueue.main.async { [self] in state = .failed }
                return
            }
            let settings = AVCapturePhotoSettings(format: [AVVideoCodecKey: AVVideoCodecType.jpeg])
            output.capturePhoto(with: settings, delegate: self)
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
            DispatchQueue.main.async { [self] in state = .failed }
            return
        }
        let (date, timeZone) = captureTime ?? (.now, .current)
        DispatchQueue.main.async { [self] in onPhoto(CapturedPhoto(jpeg: jpeg, date: date, timeZone: timeZone)) }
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
    @StateObject private var camera: Camera

    init(onPhoto: @escaping @MainActor (CapturedPhoto) -> Void) {
        _camera = StateObject(wrappedValue: Camera(onPhoto: onPhoto))
    }

    var body: some View {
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
                    Button { camera.capture() } label: {
                        Circle()
                            .strokeBorder(.white, lineWidth: 3)
                            .overlay { Circle().fill(.white).padding(7) }
                            .frame(width: 70, height: 70)
                    }
                    .accessibilityLabel("拍摄")
                    .disabled(camera.state == .capturing)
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
        .onDisappear { camera.stop() }
    }
}
