import SwiftUI

struct ShootingGuideView: View {
    private let guidelines: [(icon: String, title: String, detail: String)] = [
        ("iphone.landscape", "1. 手机水平且与车身平行", "将手机架在三脚架或稳定支点上，高度与中轴/膝盖齐平（约 80–100cm），借助内置陀螺仪保持水平误差 < 3°。"),
        ("ruler", "2. 拍摄距离 2.5–3.5 米", "使用 1x 主摄，切勿用 0.5x 超广角，避免画面边缘严重桶形畸变导致角度偏差。"),
        ("sun.max", "3. 侧视正 90° 与纯色背景", "骑手与车辆完整入镜，背景尽量简洁、光线均匀，避免强逆光造成剪影遮挡。"),
        ("tshirt", "4. 紧身骑行服与关节可见", "穿贴身骑行服与骑行裤，避免宽松外套遮挡髋部（大转子）、膝盖与踝关节轮廓。"),
        ("timer", "5. 录制 15–20 秒稳定踩踏", "在骑行台上热身至目标功率与常用踏频（80–95 RPM），保持手握变把/上把稳定踩踏，勿频繁抬头看镜头。"),
        ("lock.circle", "6. 录制前锁定对焦与曝光", "在相机界面点击「锁定对焦/曝光」，防止踩踏期间画面呼吸效应影响关节点追踪稳定性。")
    ]

    var body: some View {
        List {
            ForEach(guidelines, id: \.title) { item in
                HStack(alignment: .top, spacing: 12) {
                    Image(systemName: item.icon)
                        .font(.title3)
                        .foregroundStyle(.blue)
                        .frame(width: 28)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(item.title)
                            .font(.subheadline)
                            .fontWeight(.semibold)
                        Text(item.detail)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(.vertical, 4)
            }
        }
        .navigationTitle("6 项拍摄规范引导")
    }
}
