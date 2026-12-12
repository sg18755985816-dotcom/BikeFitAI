import Foundation

struct DetectedCycle {
    let startIndex: Int
    let endIndex: Int
    let tdcIndex: Int
    let bdcIndex: Int
    let threeOClockIndex: Int
}

enum PedalCycleDetector {
    /// Detects pedal revolutions from ankle vertical trajectory (y-min = TDC, y-max = BDC in top-left coordinates).
    static func detectCycles(in frames: [PoseFrame], facing: FacingDirection) -> [DetectedCycle] {
        guard frames.count >= 20 else { return [] }
        let ankleYs = frames.map { $0.point(for: .ankle)?.y ?? 0.5 }
        let ankleXs = frames.map { $0.point(for: .ankle)?.x ?? 0.5 }

        // Find local minima in y (highest physical point -> TDC / 12 o'clock)
        var tdcIndices: [Int] = []
        let window = 5
        for i in window..<(frames.count - window) {
            let v = ankleYs[i]
            var isMin = true
            for j in (i - window)...(i + window) where j != i {
                if ankleYs[j] < v {
                    isMin = false
                    break
                }
            }
            if isMin {
                if let last = tdcIndices.last, i - last < 15 {
                    if v < ankleYs[last] {
                        tdcIndices[tdcIndices.count - 1] = i
                    }
                } else {
                    tdcIndices.append(i)
                }
            }
        }

        guard tdcIndices.count >= 2 else { return [] }

        var cycles: [DetectedCycle] = []
        for idx in 0..<(tdcIndices.count - 1) {
            let start = tdcIndices[idx]
            let end = tdcIndices[idx + 1]
            guard end - start >= 15 else { continue }

            // BDC = maximum y between start and end
            var bdc = start
            var maxY = -Double.infinity
            for i in start...end {
                if ankleYs[i] > maxY {
                    maxY = ankleYs[i]
                    bdc = i
                }
            }

            // 3 o'clock = most forward horizontal position during downstroke (start...bdc)
            var threeIdx = (start + bdc) / 2
            var bestForward = -Double.infinity
            for i in start...bdc {
                let forwardScore = ankleXs[i] * facing.sign
                if forwardScore > bestForward {
                    bestForward = forwardScore
                    threeIdx = i
                }
            }

            cycles.append(DetectedCycle(
                startIndex: start,
                endIndex: end,
                tdcIndex: start,
                bdcIndex: bdc,
                threeOClockIndex: threeIdx
            ))
        }

        // Keep up to 10 middle steady cycles (PRD: 5-10 pedal cycles)
        if cycles.count > 10 {
            let dropHead = (cycles.count - 10) / 2
            return Array(cycles[dropHead..<(dropHead + 10)])
        }
        return cycles
    }
}
