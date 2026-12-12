import Foundation
import SwiftUI

enum RidingGoal: String, CaseIterable, Codable, Identifiable {
    case comfortEndurance = "舒适耐力"
    case balancedRace = "综合竞技"
    case aeroAggressive = "气动激进"

    var id: String { rawValue }

    var subtitle: String {
        switch self {
        case .comfortEndurance: return "优先缓解腰颈压力，适合长距离耐力骑行"
        case .balancedRace: return "兼顾踩踏功率输出与中长途舒适度"
        case .aeroAggressive: return "降低迎风面积，追求高速巡航与竞赛效率"
        }
    }

    var kneeExtensionTarget: ClosedRange<Double> {
        switch self {
        case .comfortEndurance: return 138...146
        case .balancedRace: return 140...150
        case .aeroAggressive: return 142...152
        }
    }

    var kneeFlexionTarget: ClosedRange<Double> {
        switch self {
        case .comfortEndurance: return 68...78
        case .balancedRace: return 66...76
        case .aeroAggressive: return 64...74
        }
    }

    var hipMinTarget: ClosedRange<Double> {
        switch self {
        case .comfortEndurance: return 50...72
        case .balancedRace: return 46...68
        case .aeroAggressive: return 42...64
        }
    }

    var torsoAngleTarget: ClosedRange<Double> {
        switch self {
        case .comfortEndurance: return 45...56
        case .balancedRace: return 38...48
        case .aeroAggressive: return 30...42
        }
    }

    var shoulderAngleTarget: ClosedRange<Double> {
        switch self {
        case .comfortEndurance: return 75...90
        case .balancedRace: return 80...95
        case .aeroAggressive: return 82...98
        }
    }

    var elbowAngleTarget: ClosedRange<Double> {
        return 148...168
    }

    var ankleAngleTarget: ClosedRange<Double> {
        return 92...116
    }

    var kopsTargetMM: ClosedRange<Double> {
        switch self {
        case .comfortEndurance: return -15...15
        case .balancedRace: return -10...15
        case .aeroAggressive: return -5...25
        }
    }
}

enum PainPoint: String, CaseIterable, Codable, Identifiable {
    case anteriorKnee = "膝盖前侧痛"
    case posteriorKnee = "膝盖后侧痛"
    case lowerBack = "下背腰部酸痛"
    case neckShoulder = "颈肩僵硬酸痛"
    case handNumbness = "手掌发麻/压迫"
    case saddleSore = "会阴/坐骨压痛"

    var id: String { rawValue }

    var iconName: String {
        switch self {
        case .anteriorKnee, .posteriorKnee: return "figure.walk"
        case .lowerBack: return "figure.core.training"
        case .neckShoulder: return "figure.mind.and.body"
        case .handNumbness: return "hand.raised"
        case .saddleSore: return "exclamationmark.triangle"
        }
    }
}

enum BikeCategory: String, CaseIterable, Codable, Identifiable {
    case road = "公路车"
    case gravel = "砾石车"
    case tt = "铁三/计时车"
    case mtb = "山地车"

    var id: String { rawValue }
}

enum WheelCalibrationPreset: String, CaseIterable, Codable, Identifiable {
    case road700c = "700c 轮圈 (622mm)"
    case wheel650b = "650b 轮圈 (584mm)"
    case crank = "曲柄长度标定"
    case custom = "自定义长度"

    var id: String { rawValue }

    func defaultLengthMM(crankLengthMM: Double) -> Double {
        switch self {
        case .road700c: return 622
        case .wheel650b: return 584
        case .crank: return crankLengthMM
        case .custom: return 500
        }
    }
}

enum FacingDirection: String, CaseIterable, Codable, Identifiable {
    case right = "车头朝右"
    case left = "车头朝左"

    var id: String { rawValue }

    var sign: Double {
        self == .right ? 1.0 : -1.0
    }
}

enum MetricStatus: String, Codable {
    case optimal = "理想"
    case warning = "轻度偏离"
    case alert = "建议调整"

    var color: Color {
        switch self {
        case .optimal: return .green
        case .warning: return .orange
        case .alert: return .red
        }
    }

    var systemImage: String {
        switch self {
        case .optimal: return "checkmark.circle.fill"
        case .warning: return "exclamationmark.circle.fill"
        case .alert: return "xmark.octagon.fill"
        }
    }
}

enum AdjustmentCategory: Int, Codable, CaseIterable, Comparable {
    case footCleat = 1
    case saddle = 2
    case cockpit = 3

    static func < (lhs: AdjustmentCategory, rhs: AdjustmentCategory) -> Bool {
        lhs.rawValue < rhs.rawValue
    }

    var title: String {
        switch self {
        case .footCleat: return "优先级 1 · 脚部与锁片"
        case .saddle: return "优先级 2 · 臀部与座垫"
        case .cockpit: return "优先级 3 · 手部与把组"
        }
    }

    var badgeText: String {
        switch self {
        case .footCleat: return "脚/锁片"
        case .saddle: return "臀/座垫"
        case .cockpit: return "手/把组"
        }
    }
}
