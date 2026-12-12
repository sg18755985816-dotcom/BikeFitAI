import Foundation
import SwiftData

@Model
final class RiderProfile {
    var id: UUID
    var name: String
    var heightCM: Double
    var inseamCM: Double
    var armLengthCM: Double
    var flexibilityScore: Int
    var coreStrengthScore: Int
    var goalRaw: String
    var painPointsRaw: [String]
    var updatedAt: Date

    init(
        id: UUID = UUID(),
        name: String = "默认骑手",
        heightCM: Double = 170,
        inseamCM: Double = 78,
        armLengthCM: Double = 58,
        flexibilityScore: Int = 3,
        coreStrengthScore: Int = 3,
        goal: RidingGoal = .balancedRace,
        painPoints: [PainPoint] = []
    ) {
        self.id = id
        self.name = name
        self.heightCM = heightCM
        self.inseamCM = inseamCM
        self.armLengthCM = armLengthCM
        self.flexibilityScore = flexibilityScore
        self.coreStrengthScore = coreStrengthScore
        self.goalRaw = goal.rawValue
        self.painPointsRaw = painPoints.map(\.rawValue)
        self.updatedAt = Date()
    }

    var goal: RidingGoal {
        get { RidingGoal(rawValue: goalRaw) ?? .balancedRace }
        set { goalRaw = newValue.rawValue; updatedAt = Date() }
    }

    var painPoints: [PainPoint] {
        get { painPointsRaw.compactMap { PainPoint(rawValue: $0) } }
        set { painPointsRaw = newValue.map(\.rawValue); updatedAt = Date() }
    }

    var leMondSaddleHeightMM: Double {
        inseamCM * 10.0 * 0.883
    }

    func togglePainPoint(_ point: PainPoint) {
        var current = painPoints
        if let idx = current.firstIndex(of: point) {
            current.remove(at: idx)
        } else {
            current.append(point)
        }
        painPoints = current
    }
}
