import CoreMotion
import Combine
import Foundation

/// One motion sample, already mapped into screen space.
struct MotionSample {
    /// Gravity projected onto the screen: +x = right edge down, +y = bottom edge down.
    var tilt: SIMD2<Double> = .zero
    /// Gyroscope rotation rate in rad/s (device frame). z is spin about the screen normal.
    var rotation: SIMD3<Double> = .zero
    /// Attitude in radians.
    var roll = 0.0, pitch = 0.0, yaw = 0.0
    var timestamp: TimeInterval = 0
}

/// Wraps CMMotionManager and publishes device motion at 60 Hz.
/// Physics is stepped from the motion callback so the game runs on sensor time.
final class MotionManager: ObservableObject {
    @Published private(set) var sample = MotionSample()
    @Published private(set) var isAvailable = false

    /// Called once per sensor update with the sample and the delta time since the last one.
    var onTick: ((MotionSample, TimeInterval) -> Void)?

    private let manager = CMMotionManager()
    private var calibration = SIMD2<Double>.zero
    private var rawTilt = SIMD2<Double>.zero
    private var lastTimestamp: TimeInterval?
    private var fallbackTimer: Timer?

    func start() {
        guard manager.isDeviceMotionAvailable else {
            // Simulator or very old hardware: tick anyway so the UI still animates.
            isAvailable = false
            startFallback()
            return
        }
        isAvailable = true
        manager.deviceMotionUpdateInterval = 1.0 / 60.0
        manager.startDeviceMotionUpdates(using: .xArbitraryZVertical, to: .main) { [weak self] motion, _ in
            guard let self, let m = motion else { return }
            self.ingest(m)
        }
    }

    func stop() {
        manager.stopDeviceMotionUpdates()
        fallbackTimer?.invalidate()
        fallbackTimer = nil
        lastTimestamp = nil
    }

    /// Treat the current wrist pose as "flat". Long-press the arena to call this.
    func calibrate() {
        calibration = rawTilt
    }

    private func ingest(_ m: CMDeviceMotion) {
        // Device frame: +x toward the crown side, +y toward the top of the screen.
        // Screen frame: +x right, +y down. Gravity points toward the low edge.
        rawTilt = SIMD2(m.gravity.x, -m.gravity.y)

        var s = MotionSample()
        s.tilt = rawTilt - calibration
        s.rotation = SIMD3(m.rotationRate.x, m.rotationRate.y, m.rotationRate.z)
        s.roll = m.attitude.roll
        s.pitch = m.attitude.pitch
        s.yaw = m.attitude.yaw
        s.timestamp = m.timestamp

        let dt = lastTimestamp.map { min(max(m.timestamp - $0, 0), 1.0 / 20.0) } ?? (1.0 / 60.0)
        lastTimestamp = m.timestamp

        sample = s
        onTick?(s, dt)
    }

    private func startFallback() {
        var t = 0.0
        fallbackTimer = Timer.scheduledTimer(withTimeInterval: 1.0 / 60.0, repeats: true) { [weak self] _ in
            guard let self else { return }
            t += 1.0 / 60.0
            var s = MotionSample()
            // Gentle synthetic wobble so the marble drifts in the simulator.
            s.tilt = SIMD2(sin(t * 0.7) * 0.25, cos(t * 0.5) * 0.25)
            s.rotation = SIMD3(0, 0, sin(t * 0.3) * 2)
            s.roll = sin(t * 0.4) * 0.3
            s.pitch = cos(t * 0.3) * 0.3
            s.yaw = t * 0.2
            s.timestamp = t
            self.sample = s
            self.onTick?(s, 1.0 / 60.0)
        }
    }
}
