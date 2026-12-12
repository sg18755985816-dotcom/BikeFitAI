import SwiftUI
import AVFoundation

struct CameraPreviewRepresentable: UIViewRepresentable {
    let session: AVCaptureSession

    func makeUIView(context: Context) -> PreviewUIView {
        let view = PreviewUIView()
        view.videoPreviewLayer.session = session
        view.videoPreviewLayer.videoGravity = .resizeAspectFill
        return view
    }

    func updateUIView(_ uiView: PreviewUIView, context: Context) {}

    final class PreviewUIView: UIView {
        override class var layerClass: AnyClass { AVCaptureVideoPreviewLayer.self }
        var videoPreviewLayer: AVCaptureVideoPreviewLayer {
            layer as! AVCaptureVideoPreviewLayer
        }
    }
}

struct CameraRecorderView: View {
    let onVideoCaptured: (URL) -> Void

    @Environment(\.dismiss) private var dismiss
    @StateObject private var cameraService = CameraCaptureService()
    @StateObject private var motionService = MotionLevelService()

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            if cameraService.isAuthorized {
                CameraPreviewRepresentable(session: cameraService.session)
                    .ignoresSafeArea()
            }

            GeometryReader { geo in
                let rectW = geo.size.width * 0.86
                let rectH = geo.size.height * 0.56
                RoundedRectangle(cornerRadius: 12)
                    .stroke(motionService.isLevel ? Color.green.opacity(0.85) : Color.orange.opacity(0.85), style: StrokeStyle(lineWidth: 2, dash: [10, 6]))
                    .frame(width: rectW, height: rectH)
                    .position(x: geo.size.width / 2, y: geo.size.height / 2)
                    .overlay(alignment: .center) {
                        Rectangle()
                            .fill(motionService.isLevel ? Color.green : Color.orange)
                            .frame(width: 140, height: 2)
                            .rotationEffect(.degrees(-motionService.rollDegrees.truncatingRemainder(dividingBy: 90)))
                    }
            }

            VStack {
                HStack {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.title2)
                            .foregroundStyle(.white)
                    }

                    Spacer()

                    HStack(spacing: 10) {
                        Label("\(cameraService.currentFPS) FPS", systemImage: "speedometer")
                            .font(.caption)
                            .fontWeight(.semibold)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(.ultraThinMaterial)
                            .clipShape(Capsule())

                        Label(
                            motionService.isLevel ? "水平良好" : String(format: "倾斜 %.1f°", motionService.rollDegrees),
                            systemImage: motionService.isLevel ? "level.fill" : "level"
                        )
                        .font(.caption)
                        .fontWeight(.semibold)
                        .foregroundStyle(motionService.isLevel ? .green : .orange)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(.ultraThinMaterial)
                        .clipShape(Capsule())
                    }
                }
                .padding()

                if let err = cameraService.errorMessage {
                    Text(err)
                        .font(.caption)
                        .foregroundStyle(.white)
                        .padding(10)
                        .background(Color.red.opacity(0.85))
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                        .padding(.horizontal)
                }

                Spacer()

                HStack(spacing: 36) {
                    Button {
                        cameraService.toggleFocusExposureLock()
                    } label: {
                        VStack(spacing: 4) {
                            Image(systemName: cameraService.isExposureFocusLocked ? "lock.fill" : "lock.open")
                                .font(.title3)
                            Text(cameraService.isExposureFocusLocked ? "已锁定" : "锁对焦")
                                .font(.caption2)
                        }
                        .foregroundStyle(cameraService.isExposureFocusLocked ? .yellow : .white)
                    }

                    Button {
                        cameraService.toggleRecording()
                    } label: {
                        ZStack {
                            Circle()
                                .stroke(.white, lineWidth: 4)
                                .frame(width: 72, height: 72)
                            if cameraService.isRecording {
                                RoundedRectangle(cornerRadius: 8)
                                    .fill(.red)
                                    .frame(width: 30, height: 30)
                            } else {
                                Circle()
                                    .fill(.red)
                                    .frame(width: 58, height: 58)
                            }
                        }
                    }

                    NavigationLink {
                        ShootingGuideView()
                    } label: {
                        VStack(spacing: 4) {
                            Image(systemName: "questionmark.circle")
                                .font(.title3)
                            Text("规范")
                                .font(.caption2)
                        }
                        .foregroundStyle(.white)
                    }
                }
                .padding(.bottom, 28)
            }
        }
        .onAppear {
            cameraService.checkPermissionsAndConfigure()
            motionService.start()
        }
        .onDisappear {
            cameraService.stopSession()
            motionService.stop()
        }
        .onChange(of: cameraService.recordedURL) { _, newURL in
            if let url = newURL {
                onVideoCaptured(url)
                dismiss()
            }
        }
    }
}
