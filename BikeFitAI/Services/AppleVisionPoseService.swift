import Foundation
import AVFoundation
import Vision
import CoreGraphics

enum PoseAnalysisError: LocalizedError {
    case unreadableVideo
    case insufficientFrames

    var errorDescription: String? {
        switch self {
        case .unreadableVideo: return "无法读取视频轨道，请确认视频格式有效。"
        case .insufficientFrames: return "未能检测到足够的人体关节点，请确保拍摄角度为正侧面且全身入镜。"
        }
    }
}

final class AppleVisionPoseService: PoseBackendProtocol {
    let backendName = "Apple Vision 端侧姿态识别"

    func analyzeVideo(
        url: URL,
        startSeconds: Double,
        endSeconds: Double,
        facing: FacingDirection,
        progress: @escaping @Sendable (Double) -> Void
    ) async throws -> (frames: [PoseFrame], aspectRatio: Double) {
        let asset = AVURLAsset(url: url)
        let tracks = try await asset.loadTracks(withMediaType: .video)
        guard let videoTrack = tracks.first else {
            throw PoseAnalysisError.unreadableVideo
        }

        let naturalSize = try await videoTrack.load(.naturalSize)
        let preferredTransform = try await videoTrack.load(.preferredTransform)
        let transformedRect = CGRect(origin: .zero, size: naturalSize).applying(preferredTransform)
        let width = abs(transformedRect.width)
        let height = abs(transformedRect.height)
        let aspectRatio = height > 1 ? Double(width / height) : (16.0 / 9.0)

        let totalDuration = try await asset.load(.duration).seconds
        let safeStart = max(0, min(startSeconds, max(0, totalDuration - 0.5)))
        let safeEnd = max(safeStart + 0.5, min(endSeconds, totalDuration))

        // Sample up to 30fps (capped at 300 frames for fast responsive on-device processing)
        let targetFPS = 30.0
        let span = safeEnd - safeStart
        let sampleCount = min(300, max(30, Int(span * targetFPS)))

        let generator = AVAssetImageGenerator(asset: asset)
        generator.appliesPreferredTrackTransform = true
        generator.requestedTimeToleranceBefore = CMTime(seconds: 0.02, preferredTimescale: 600)
        generator.requestedTimeToleranceAfter = CMTime(seconds: 0.02, preferredTimescale: 600)
        generator.maximumSize = CGSize(width: 960, height: 960)

        var frames: [PoseFrame] = []
        frames.reserveCapacity(sampleCount)

        for idx in 0..<sampleCount {
            let frac = Double(idx) / Double(max(sampleCount - 1, 1))
            let sec = safeStart + frac * span
            let time = CMTime(seconds: sec, preferredTimescale: 600)

            if let (cgImage, _) = try? await generator.image(at: time) {
                if let joints = detectJoints(in: cgImage, facing: facing) {
                    frames.append(PoseFrame(
                        frameIndex: frames.count,
                        timestamp: sec - safeStart,
                        crankAngleDeg: 0,
                        joints: joints
                    ))
                }
            }
            progress(Double(idx + 1) / Double(sampleCount))
        }

        guard frames.count >= 15 else {
            throw PoseAnalysisError.insufficientFrames
        }

        return (frames, aspectRatio)
    }

    private func detectJoints(in cgImage: CGImage, facing: FacingDirection) -> [String: NormalizedPoint]? {
        let request = VNDetectHumanBodyPoseRequest()
        let handler = VNImageRequestHandler(cgImage: cgImage, orientation: .up, options: [:])
        do {
            try handler.perform([request])
        } catch {
            return nil
        }

        guard let observation = request.results?.first,
              let allPoints = try? observation.recognizedPoints(.all) else {
            return nil
        }

        // Side facing camera: when bike faces right, camera sees rider's right side; when facing left, rider's left side.
        let useRightSide = (facing == .right)

        func pick(_ primary: VNHumanBodyPoseObservation.JointName, _ fallback: VNHumanBodyPoseObservation.JointName) -> NormalizedPoint? {
            if let p = allPoints[primary], p.confidence > 0.15 {
                return NormalizedPoint(x: Double(p.location.x), y: 1.0 - Double(p.location.y), confidence: Double(p.confidence))
            }
            if let f = allPoints[fallback], f.confidence > 0.15 {
                return NormalizedPoint(x: Double(f.location.x), y: 1.0 - Double(f.location.y), confidence: Double(f.confidence))
            }
            return nil
        }

        guard let hip = pick(useRightSide ? .rightHip : .leftHip, useRightSide ? .leftHip : .rightHip),
              let knee = pick(useRightSide ? .rightKnee : .leftKnee, useRightSide ? .leftKnee : .rightKnee),
              let ankle = pick(useRightSide ? .rightAnkle : .leftAnkle, useRightSide ? .leftAnkle : .rightAnkle),
              let shoulder = pick(useRightSide ? .rightShoulder : .leftShoulder, useRightSide ? .leftShoulder : .rightShoulder) else {
            return nil
        }

        let elbow = pick(useRightSide ? .rightElbow : .leftElbow, useRightSide ? .leftElbow : .rightElbow)
            ?? NormalizedPoint(x: (shoulder.x + hip.x) * 0.5 + 0.08 * facing.sign, y: shoulder.y + 0.12, confidence: 0.4)
        let wrist = pick(useRightSide ? .rightWrist : .leftWrist, useRightSide ? .leftWrist : .rightWrist)
            ?? NormalizedPoint(x: elbow.x + 0.10 * facing.sign, y: elbow.y + 0.04, confidence: 0.4)
        let ear = pick(useRightSide ? .rightEar : .leftEar, .nose)
            ?? NormalizedPoint(x: shoulder.x + 0.04 * facing.sign, y: max(0.05, shoulder.y - 0.08), confidence: 0.5)

        // Apple Vision 2D body pose ends at ankle; estimate metatarsal/pedal axis forward & slightly down from ankle
        let shinLen = max(0.08, hypot(knee.x - ankle.x, knee.y - ankle.y))
        let foot = NormalizedPoint(
            x: min(max(ankle.x + shinLen * 0.28 * facing.sign, 0), 1),
            y: min(max(ankle.y + shinLen * 0.10, 0), 1),
            confidence: ankle.confidence * 0.85
        )

        return [
            JointKey.ear.rawValue: ear,
            JointKey.shoulder.rawValue: shoulder,
            JointKey.elbow.rawValue: elbow,
            JointKey.wrist.rawValue: wrist,
            JointKey.hip.rawValue: hip,
            JointKey.knee.rawValue: knee,
            JointKey.ankle.rawValue: ankle,
            JointKey.foot.rawValue: foot,
            JointKey.pedal.rawValue: foot
        ]
    }
}
