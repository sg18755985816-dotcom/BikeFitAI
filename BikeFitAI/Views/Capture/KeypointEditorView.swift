import SwiftUI
import SwiftData

struct KeypointEditorView: View {
    let frames: [PoseFrame]
    let calibration: CalibrationConfig
    let bikeName: String
    let goal: RidingGoal
    let painPoints: [PainPoint]

    @Environment(\.modelContext) private var modelContext
    @State private var selectedKeyframeTab = 0
    @State private var globalOffsets: [String: CGSize] = [:]
    @State private var createdSession: FitSession?

    private var initialReport: BiomechanicsReport {
        BiomechanicsCalculator.analyze(frames: frames, calibration: calibration)
    }

    private var activeFrameIndex: Int {
        guard !frames.isEmpty else { return 0 }
        let rep = initialReport
        switch selectedKeyframeTab {
        case 0: return min(max(rep.bdcFrameIndex, 0), frames.count - 1)
        case 1: return min(max(rep.tdcFrameIndex, 0), frames.count - 1)
        default: return min(max(rep.threeOClockFrameIndex, 0), frames.count - 1)
        }
    }

    private var adjustedActiveFrame: PoseFrame? {
        guard frames.indices.contains(activeFrameIndex) else { return nil }
        return frames[activeFrameIndex].applyingOffsets(globalOffsets)
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                Picker("典型帧切换", selection: $selectedKeyframeTab) {
                    Text("下死点 (BDC)").tag(0)
                    Text("上死点 (TDC)").tag(1)
                    Text("3点钟 (KOPS)").tag(2)
                }
                .pickerStyle(.segmented)

                Text("拖拽任意关节点微调解剖标志位置，偏移量将自动同步应用至全部 \(frames.count) 帧视频。")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)

                if let frame = adjustedActiveFrame {
                    ZStack {
                        RoundedRectangle(cornerRadius: 14)
                            .fill(Color.black.opacity(0.92))
                            .aspectRatio(calibration.aspectRatio, contentMode: .fit)

                        GeometryReader { geo in
                            SkeletonLinesView(frame: frame, size: geo.size, color: .cyan)

                            ForEach(JointKey.allCases) { joint in
                                if let pt = frame.point(for: joint) {
                                    let pos = CGPoint(x: pt.x * geo.size.width, y: pt.y * geo.size.height)
                                    Circle()
                                        .fill(Color.yellow)
                                        .frame(width: 18, height: 18)
                                        .overlay(
                                            Circle().stroke(Color.black, lineWidth: 1.5)
                                        )
                                        .position(pos)
                                        .gesture(
                                            DragGesture()
                                                .onChanged { value in
                                                    guard let orig = frames[activeFrameIndex].point(for: joint) else { return }
                                                    let newNormX = min(max(Double(value.location.x / max(geo.size.width, 1)), 0.01), 0.99)
                                                    let newNormY = min(max(Double(value.location.y / max(geo.size.height, 1)), 0.01), 0.99)
                                                    globalOffsets[joint.rawValue] = CGSize(
                                                        width: newNormX - orig.x,
                                                        height: newNormY - orig.y
                                                    )
                                                }
                                        )
                                }
                            }
                        }
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                }

                HStack(spacing: 12) {
                    Button("重置偏移") {
                        globalOffsets = [:]
                    }
                    .buttonStyle(.bordered)

                    Button {
                        finalizeAndGenerateReport()
                    } label: {
                        Label("确认关键点并生成报告", systemImage: "checkmark.circle.fill")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                }
            }
            .padding()
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("9 关节点微调")
        .navigationDestination(item: $createdSession) { session in
            ReportView(session: session)
        }
    }

    private func finalizeAndGenerateReport() {
        let adjustedFrames = frames.map { $0.applyingOffsets(globalOffsets) }
        let report = BiomechanicsCalculator.analyze(frames: adjustedFrames, calibration: calibration)
        let plan = FittingRuleEngine.evaluate(report: report, goal: goal, painPoints: painPoints)
        let session = FitSession(
            title: "实拍评估 · \(Date().formatted(date: .numeric, time: .shortened))",
            bikeName: bikeName,
            isDemo: false,
            goal: goal,
            painPoints: painPoints,
            calibration: calibration,
            frames: adjustedFrames,
            report: report,
            plan: plan,
            note: "端侧 Vision 分析 + 人工关键点校验"
        )
        modelContext.insert(session)
        createdSession = session
    }
}
