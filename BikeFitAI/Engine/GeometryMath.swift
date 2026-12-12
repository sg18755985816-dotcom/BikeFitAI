import Foundation

enum GeometryMath {
    /// Converts a normalized top-left point into aspect-ratio-corrected 2D space.
    static func corrected(_ p: NormalizedPoint, aspectRatio: Double) -> (x: Double, y: Double) {
        (p.x * aspectRatio, p.y)
    }

    /// Computes the interior angle (0...180 deg) at `vertex` formed by rays `vertex->a` and `vertex->b`.
    static func interiorAngle(
        a: NormalizedPoint,
        vertex: NormalizedPoint,
        b: NormalizedPoint,
        aspectRatio: Double
    ) -> Double {
        let ca = corrected(a, aspectRatio: aspectRatio)
        let cv = corrected(vertex, aspectRatio: aspectRatio)
        let cb = corrected(b, aspectRatio: aspectRatio)

        let ux = ca.x - cv.x
        let uy = ca.y - cv.y
        let vx = cb.x - cv.x
        let vy = cb.y - cv.y

        let magU = hypot(ux, uy)
        let magV = hypot(vx, vy)
        guard magU > 1e-6, magV > 1e-6 else { return 0 }

        let cosTheta = max(-1.0, min(1.0, (ux * vx + uy * vy) / (magU * magV)))
        return acos(cosTheta) * 180.0 / .pi
    }

    /// Computes torso angle relative to horizontal (0 deg = completely flat, 90 deg = upright).
    static func torsoAngle(
        hip: NormalizedPoint,
        shoulder: NormalizedPoint,
        facing: FacingDirection,
        aspectRatio: Double
    ) -> Double {
        let ch = corrected(hip, aspectRatio: aspectRatio)
        let cs = corrected(shoulder, aspectRatio: aspectRatio)

        // Note: y increases downward in normalized image coordinates, so upward vector has negative dy.
        let dx = (cs.x - ch.x) * facing.sign
        let dy = ch.y - cs.y
        let mag = hypot(dx, dy)
        guard mag > 1e-6 else { return 45.0 }

        let rad = atan2(dy, max(abs(dx), 1e-6))
        return max(0.0, min(90.0, rad * 180.0 / .pi))
    }

    /// Computes KOPS horizontal offset in millimeters (+ means knee ahead of pedal spindle).
    static func kopsOffsetMM(
        knee: NormalizedPoint,
        pedal: NormalizedPoint,
        calibration: CalibrationConfig
    ) -> Double {
        let ck = corrected(knee, aspectRatio: calibration.aspectRatio)
        let cp = corrected(pedal, aspectRatio: calibration.aspectRatio)
        let signedCorrectedDX = (ck.x - cp.x) * calibration.facing.sign
        return signedCorrectedDX * calibration.mmPerCorrectedUnit
    }
}
