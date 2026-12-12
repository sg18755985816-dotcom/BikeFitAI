import SwiftUI
import AVFoundation

struct VideoTrimView: View {
    let videoURL: URL
    let bike: Bike?
    let profile: RiderProfile?

    @State private var duration: Double = 10.0
    @State private var startSecond: Double = 0.0
    @State private var clipLength: Double = 10.0
    @State private var previewImage: UIImage?
    @State private var aspectRatio: Double = 16.0 / 9.0
    @State private var goToCalibration = false

    private var endSecond: Double {
        min(duration, startSecond + clipLength)
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                Group {
                    if let img = previewImage {
                        Image(uiImage: img)
                            .resizable()
                            .scaledToFit()
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                    } else {
                        RoundedRectangle(cornerRadius: 12)
                            .fill(Color.black.opacity(0.1))
                            .frame(height: 220)
                            .overlay { ProgressView("正在读取视频帧…") }
                    }
                }

                VStack(alignment: .leading, spacing: 12) {
                    Text("截取 10 秒稳定踩踏片段")
                        .font(.headline)
                    Text("跳过起步加速与刹车减速，保留 5–10 圈稳定踏频片段即可获得最准确的关节统计。")
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text("起始时间")
                            Spacer()
                            Text(String(format: "%.1f s → %.1f s (共 %.1f s)", startSecond, endSecond, endSecond - startSecond))
                                .font(.caption)
                                .foregroundStyle(.blue)
                        }
                        Slider(value: $startSecond, in: 0...max(0.5, duration - 1.0), step: 0.5)
                            .onChange(of: startSecond) { _, newVal in
                                Task { await loadPreviewFrame(at: newVal) }
                            }
                    }

                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text("分析时长")
                            Spacer()
                            Text(String(format: "%.0f 秒", clipLength))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Slider(value: $clipLength, in: 3...min(15, max(3, duration)), step: 1)
                    }
                }
                .padding()
                .background(Color(.secondarySystemGroupedBackground))
                .clipShape(RoundedRectangle(cornerRadius: 14))

                Button {
                    goToCalibration = true
                } label: {
                    Label("下一步：比例尺与朝向标定", systemImage: "ruler")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
            }
            .padding()
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("片段裁剪")
        .task {
            await inspectVideo()
        }
        .navigationDestination(isPresented: $goToCalibration) {
            CalibrationView(
                videoURL: videoURL,
                previewImage: previewImage,
                startSeconds: startSecond,
                endSeconds: endSecond,
                aspectRatio: aspectRatio,
                bike: bike,
                profile: profile
            )
        }
    }

    private func inspectVideo() async {
        let asset = AVURLAsset(url: videoURL)
        if let dur = try? await asset.load(.duration).seconds, dur.isFinite && dur > 0 {
            duration = dur
            clipLength = min(10.0, dur)
            startSecond = max(0, (dur - clipLength) / 2.0)
        }
        if let track = try? await asset.loadTracks(withMediaType: .video).first,
           let size = try? await track.load(.naturalSize),
           let transform = try? await track.load(.preferredTransform) {
            let rect = CGRect(origin: .zero, size: size).applying(transform)
            if abs(rect.height) > 1 {
                aspectRatio = Double(abs(rect.width) / abs(rect.height))
            }
        }
        await loadPreviewFrame(at: startSecond)
    }

    private func loadPreviewFrame(at seconds: Double) async {
        let asset = AVURLAsset(url: videoURL)
        let generator = AVAssetImageGenerator(asset: asset)
        generator.appliesPreferredTrackTransform = true
        generator.maximumSize = CGSize(width: 960, height: 960)
        let time = CMTime(seconds: seconds, preferredTimescale: 600)
        if let (cg, _) = try? await generator.image(at: time) {
            previewImage = UIImage(cgImage: cg)
        }
    }
}
