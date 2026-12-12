import Foundation
import AVFoundation

/// Protocol abstraction for pose estimation backends.
/// Default implementation uses Apple Vision (100% on-device).
/// Reserved for future CoreML RTMPose-m / MediaPipe drop-in replacement.
protocol PoseBackendProtocol {
    var backendName: String { get }

    func analyzeVideo(
        url: URL,
        startSeconds: Double,
        endSeconds: Double,
        facing: FacingDirection,
        progress: @escaping @Sendable (Double) -> Void
    ) async throws -> (frames: [PoseFrame], aspectRatio: Double)
}
