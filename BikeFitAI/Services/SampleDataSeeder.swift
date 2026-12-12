import Foundation
import SwiftData

@MainActor
enum SampleDataSeeder {
    static func seedIfNeeded(context: ModelContext) {
        let profileDescriptor = FetchDescriptor<RiderProfile>()
        let existingProfiles = (try? context.fetch(profileDescriptor)) ?? []
        if existingProfiles.isEmpty {
            let rider = RiderProfile(
                name: "公路车骑手",
                heightCM: 162,
                inseamCM: 71,
                armLengthCM: 54,
                flexibilityScore: 3,
                coreStrengthScore: 3,
                goal: .balancedRace,
                painPoints: [.posteriorKnee]
            )
            context.insert(rider)
        }

        let bikeDescriptor = FetchDescriptor<Bike>()
        let existingBikes = (try? context.fetch(bikeDescriptor)) ?? []
        if existingBikes.isEmpty {
            let roadBike = Bike(
                name: "主力公路车",
                category: .road,
                frameSize: "XS / 47",
                crankLengthMM: 165,
                wheelPreset: .road700c,
                saddleHeightMM: 627,
                saddleSetbackMM: 42,
                stemLengthMM: 85,
                handlebarDropMM: 38
            )
            context.insert(roadBike)
        }

        let sessionDescriptor = FetchDescriptor<FitSession>()
        let existingSessions = (try? context.fetch(sessionDescriptor)) ?? []
        if existingSessions.isEmpty {
            // Seed a Before/After pair so users immediately experience comparison & replay
            let beforeSim = DemoCycleSimulator.generate(scenario: .saddleTooHigh)
            let beforeReport = BiomechanicsCalculator.analyze(frames: beforeSim.frames, calibration: beforeSim.calibration)
            let beforePlan = FittingRuleEngine.evaluate(
                report: beforeReport,
                goal: DemoScenario.saddleTooHigh.goal,
                painPoints: DemoScenario.saddleTooHigh.painPoints
            )
            let beforeSession = FitSession(
                title: "演示 Before · 座垫过高样本",
                bikeName: "主力公路车",
                createdAt: Date().addingTimeInterval(-86400 * 5),
                isDemo: true,
                goal: DemoScenario.saddleTooHigh.goal,
                painPoints: DemoScenario.saddleTooHigh.painPoints,
                calibration: beforeSim.calibration,
                frames: beforeSim.frames,
                report: beforeReport,
                plan: beforePlan,
                note: "内置逆运动学演示：座垫偏高约 18mm，下死点膝角偏大。"
            )

            let afterSim = DemoCycleSimulator.generate(scenario: .idealBalanced)
            let afterReport = BiomechanicsCalculator.analyze(frames: afterSim.frames, calibration: afterSim.calibration)
            let afterPlan = FittingRuleEngine.evaluate(
                report: afterReport,
                goal: DemoScenario.idealBalanced.goal,
                painPoints: DemoScenario.idealBalanced.painPoints
            )
            let afterSession = FitSession(
                title: "演示 After · 调车复测理想姿态",
                bikeName: "主力公路车",
                createdAt: Date().addingTimeInterval(-3600 * 4),
                isDemo: true,
                goal: DemoScenario.idealBalanced.goal,
                painPoints: DemoScenario.idealBalanced.painPoints,
                calibration: afterSim.calibration,
                frames: afterSim.frames,
                report: afterReport,
                plan: afterPlan,
                note: "内置逆运动学演示：按引擎建议降低座垫后的复测理想状态。"
            )

            context.insert(beforeSession)
            context.insert(afterSession)
        }
    }
}
