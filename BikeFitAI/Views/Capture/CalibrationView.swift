import SwiftUI
import SwiftData

struct CalibrationView: View {
    let videoURL: URL
    let previewImage: UIImage?
    let startSeconds: Double
    let endSeconds: Double
    let aspectRatio: Double
    let bike: Bike?
    let profile: RiderProfile?

    @State private var preset: WheelCalibrationPreset = .road700c
    @State private var referenceLengthMM: Double = 622
    @State private var facing: FacingDirection = .right
    @State private var pointA = NormalizedPoint(x: 0.25, y: 0.65)
    @State private var pointB = NormalizedPoint(x: 0.58, y: 0.65)

    @State private var isAnalyzing = false
    @State private var progress: Double = 0
    @State private var errorMessage: String?
    @State private var analyzedFrames: [PoseFrame] = []
    @State private var goToKeypointEditor = false

    private let poseService = AppleVisionPoseService()

    private var calibrationConfig: CalibrationConfig {
        CalibrationConfig(
            pointA: pointA,
            pointB: pointB,
            referenceLengthMM: referenceLengthMM,
            aspectRatio: aspectRatio,
            facing: facing
        )
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                ZStack {
                    if let img = previewImage {
                        Image(uiImage: img)
                            .resizable()
                            .scaledToFit()
                    } else {
                        Rectangle()
                            .fill(Color.black.opacity(0.85))
                            .aspectRatio(aspectRatio, contentMode: .fit)
                    }
                }
                .overlay {
                    GeometryReader { geo in
                        let pA = CGPoint(x: pointA.x * geo.size.width, y: pointA.y * geo.size.height)
                        let pB = CGPoint(x: pointB.x * geo.size.width, y: pointB.y * geo.size.height)

                        Path { path in
                            path.move(to: pA)
                            path.addLine(to: pB)
                        }
                        .stroke(Color.yellow, style: StrokeStyle(lineWidth: 3, dash: [6, 4]))

                        draggableHandle(label: "A", position: pA, in: geo.size) { newNorm in
                            pointA = newNorm
                        }
                        draggableHandle(label: "B", position: pB, in: geo.size) { newNorm in
                            pointB = newNorm
                        }
                    }
                }
                .clipShape(RoundedRectangle(cornerRadius: 12))

                VStack(alignment: .leading, spacing: 12) {
                    Text("拖拽 A / B 两点对准已知物理长度（如后轮外缘直径或曲柄中心距）")
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    Picker("车头朝向锁定", selection: $facing) {
                        ForEach(FacingDirection.allCases) { dir in
                            Text(dir.rawValue).tag(dir)
                        }
                    }
                    .pickerStyle(.segmented)

                    Picker("标定基准", selection: $preset) {
                        ForEach(WheelCalibrationPreset.allCases) { p in
                            Text(p.rawValue).tag(p)
                        }
                    }
                    .onChange(of: preset) { _, newVal in
                        referenceLengthMM = newVal.defaultLengthMM(crankLengthMM: bike?.crankLengthMM ?? 170)
                    }

                    HStack {
                        Text("实际物理长度")
                        Spacer()
                        TextField("mm", value: $referenceLengthMM, format: .number)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                            .frame(width: 90)
                            .textFieldStyle(.roundedBorder)
                        Text("mm")
                            .foregroundStyle(.secondary)
                    }
                }
                .padding()
                .background(Color(.secondarySystemGroupedBackground))
                .clipShape(RoundedRectangle(cornerRadius: 14))

                if let err = errorMessage {
                    Text(err)
                        .font(.caption)
                        .foregroundStyle(.red)
                }

                if isAnalyzing {
                    VStack(spacing: 8) {
                        ProgressView(value: progress)
                        Text(String(format: "正在端侧 Vision 姿态识别… %.0f%%", progress * 100))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .padding()
                } else {
                    Button {
                        runPoseAnalysis()
                    } label: {
                        Label("开始端侧 AI 姿态识别", systemImage: "sparkles")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
                }
            }
            .padding()
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("比例尺与朝向标定")
        .onAppear {
            if let b = bike {
                preset = b.wheelPreset
                referenceLengthMM = b.wheelPreset.defaultLengthMM(crankLengthMM: b.crankLengthMM)
            }
        }
        .navigationDestination(isPresented: $goToKeypointEditor) {
            KeypointEditorView(
                frames: analyzedFrames,
                calibration: calibrationConfig,
                bikeName: bike?.name ?? "我的公路车",
                goal: profile?.goal ?? .balancedRace,
                painPoints: profile?.painPoints ?? []
            )
        }
    }

    private func draggableHandle(
        label: String,
        position: CGPoint,
        in size: CGSize,
        onUpdate: @escaping (NormalizedPoint) -> Void
    ) -> some View {
        ZStack {
            Circle()
                .fill(Color.yellow)
                .frame(width: 28, height: 28)
            Text(label)
                .font(.caption)
                .fontWeight(.bold)
                .foregroundStyle(.black)
        }
        .position(position)
        .gesture(
            DragGesture()
                .onChanged { value in
                    let nx = min(max(value.location.x / max(size.width, 1), 0.02), 0.98)
                    let ny = min(max(value.location.y / max(size.height, 1), 0.02), 0.98)
                    onUpdate(NormalizedPoint(x: Double(nx), y: Double(ny)))
                }
        )
    }

    private func runPoseAnalysis() {
        isAnalyzing = true
        errorMessage = nil
        progress = 0

        Task {
            do {
                let result = try await poseService.analyzeVideo(
                    url: videoURL,
                    startSeconds: startSeconds,
                    endSeconds: endSeconds,
                    facing: facing
                ) { p in
                    Task { @MainActor in
                        self.progress = p
                    }
                }
                await MainActor.run {
                    self.analyzedFrames = result.frames
                    self.isAnalyzing = false
                    self.goToKeypointEditor = true
                }
            } catch {
                await MainActor.run {
                    self.isAnalyzing = false
                    self.errorMessage = error.localizedDescription
                }
            }
        }
    }
}
