// Headless MOJO plush render check: drives the real `CatRenderer.draw(...)` into an offscreen CGContext and writes
//   _tmp/mojo-verify/bubu-poses.png   (orange Bubu: idle / typing + lightstick / music cheer / napping / scruff-lifted)
// Plus the 12 × 19 slot decode smoke assertions (every character atlas decodes; sprite sizes match MojoAtlas.rects).
//   _tmp/mojo-verify/all-12-live.png  (all 12 MOJO characters typing on the real comic keyboard with lightsticks)
//   _tmp/mojo-verify/live-bubu-expressions.png  (live 2.5D Bubu pair on the standard-cat engine: 12 expressions / poses)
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

// 12 characters × 19 slots: every embedded Indexed-256 + tRNS atlas decodes, and every sprite matches MojoAtlas.rects.
var failures = 0
func check(_ ok: Bool, _ msg: String) { if !ok { print("FAIL: \(msg)"); failures += 1 } }
check(MojoAtlas.spriteCount == 19, "19 slots declared (got \(MojoAtlas.spriteCount))")
check(MojoAtlas.characters.count == 12, "12 characters (got \(MojoAtlas.characters.count))")
check(MojoAtlas.characters.map { $0.id } == ["bubu-orange", "bubu-blue", "banana-bro", "cherry-twins", "red-apple", "sweet-peach",
                                              "watermelon-bro", "shy-strawberry", "green-apple", "little-chili", "pure-bunny", "bass-bro"],
      "final 12-character roster order")
let faceSlots: Set<MojoSpriteId> = [.eyeL, .eyeR, .eyeClosed, .eyeHappy, .mouthIdle, .mouthHappy, .mouthAngry, .blush, .prop]
let artSlots: [MojoSpriteId: (Int, Int)] = [.body: (140, 218), .sleepBody: (160, 226), .liftBody: (130, 206), .topAcc: (15, 180), .pawL: (55, 120), .pawR: (55, 120)]
func opaquePixels(_ img: CGImage) -> (Int, CGRect) {
    let w = img.width, h = img.height
    guard let ctx = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4, space: CGColorSpaceCreateDeviceRGB(),
                              bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return (0, .zero) }
    ctx.draw(img, in: CGRect(x: 0, y: 0, width: w, height: h))
    guard let data = ctx.data else { return (0, .zero) }
    let px = data.assumingMemoryBound(to: UInt8.self)
    var n = 0, minX = w, minY = h, maxX = -1, maxY = -1
    for y in 0..<h { for x in 0..<w where px[(y * w + x) * 4 + 3] > 24 {
        n += 1; minX = min(minX, x); maxX = max(maxX, x); minY = min(minY, y); maxY = max(maxY, y)
    } }
    // bitmap row 0 is the bottom of the drawn image → flip to y-down image coordinates
    return n == 0 ? (0, .zero) : (n, CGRect(x: minX, y: h - 1 - maxY, width: maxX - minX + 1, height: maxY - minY + 1))
}
for info in MojoAtlas.characters {
    guard let set = MojoAtlas.sprites(for: info.id) else { check(false, "\(info.id) atlas decodes"); continue }
    check(set.count == MojoAtlas.spriteCount, "\(info.id): 19 sprites decoded (got \(set.count))")
    for id in MojoSpriteId.allCases {
        guard let img = set[id] else { check(false, "\(info.id).\(id.rawValue) missing"); continue }
        let r = MojoAtlas.rects[id] ?? .zero
        check(img.width == Int(r.width) && img.height == Int(r.height), "\(info.id).\(id.rawValue) size \(img.width)x\(img.height) matches rect \(r.size)")
        let (n, bb) = opaquePixels(img)
        if faceSlots.contains(id) {
            check(n == 0, "\(info.id).\(id.rawValue) stays fully transparent (authentic face lives on the body)")
        } else if let (minW, maxW) = artSlots[id] {
            check(n > 200 && bb.width >= CGFloat(minW) && bb.width <= CGFloat(maxW), "\(info.id).\(id.rawValue) opaque art width \(bb.width) in \(minW)...\(maxW)")
        } else {
            check(n > 200, "\(info.id).\(id.rawValue) has opaque art")
        }
    }
    // strictly mirrored symmetric paws: pawR is pawL flipped
    if let l = set[.pawL], let r = set[.pawR] {
        let (_, lb) = opaquePixels(l), (_, rb) = opaquePixels(r)
        check(Int(lb.width) == Int(rb.width) && Int(lb.height) == Int(rb.height) && abs(lb.minX - (CGFloat(l.width) - rb.maxX)) <= 1.0,
              "\(info.id): pawL / pawR are strict mirror images")
    }
}
// Sprite metrics used for accessory placement must come from the real opaque art (not the slot box).
if let sleep = MojoAtlas.sprites(for: "bubu-orange")?[.sleepBody], let body = MojoAtlas.sprites(for: "bubu-orange")?[.body] {
    let sb = CurrentRenderer.mojoOpaqueBounds(sleep), bb = CurrentRenderer.mojoOpaqueBounds(body)
    check(sb.minY > 2 && sb.minY < 90, "sleepBody opaque top found (got \(sb.minY))")
    check(bb.width > 140 && bb.width <= 220, "body opaque width (got \(bb.width))")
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

// 4. Live 2.5D Bubu pair on the standard-cat engine: 12 expressions / poses → _tmp/mojo-verify/live-bubu-expressions.png
let blue = SkinSpec.builtInMojo("bubu-blue")
let fruitIds = ["red-apple", "green-apple", "sweet-peach", "shy-strawberry", "watermelon-bro"]
let sculptedIds = ["banana-bro", "cherry-twins", "little-chili", "bass-bro", "pure-bunny"]
for info in MojoAtlas.characters {
    let s = SkinSpec.builtInMojo(info.id)
    check(s.isLiveMojo && !s.usesDouniDesk && s.supportsSkinSwap && s.supportsGamepad, "\(info.id) rides the live 2.5D plush engine")
}

/// Drives the standard-cat springs (not the Douni raise channels) for one live pose.
func live(_ skin: SkinSpec, time: CGFloat = 1.7, yaw: CGFloat = 0, pitch: CGFloat = 0, gaze: CGPoint = .zero,
          hunt: CGFloat = 0, happy: CGFloat = 0, petBody: CGFloat = 0, anger: CGFloat = 0, dizzy: CGFloat = 0,
          sleep: CGFloat = 0, lie: CGFloat = 0, yawn: CGFloat = 0, cover: CGFloat = 0,
          music: CGFloat = 0, musicPhase: CGFloat = 0, scruff: CGFloat = 0, swing: CGFloat = 0,
          typing: Bool = false, swap: CatPhysics.SkinSwapState? = nil) -> CatPhysics {
    let p = CatPhysics()
    p.time = time
    p.headYaw.value = yaw; p.headYaw.target = yaw
    p.headPitch.value = pitch; p.headPitch.target = pitch
    p.headTilt.value = yaw * 0.06
    p.eyeGaze.x.value = gaze.x; p.eyeGaze.y.value = gaze.y
    p.huntIntensity.value = hunt
    p.petHeadIntensity = happy; p.petBodyIntensity = petBody
    p.angerIntensity.value = anger; p.angerIntensity.target = anger
    p.dizzyIntensity.value = dizzy; p.dizzyIntensity.target = dizzy; p.dizzyPhase = 2.1
    p.sleepiness = sleep
    p.lieIntensity.value = lie; p.lieIntensity.target = lie
    p.yawnAmount = yawn
    p.pluginFrontPawCoverProgress = cover
    if cover > 0.5 { p.passwordFieldFocused = true }
    p.musicIntensity = music; p.musicPhase = musicPhase
    p.scruffDrag.value = scruff; p.scruffDrag.target = scruff; p.scruffSwing.value = swing
    if typing {
        p.rightPaw.x.value = 236; p.rightPaw.y.value = 262; p.rightPawTyping = true
        p.leftPaw.x.value = 150; p.leftPaw.y.value = 258; p.leftPawTyping = true
        p.kbImpactY.value = 0.5; p.kbImpactTilt.value = 0.2
    }
    p.skinSwap = swap
    RenderSettings.shared.overrideSkin = skin
    return p
}
let liveCells: [(String, SkinSpec, CatPhysics)] = [
    ("1 idle · head turned right · gaze right", bubu, live(bubu, yaw: 0.8, gaze: CGPoint(x: 0.8, y: 0.1))),
    ("2 typing on the 3D keyboard", bubu, live(bubu, time: 2.3, anger: 0.1, typing: true)),
    ("3 hunt: boba pupils + twin highlights", bubu, live(bubu, time: 1.2, pitch: -0.3, gaze: CGPoint(x: -0.5, y: 0.3), hunt: 1.0)),
    ("4 petted: happy ^ ^ eyes", bubu, live(bubu, time: 1.9, happy: 0.9, petBody: 0.5)),
    ("5 fast typing: angry + 💢", bubu, live(bubu, time: 2.2, anger: 1.0, typing: true)),
    ("6 dizzy: @ @ spiral eyes + stars + slump", bubu, live(bubu, time: 3.0, dizzy: 1.0)),
    ("7 sleepy: plush eyelids half down + big yawn", bubu, live(bubu, time: 0.8, sleep: 0.35, yawn: 0.5)),
    ("8 napping pillow on the keyboard (sleep = lie = 1, ︶ ︶)", bubu, live(bubu, time: 5.1, sleep: 1.0, lie: 1.0)),
    ("9 both paws cover eyes (plugin)", bubu, live(bubu, time: 1.4, yaw: -0.2, cover: 1.0)),
    ("10 music: blue-sea lightstick #1EB8FF + notes", bubu, live(bubu, time: 3.3, pitch: -0.3, gaze: CGPoint(x: 0.3, y: -0.4), music: 1.0, musicPhase: 1.2)),
    ("11 scruff lift: chubby round radish + startled o (no cat ghost)", bubu, live(bubu, time: 4.2, scruff: 1.0, swing: 0.3, typing: true)),
    ("12 blue Bubu: stubborn brows + typing + skin-swap bump", blue, live(blue, time: 2.6, anger: 0.35, typing: true,
                                                                     swap: CatPhysics.SkinSwapState(phase: .bump, elapsed: CatPhysics.skinSwapIncomingDuration + CatPhysics.skinSwapBumpDuration * 0.15, fromSkin: bubu))),
]
check(liveCells.count == 12, "12 live cells")
let liveImgs = liveCells.map { cell -> CGImage in
    RenderSettings.shared.overrideSkin = cell.1
    return render(cell.2)
}
for (i, img) in liveImgs.enumerated() { check(nonBackgroundPixels(img) > 4000, "live cell \(i + 1) '\(liveCells[i].0)' drew content") }
let liveSheet = sheet(cells: liveImgs, cols: 4, labels: liveCells.map { $0.0 })
let liveUrl = write(liveSheet, "live-bubu-expressions.png")
check(liveSheet.width == 4 * (W + 8) + 8, "live-bubu-expressions.png size")

// 5. Blue Stubborn Bubu full 12-expression sheet → _tmp/mojo-verify/live-blue-bubu-expressions.png
let blueCells: [(String, SkinSpec, CatPhysics)] = [
    ("1 idle · stubborn brows · gaze right", blue, live(blue, yaw: 0.8, gaze: CGPoint(x: 0.8, y: 0.1))),
    ("2 typing on the 3D keyboard", blue, live(blue, time: 2.3, anger: 0.1, typing: true)),
    ("3 hunt: starry eyes + open pink tongue", blue, live(blue, time: 1.2, pitch: -0.3, gaze: CGPoint(x: -0.5, y: 0.3), hunt: 1.0)),
    ("4 petted: happy ^ ^ eyes (brows relaxed)", blue, live(blue, time: 1.9, happy: 0.9, petBody: 0.5)),
    ("5 fast typing: fierce gritted teeth + 💢", blue, live(blue, time: 2.2, anger: 1.0, typing: true)),
    ("6 dizzy: @ @ spiral eyes + stars + slump", blue, live(blue, time: 3.0, dizzy: 1.0)),
    ("7 sleepy: plush eyelids half down + big yawn", blue, live(blue, time: 0.8, sleep: 0.35, yawn: 0.5)),
    ("8 napping pillow on the keyboard (︶ ︶)", blue, live(blue, time: 5.1, sleep: 1.0, lie: 1.0)),
    ("9 both paws cover eyes (plugin)", blue, live(blue, time: 1.4, yaw: -0.2, cover: 1.0)),
    ("10 music: starry eyes + lightstick #1EB8FF", blue, live(blue, time: 3.3, pitch: -0.3, gaze: CGPoint(x: 0.3, y: -0.4), music: 1.0, musicPhase: 1.2)),
    ("11 scruff lift: smooth oval + startled o", blue, live(blue, time: 4.2, scruff: 1.0, swing: 0.3, typing: true)),
    ("12 skin-swap bump (Orange -> Blue)", blue, live(blue, time: 2.6, anger: 0.35, typing: true,
                                                      swap: CatPhysics.SkinSwapState(phase: .bump, elapsed: CatPhysics.skinSwapIncomingDuration + CatPhysics.skinSwapBumpDuration * 0.15, fromSkin: bubu))),
]
let blueImgs = blueCells.map { cell -> CGImage in
    RenderSettings.shared.overrideSkin = cell.1
    return render(cell.2)
}
for (i, img) in blueImgs.enumerated() { check(nonBackgroundPixels(img) > 4000, "blue live cell \(i + 1) drew content") }
let blueSheet = sheet(cells: blueImgs, cols: 4, labels: blueCells.map { $0.0 })
_ = write(blueSheet, "live-blue-bubu-expressions.png")

// 6. Wave A: 5 Fruit MOJO dolls × 4 poses (Idle / Starry+Music / Fierce / Scruff) → _tmp/mojo-verify/live-fruits5.png
var fruitImgs: [CGImage] = []
var fruitLabels: [String] = []
let fruitPoseBuilders: [(String, (SkinSpec) -> CatPhysics)] = [
    ("idle", { s in live(s, time: 1.5, yaw: 0.25, gaze: CGPoint(x: 0.3, y: 0.1)) }),
    ("starry + lightstick", { s in live(s, time: 3.1, pitch: -0.2, gaze: CGPoint(x: 0.2, y: -0.2), music: 1.0, musicPhase: 1.2) }),
    ("fierce typing", { s in live(s, time: 2.2, anger: 1.0, typing: true) }),
    ("scruff lift", { s in live(s, time: 4.1, scruff: 1.0, swing: 0.25, typing: true) }),
]
for (poseName, builder) in fruitPoseBuilders {
    for fid in fruitIds {
        let s = SkinSpec.builtInMojo(fid)
        let info = MojoAtlas.resolvedCharacter(for: fid)
        RenderSettings.shared.overrideSkin = s
        let img = render(builder(s))
        check(nonBackgroundPixels(img) > 4000, "fruit \(fid) \(poseName) drew content")
        fruitImgs.append(img)
        fruitLabels.append("\(info.nameZh) · \(poseName)")
    }
}
let fruitsSheet = sheet(cells: fruitImgs, cols: 5, labels: fruitLabels)
_ = write(fruitsSheet, "live-fruits5.png")

// 7. Wave B: 5 Sculpted MOJO dolls × 4 poses → _tmp/mojo-verify/live-sculpted5.png
var sculptedImgs: [CGImage] = []
var sculptedLabels: [String] = []
for (poseName, builder) in fruitPoseBuilders {
    for sid in sculptedIds {
        let s = SkinSpec.builtInMojo(sid)
        let info = MojoAtlas.resolvedCharacter(for: sid)
        RenderSettings.shared.overrideSkin = s
        let img = render(builder(s))
        check(nonBackgroundPixels(img) > 4000, "sculpted \(sid) \(poseName) drew content")
        sculptedImgs.append(img)
        sculptedLabels.append("\(info.nameZh) · \(poseName)")
    }
}
let sculptedSheet = sheet(cells: sculptedImgs, cols: 5, labels: sculptedLabels)
_ = write(sculptedSheet, "live-sculpted5.png")

// 8. Complete 12-member live 2.5D STAYREAL MOJO FAMILY roster sheet (4×3) → _tmp/mojo-verify/live-all12-roster.png
var rosterImgs: [CGImage] = []
var rosterLabels: [String] = []
for (idx, info) in MojoAtlas.characters.enumerated() {
    let s = SkinSpec.builtInMojo(info.id)
    RenderSettings.shared.overrideSkin = s
    let p = live(s, time: 1.5 + CGFloat(idx) * 0.25, yaw: (idx % 2 == 0 ? 0.22 : -0.22), gaze: CGPoint(x: idx % 2 == 0 ? 0.25 : -0.25, y: 0.08))
    rosterImgs.append(render(p))
    rosterLabels.append("\(info.nameZh) · \(info.nameEn)")
}
let rosterSheet = sheet(cells: rosterImgs, cols: 4, labels: rosterLabels)
_ = write(rosterSheet, "live-all12-roster.png")

if failures != 0 { print("\(failures) check(s) failed"); exit(1) }
print("PASS: MOJO renderer — \(bubuUrl.path) (\(bubuImg.width)x\(bubuImg.height)), \(allUrl.path) (\(allImg.width)x\(allImg.height))")
