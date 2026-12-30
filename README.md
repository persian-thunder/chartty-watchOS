# Kawaii Gyro (｡◕‿◕｡)

A motion-driven kaomoji pet for Apple Watch. Everything is monospaced text.

## What your wrist does
| Motion | Pet |
|---|---|
| Tilt | slides across the screen, eyes look that way (◔ up, ◒ down), reaches an arm toward the fall |
| Spin wrist fast (gyro) | gets dizzy `(@﹏@)`, wobbles, `@ ~ ☆` swirl around it |
| Hold still ~5 s | falls asleep `(－ω－)`, `z Z` float up |
| Jolt while asleep | startled `(○Д○)` with `!` |
| Tap | pat → `(♥‿♥)` and hearts |
| Digital Crown | cycles pets: neko, kuma, usagi, tako |
| Long-press | recalibrate "flat" to your current wrist pose |

Ambient `. · ✦ *` sparkles fall in the direction of gravity and swirl with gyro spin.
Wall hits squash the pet and tap the Taptic Engine.

## Shader page
Swipe up from the pet for a full-screen GPU plasma shader (SpriteKit `SKShader`,
the shader path that exists on watchOS; SwiftUI's `Shader` API does not).
Crown sets intensity. Uniforms fed from the wrist: `u_tilt` (gravity), `u_spin`
(integrated gyro angle), `u_energy` (spin speed), `u_gain` (Crown). The shader
source is `ShaderScene.plasma`. Note: SpriteKit's translator only exposes
`v_tex_coord`/`u_time` inside `main`, not in helpers.

## Run it on your watch
1. Open `KawaiiGyro.xcodeproj` in Xcode.
2. Select the `KawaiiGyro` target → Signing & Capabilities → pick your Team.
   Change the bundle id if `world.entroplay.KawaiiGyro` is taken.
3. Pair your watch with your iPhone, connect the iPhone by cable, trust the Mac.
4. Choose your watch as the run destination and press Run. First install on a
   new watch takes a few minutes; approve the developer on the watch if asked
   (Settings → General → Device Management).

The simulator has no motion sensors; the app plays a synthetic wobble there so
you can still see the pet move.

## Files
- `MotionManager.swift` — CoreMotion device motion at 60 Hz, maps gravity to
  screen-space tilt, exposes gyro rotation rate and attitude.
- `PetModel.swift` — mood state machine, slide physics, glyph particles,
  kaomoji assembly. Add a pet by appending to `Pet.all`.
- `PetView.swift` — Canvas renderer, gestures, Crown handling.

## Regenerate the project
Edit `project.yml` and run `xcodegen generate` (installed via Homebrew), then
re-add the watch app key, which xcodegen drops:
`plutil -insert WKApplication -bool true KawaiiGyro/Info.plist`

Screenshot helper: launch argument `-page shader` opens the shader page first.
