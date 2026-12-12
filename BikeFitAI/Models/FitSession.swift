import Foundation
import SwiftData

@Model
final class FitSession {
    var id: UUID
    var title: String
    var bikeName: String
    var createdAt: Date
    var isDemo: Bool
    var goalRaw: String
    var painPointsRaw: [String]
    var calibrationData: Data
    var framesData: Data
    var reportData: Data
    var planData: Data
    var note: String

    init(
        id: UUID = UUID(),
        title: String,
        bikeName: String,
        createdAt: Date = Date(),
        isDemo: Bool = false,
        goal: RidingGoal,
        painPoints: [PainPoint],
        calibration: CalibrationConfig,
        frames: [PoseFrame],
        report: BiomechanicsReport,
        plan: FittingPlan,
        note: String = ""
    ) {
        self.id = id
        self.title = title
        self.bikeName = bikeName
        self.createdAt = createdAt
        self.isDemo = isDemo
        self.goalRaw = goal.rawValue
        self.painPointsRaw = painPoints.map(\.rawValue)
        self.calibrationData = (try? JSONEncoder().encode(calibration)) ?? Data()
        self.framesData = (try? JSONEncoder().encode(frames)) ?? Data()
        self.reportData = (try? JSONEncoder().encode(report)) ?? Data()
        self.planData = (try? JSONEncoder().encode(plan)) ?? Data()
        self.note = note
    }

    var goal: RidingGoal {
        RidingGoal(rawValue: goalRaw) ?? .balancedRace
    }

    var painPoints: [PainPoint] {
        painPointsRaw.compactMap { PainPoint(rawValue: $0) }
    }

    var calibration: CalibrationConfig {
        (try? JSONDecoder().decode(CalibrationConfig.self, from: calibrationData)) ?? CalibrationConfig()
    }

    var frames: [PoseFrame] {
        (try? JSONDecoder().decode([PoseFrame].self, from: framesData)) ?? []
    }

    var report: BiomechanicsReport? {
        try? JSONDecoder().decode(BiomechanicsReport.self, from: reportData)
    }

    var plan: FittingPlan? {
        try? JSONDecoder().decode(FittingPlan.self, from: planData)
    }
}
