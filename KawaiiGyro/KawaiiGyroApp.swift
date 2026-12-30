import SwiftUI

@main
struct KawaiiGyroApp: App {
    @StateObject private var motion = MotionManager()

    var body: some Scene {
        WindowGroup {
            ShaderView()
                .environmentObject(motion)
                .onAppear { motion.start() }
                .onDisappear { motion.stop() }
        }
    }
}
