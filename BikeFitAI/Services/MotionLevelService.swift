import Foundation
import CoreMotion

final class MotionLevelService: ObservableObject {
    @Published var rollDegrees: Double = 0
    @Published var pitchDegrees: Double = 0
    @Published var isLevel: Bool = true

    private let motionManager = CMMotionManager()

    func start() {
        guard motionManager.isDeviceMotionAvailable else { return }
        motionManager.deviceMotionUpdateInterval = 1.0 / 30.0
        motionManager.startDeviceMotionUpdates(to: .main) { [weak self] motion, _ in
            guard let self, let attitude = motion?.attitude else { return }
            let roll = attitude.roll * 180.0 / .pi
            let pitch = attitude.pitch * 180.0 / .pi
            self.rollDegrees = roll
            self.pitchDegrees = pitch
            // Ideal side-view recording: device held upright (~90 deg pitch) with minimal roll/tilt
            let tiltError = min(abs(roll), abs(abs(roll) - 90))
            self.isLevel = tiltError < 3.0
        }
    }

    func stop() {
        motionManager.stopDeviceMotionUpdates()
    }
}
