import SwiftUI

struct EncyclopediaArticle: Identifiable {
    let id = UUID()
    let title: String
    let category: String
    let summary: String
    let details: String
}

struct FitEncyclopediaView: View {
    private let articles: [EncyclopediaArticle] = [
        EncyclopediaArticle(
            title: "座垫高度与膝盖痛的关系",
            category: "臀/座垫",
            summary: "膝前痛多因座垫偏低，膝后痛多因座垫偏高。",
            details: "当座垫过低时，上死点膝关节屈曲角度过小，髌骨与股骨滑车压力显著增大，典型表现为膝盖前侧（髌骨周缘）酸痛。当座垫过高时，下死点腿部过度伸直，腘绳肌与膝后囊反复牵拉，同时骨盆被迫左右摆动代偿，易引发膝后侧痛与坐骨摩擦。"
        ),
        EncyclopediaArticle(
            title: "为什么必须先调锁片、再调座垫、最后调把组？",
            category: "调车顺序",
            summary: "脚是唯一动态发力支点，座垫决定骨盆基准，把组仅作最终承托。",
            details: "若先更换把立再动座垫，座垫每升降 10mm 都会改变有效前伸（Reach）与落差（Drop），导致把立长度反复推翻。严格遵循「脚/锁片 → 臀/座垫 → 手/把组」的确定性顺序，能避免陷入互相牵制的死循环。"
        ),
        EncyclopediaArticle(
            title: "单次调整为何要控制在 10mm 以内？",
            category: "适应原则",
            summary: "肌腱与神经肌肉记忆需要 2–3 次骑行适应新轨迹。",
            details: "即使静态测量或视频分析显示总偏差达到 25mm，一次性大幅调整也容易诱发急性肌腱炎。每次调整不超过 5–10mm，完成 2–3 次中低强度骑行并复测后再进入下一阶段。"
        ),
        EncyclopediaArticle(
            title: "KOPS（膝盖垂直踏板轴）的正确理解",
            category: "座垫前后",
            summary: "KOPS 是重心平衡的起点参考，而非绝对金科玉律。",
            details: "3 点钟曲柄水平时，膝盖骨前缘/胫骨粗隆与踏板轴线的水平相对位置（KOPS）可反映骑手前后重心分布。耐力骑手通常偏中性或略靠后（-10~+10mm）以减轻手掌压力；激进竞技或铁三姿态常允许膝盖适度超前。"
        ),
        EncyclopediaArticle(
            title: "LeMond (0.883) 与 109% 静态座高公式对比",
            category: "初始估算",
            summary: "两种经典公式分别以中轴中心和踏板底部为基准。",
            details: "LeMond 公式：中轴中心至座垫顶面 = 跨高 × 0.883，适用于标准公路锁鞋与 170–172.5mm 曲柄；109% 公式（Hamley & Thomas）：曲柄在最低点时，踏板轴心至座垫顶面 = 跨高 × 1.09，已自动包含曲柄长度影响，对短曲柄（165mm）尤为友好。"
        )
    ]

    var body: some View {
        List(articles) { article in
            DisclosureGroup {
                Text(article.details)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .padding(.vertical, 6)
            } label: {
                VStack(alignment: .leading, spacing: 4) {
                    Text(article.category)
                        .font(.caption2)
                        .fontWeight(.semibold)
                        .foregroundStyle(.blue)
                    Text(article.title)
                        .font(.subheadline)
                        .fontWeight(.semibold)
                    Text(article.summary)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .navigationTitle("骑行调车百科")
    }
}
