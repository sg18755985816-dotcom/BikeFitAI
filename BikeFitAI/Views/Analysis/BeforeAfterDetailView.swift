import SwiftUI

struct BeforeAfterDetailView: View {
    let beforeSession: FitSession
    let afterSession: FitSession

    @State private var selectedPhase = 0

    private func frameFor(_ session: FitSession) -> PoseFrame? {
        guard !session.frames.isEmpty, let rep = session.report else { return session.frames.first }
        let idx: Int
        switch selectedPhase {
        case 0: idx = rep.bdcFrameIndex
        case 1: idx = rep.tdcFrameIndex
        default: idx = rep.threeOClockFrameIndex
        }
        return session.frames[min(max(idx, 0), session.frames.count - 1)]
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                Picker("对比相位", selection: $selectedPhase) {
                    Text("下死点 (BDC)").tag(0)
                    Text("上死点 (TDC)").tag(1)
                    Text("3点钟 (KOPS)").tag(2)
                }
                .pickerStyle(.segmented)

                VStack(alignment: .leading, spacing: 8) {
                    Text("双骨骼叠加对比")
                        .font(.headline)

                    ZStack {
                        RoundedRectangle(cornerRadius: 14)
                            .fill(Color.black.opacity(0.92))
                            .aspectRatio(16.0 / 9.0, contentMode: .fit)

                        GeometryReader { geo in
                            if let bFrame = frameFor(beforeSession) {
                                SkeletonLinesView(frame: bFrame, size: geo.size, color: .orange, opacity: 0.85)
                            }
                            if let aFrame = frameFor(afterSession) {
                                SkeletonLinesView(frame: aFrame, size: geo.size, color: .green, opacity: 0.95)
                            }
                        }
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 14))

                    HStack(spacing: 16) {
                        HStack(spacing: 6) {
                            Circle().fill(.orange).frame(width: 10, height: 10)
                            Text("Before：\(beforeSession.title)")
                                .font(.caption)
                                .lineLimit(1)
                        }
                        HStack(spacing: 6) {
                            Circle().fill(.green).frame(width: 10, height: 10)
                            Text("After：\(afterSession.title)")
                                .font(.caption)
                                .lineLimit(1)
                        }
                    }
                }
                .padding()
                .background(Color(.secondarySystemGroupedBackground))
                .clipShape(RoundedRectangle(cornerRadius: 16))

                if let bRep = beforeSession.report, let aRep = afterSession.report {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("核心指标变化明细")
                            .font(.headline)

                        deltaRow("膝关节最大伸展角", bRep.maxKneeExtensionDeg, aRep.maxKneeExtensionDeg, unit: "°")
                        deltaRow("膝关节最小屈曲角", bRep.minKneeFlexionDeg, aRep.minKneeFlexionDeg, unit: "°")
                        deltaRow("髋关节闭角 (上死点)", bRep.minHipAngleDeg, aRep.minHipAngleDeg, unit: "°")
                        deltaRow("躯干俯仰角", bRep.torsoAngleDeg, aRep.torsoAngleDeg, unit: "°")
                        deltaRow("肩关节夹角", bRep.shoulderAngleDeg, aRep.shoulderAngleDeg, unit: "°")
                        deltaRow("肘关节屈曲角", bRep.elbowAngleDeg, aRep.elbowAngleDeg, unit: "°")
                        deltaRow("踝关节角 (下死点)", bRep.ankleBDCAngleDeg, aRep.ankleBDCAngleDeg, unit: "°")
                        deltaRow("KOPS 水平偏差", bRep.kopsOffsetMM, aRep.kopsOffsetMM, unit: " mm")
                    }
                    .padding()
                    .background(Color(.secondarySystemGroupedBackground))
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                }
            }
            .padding()
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("Before / After 复测对比")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func deltaRow(_ title: String, _ beforeVal: Double, _ afterVal: Double, unit: String) -> some View {
        let delta = afterVal - beforeVal
        return HStack {
            Text(title)
                .font(.caption)
                .foregroundStyle(.primary)
            Spacer()
            Text(String(format: "%.1f → %.1f%@", beforeVal, afterVal, unit))
                .font(.caption)
                .monospacedDigit()
            Text(String(format: "(%+.1f)", delta))
                .font(.caption)
                .fontWeight(.semibold)
                .monospacedDigit()
                .foregroundStyle(abs(delta) < 1.0 ? Color.secondary : Color.blue)
                .frame(width: 58, alignment: .trailing)
        }
        .padding(.vertical, 4)
    }
}
