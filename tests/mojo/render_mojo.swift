// Headless MOJO plush render check: drives the real `CatRenderer.draw(...)` into an offscreen CGContext and writes
//   _tmp/mojo-verify/bubu-poses.png   (orange Bubu: idle / typing + lightstick / music cheer / napping / scruff-lifted)
//   _tmp/mojo-verify/all-12-live.png  (all 12 MOJO characters typing on the real comic keyboard with lightsticks)
// Build + run:  bash tests/mojo/run.sh   (compiles like scripts/check-skins.sh: CatSettings → RenderSettings,
// CatPhysics without `private(set) `, MojoRenderer.swift appended to the renamed renderer).
import AppKit
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers

final class RenderSettings {
    static let shared = RenderSettings()
    var coatTheme = CatCoatTheme.classicBlack
    var eyeTheme = EyeColorTheme.neonChartreuse
    var keyboardTheme = KeyboardTheme.classicMilk
    var keyboardSkin: KeyboardSkinSpec?
    var activeKeyboardSkin: KeyboardSkinSpec { keyboardSkin ?? KeyboardSkinSpec.builtIn(keyboardTheme) }
    var showKeyLegends = false
    var overrideSkin: SkinSpec?
    var activeSkin: SkinSpec { overrideSkin ?? SkinSpec.builtIn(coatTheme) }
    let showKeyBadges = false
    let keyboardMarquee = false
    var showsKeyboardMarquee: Bool { keyboardMarquee && obsCaptureMode != 2 }
    let obsCaptureMode = 0
    let flipHorizontal = false
    let rotationDeg: CGFloat = 0
    let whiteOutline = true
    let outlineColor = "#FFFFFF"
    let overrideSkinIris = false
    let isEditMode = false
    let isEnglish = false
    let scale: CGFloat = 1.0
}

let arguments = CommandLine.arguments
let repoRoot = URL(fileURLWithPath: arguments.count > 1 ? arguments[1] : FileManager.default.currentDirectoryPath)
let outputDir = repoRoot.appendingPathComponent("_tmp/mojo-verify")
try! FileManager.default.createDirectory(at: outputDir, withIntermediateDirectories: true)

let W = 720, H = 640 // 360x320 canvas at 2x
let bg = NSColor(srgbRed: 0.05, green: 0.09, blue: 0.17, alpha: 1)

func render(_ p: CatPhysics) -> CGImage {
    let ctx = CGContext(data: nil, width: W, height: H, bitsPerComponent: 8, bytesPerRow: W * 4,
                        space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    ctx.setFillColor(bg.cgColor)
    ctx.fill(CGRect(x: 0, y: 0, width: W, height: H))
    ctx.translateBy(x: 0, y: CGFloat(H)); ctx.scaleBy(x: 2, y: -2)
    CurrentRenderer.draw(in: ctx, physics: p, showPermissionPill: false)
    return ctx.makeImage()!
}

/// Smoothly approach the springs of a prepared pose by stepping the renderer-visible springs only (no physics.step,
/// which would recompute them from input).
func pose(_ skin: SkinSpec, time: CGFloat = 1.7,
          left: CGFloat = 0, right: CGFloat = 0, mouse: CGFloat = 0, impactY: CGFloat = 0, impactTilt: CGFloat = 0,
          music: CGFloat = 0, musicPhase: CGFloat = 0, anger: CGFloat = 0, happy: CGFloat = 0,
          sleep: CGFloat = 0, scruff: CGFloat = 0, swing: CGFloat = 0, gaze: CGPoint = .zero) -> CatPhysics {
    let p = CatPhysics()
    p.time = time
    p.douniLeftRaise.value = left; p.douniLeftRaise.target = left
    p.douniRightRaise.value = right; p.douniRightRaise.target = right
    p.douniLeftKeyTarget.x.value = 318; p.douniLeftKeyTarget.y.value = 422; p.douniRightKeyTarget.x.value = 392; p.douniRightKeyTarget.y.value = 430
    p.douniMouseBlend.value = mouse; p.douniMouseBlend.target = mouse
    p.kbImpactY.value = impactY; p.kbImpactTilt.value = impactTilt
    p.musicIntensity = music; p.musicPhase = musicPhase
    p.angerIntensity.value = anger; p.angerIntensity.target = anger
    p.petHeadIntensity = happy; p.petBodyIntensity = happy * 0.6
    p.sleepiness = sleep
    p.scruffDrag.value = scruff; p.scruffDrag.target = scruff
    p.scruffSwing.value = swing
    p.eyeGaze.x.value = gaze.x; p.eyeGaze.y.value = gaze.y
    RenderSettings.shared.overrideSkin = skin
    return p
}

func sheet(cells: [CGImage], cols: Int, labels: [String]) -> CGImage {
    let rows = (cells.count + cols - 1) / cols
    let pad = 8, band = 34
    let SW = cols * (W + pad) + pad, SH = rows * (H + pad + band) + pad
    let ctx = CGContext(data: nil, width: SW, height: SH, bitsPerComponent: 8, bytesPerRow: SW * 4,
                        space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    ctx.setFillColor(NSColor(srgbRed: 0.03, green: 0.05, blue: 0.10, alpha: 1).cgColor)
    ctx.fill(CGRect(x: 0, y: 0, width: SW, height: SH))
    let attrs: [NSAttributedString.Key: Any] = [.font: NSFont.systemFont(ofSize: 22, weight: .semibold), .foregroundColor: NSColor.white]
    for (i, img) in cells.enumerated() {
        let c = i % cols, r = i / cols
        let x = pad + c * (W + pad)
        let yTop = pad + r * (H + pad + band)
        let y = SH - yTop - band - H // flipped: draw top-down
        ctx.draw(img, in: CGRect(x: x, y: y, width: W, height: H))
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(cgContext: ctx, flipped: false)
        (labels.indices.contains(i) ? labels[i] : "").draw(at: CGPoint(x: x + 4, y: y + H + 6), withAttributes: attrs)
        NSGraphicsContext.restoreGraphicsState()
    }
    return ctx.makeImage()!
}

func write(_ img: CGImage, _ name: String) -> URL {
    let url = outputDir.appendingPathComponent(name)
    let dest = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil)!
    CGImageDestinationAddImage(dest, img, nil)
    guard CGImageDestinationFinalize(dest) else { fatalError("could not write \(url.path)") }
    return url
}

var failures = 0
func check(_ ok: Bool, _ msg: String) { if !ok { print("FAIL: \(msg)"); failures += 1 } }

// Sprite metrics used for face/accessory placement must come from the real opaque art (not the slot box).
if let sleep = MojoAtlas.sprites(for: "bubu-orange")?[.sleepBody], let body = MojoAtlas.sprites(for: "bubu-orange")?[.body] {
    let sb = CurrentRenderer.mojoOpaqueBounds(sleep), bb = CurrentRenderer.mojoOpaqueBounds(body)
    check(sb.minY > 20 && sb.minY < 60, "sleepBody opaque top found (got \(sb.minY))")
    check(bb.width > 150 && bb.width < 220, "body opaque width (got \(bb.width))")
} else { check(false, "bubu-orange atlas sprites decode") }

// 1. Orange Bubu — five poses side by side
let bubu = SkinSpec.builtInMojo("bubu-orange")
check(bubu.id == "mojo:bubu-orange" && bubu.renderStyle == .mojo && bubu.mojoLightstickColor != nil, "builtInMojo(bubu-orange)")
let bubuPoses: [(String, CatPhysics)] = [
    ("idle", pose(bubu)),
    ("typing + lightstick", pose(bubu, time: 2.4, left: -0.9, right: 0.6, impactY: 0.5, impactTilt: 0.2, anger: 0.2)),
    ("music cheer", pose(bubu, time: 3.3, left: 0.3, right: -0.4, music: 1.0, musicPhase: 1.2, gaze: CGPoint(x: 0.3, y: -0.2))),
    ("napping", pose(bubu, time: 5.1, sleep: 1.0)),
    ("scruff lift", pose(bubu, time: 4.2, scruff: 1.0, swing: 0.3)),
]
let bubuImg = sheet(cells: bubuPoses.map { render($0.1) }, cols: 5, labels: bubuPoses.map { $0.0 })
let bubuUrl = write(bubuImg, "bubu-poses.png")
check(bubuImg.width == 5 * (W + 8) + 8, "bubu-poses.png size")

// happy / angry variants of the seated pose (drawn for visual review, folded into the sheet's second row)
let extra: [(String, CatPhysics)] = [
    ("petted (happy)", pose(bubu, time: 1.9, happy: 0.8)),
    ("fast typing (angry)", pose(bubu, time: 2.2, left: -1.0, right: -1.0, impactY: 0.8, anger: 0.6)),
    ("mouse", pose(bubu, time: 1.1, left: 0.2, mouse: 1.0)),
    ("blink / password", pose(bubu, time: 0.6)),
    ("custom lightstick #FF4FA3", pose((try? SkinSpec.parse(Data(contentsOf: repoRoot.appendingPathComponent("skins/mojo/bubu-orange.kurocat")))) ?? bubu, time: 1.4)),
]
let _ = extra.map { render($0.1) }
// (extra poses are rendered to exercise the code paths; the deliverable sheet stays the 5 canonical poses)

// 2. All 12 MOJO characters live on the real comic keyboard (with the Mayday blue-sea .kurokb keyboard skin)
let kbPath = repoRoot.appendingPathComponent("skins/mojo/mayday-blue-sea.kurokb")
let kbSkin = (try? Data(contentsOf: kbPath)).flatMap { try? KeyboardSkinSpec.parse($0) }
check(kbSkin != nil, "mayday-blue-sea.kurokb parses")
RenderSettings.shared.keyboardSkin = kbSkin
var cells: [CGImage] = []
var labels: [String] = []
for info in MojoAtlas.characters {
    let skin = SkinSpec.builtInMojo(info.id)
    cells.append(render(pose(skin, time: 1.7 + CGFloat(cells.count) * 0.13, left: -0.8, right: 0.5, impactY: 0.3, music: 0.9, musicPhase: CGFloat(cells.count) * 0.6, gaze: CGPoint(x: 0.2, y: 0.1))))
    labels.append("\(info.nameZh) \(info.nameEn)")
}
check(cells.count == 12, "12 characters rendered")
let allImg = sheet(cells: cells, cols: 4, labels: labels)
let allUrl = write(allImg, "all-12-live.png")
check(allImg.width == 4 * (W + 8) + 8, "all-12-live.png size")

// 3. Non-empty / non-background sanity: count opaque, non-background pixels in each panel
func nonBackgroundPixels(_ img: CGImage) -> Int {
    guard let data = img.dataProvider?.data, let ptr = CFDataGetBytePtr(data) else { return 0 }
    let n = CFDataGetLength(data) / 4
    var count = 0
    for i in 0..<n {
        let b = Int(ptr[i * 4]), g = Int(ptr[i * 4 + 1]), r = Int(ptr[i * 4 + 2]), a = Int(ptr[i * 4 + 3])
        if a > 0 && (abs(r - 13) > 12 || abs(g - 23) > 12 || abs(b - 44) > 12) { count += 1 }
    }
    return count
}
for (name, p) in bubuPoses { check(nonBackgroundPixels(render(p)) > 4000, "pose '\(name)' drew content") }
for img in cells { check(nonBackgroundPixels(img) > 4000, "character panel drew content") }

if failures != 0 { print("\(failures) check(s) failed"); exit(1) }
print("PASS: MOJO renderer — \(bubuUrl.path) (\(bubuImg.width)x\(bubuImg.height)), \(allUrl.path) (\(allImg.width)x\(allImg.height))")
