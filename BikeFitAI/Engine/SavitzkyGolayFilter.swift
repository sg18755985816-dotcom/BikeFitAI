import Foundation

enum SavitzkyGolayFilter {
    /// 7-point quadratic Savitzky-Golay kernel: [-2, 3, 6, 7, 6, 3, -2] / 21
    private static let kernel7: [Double] = [-2, 3, 6, 7, 6, 3, -2].map { $0 / 21.0 }

    /// Smooths a 1D signal while preserving peaks/troughs better than a moving average.
    static func smooth(_ values: [Double]) -> [Double] {
        guard values.count >= 7 else { return values }
        let half = 3
        var result = values
        for i in 0..<values.count {
            var acc = 0.0
            for k in -half...half {
                let idx = min(max(i + k, 0), values.count - 1)
                acc += values[idx] * kernel7[k + half]
            }
            result[i] = acc
        }
        return result
    }

    /// Detects occlusion jumps (frame-to-frame delta > jumpThreshold) and linearly interpolates before smoothing.
    static func cleanAndSmoothFrames(_ frames: [PoseFrame], jumpThreshold: Double = 0.12) -> [PoseFrame] {
        guard frames.count >= 7 else { return frames }
        var cleaned = frames

        for joint in JointKey.allCases {
            let key = joint.rawValue
            var xs = frames.map { $0.joints[key]?.x ?? .nan }
            var ys = frames.map { $0.joints[key]?.y ?? .nan }
            let confs = frames.map { $0.joints[key]?.confidence ?? 0 }

            // 1. Mark low-confidence or sudden jump outliers as NaN
            for i in 1..<(frames.count - 1) {
                if confs[i] < 0.2 {
                    xs[i] = .nan
                    ys[i] = .nan
                    continue
                }
                if !xs[i - 1].isNaN && !xs[i].isNaN {
                    let dist = hypot(xs[i] - xs[i - 1], ys[i] - ys[i - 1])
                    if dist > jumpThreshold {
                        xs[i] = .nan
                        ys[i] = .nan
                    }
                }
            }

            // 2. Linear interpolation over NaN gaps
            xs = interpolateNaNs(xs)
            ys = interpolateNaNs(ys)

            // 3. Savitzky-Golay smoothing
            let smoothX = smooth(xs)
            let smoothY = smooth(ys)

            for i in 0..<cleaned.count {
                if !smoothX[i].isNaN && !smoothY[i].isNaN {
                    cleaned[i].joints[key] = NormalizedPoint(
                        x: smoothX[i],
                        y: smoothY[i],
                        confidence: max(confs[i], 0.5)
                    )
                }
            }
        }
        return cleaned
    }

    private static func interpolateNaNs(_ array: [Double]) -> [Double] {
        var out = array
        let n = out.count
        var i = 0
        while i < n {
            if out[i].isNaN {
                let start = i - 1
                var end = i + 1
                while end < n && out[end].isNaN { end += 1 }
                if start >= 0 && end < n {
                    let v0 = out[start]
                    let v1 = out[end]
                    let span = Double(end - start)
                    for j in (start + 1)..<end {
                        let t = Double(j - start) / span
                        out[j] = v0 + (v1 - v0) * t
                    }
                } else if start >= 0 {
                    for j in (start + 1)..<n { out[j] = out[start] }
                } else if end < n {
                    for j in 0..<end { out[j] = out[end] }
                }
                i = end
            } else {
                i += 1
            }
        }
        return out
    }
}
