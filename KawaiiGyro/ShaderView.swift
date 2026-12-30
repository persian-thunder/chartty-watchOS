import SwiftUI
import SpriteKit

/// Full-screen plasma shader driven by the wrist.
/// Crown adjusts intensity · tilt, twist and spin feed the uniforms.
struct ShaderView: View {
    @EnvironmentObject private var motion: MotionManager
    @State private var scene = ShaderScene()
    @State private var gain = 1.0
    @State private var showLabel = true

    var body: some View {
        GeometryReader { geo in
            SpriteView(scene: scene, preferredFramesPerSecond: 60)
                .onAppear {
                    scene.motion = motion
                    scene.size = geo.size
                    DispatchQueue.main.asyncAfter(deadline: .now() + 3) { withAnimation { showLabel = false } }
                }
                .onChange(of: geo.size) { _, new in scene.size = new }
        }
        .ignoresSafeArea()
        .overlay(alignment: .bottom) {
            if showLabel {
                Text("plasma  ·  crown = intensity")
                    .font(.system(size: 10, weight: .medium, design: .monospaced))
                    .padding(.horizontal, 8).padding(.vertical, 4)
                    .background(.black.opacity(0.45), in: Capsule())
                    .padding(.bottom, 6)
                    .transition(.opacity)
            }
        }
        .focusable()
        .digitalCrownRotation($gain, from: 0.3, through: 3.0, by: 0.05, sensitivity: .low, isContinuous: false)
        .onChange(of: gain) { _, v in scene.gain = Float(v) }
        .onTapGesture {
            withAnimation { showLabel = true }
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) { withAnimation { showLabel = false } }
        }
        .background(.black)
    }
}
