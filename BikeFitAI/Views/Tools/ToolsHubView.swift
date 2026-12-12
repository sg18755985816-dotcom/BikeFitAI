import SwiftUI
import SwiftData

struct ToolsHubView: View {
    @Query private var profiles: [RiderProfile]
    @State private var inseamCM: Double = 71.0
    @State private var crankLengthMM: Double = 165.0
    @State private var didSyncProfile = false

    private var leMondMM: Double {
        inseamCM * 10.0 * 0.883
    }

    private var hamleyTotalFromPedalMM: Double {
        inseamCM * 10.0 * 1.09
    }

    private var hamleyFromBBMM: Double {
        hamleyTotalFromPedalMM - crankLengthMM
    }

    var body: some View {
        NavigationStack {
            List {
                Section("静态初始座高估算器（LeMond 0.883 / 109%）") {
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text("光脚跨高 (Inseam)")
                            Spacer()
                            Text(String(format: "%.1f cm", inseamCM))
                                .fontWeight(.semibold)
                                .foregroundStyle(.blue)
                        }
                        Slider(value: $inseamCM, in: 60...98, step: 0.5)
                    }

                    Picker("曲柄长度", selection: $crankLengthMM) {
                        ForEach([160.0, 165.0, 167.5, 170.0, 172.5, 175.0], id: \.self) { val in
                            Text(String(format: "%.1f mm", val)).tag(val)
                        }
                    }

                    resultRow(
                        title: "LeMond 法 (中轴中心 → 座面)",
                        value: String(format: "%.0f mm", leMondMM),
                        hint: "跨高 × 0.883（经典公路车初始基准）"
                    )

                    resultRow(
                        title: "109% 法 (最低点踏板轴 → 座面)",
                        value: String(format: "%.0f mm", hamleyTotalFromPedalMM),
                        hint: String(format: "扣除 %.1fmm 曲柄后，中轴至座面约 %.0f mm", crankLengthMM, hamleyFromBBMM)
                    )
                }

                Section("学习与规范") {
                    NavigationLink {
                        FitEncyclopediaView()
                    } label: {
                        Label("骑行调车百科（痛点与原理速查）", systemImage: "book.fill")
                    }

                    NavigationLink {
                        ShootingGuideView()
                    } label: {
                        Label("6 项侧视拍摄规范检查单", systemImage: "camera.metering.center.weighted")
                    }
                }
            }
            .navigationTitle("实用工具与百科")
            .onAppear {
                if !didSyncProfile, let p = profiles.first {
                    inseamCM = p.inseamCM
                    didSyncProfile = true
                }
            }
        }
    }

    private func resultRow(title: String, value: String, hint: String) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack {
                Text(title)
                    .font(.subheadline)
                Spacer()
                Text(value)
                    .font(.headline)
                    .foregroundStyle(.green)
            }
            Text(hint)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .padding(.vertical, 2)
    }
}
