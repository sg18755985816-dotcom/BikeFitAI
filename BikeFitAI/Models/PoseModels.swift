import Foundation
import CoreGraphics

enum JointKey: String, CaseIterable, Codable, Identifiable {
    case ear = "耳/头部"
    case shoulder = "肩关节"
    case elbow = "肘关节"
    case wrist = "腕关节"
    case hip = "髋关节"
    case knee = "膝关节"
    case ankle = "踝关节"
    case foot = "前脚掌/跖骨"
    case pedal = "踏板轴心"

    var id: String { rawValue }
}

struct NormalizedPoint: Codable, Hashable {
    var x: Double
    var y: Double
    var confidence: Double

    init(x: Double, y: Double, confidence: Double = 1.0) {
        self.x = x
        self.y = y
        self.confidence = confidence
    }

    var cgPoint: CGPoint {
        CGPoint(x: x, y: y)
    }

    static func + (lhs: NormalizedPoint, rhs: CGSize) -> NormalizedPoint {
        NormalizedPoint(
            x: min(max(lhs.x + Double(rhs.width), 0), 1),
            y: min(max(lhs.y + Double(rhs.height), 0), 1),
            confidence: lhs.confidence
        )
    }
}

struct PoseFrame: Codable, Identifiable, Hashable {
    var id: Int { frameIndex }
    var frameIndex: Int
    var timestamp: Double
    var crankAngleDeg: Double
    var joints: [String: NormalizedPoint]

    func point(for key: JointKey) -> NormalizedPoint? {
        joints[key.rawValue]
    }

    mutating func setPoint(_ point: NormalizedPoint, for key: JointKey) {
        joints[key.rawValue] = point
    }

    func applyingOffsets(_ offsets: [String: CGSize]) -> PoseFrame {
        var copy = self
        for (rawKey, delta) in offsets {
            if let existing = copy.joints[rawKey] {
                copy.joints[rawKey] = existing + delta
            }
        }
        return copy
    }
}

struct CalibrationConfig: Codable, Hashable {
    var pointA: NormalizedPoint
    var pointB: NormalizedPoint
    var referenceLengthMM: Double
    var aspectRatio: Double
    var facing: FacingDirection

    init(
        pointA: NormalizedPoint = NormalizedPoint(x: 0.22, y: 0.72),
        pointB: NormalizedPoint = NormalizedPoint(x: 0.45, y: 0.72),
        referenceLengthMM: Double = 622,
        aspectRatio: Double = 16.0 / 9.0,
        facing: FacingDirection = .right
    ) {
        self.pointA = pointA
        self.pointB = pointB
        self.referenceLengthMM = referenceLengthMM
        self.aspectRatio = aspectRatio
        self.facing = facing
    }

    var mmPerCorrectedUnit: Double {
        let dx = (pointB.x - pointA.x) * aspectRatio
        let dy = pointB.y - pointA.y
        let dist = hypot(dx, dy)
        guard dist > 0.0001 else { return 1800.0 }
        return referenceLengthMM / dist
    }
}

struct PedalCurvePoint: Codable, Identifiable, Hashable {
    var id: Int { Int(crankAngleDeg.rounded()) }
    var crankAngleDeg: Double
    var kneeAngleDeg: Double
    var hipAngleDeg: Double
    var ankleAngleDeg: Double
}

struct BiomechanicsReport: Codable, Hashable {
    var analyzedCycles: Int
    var cadenceRPM: Double
    var maxKneeExtensionDeg: Double
    var minKneeFlexionDeg: Double
    var minHipAngleDeg: Double
    var maxHipAngleDeg: Double
    var torsoAngleDeg: Double
    var shoulderAngleDeg: Double
    var elbowAngleDeg: Double
    var ankleBDCAngleDeg: Double
    var ankleRangeDeg: Double
    var kopsOffsetMM: Double

    var bdcFrameIndex: Int
    var tdcFrameIndex: Int
    var threeOClockFrameIndex: Int

    var pedalCurve: [PedalCurvePoint]
}

struct MetricAssessment: Codable, Identifiable, Hashable {
    var id: String { name }
    var name: String
    var valueText: String
    var numericValue: Double
    var targetRangeText: String
    var status: MetricStatus
    var note: String
}

struct AdjustmentAction: Codable, Identifiable, Hashable {
    var id: UUID = UUID()
    var category: AdjustmentCategory
    var title: String
    var recommendedStepMM: Double
    var totalEstimatedMM: Double
    var directionText: String
    var reason: String
    var requiresPhasedAdaptation: Bool
}

struct FittingPlan: Codable, Hashable {
    var overallScore: Int
    var goal: RidingGoal
    var assessments: [MetricAssessment]
    var actions: [AdjustmentAction]
    var conflictBanner: String?
    var painCrossValidationNotes: [String]
    var disclaimer: String
}
