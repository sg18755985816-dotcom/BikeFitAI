import Foundation
import AVFoundation

final class CameraCaptureService: NSObject, ObservableObject, AVCaptureFileOutputRecordingDelegate {
    let session = AVCaptureSession()
    private let movieOutput = AVCaptureMovieFileOutput()
    private var videoDevice: AVCaptureDevice?

    @Published var isAuthorized = false
    @Published var isRecording = false
    @Published var isExposureFocusLocked = false
    @Published var currentFPS: Int = 60
    @Published var recordedURL: URL?
    @Published var errorMessage: String?

    func checkPermissionsAndConfigure() {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            DispatchQueue.main.async { self.isAuthorized = true }
            configureSession()
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { granted in
                DispatchQueue.main.async {
                    self.isAuthorized = granted
                    if granted {
                        self.configureSession()
                    } else {
                        self.errorMessage = "未获得相机权限，请在系统设置中开启，或从相册导入视频。"
                    }
                }
            }
        default:
            DispatchQueue.main.async {
                self.isAuthorized = false
                self.errorMessage = "相机权限被拒绝，请在「设置 → BikeFitAI」中开启。"
            }
        }
    }

    private func configureSession() {
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let self else { return }
            self.session.beginConfiguration()
            self.session.sessionPreset = .high

            guard let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back) else {
                self.session.commitConfiguration()
                DispatchQueue.main.async {
                    self.errorMessage = "当前设备无可用后置摄像头（模拟器请使用相册导入或一键演示）。"
                }
                return
            }

            self.videoDevice = device

            do {
                let input = try AVCaptureDeviceInput(device: device)
                if self.session.inputs.isEmpty && self.session.canAddInput(input) {
                    self.session.addInput(input)
                }
                if self.session.outputs.isEmpty && self.session.canAddOutput(self.movieOutput) {
                    self.session.addOutput(self.movieOutput)
                }
                self.configure60FPS(device: device)
            } catch {
                DispatchQueue.main.async {
                    self.errorMessage = "相机初始化失败：\(error.localizedDescription)"
                }
            }

            self.session.commitConfiguration()
            if !self.session.isRunning {
                self.session.startRunning()
            }
        }
    }

    private func configure60FPS(device: AVCaptureDevice) {
        do {
            try device.lockForConfiguration()
            defer { device.unlockForConfiguration() }

            var bestFormat: AVCaptureDevice.Format?
            var bestFrameRate: Double = 30
            for format in device.formats {
                for range in format.videoSupportedFrameRateRanges {
                    if range.maxFrameRate >= 60 {
                        let dims = CMVideoFormatDescriptionGetDimensions(format.formatDescription)
                        if dims.width >= 1280 && dims.width <= 1920 {
                            bestFormat = format
                            bestFrameRate = 60
                            break
                        }
                    }
                }
                if bestFormat != nil { break }
            }

            if let format = bestFormat {
                device.activeFormat = format
                device.activeVideoMinFrameDuration = CMTime(value: 1, timescale: CMTimeScale(bestFrameRate))
                device.activeVideoMaxFrameDuration = CMTime(value: 1, timescale: CMTimeScale(bestFrameRate))
                DispatchQueue.main.async { self.currentFPS = Int(bestFrameRate) }
            } else {
                DispatchQueue.main.async { self.currentFPS = 30 }
            }
        } catch {
            // Fallback to default camera frame rate
        }
    }

    func toggleFocusExposureLock() {
        guard let device = videoDevice else { return }
        do {
            try device.lockForConfiguration()
            defer { device.unlockForConfiguration() }
            if isExposureFocusLocked {
                if device.isFocusModeSupported(.continuousAutoFocus) { device.focusMode = .continuousAutoFocus }
                if device.isExposureModeSupported(.continuousAutoExposure) { device.exposureMode = .continuousAutoExposure }
                DispatchQueue.main.async { self.isExposureFocusLocked = false }
            } else {
                if device.isFocusModeSupported(.locked) { device.focusMode = .locked }
                if device.isExposureModeSupported(.locked) { device.exposureMode = .locked }
                DispatchQueue.main.async { self.isExposureFocusLocked = true }
            }
        } catch {
            DispatchQueue.main.async { self.errorMessage = "锁定对焦/曝光失败" }
        }
    }

    func toggleRecording() {
        if movieOutput.isRecording {
            movieOutput.stopRecording()
        } else {
            let outURL = FileManager.default.temporaryDirectory
                .appendingPathComponent("bikefit_\(UUID().uuidString).mov")
            movieOutput.startRecording(to: outURL, recordingDelegate: self)
            DispatchQueue.main.async { self.isRecording = true }
        }
    }

    func stopSession() {
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            if self?.session.isRunning == true {
                self?.session.stopRunning()
            }
        }
    }

    nonisolated func fileOutput(
        _ output: AVCaptureFileOutput,
        didFinishRecordingTo outputFileURL: URL,
        from connections: [AVCaptureConnection],
        error: Error?
    ) {
        DispatchQueue.main.async {
            self.isRecording = false
            if let error {
                self.errorMessage = "录制失败：\(error.localizedDescription)"
            } else {
                self.recordedURL = outputFileURL
            }
        }
    }
}
