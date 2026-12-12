import Foundation

enum DemoScenario: String, CaseIterable, Identifiable {
    case saddleTooHigh = "案例 1：座垫过高（膝盖后侧痛）"
    case saddleTooLow = "案例 2：座垫偏低（膝盖前侧痛）"
    case reachTooLong = "案例 3：把立过长落差偏大（腰颈酸痛）"
    case idealBalanced = "案例 4：复测理想姿态（综合竞技）"

    var id: String { rawValue }

    var subtitle: String {
        switch self {
        case .saddleTooHigh: return "下死点膝角 ~162°，伴随踮脚代偿与骨盆压力"
        case .saddleTooLow: return "下死点膝角 ~128°，膝盖明显超前踏板轴 (KOPS 偏前)"
        case .reachTooLong: return "躯干偏低趴、手臂接近锁死，肩角偏大伴下背/颈肩不适"
        case .idealBalanced: return "调车后复测样本：9 项生物力学指标均落在理想绿区"
        }
    }

    var goal: RidingGoal {
        switch self {
        case .reachTooLong: return .comfortEndurance
        default: return .balancedRace
        }
    }

    var painPoints: [PainPoint] {
        switch self {
        case .saddleTooHigh: return [.posteriorKnee, .saddleSore]
        case .saddleTooLow: return [.anteriorKnee]
        case .reachTooLong: return [.lowerBack, .neckShoulder, .handNumbness]
        case .idealBalanced: return []
        }
    }
}

enum DemoCycleSimulator {
    /// Generates 6 full pedal cycles at 60fps using 2D analytical inverse kinematics (Law of Cosines).
    static func generate(scenario: DemoScenario) -> (frames: [PoseFrame], calibration: CalibrationConfig) {
        let aspectRatio = 16.0 / 9.0
        let fps = 60.0
        let cadenceRPM = 86.0
        let cycles = 6
        let totalSeconds = Double(cycles) * (60.0 / cadenceRPM)
        let frameCount = Int(totalSeconds * fps)

        let bbX = 0.0
        let bbY = 0.0
        let crankMM = 170.0
        let thighMM = 425.0
        let shinMM = 415.0
        let torsoMM = 475.0
        let upperArmMM = 295.0
        let forearmMM = 270.0
        let footMM = 115.0

        let hipSetbackMM: Double
        let hipHeightMM: Double
        let torsoAngleDeg: Double
        let barReachFromBB: Double
        let barHeightFromBB: Double
        let baseAnkleDeg: Double
        let ankleSwingDeg: Double

        switch scenario {
        case .saddleTooHigh:
            hipSetbackMM = -195
            hipHeightMM = 690
            torsoAngleDeg = 43
            barReachFromBB = 620
            barHeightFromBB = 695
            baseAnkleDeg = 118
            ankleSwingDeg = 22
        case .saddleTooLow:
            hipSetbackMM = -165
            hipHeightMM = 608
            torsoAngleDeg = 45
            barReachFromBB = 635
            barHeightFromBB = 675
            baseAnkleDeg = 102
            ankleSwingDeg = 12
        case .reachTooLong:
            hipSetbackMM = -195
            hipHeightMM = 655
            torsoAngleDeg = 34
            barReachFromBB = 710
            barHeightFromBB = 620
            baseAnkleDeg = 104
            ankleSwingDeg = 14
        case .idealBalanced:
            hipSetbackMM = -182
            hipHeightMM = 652
            torsoAngleDeg = 43
            barReachFromBB = 635
            barHeightFromBB = 695
            baseAnkleDeg = 104
            ankleSwingDeg = 12
        }

        let mmPerUnit = 1850.0
        let originNormX = 0.48
        let originNormY = 0.76

        func toNorm(_ wx: Double, _ wy: Double) -> NormalizedPoint {
            let cx = wx / mmPerUnit
            let cy = -wy / mmPerUnit
            return NormalizedPoint(
                x: originNormX + cx / aspectRatio,
                y: originNormY + cy,
                confidence: 0.98
            )
        }

        let calibration = CalibrationConfig(
            pointA: toNorm(-450, 0),
            pointB: toNorm(-450 + 622, 0),
            referenceLengthMM: 622,
            aspectRatio: aspectRatio,
            facing: .right
        )

        var frames: [PoseFrame] = []
        frames.reserveCapacity(frameCount)

        for i in 0..<frameCount {
            let t = Double(i) / fps
            let angleDeg = (t * cadenceRPM / 60.0 * 360.0).truncatingRemainder(dividingBy: 360.0)
            let rad = angleDeg * .pi / 180.0

            let pedalX = bbX + crankMM * sin(rad)
            let pedalY = bbY + crankMM * cos(rad)

            let anklePitch = (10.0 + 4.0 * sin(rad - .pi / 2)) * .pi / 180.0
            let ankleX = pedalX - footMM * cos(anklePitch)
            let ankleY = pedalY + footMM * sin(anklePitch)

            let hipRock = (scenario == .saddleTooHigh ? 5.0 : 1.0) * cos(2 * rad)
            let hipX = hipSetbackMM
            let hipY = hipHeightMM + hipRock

            let dx = ankleX - hipX
            let dy = ankleY - hipY
            let rawDist = hypot(dx, dy)
            let maxReach = (thighMM + shinMM) * 0.992
            let minReach = abs(thighMM - shinMM) + 10.0
            let dist = min(max(rawDist, minReach), maxReach)

            let baseAngle = atan2(dy, dx)
            let cosAlpha = max(-1.0, min(1.0, (thighMM * thighMM + dist * dist - shinMM * shinMM) / (2 * thighMM * dist)))
            let kneeAngleWorld = baseAngle + acos(cosAlpha)
            let kneeX = hipX + thighMM * cos(kneeAngleWorld)
            let kneeY = hipY + thighMM * sin(kneeAngleWorld)

            let shinToKneeAng = atan2(kneeY - ankleY, kneeX - ankleX)
            let targetAnkleRad = (baseAnkleDeg + (ankleSwingDeg / 2.0) * sin(rad - .pi / 2)) * .pi / 180.0
            let footAng = shinToKneeAng - targetAnkleRad
            let footX = ankleX + footMM * cos(footAng)
            let footY = ankleY + footMM * sin(footAng)

            let torsoRad = torsoAngleDeg * .pi / 180.0
            let shoulderX = hipX + torsoMM * cos(torsoRad)
            let shoulderY = hipY + torsoMM * sin(torsoRad)

            let earX = shoulderX + 125 * cos(torsoRad + 0.15)
            let earY = shoulderY + 125 * sin(torsoRad + 0.15)

            let wristX = barReachFromBB
            let wristY = barHeightFromBB

            let adx = wristX - shoulderX
            let ady = wristY - shoulderY
            let armDist = min(max(hypot(adx, ady), 80.0), (upperArmMM + forearmMM) * 0.998)
            let armBase = atan2(ady, adx)
            let cosArm = max(-1.0, min(1.0, (upperArmMM * upperArmMM + armDist * armDist - forearmMM * forearmMM) / (2 * upperArmMM * armDist)))
            let elbowWorld = armBase - acos(cosArm)
            let elbowX = shoulderX + upperArmMM * cos(elbowWorld)
            let elbowY = shoulderY + upperArmMM * sin(elbowWorld)

            let joints: [String: NormalizedPoint] = [
                JointKey.ear.rawValue: toNorm(earX, earY),
                JointKey.shoulder.rawValue: toNorm(shoulderX, shoulderY),
                JointKey.elbow.rawValue: toNorm(elbowX, elbowY),
                JointKey.wrist.rawValue: toNorm(wristX, wristY),
                JointKey.hip.rawValue: toNorm(hipX, hipY),
                JointKey.knee.rawValue: toNorm(kneeX, kneeY),
                JointKey.ankle.rawValue: toNorm(ankleX, ankleY),
                JointKey.foot.rawValue: toNorm(footX, footY),
                JointKey.pedal.rawValue: toNorm(pedalX, pedalY)
            ]

            frames.append(PoseFrame(
                frameIndex: i,
                timestamp: t,
                crankAngleDeg: angleDeg,
                joints: joints
            ))
        }

        return (frames, calibration)
    }
}
