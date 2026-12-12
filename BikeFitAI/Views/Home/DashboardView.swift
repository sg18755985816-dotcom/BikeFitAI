import SwiftUI
import SwiftData

struct DashboardView: View {
    @Binding var selectedTab: Int
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \FitSession.createdAt, order: .reverse) private var sessions: [FitSession]
    @Query private var profiles: [RiderProfile]
    @Query private var bikes: [Bike]

    @State private var generatedDemoSession: FitSession?

    private var activeProfile: RiderProfile? { profiles.first }
    private var activeBike: Bike? { bikes.first }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    heroCard
                    quickActionsSection
                    demoScenariosSection
                    recentSessionsSection
                }
                .padding()
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("BikeFitAI")
            .navigationDestination(item: $generatedDemoSession) { session in
                ReportView(session: session)
            }
        }
    }

    private var heroCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("端侧 AI 骑行姿态评估")
                        .font(.headline)
                        .foregroundStyle(.white)
                    Text("100% 本地 Vision 推理 · 视频绝不上传云端")
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.85))
                }
                Spacer()
                Image(systemName: "figure.outdoor.cycle")
                    .font(.system(size: 32))
                    .foregroundStyle(.white)
            }

            if let profile = activeProfile {
                HStack(spacing: 12) {
                    statPill(title: "目标模式", value: profile.goal.rawValue)
                    statPill(title: "LeMond 座高", value: String(format: "%.0f mm", profile.leMondSaddleHeightMM))
                    statPill(title: "当前车辆", value: activeBike?.name ?? "未添加")
                }
            }
        }
        .padding()
        .background(
            LinearGradient(
                colors: [Color.blue, Color.indigo],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private func statPill(title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.caption2)
                .foregroundStyle(.white.opacity(0.8))
            Text(value)
                .font(.caption)
                .fontWeight(.semibold)
                .foregroundStyle(.white)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(8)
        .background(.white.opacity(0.16))
        .clipShape(RoundedRectangle(cornerRadius: 10))
    }

    private var quickActionsSection: some View {
        HStack(spacing: 12) {
            Button {
                selectedTab = 1
            } label: {
                VStack(spacing: 8) {
                    Image(systemName: "camera.viewfinder")
                        .font(.title2)
                        .foregroundStyle(.blue)
                    Text("拍摄 / 导入视频")
                        .font(.subheadline)
                        .fontWeight(.semibold)
                    Text("60fps 水平仪引导")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
                .padding()
                .background(Color(.secondarySystemGroupedBackground))
                .clipShape(RoundedRectangle(cornerRadius: 14))
            }
            .buttonStyle(.plain)

            Button {
                selectedTab = 2
            } label: {
                VStack(spacing: 8) {
                    Image(systemName: "arrow.left.arrow.right.square")
                        .font(.title2)
                        .foregroundStyle(.green)
                    Text("Before / After 复测")
                        .font(.subheadline)
                        .fontWeight(.semibold)
                    Text("双骨骼叠加对比")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
                .padding()
                .background(Color(.secondarySystemGroupedBackground))
                .clipShape(RoundedRectangle(cornerRadius: 14))
            }
            .buttonStyle(.plain)
        }
    }

    private var demoScenariosSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("一键内置演示（无需骑行台）")
                    .font(.headline)
                Spacer()
                Text("60fps 逆运动学")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            ForEach(DemoScenario.allCases) { scenario in
                Button {
                    runDemoScenario(scenario)
                } label: {
                    HStack(spacing: 12) {
                        Image(systemName: scenario == .idealBalanced ? "checkmark.seal.fill" : "waveform.path.ecg")
                            .font(.title3)
                            .foregroundStyle(scenario == .idealBalanced ? .green : .orange)
                            .frame(width: 30)

                        VStack(alignment: .leading, spacing: 3) {
                            Text(scenario.rawValue)
                                .font(.subheadline)
                                .fontWeight(.semibold)
                                .foregroundStyle(.primary)
                            Text(scenario.subtitle)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .multilineTextAlignment(.leading)
                        }
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.caption)
                            .foregroundStyle(.tertiary)
                    }
                    .padding(12)
                    .background(Color(.secondarySystemGroupedBackground))
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var recentSessionsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("最近评估记录")
                .font(.headline)

            if sessions.isEmpty {
                ContentUnavailableView("暂无评估记录", systemImage: "figure.outdoor.cycle", description: Text("可先点击上方内置演示体验完整调车闭环。"))
            } else {
                ForEach(sessions.prefix(5)) { session in
                    NavigationLink {
                        ReportView(session: session)
                    } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(session.title)
                                    .font(.subheadline)
                                    .fontWeight(.semibold)
                                    .foregroundStyle(.primary)
                                Text("\(session.bikeName) · \(session.goal.rawValue) · \(session.createdAt.formatted(date: .abbreviated, time: .shortened))")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            if let plan = session.plan {
                                Text("\(plan.overallScore)分")
                                    .font(.headline)
                                    .foregroundStyle(plan.overallScore >= 85 ? .green : (plan.overallScore >= 70 ? .orange : .red))
                            }
                        }
                        .padding(12)
                        .background(Color(.secondarySystemGroupedBackground))
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private func runDemoScenario(_ scenario: DemoScenario) {
        let sim = DemoCycleSimulator.generate(scenario: scenario)
        let report = BiomechanicsCalculator.analyze(frames: sim.frames, calibration: sim.calibration)
        let plan = FittingRuleEngine.evaluate(report: report, goal: scenario.goal, painPoints: scenario.painPoints)
        let session = FitSession(
            title: scenario.rawValue,
            bikeName: activeBike?.name ?? "演示公路车",
            isDemo: true,
            goal: scenario.goal,
            painPoints: scenario.painPoints,
            calibration: sim.calibration,
            frames: sim.frames,
            report: report,
            plan: plan,
            note: scenario.subtitle
        )
        modelContext.insert(session)
        generatedDemoSession = session
    }
}
