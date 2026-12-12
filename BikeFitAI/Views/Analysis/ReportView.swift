import SwiftUI
import Charts

struct ReportView: View {
    let session: FitSession

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                if let report = session.report, let plan = session.plan {
                    scoreHeaderCard(report: report, plan: plan)

                    if !session.frames.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("慢放骨骼回放与 ±1 帧步进")
                                .font(.headline)
                            SkeletonReplayView(frames: session.frames, calibration: session.calibration)
                        }
                        .padding()
                        .background(Color(.secondarySystemGroupedBackground))
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                    }

                    if let banner = plan.conflictBanner {
                        HStack(alignment: .top, spacing: 10) {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .foregroundStyle(.orange)
                                .font(.title3)
                            VStack(alignment: .leading, spacing: 4) {
                                Text("座垫 / 把立冲突消解提醒")
                                    .font(.subheadline)
                                    .fontWeight(.bold)
                                Text(banner)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .padding()
                        .background(Color.orange.opacity(0.14))
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                    }

                    adjustmentPlanSection(plan: plan)
                    metricsDashboardSection(plan: plan)
                    pedalCurveSection(report: report)
                    disclaimerFooter(plan.disclaimer)
                } else {
                    ContentUnavailableView("报告数据损坏", systemImage: "exclamationmark.triangle")
                }
            }
            .padding()
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle(session.title)
        .navigationBarTitleDisplayMode(.inline)
    }

    private func scoreHeaderCard(report: BiomechanicsReport, plan: FittingPlan) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 6) {
                Text("\(session.bikeName) · \(plan.goal.rawValue)")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Text("分析 \(report.analyzedCycles) 个踩踏周期 · 踏频 \(Int(report.cadenceRPM.rounded())) RPM")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                if !session.painPoints.isEmpty {
                    Text("关联痛点：\(session.painPoints.map(\.rawValue).joined(separator: "、"))")
                        .font(.caption)
                        .foregroundStyle(.red)
                }
            }
            Spacer()
            VStack {
                Text("\(plan.overallScore)")
                    .font(.system(size: 36, weight: .bold))
                    .foregroundStyle(plan.overallScore >= 85 ? .green : (plan.overallScore >= 70 ? .orange : .red))
                Text("综合匹配分")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
        .padding()
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private func adjustmentPlanSection(plan: FittingPlan) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("智能调车方案")
                    .font(.headline)
                Spacer()
                Text("脚/锁片 → 臀/座垫 → 手/把组")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }

            if plan.actions.isEmpty {
                HStack(spacing: 10) {
                    Image(systemName: "checkmark.seal.fill")
                        .foregroundStyle(.green)
                        .font(.title2)
                    Text("当前 9 项核心生物力学指标均处于理想范围内，建议保持现有设定并定期复测。")
                        .font(.subheadline)
                }
                .padding()
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.green.opacity(0.12))
                .clipShape(RoundedRectangle(cornerRadius: 12))
            } else {
                ForEach(plan.actions) { action in
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text(action.category.badgeText)
                                .font(.caption2)
                                .fontWeight(.bold)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(Color.blue.opacity(0.15))
                                .foregroundStyle(.blue)
                                .clipShape(Capsule())

                            Text(action.title)
                                .font(.subheadline)
                                .fontWeight(.bold)

                            Spacer()
                        }

                        Text(action.directionText)
                            .font(.subheadline)
                            .fontWeight(.semibold)
                            .foregroundStyle(.orange)

                        Text(action.reason)
                            .font(.caption)
                            .foregroundStyle(.secondary)

                        if action.requiresPhasedAdaptation {
                            Label("总偏移 > 20mm，请分 2–3 个阶段逐步调整（单次 ≤ 10mm），每次适应 2–3 次骑行后再继续。", systemImage: "clock.arrow.circlepath")
                                .font(.caption2)
                                .foregroundStyle(.red)
                                .padding(8)
                                .background(Color.red.opacity(0.08))
                                .clipShape(RoundedRectangle(cornerRadius: 8))
                        }
                    }
                    .padding()
                    .background(Color(.secondarySystemGroupedBackground))
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                }
            }
        }
    }

    private func metricsDashboardSection(plan: FittingPlan) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("9 项核心关节指标（红/黄/绿仪表盘）")
                .font(.headline)

            ForEach(plan.assessments) { item in
                HStack(alignment: .top, spacing: 10) {
                    Image(systemName: item.status.systemImage)
                        .foregroundStyle(item.status.color)
                        .font(.title3)
                        .padding(.top, 2)

                    VStack(alignment: .leading, spacing: 3) {
                        HStack {
                            Text(item.name)
                                .font(.subheadline)
                                .fontWeight(.semibold)
                            Spacer()
                            Text(item.valueText)
                                .font(.subheadline)
                                .fontWeight(.bold)
                                .foregroundStyle(item.status.color)
                        }
                        HStack {
                            Text("推荐区间：\(item.targetRangeText)")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                            Spacer()
                            Text(item.status.rawValue)
                                .font(.caption2)
                                .foregroundStyle(item.status.color)
                        }
                        Text(item.note)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(12)
                .background(Color(.secondarySystemGroupedBackground))
                .clipShape(RoundedRectangle(cornerRadius: 12))
            }
        }
    }

    private func pedalCurveSection(report: BiomechanicsReport) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("0°–360° 踩踏周期关节角曲线")
                .font(.headline)
            Text("0° = 上死点 (TDC) · 90° = 3点钟发力点 · 180° = 下死点 (BDC)")
                .font(.caption)
                .foregroundStyle(.secondary)

            Chart {
                ForEach(report.pedalCurve) { pt in
                    LineMark(
                        x: .value("曲柄角度", pt.crankAngleDeg),
                        y: .value("角度", pt.kneeAngleDeg),
                        series: .value("关节", "膝角")
                    )
                    .foregroundStyle(.blue)
                    .interpolationMethod(.catmullRom)

                    LineMark(
                        x: .value("曲柄角度", pt.crankAngleDeg),
                        y: .value("角度", pt.hipAngleDeg),
                        series: .value("关节", "髋角")
                    )
                    .foregroundStyle(.green)
                    .interpolationMethod(.catmullRom)

                    LineMark(
                        x: .value("曲柄角度", pt.crankAngleDeg),
                        y: .value("角度", pt.ankleAngleDeg),
                        series: .value("关节", "踝角")
                    )
                    .foregroundStyle(.orange)
                    .interpolationMethod(.catmullRom)
                }
            }
            .chartXScale(domain: 0...360)
            .chartYAxisLabel("内角 (°)")
            .chartXAxisLabel("曲柄角度 (°)")
            .frame(height: 220)

            HStack(spacing: 16) {
                legendDot(color: .blue, text: "膝关节角")
                legendDot(color: .green, text: "髋关节角")
                legendDot(color: .orange, text: "踝关节角")
            }
            .font(.caption)
        }
        .padding()
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private func legendDot(color: Color, text: String) -> some View {
        HStack(spacing: 4) {
            Circle().fill(color).frame(width: 8, height: 8)
            Text(text).foregroundStyle(.secondary)
        }
    }

    private func disclaimerFooter(_ text: String) -> some View {
        Text(text)
            .font(.caption2)
            .foregroundStyle(.secondary)
            .padding()
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color(.secondarySystemGroupedBackground))
            .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}
