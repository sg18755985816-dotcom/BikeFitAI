import Foundation

enum BiomechanicsCalculator {
    static func analyze(frames rawFrames: [PoseFrame], calibration: CalibrationConfig) -> BiomechanicsReport {
        let frames = SavitzkyGolayFilter.cleanAndSmoothFrames(rawFrames)
        guard !frames.isEmpty else {
            return BiomechanicsReport(
                analyzedCycles: 0,
                cadenceRPM: 0,
                maxKneeExtensionDeg: 145,
                minKneeFlexionDeg: 70,
                minHipAngleDeg: 50,
                maxHipAngleDeg: 105,
                torsoAngleDeg: 43,
                shoulderAngleDeg: 85,
                elbowAngleDeg: 158,
                ankleBDCAngleDeg: 104,
                ankleRangeDeg: 14,
                kopsOffsetMM: 0,
                bdcFrameIndex: 0,
                tdcFrameIndex: 0,
                threeOClockFrameIndex: 0,
                pedalCurve: []
            )
        }

        let aspect = calibration.aspectRatio
        let cycles = PedalCycleDetector.detectCycles(in: frames, facing: calibration.facing)

        func kneeAngle(_ f: PoseFrame) -> Double {
            guard let h = f.point(for: .hip), let k = f.point(for: .knee), let a = f.point(for: .ankle) else { return 140 }
            return GeometryMath.interiorAngle(a: h, vertex: k, b: a, aspectRatio: aspect)
        }

        func hipAngle(_ f: PoseFrame) -> Double {
            guard let s = f.point(for: .shoulder), let h = f.point(for: .hip), let k = f.point(for: .knee) else { return 75 }
            return GeometryMath.interiorAngle(a: s, vertex: h, b: k, aspectRatio: aspect)
        }

        func torsoAngle(_ f: PoseFrame) -> Double {
            guard let h = f.point(for: .hip), let s = f.point(for: .shoulder) else { return 44 }
            return GeometryMath.torsoAngle(hip: h, shoulder: s, facing: calibration.facing, aspectRatio: aspect)
        }

        func shoulderAngle(_ f: PoseFrame) -> Double {
            guard let h = f.point(for: .hip), let s = f.point(for: .shoulder), let e = f.point(for: .elbow) else { return 86 }
            return GeometryMath.interiorAngle(a: h, vertex: s, b: e, aspectRatio: aspect)
        }

        func elbowAngle(_ f: PoseFrame) -> Double {
            guard let s = f.point(for: .shoulder), let e = f.point(for: .elbow), let w = f.point(for: .wrist) else { return 158 }
            return GeometryMath.interiorAngle(a: s, vertex: e, b: w, aspectRatio: aspect)
        }

        func ankleAngle(_ f: PoseFrame) -> Double {
            guard let k = f.point(for: .knee), let a = f.point(for: .ankle), let ft = f.point(for: .foot) else { return 104 }
            return GeometryMath.interiorAngle(a: k, vertex: a, b: ft, aspectRatio: aspect)
        }

        func kops(_ f: PoseFrame) -> Double {
            guard let k = f.point(for: .knee), let p = f.point(for: .pedal) ?? f.point(for: .foot) else { return 0 }
            return GeometryMath.kopsOffsetMM(knee: k, pedal: p, calibration: calibration)
        }

        let maxKneeExt: Double
        let minKneeFlex: Double
        let minHip: Double
        let maxHip: Double
        let ankleBDC: Double
        let ankleRange: Double
        let kopsMM: Double
        let cadenceRPM: Double
        let repBDC: Int
        let repTDC: Int
        let repThree: Int

        if !cycles.isEmpty {
            let maxKnees = cycles.map { c in (c.startIndex...c.endIndex).map { kneeAngle(frames[$0]) }.max() ?? 145 }
            let minKnees = cycles.map { c in (c.startIndex...c.endIndex).map { kneeAngle(frames[$0]) }.min() ?? 70 }
            let minHips = cycles.map { c in (c.startIndex...c.endIndex).map { hipAngle(frames[$0]) }.min() ?? 50 }
            let maxHips = cycles.map { c in (c.startIndex...c.endIndex).map { hipAngle(frames[$0]) }.max() ?? 105 }
            let bdcAnkles = cycles.map { ankleAngle(frames[$0.bdcIndex]) }
            let ankleRanges = cycles.map { c -> Double in
                let vals = (c.startIndex...c.endIndex).map { ankleAngle(frames[$0]) }
                return (vals.max() ?? 110) - (vals.min() ?? 96)
            }
            let kopsVals = cycles.map { kops(frames[$0.threeOClockIndex]) }
            let cycleDurations = cycles.map { max(frames[$0.endIndex].timestamp - frames[$0.startIndex].timestamp, 0.25) }

            maxKneeExt = median(maxKnees)
            minKneeFlex = median(minKnees)
            minHip = median(minHips)
            maxHip = median(maxHips)
            ankleBDC = median(bdcAnkles)
            ankleRange = median(ankleRanges)
            kopsMM = median(kopsVals)
            cadenceRPM = 60.0 / median(cycleDurations)

            let midCycle = cycles[cycles.count / 2]
            repBDC = midCycle.bdcIndex
            repTDC = midCycle.tdcIndex
            repThree = midCycle.threeOClockIndex
        } else {
            let allKnees = frames.map(kneeAngle)
            let allHips = frames.map(hipAngle)
            let allAnkles = frames.map(ankleAngle)
            maxKneeExt = allKnees.max() ?? 145
            minKneeFlex = allKnees.min() ?? 70
            minHip = allHips.min() ?? 50
            maxHip = allHips.max() ?? 105
            repBDC = allKnees.enumerated().max(by: { $0.element < $1.element })?.offset ?? 0
            repTDC = allKnees.enumerated().min(by: { $0.element < $1.element })?.offset ?? 0
            repThree = (repBDC + repTDC) / 2
            ankleBDC = ankleAngle(frames[repBDC])
            ankleRange = (allAnkles.max() ?? 110) - (allAnkles.min() ?? 96)
            kopsMM = kops(frames[repThree])
            cadenceRPM = 85
        }

        let avgTorso = frames.map(torsoAngle).reduce(0, +) / Double(frames.count)
        let avgShoulder = frames.map(shoulderAngle).reduce(0, +) / Double(frames.count)
        let avgElbow = frames.map(elbowAngle).reduce(0, +) / Double(frames.count)

        // Build 0...360 deg averaged pedal curve (36 bins of 10 deg)
        let curve = buildPedalCurve(frames: frames, cycles: cycles, kneeAngle: kneeAngle, hipAngle: hipAngle, ankleAngle: ankleAngle)

        return BiomechanicsReport(
            analyzedCycles: max(cycles.count, 1),
            cadenceRPM: cadenceRPM,
            maxKneeExtensionDeg: maxKneeExt,
            minKneeFlexionDeg: minKneeFlex,
            minHipAngleDeg: minHip,
            maxHipAngleDeg: maxHip,
            torsoAngleDeg: avgTorso,
            shoulderAngleDeg: avgShoulder,
            elbowAngleDeg: avgElbow,
            ankleBDCAngleDeg: ankleBDC,
            ankleRangeDeg: ankleRange,
            kopsOffsetMM: kopsMM,
            bdcFrameIndex: repBDC,
            tdcFrameIndex: repTDC,
            threeOClockFrameIndex: repThree,
            pedalCurve: curve
        )
    }

    private static func buildPedalCurve(
        frames: [PoseFrame],
        cycles: [DetectedCycle],
        kneeAngle: (PoseFrame) -> Double,
        hipAngle: (PoseFrame) -> Double,
        ankleAngle: (PoseFrame) -> Double
    ) -> [PedalCurvePoint] {
        let bins = 36
        var kneeSum = Array(repeating: 0.0, count: bins)
        var hipSum = Array(repeating: 0.0, count: bins)
        var ankleSum = Array(repeating: 0.0, count: bins)
        var counts = Array(repeating: 0, count: bins)

        if !cycles.isEmpty {
            for c in cycles {
                let span = Double(max(c.endIndex - c.startIndex, 1))
                for idx in c.startIndex..<c.endIndex {
                    let frac = Double(idx - c.startIndex) / span
                    let bin = min(bins - 1, max(0, Int(frac * Double(bins))))
                    kneeSum[bin] += kneeAngle(frames[idx])
                    hipSum[bin] += hipAngle(frames[idx])
                    ankleSum[bin] += ankleAngle(frames[idx])
                    counts[bin] += 1
                }
            }
        } else {
            for f in frames {
                let normDeg = f.crankAngleDeg.truncatingRemainder(dividingBy: 360)
                let posDeg = normDeg < 0 ? normDeg + 360 : normDeg
                let bin = min(bins - 1, max(0, Int(posDeg / 10.0)))
                kneeSum[bin] += kneeAngle(f)
                hipSum[bin] += hipAngle(f)
                ankleSum[bin] += ankleAngle(f)
                counts[bin] += 1
            }
        }

        var points: [PedalCurvePoint] = []
        for b in 0..<bins where counts[b] > 0 {
            let n = Double(counts[b])
            points.append(PedalCurvePoint(
                crankAngleDeg: Double(b * 10),
                kneeAngleDeg: kneeSum[b] / n,
                hipAngleDeg: hipSum[b] / n,
                ankleAngleDeg: ankleSum[b] / n
            ))
        }
        return points
    }

    private static func median(_ values: [Double]) -> Double {
        guard !values.isEmpty else { return 0 }
        let sorted = values.sorted()
        let mid = sorted.count / 2
        if sorted.count % 2 == 0 {
            return (sorted[mid - 1] + sorted[mid]) / 2.0
        }
        return sorted[mid]
    }
}
