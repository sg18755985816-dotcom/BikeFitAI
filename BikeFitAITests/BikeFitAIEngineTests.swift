import XCTest
@testable import BikeFitAI

final class BikeFitAIEngineTests: XCTestCase {
    func testGeometryInteriorRightAngle() {
        let a = NormalizedPoint(x: 0.0, y: 0.0)
        let v = NormalizedPoint(x: 0.0, y: 0.5)
        let b = NormalizedPoint(x: 0.5, y: 0.5)
        let angle = GeometryMath.interiorAngle(a: a, vertex: v, b: b, aspectRatio: 1.0)
        XCTAssertEqual(angle, 90.0, accuracy: 0.01)
    }

    func testGeometryAspectRatioCorrection() {
        let a = NormalizedPoint(x: 0.2, y: 0.1)
        let v = NormalizedPoint(x: 0.2, y: 0.6)
        let b = NormalizedPoint(x: 0.45, y: 0.6)
        let angle = GeometryMath.interiorAngle(a: a, vertex: v, b: b, aspectRatio: 2.0)
        XCTAssertEqual(angle, 90.0, accuracy: 0.01)
    }

    func testSavitzkyGolayReducesSpikeNoise() {
        var signal = (0..<30).map { sin(Double($0) * 0.2) }
        signal[15] += 0.8
        let smoothed = SavitzkyGolayFilter.smooth(signal)
        XCTAssertEqual(smoothed.count, signal.count)
        XCTAssertLessThan(abs(smoothed[15] - sin(15.0 * 0.2)), 0.6)
    }

    func testDemoIdealBalancedIsAllGreen() {
        let sim = DemoCycleSimulator.generate(scenario: .idealBalanced)
        let report = BiomechanicsCalculator.analyze(frames: sim.frames, calibration: sim.calibration)
        let plan = FittingRuleEngine.evaluate(report: report, goal: .balancedRace, painPoints: [])

        XCTAssertGreaterThanOrEqual(report.analyzedCycles, 4)
        XCTAssertEqual(report.maxKneeExtensionDeg, 144.0, accuracy: 6.0)
        XCTAssertTrue(plan.actions.isEmpty, "Expected no adjustment actions for ideal balanced scenario")
        XCTAssertGreaterThanOrEqual(plan.overallScore, 90)
    }

    func testSaddleTooHighTriggersLowerSaddleAndStepCap() {
        let sim = DemoCycleSimulator.generate(scenario: .saddleTooHigh)
        let report = BiomechanicsCalculator.analyze(frames: sim.frames, calibration: sim.calibration)
        let plan = FittingRuleEngine.evaluate(
            report: report,
            goal: .balancedRace,
            painPoints: [.posteriorKnee]
        )

        XCTAssertGreaterThan(report.maxKneeExtensionDeg, 150.0)
        XCTAssertTrue(plan.actions.contains(where: { $0.title.contains("降低座垫高度") }))

        let categories = plan.actions.map(\.category)
        XCTAssertEqual(categories, categories.sorted())

        for action in plan.actions {
            XCTAssertLessThanOrEqual(action.recommendedStepMM, FittingRuleEngine.maxSingleStepMM)
        }
    }

    func testSaddleTooLowTriggersRaiseSaddleAndPainCrossValidation() {
        let sim = DemoCycleSimulator.generate(scenario: .saddleTooLow)
        let report = BiomechanicsCalculator.analyze(frames: sim.frames, calibration: sim.calibration)
        let plan = FittingRuleEngine.evaluate(
            report: report,
            goal: .balancedRace,
            painPoints: [.anteriorKnee]
        )

        XCTAssertLessThan(report.maxKneeExtensionDeg, 140.0)
        XCTAssertTrue(plan.actions.contains(where: { $0.title.contains("升高座垫高度") }))
        XCTAssertFalse(plan.painCrossValidationNotes.isEmpty)
    }

    func testReachTooLongTriggersCockpitAndConflictCheck() {
        let sim = DemoCycleSimulator.generate(scenario: .reachTooLong)
        let report = BiomechanicsCalculator.analyze(frames: sim.frames, calibration: sim.calibration)
        let plan = FittingRuleEngine.evaluate(
            report: report,
            goal: .comfortEndurance,
            painPoints: [.lowerBack, .neckShoulder]
        )

        XCTAssertTrue(plan.actions.contains(where: { $0.category == .cockpit }))
        XCTAssertFalse(plan.disclaimer.isEmpty)
    }
}
