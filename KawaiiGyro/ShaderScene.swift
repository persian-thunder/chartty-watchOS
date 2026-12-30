import SpriteKit
import simd

/// A full-screen sprite running the plasma fragment shader, driven by the wrist.
/// SpriteKit shaders are the GPU shader path that actually exists on watchOS.
final class ShaderScene: SKScene {
    weak var motion: MotionManager?
    var gain: Float = 1 { didSet { uGain.floatValue = gain } }


    // A real texture so v_tex_coord interpolates 0...1 across the quad.
    private let quad = SKSpriteNode(texture: SKTexture(noiseWithSmoothness: 1, size: CGSize(width: 8, height: 8), grayscale: true))
    private let uSize = SKUniform(name: "u_size", vectorFloat2: vector_float2(1, 1))
    private let uTilt = SKUniform(name: "u_tilt", vectorFloat2: .zero)
    private let uSpin = SKUniform(name: "u_spin", float: 0)
    private let uEnergy = SKUniform(name: "u_energy", float: 0)
    private let uGain = SKUniform(name: "u_gain", float: 1)
    // Cosine palette: col = a + b * cos(2π (c t + d)), one value per RGB channel.
    private let uPalA = SKUniform(name: "u_pal_a", vectorFloat3: vector_float3(0.35, 0.65, 0.10))
    private let uPalB = SKUniform(name: "u_pal_b", vectorFloat3: vector_float3(0.35, 0.35, 0.10))
    private let uPalC = SKUniform(name: "u_pal_c", vectorFloat3: vector_float3(1.0,  1.0,  1.0))
    private let uPalD = SKUniform(name: "u_pal_d", vectorFloat3: vector_float3(0.0,  0.0,  0.5))

    private var smoothTilt = SIMD2<Double>.zero
    private var energy = 0.0
    private var spinAngle = 0.0
    private var lastT: TimeInterval?

    override func sceneDidLoad() {
        backgroundColor = .black
        scaleMode = .resizeFill
        anchorPoint = CGPoint(x: 0.5, y: 0.5)
        quad.size = size
        addChild(quad)
        installShader()
    }

    override func didChangeSize(_ oldSize: CGSize) {
        quad.size = size
        uSize.vectorFloat2Value = vector_float2(Float(max(size.width, 1)), Float(max(size.height, 1)))
    }

    private func installShader() {
        let shader = SKShader(source: Self.common + Self.plasma)
        shader.uniforms = [uSize, uTilt, uSpin, uEnergy, uGain, uPalA, uPalB, uPalC, uPalD]
        quad.shader = shader
    }

    // MARK: Tilt feel
    /// Seconds for the smoothed tilt to cover ~63% of a change. Bigger = lazier, calmer.
    var tiltSmoothing: Double = 0.8
    /// Tilts below this (in g, 0...1) are treated as flat, so a resting wrist doesn't drift.
    var tiltDeadZone: Double = 0.5
    /// Overall tilt gain after shaping. 1 = full range, lower = less sensitive.
    var tiltGain: Double = 0.8

    override func update(_ currentTime: TimeInterval) {
        guard let s = motion?.sample else { return }
        let dt = min(max(currentTime - (lastT ?? currentTime), 0), 0.05)
        lastT = currentTime

        // 1. Dead zone: ignore the first few hundredths of a g.
        var tilt = s.tilt
        let mag = simd_length(tilt)
        if mag < tiltDeadZone {
            tilt = .zero
        } else {
            // Re-scale so the response starts at 0 right at the edge of the dead zone
            // instead of jumping.
            tilt *= (mag - tiltDeadZone) / mag
        }

        // 2. Soft response: square the magnitude (keeping direction), so small tilts
        //    move the plasma a little and big tilts move it a lot.
        let shapedMag = simd_length(tilt)
        if shapedMag > 0 {
            tilt *= shapedMag          // |tilt|^2 in the same direction
        }
        tilt *= tiltGain

        // 3. Exponential smoothing with a real time constant, frame-rate independent.
        let k = 1 - exp(-dt / tiltSmoothing)
        smoothTilt += (tilt - smoothTilt) * k

        let spin = abs(s.rotation.z) + 0.4 * (abs(s.rotation.x) + abs(s.rotation.y))
        let target = min(spin / 6, 1)
        energy += (target - energy) * (target > energy ? k * 2 : k * 0.5)
        spinAngle += s.rotation.z * dt
        uTilt.vectorFloat2Value = vector_float2(Float(smoothTilt.x), Float(smoothTilt.y))
        uSpin.floatValue = Float(spinAngle)
        uEnergy.floatValue = Float(energy)
    }

    // MARK: Shader source (SpriteKit's GLSL-style dialect)
    //
    // Built-ins: v_tex_coord (0...1), u_time (seconds). u_size: view size in points.
    // Ours:      u_tilt (screen gravity, +x right, +y down), u_spin (integrated gyro angle),
    //            u_energy (0...1 spin speed), u_gain (Digital Crown, 0.3...3).

    private static let common = """
    // Uniforms are only visible inside main() in SpriteKit's translator, so the
    // palette coefficients are passed in as arguments.
    vec3 palette(float t, vec3 a, vec3 b, vec3 c, vec3 d) { return a + b * cos(6.28318 * (c * t + d)); }
    vec3 pastel(vec3 c)   { return mix(c, vec3(1.0), 0.08); }
    """

    static let plasma = """
    void main() {
        // Centered, aspect-correct coords: x in about -0.5...0.5 * aspect, +y down.
        vec2 base = v_tex_coord - 0.5;
        base.x *= u_size.x / u_size.y;
        base.y = -base.y;

        // Tilt slides the whole field, so gravity feels like it drags the colors.
        vec2 uv = base + u_tilt * 0.35;

        // Time runs faster the harder you spin your wrist.
        float t = u_time * (0.6 + u_energy * 2.0);

        // Four overlapping sine waves. The last one is radial and is phase-shifted
        // by the integrated gyro angle, so twisting your wrist swirls the center.
        float v = sin(uv.x * 16.0 + t)
                + sin((uv.y * 16.0 + t) * 0.8)
                + sin((uv.x + uv.y) * 15.0 + t * 1.3)
                + sin(length(uv) * (8.0 + u_gain * 4.0) - t * 2.0 + u_spin);
        v *= 0.25;                                   // back to roughly -1...1

        // Map the wave value to a pastel rainbow; spin and time drift the hue.
        vec3 col = pastel(palette(v + u_spin * 0.05 + u_time * 0.03, u_pal_a, u_pal_b, u_pal_c, u_pal_d));

        // Round vignette so it sits nicely on the watch face.
        float vig = smoothstep(0.75, 0.35, length(base));
        gl_FragColor = vec4(col * (0.35 + 0.65 * vig), 1.0);
    }
    """
}
