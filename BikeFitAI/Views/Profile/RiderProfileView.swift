import SwiftUI
import SwiftData

struct RiderProfileView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var profiles: [RiderProfile]
    @Query(sort: \Bike.createdAt, order: .reverse) private var bikes: [Bike]

    var body: some View {
        NavigationStack {
            List {
                if let profile = profiles.first {
                    riderDataSection(profile)
                    goalSection(profile)
                    painPointsSection(profile)
                }

                Section {
                    NavigationLink {
                        BikeGarageView()
                    } label: {
                        HStack {
                            Label("多车车库管理", systemImage: "bicycle")
                            Spacer()
                            Text("\(bikes.count) 辆车")
                                .foregroundStyle(.secondary)
                        }
                    }
                } header: {
                    Text("我的车辆")
                }
            }
            .navigationTitle("骑手档案与车库")
            .onAppear {
                SampleDataSeeder.seedIfNeeded(context: modelContext)
            }
        }
    }

    private func riderDataSection(_ profile: RiderProfile) -> some View {
        Section("生理数据与体能自评") {
            HStack {
                Text("昵称")
                Spacer()
                TextField("骑手名称", text: Binding(
                    get: { profile.name },
                    set: { profile.name = $0 }
                ))
                .multilineTextAlignment(.trailing)
            }

            Stepper(value: Binding(get: { profile.heightCM }, set: { profile.heightCM = $0 }), in: 140...210, step: 1) {
                HStack {
                    Text("身高")
                    Spacer()
                    Text(String(format: "%.0f cm", profile.heightCM))
                        .foregroundStyle(.secondary)
                }
            }

            Stepper(value: Binding(get: { profile.inseamCM }, set: { profile.inseamCM = $0 }), in: 60...100, step: 0.5) {
                HStack {
                    Text("跨高 (Inseam)")
                    Spacer()
                    Text(String(format: "%.1f cm", profile.inseamCM))
                        .foregroundStyle(.secondary)
                }
            }

            Stepper(value: Binding(get: { profile.armLengthCM }, set: { profile.armLengthCM = $0 }), in: 45...80, step: 1) {
                HStack {
                    Text("臂长")
                    Spacer()
                    Text(String(format: "%.0f cm", profile.armLengthCM))
                        .foregroundStyle(.secondary)
                }
            }

            Picker("柔韧性自评", selection: Binding(get: { profile.flexibilityScore }, set: { profile.flexibilityScore = $0 })) {
                ForEach(1...5, id: \.self) { level in
                    Text("\(level) 分").tag(level)
                }
            }

            Picker("核心力量自评", selection: Binding(get: { profile.coreStrengthScore }, set: { profile.coreStrengthScore = $0 })) {
                ForEach(1...5, id: \.self) { level in
                    Text("\(level) 分").tag(level)
                }
            }

            HStack {
                Text("LeMond 初始参考座高 (0.883×跨高)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
                Text(String(format: "%.0f mm", profile.leMondSaddleHeightMM))
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .foregroundStyle(.blue)
            }
        }
    }

    private func goalSection(_ profile: RiderProfile) -> some View {
        Section("骑行目标模式") {
            Picker("目标模式", selection: Binding(get: { profile.goal }, set: { profile.goal = $0 })) {
                ForEach(RidingGoal.allCases) { g in
                    Text(g.rawValue).tag(g)
                }
            }
            .pickerStyle(.segmented)

            Text(profile.goal.subtitle)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    private func painPointsSection(_ profile: RiderProfile) -> some View {
        Section("骑行痛点勾选（用于调车交叉验证）") {
            ForEach(PainPoint.allCases) { point in
                let selected = profile.painPoints.contains(point)
                Button {
                    profile.togglePainPoint(point)
                } label: {
                    HStack {
                        Image(systemName: point.iconName)
                            .foregroundStyle(selected ? Color.red : Color.secondary)
                            .frame(width: 24)
                        Text(point.rawValue)
                            .foregroundStyle(.primary)
                        Spacer()
                        Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                            .foregroundStyle(selected ? Color.red : Color.secondary)
                    }
                }
            }
        }
    }
}
