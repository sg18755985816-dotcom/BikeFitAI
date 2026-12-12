import Foundation

enum FittingRuleEngine {
    static let maxSingleStepMM: Double = 10.0
    static let phasedAdaptationThresholdMM: Double = 20.0

    static let standardDisclaimer = "免责声明：本报告基于 2D 侧视视频与通用运动人体工学范围估算，仅供日常调车参考，不构成医疗诊断或康复处方。如存在持续性关节锐痛、麻木或既往伤病，请及时咨询专业物理治疗师或线下动态 Fitting 技师。"

    static func evaluate(
        report: BiomechanicsReport,
        goal: RidingGoal,
        painPoints: [PainPoint]
    ) -> FittingPlan {
        var assessments: [MetricAssessment] = []
        var actions: [AdjustmentAction] = []
        var painNotes: [String] = []

        func classify(_ val: Double, target: ClosedRange<Double>, margin: Double) -> MetricStatus {
            if target.contains(val) { return .optimal }
            if val >= target.lowerBound - margin && val <= target.upperBound + margin {
                return .warning
            }
            return .alert
        }

        func fmtRange(_ r: ClosedRange<Double>, unit: String = "°") -> String {
            "\(Int(r.lowerBound))–\(Int(r.upperBound))\(unit)"
        }

        // 9 Core Biomechanics Assessments
        let kneeExtStatus = classify(report.maxKneeExtensionDeg, target: goal.kneeExtensionTarget, margin: 4)
        assessments.append(MetricAssessment(
            name: "膝关节最大伸展角 (下死点)",
            valueText: String(format: "%.1f°", report.maxKneeExtensionDeg),
            numericValue: report.maxKneeExtensionDeg,
            targetRangeText: fmtRange(goal.kneeExtensionTarget),
            status: kneeExtStatus,
            note: report.maxKneeExtensionDeg > goal.kneeExtensionTarget.upperBound ? "下死点腿部偏直，座垫可能偏高" :
                  (report.maxKneeExtensionDeg < goal.kneeExtensionTarget.lowerBound ? "下死点膝盖折叠偏大，座垫可能偏低" : "发力行程与保护性良好")
        ))

        let kneeFlexStatus = classify(report.minKneeFlexionDeg, target: goal.kneeFlexionTarget, margin: 5)
        assessments.append(MetricAssessment(
            name: "膝关节最小屈曲角 (上死点)",
            valueText: String(format: "%.1f°", report.minKneeFlexionDeg),
            numericValue: report.minKneeFlexionDeg,
            targetRangeText: fmtRange(goal.kneeFlexionTarget),
            status: kneeFlexStatus,
            note: report.minKneeFlexionDeg < goal.kneeFlexionTarget.lowerBound ? "上死点过挤，髌骨压力增大" : "上死点通过顺畅"
        ))

        let hipMinStatus = classify(report.minHipAngleDeg, target: goal.hipMinTarget, margin: 4)
        assessments.append(MetricAssessment(
            name: "髋关节闭角 (上死点)",
            valueText: String(format: "%.1f°", report.minHipAngleDeg),
            numericValue: report.minHipAngleDeg,
            targetRangeText: fmtRange(goal.hipMinTarget),
            status: hipMinStatus,
            note: report.minHipAngleDeg < goal.hipMinTarget.lowerBound ? "髋部挤压明显，可能受限呼吸或引发腰酸" : "髋部活动空间充足"
        ))

        let hipMaxStatus = classify(report.maxHipAngleDeg, target: 92...118, margin: 6)
        assessments.append(MetricAssessment(
            name: "髋关节开角 (下死点)",
            valueText: String(format: "%.1f°", report.maxHipAngleDeg),
            numericValue: report.maxHipAngleDeg,
            targetRangeText: "92–118°",
            status: hipMaxStatus,
            note: "反映下踩周期的髋部伸展幅度"
        ))

        let torsoStatus = classify(report.torsoAngleDeg, target: goal.torsoAngleTarget, margin: 5)
        assessments.append(MetricAssessment(
            name: "躯干俯仰角",
            valueText: String(format: "%.1f°", report.torsoAngleDeg),
            numericValue: report.torsoAngleDeg,
            targetRangeText: fmtRange(goal.torsoAngleTarget),
            status: torsoStatus,
            note: report.torsoAngleDeg < goal.torsoAngleTarget.lowerBound ? "上身过于低趴，核心与颈部负担偏重" :
                  (report.torsoAngleDeg > goal.torsoAngleTarget.upperBound ? "骑姿偏直立，风阻相对较大" : "与目标骑行姿态匹配")
        ))

        let shoulderStatus = classify(report.shoulderAngleDeg, target: goal.shoulderAngleTarget, margin: 6)
        assessments.append(MetricAssessment(
            name: "肩关节夹角",
            valueText: String(format: "%.1f°", report.shoulderAngleDeg),
            numericValue: report.shoulderAngleDeg,
            targetRangeText: fmtRange(goal.shoulderAngleTarget),
            status: shoulderStatus,
            note: report.shoulderAngleDeg > goal.shoulderAngleTarget.upperBound ? "手臂前伸过度，易引发手麻肩酸" :
                  (report.shoulderAngleDeg < goal.shoulderAngleTarget.lowerBound ? "把组空间偏局促" : "上肢支撑角度自然")
        ))

        let elbowStatus = classify(report.elbowAngleDeg, target: goal.elbowAngleTarget, margin: 8)
        assessments.append(MetricAssessment(
            name: "肘关节屈曲角",
            valueText: String(format: "%.1f°", report.elbowAngleDeg),
            numericValue: report.elbowAngleDeg,
            targetRangeText: fmtRange(goal.elbowAngleTarget),
            status: elbowStatus,
            note: report.elbowAngleDeg > goal.elbowAngleTarget.upperBound ? "手臂接近锁死，路面震动直传肩颈" : "手肘微屈吸震良好"
        ))

        let ankleStatus = classify(report.ankleBDCAngleDeg, target: goal.ankleAngleTarget, margin: 6)
        assessments.append(MetricAssessment(
            name: "踝关节角 (下死点)",
            valueText: String(format: "%.1f°", report.ankleBDCAngleDeg),
            numericValue: report.ankleBDCAngleDeg,
            targetRangeText: fmtRange(goal.ankleAngleTarget),
            status: ankleStatus,
            note: String(format: "整圈踝部摆动幅度 %.1f°", report.ankleRangeDeg)
        ))

        let kopsStatus = classify(report.kopsOffsetMM, target: goal.kopsTargetMM, margin: 12)
        assessments.append(MetricAssessment(
            name: "膝盖-踏板轴偏差 (KOPS)",
            valueText: String(format: "%+.0f mm", report.kopsOffsetMM),
            numericValue: report.kopsOffsetMM,
            targetRangeText: fmtRange(goal.kopsTargetMM, unit: " mm"),
            status: kopsStatus,
            note: report.kopsOffsetMM > goal.kopsTargetMM.upperBound ? "3点钟膝盖明显超过踏板轴线（偏前）" :
                  (report.kopsOffsetMM < goal.kopsTargetMM.lowerBound ? "3点钟膝盖落后于踏板轴线（偏后）" : "前后重心分布均衡")
        ))

        // -----------------------------------------------------------------
        // Deterministic Decision Tree: 1. Foot/Cleat -> 2. Saddle -> 3. Cockpit
        // -----------------------------------------------------------------
        var hasSaddleAdjustment = false
        var hasCockpitAdjustment = false

        // [Priority 1] Foot / Cleat
        if report.ankleBDCAngleDeg > goal.ankleAngleTarget.upperBound || report.ankleRangeDeg > 22 {
            let excess = max(report.ankleBDCAngleDeg - goal.ankleAngleTarget.upperBound, report.ankleRangeDeg - 20)
            let estTotal = min(15.0, max(3.0, excess * 0.6))
            let step = min(maxSingleStepMM, estTotal)
            actions.append(AdjustmentAction(
                category: .footCleat,
                title: "锁片微调后移（减轻踮脚代偿）",
                recommendedStepMM: step.rounded(),
                totalEstimatedMM: estTotal.rounded(),
                directionText: String(format: "向鞋跟方向后移 %.0f mm", step.rounded()),
                reason: String(format: "下死点踝角达 %.1f°（摆动 %.1f°），存在踮脚够踏板或小腿代偿倾向，优先稳定足底支点。", report.ankleBDCAngleDeg, report.ankleRangeDeg),
                requiresPhasedAdaptation: estTotal > phasedAdaptationThresholdMM
            ))
        }

        // [Priority 2] Saddle Height
        let kneeMid = (goal.kneeExtensionTarget.lowerBound + goal.kneeExtensionTarget.upperBound) / 2.0
        if report.maxKneeExtensionDeg > goal.kneeExtensionTarget.upperBound {
            let degOver = report.maxKneeExtensionDeg - kneeMid
            let estTotal = max(4.0, degOver * 2.5) // ~2.5mm saddle height per 1 deg knee extension
            let step = min(maxSingleStepMM, estTotal)
            hasSaddleAdjustment = true
            var reason = String(format: "下死点膝角 %.1f° 高于推荐区间上限，腿部过度伸直易导致骨盆晃动与腘绳肌拉伤。", report.maxKneeExtensionDeg)
            if painPoints.contains(.posteriorKnee) {
                reason += "（已交叉验证：与您勾选的「膝盖后侧痛」高度吻合）"
                painNotes.append("「膝盖后侧痛」与下死点膝角偏大直接相关，优先降低座垫高度。")
            }
            if painPoints.contains(.saddleSore) {
                painNotes.append("「会阴/坐骨压痛」常由座垫过高引发骨盆左右代偿摩擦，降座高后将显著改善。")
            }
            actions.append(AdjustmentAction(
                category: .saddle,
                title: "降低座垫高度",
                recommendedStepMM: step.rounded(),
                totalEstimatedMM: estTotal.rounded(),
                directionText: String(format: "本次下调 %.0f mm（预计总需 %.0f mm）", step.rounded(), estTotal.rounded()),
                reason: reason,
                requiresPhasedAdaptation: estTotal > phasedAdaptationThresholdMM
            ))
        } else if report.maxKneeExtensionDeg < goal.kneeExtensionTarget.lowerBound {
            let degUnder = kneeMid - report.maxKneeExtensionDeg
            let estTotal = max(4.0, degUnder * 2.5)
            let step = min(maxSingleStepMM, estTotal)
            hasSaddleAdjustment = true
            var reason = String(format: "下死点膝角仅 %.1f°，踩踏行程受限且髌股关节承受额外剪切力。", report.maxKneeExtensionDeg)
            if painPoints.contains(.anteriorKnee) {
                reason += "（已交叉验证：与您勾选的「膝盖前侧痛」高度吻合）"
                painNotes.append("「膝盖前侧痛」与座垫偏低导致的膝盖过度屈曲强相关，建议优先抬高座垫。")
            }
            actions.append(AdjustmentAction(
                category: .saddle,
                title: "升高座垫高度",
                recommendedStepMM: step.rounded(),
                totalEstimatedMM: estTotal.rounded(),
                directionText: String(format: "本次上调 %.0f mm（预计总需 %.0f mm）", step.rounded(), estTotal.rounded()),
                reason: reason,
                requiresPhasedAdaptation: estTotal > phasedAdaptationThresholdMM
            ))
        }

        // [Priority 2] Saddle Fore-Aft (KOPS)
        if report.kopsOffsetMM > goal.kopsTargetMM.upperBound {
            let estTotal = report.kopsOffsetMM - goal.kopsTargetMM.upperBound
            let step = min(maxSingleStepMM, max(4.0, estTotal))
            hasSaddleAdjustment = true
            var reason = String(format: "3点钟膝盖超前踏板轴 %.0f mm，重心偏前会加重膝前与手掌负担。", report.kopsOffsetMM)
            if painPoints.contains(.anteriorKnee) || painPoints.contains(.handNumbness) {
                reason += "（与您的膝前痛/手掌压迫症状吻合）"
            }
            actions.append(AdjustmentAction(
                category: .saddle,
                title: "座垫向后微调",
                recommendedStepMM: step.rounded(),
                totalEstimatedMM: max(step, estTotal).rounded(),
                directionText: String(format: "本次后移 %.0f mm（预计总需 %.0f mm）", step.rounded(), max(step, estTotal).rounded()),
                reason: reason,
                requiresPhasedAdaptation: estTotal > phasedAdaptationThresholdMM
            ))
        } else if report.kopsOffsetMM < goal.kopsTargetMM.lowerBound {
            let estTotal = goal.kopsTargetMM.lowerBound - report.kopsOffsetMM
            let step = min(maxSingleStepMM, max(4.0, estTotal))
            hasSaddleAdjustment = true
            actions.append(AdjustmentAction(
                category: .saddle,
                title: "座垫向前微调",
                recommendedStepMM: step.rounded(),
                totalEstimatedMM: max(step, estTotal).rounded(),
                directionText: String(format: "本次前移 %.0f mm（预计总需 %.0f mm）", step.rounded(), max(step, estTotal).rounded()),
                reason: String(format: "3点钟膝盖落后踏板轴 %.0f mm，适当前移有助于打开髋角并提升高踏频发力效率。", abs(report.kopsOffsetMM)),
                requiresPhasedAdaptation: estTotal > phasedAdaptationThresholdMM
            ))
        }

        // [Priority 3] Cockpit (Reach & Drop)
        if report.shoulderAngleDeg > goal.shoulderAngleTarget.upperBound || report.elbowAngleDeg > goal.elbowAngleTarget.upperBound {
            let shoulderOver = max(0, report.shoulderAngleDeg - goal.shoulderAngleTarget.upperBound)
            let estTotal = max(10.0, shoulderOver * 2.2)
            let step = min(maxSingleStepMM, estTotal)
            hasCockpitAdjustment = true
            var reason = String(format: "肩角 %.1f° / 肘角 %.1f°，上肢伸展偏紧或接近锁死。", report.shoulderAngleDeg, report.elbowAngleDeg)
            if painPoints.contains(.neckShoulder) || painPoints.contains(.handNumbness) {
                reason += "（已交叉验证：与颈肩僵硬/手掌发麻直接相关）"
                painNotes.append("「颈肩僵硬 / 手掌发麻」与把立过长或手肘锁死密切相关，缩短前伸距离可显著减压。")
            }
            actions.append(AdjustmentAction(
                category: .cockpit,
                title: "缩短把立长度（减少前伸 Reach）",
                recommendedStepMM: step.rounded(),
                totalEstimatedMM: estTotal.rounded(),
                directionText: String(format: "本次缩短 %.0f mm（预计总需 %.0f mm）", step.rounded(), estTotal.rounded()),
                reason: reason,
                requiresPhasedAdaptation: estTotal > phasedAdaptationThresholdMM
            ))
        }

        if report.torsoAngleDeg < goal.torsoAngleTarget.lowerBound || report.minHipAngleDeg < goal.hipMinTarget.lowerBound {
            let torsoDeficit = max(0, goal.torsoAngleTarget.lowerBound - report.torsoAngleDeg)
            let hipDeficit = max(0, goal.hipMinTarget.lowerBound - report.minHipAngleDeg)
            let estTotal = max(8.0, max(torsoDeficit, hipDeficit) * 2.5)
            let step = min(maxSingleStepMM, estTotal)
            hasCockpitAdjustment = true
            var reason = String(format: "躯干角 %.1f° / 上死点髋角 %.1f° 偏低，增加碗组垫圈或改用正角度把立可释放腰髋空间。", report.torsoAngleDeg, report.minHipAngleDeg)
            if painPoints.contains(.lowerBack) {
                reason += "（已交叉验证：与下背腰部酸痛高度相关）"
                painNotes.append("「下背腰部酸痛」提示当前落差偏大或髋部折叠过深，抬高车把高度是首要缓解手段。")
            }
            actions.append(AdjustmentAction(
                category: .cockpit,
                title: "抬高车把高度（减小高低落差）",
                recommendedStepMM: step.rounded(),
                totalEstimatedMM: estTotal.rounded(),
                directionText: String(format: "本次垫高 %.0f mm（预计总需 %.0f mm）", step.rounded(), estTotal.rounded()),
                reason: reason,
                requiresPhasedAdaptation: estTotal > phasedAdaptationThresholdMM
            ))
        }

        // Sort strictly by priority: Foot -> Saddle -> Cockpit
        actions.sort { $0.category < $1.category }

        // Conflict Resolution Banner
        let conflictBanner: String? = (hasSaddleAdjustment && hasCockpitAdjustment)
            ? "座垫与把组联动提示：您同时存在「座垫」与「把组」调整项。移动座垫会直接改变有效前伸（Reach）与落差，请先仅执行优先级 2 的座垫调整，骑行适应 1–2 次后重新拍摄复测，再决定是否更换把立或增减垫圈。"
            : nil

        // Overall score calculation
        let penalty = assessments.reduce(0) { acc, item in
            switch item.status {
            case .optimal: return acc
            case .warning: return acc + 6
            case .alert: return acc + 14
            }
        }
        let score = max(45, 100 - penalty)

        return FittingPlan(
            overallScore: score,
            goal: goal,
            assessments: assessments,
            actions: actions,
            conflictBanner: conflictBanner,
            painCrossValidationNotes: painNotes,
            disclaimer: standardDisclaimer
        )
    }
}
