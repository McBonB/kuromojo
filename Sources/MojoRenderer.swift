// MARK: - MOJO FAMILY Plush Doll Renderer (renderStyle "mojo")
//
// Independent 19-slot sprite rig for the MOJO FAMILY plush dolls (MojoAtlas.swift), sharing the exact
// Xiao Douni V2 comic desk (keyboard / mouse / tablet) with `.douni` and `.beagle` so `.kurokb` skins such as
// `mayday-blue-sea.kurokb` keep working. Everything is drawn in V2Space (832x720) under the same desk transform.
// Listening to music is shown with a cheering lightstick + floating notes instead of cat-ear headphones.
//
// The authentic STAYREAL 2D art already carries the signature face on `body` / `sleepBody` / `liftBody`, so this
// renderer never overlays the eye / mouth / blush slots: it only adds the top accessory (seamlessly seated on the
// crown, 6–10 px embedded and drawn behind the body), the symmetric short paws (kept on the lower half so they never
// cover the face), the napping bubble, the fast-typing anger mark and the Mayday lightstick FX.

import AppKit
import CoreGraphics

extension CatRenderer {

    /// Sprite set for one skin: a custom atlas (`mojoAtlasPng`) wins over the embedded character atlas.
    static func mojoSprites(for skin: SkinSpec) -> [MojoSpriteId: CGImage] {
        if let png = skin.mojoAtlasPng, let set = MojoAtlas.sprites(fromPngData: png, cacheKey: "skin:" + skin.id) {
            return set
        }
        return MojoAtlas.sprites(for: skin.mojoId) ?? [:]
    }

    /// Per-character crown-seating nudge for `topAcc` (1x body px; dx → right, dy → down). The atlas slot is only
    /// 120 px tall with its anchor row at 112, so a 20+ px sink cannot be baked into the PNG without clipping the
    /// art — it is applied here in screen space instead, keeping `CharacterInfo` untouched (Win/Linux ABI).
    private static let mojoTopAccNudges: [String: (CGFloat, CGFloat)] = [
        "banana-bro": (60, 20),  // brown stem centred on the banana tip (body apex sits 60 px right of centre) and seated firmly on it
        "bass-bro": (0, 22),     // neck bottom sinks seamlessly into the red bass body's top groove
    ]

    private static var mojoBoundsCache: [ObjectIdentifier: CGRect] = [:]

    /// Opaque bounding box of a sprite in image pixels (y-down, like the V2 canvas); cached per image.
    static func mojoOpaqueBounds(_ img: CGImage) -> CGRect {
        let key = ObjectIdentifier(img)
        if let c = mojoBoundsCache[key] { return c }
        var bounds = CGRect(x: 0, y: 0, width: img.width, height: img.height)
        let w = img.width, h = img.height
        if w > 0, h > 0, w <= 1024, h <= 1024, let ctx = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4,
                                             space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) {
            ctx.draw(img, in: CGRect(x: 0, y: 0, width: w, height: h))
            if let data = ctx.data {
                let px = data.assumingMemoryBound(to: UInt8.self)
                var minX = w, minY = h, maxX = -1, maxY = -1
                for y in 0..<h {
                    let row = y * w
                    for x in 0..<w where px[(row + x) * 4 + 3] > 24 {
                        if x < minX { minX = x }
                        if x > maxX { maxX = x }
                        if y < minY { minY = y }
                        if y > maxY { maxY = y }
                    }
                }
                // CG bitmap memory row 0 is the bottom of the drawn image; flip to y-down image coordinates
                if maxX >= 0 { bounds = CGRect(x: minX, y: h - 1 - maxY, width: maxX - minX + 1, height: maxY - minY + 1) }
            }
        }
        mojoBoundsCache[key] = bounds
        return bounds
    }

    private static func drawMojoSprite(_ set: [MojoSpriteId: CGImage], in ctx: CGContext, _ id: MojoSpriteId,
                                       px: CGFloat, py: CGFloat, ax: CGFloat, ay: CGFloat, sc: CGFloat,
                                       rot: CGFloat = 0, flipX: Bool = false, alpha: CGFloat = 1) {
        guard let img = set[id] else { return }
        let dw = CGFloat(img.width) * sc
        let dh = CGFloat(img.height) * sc
        ctx.saveGState()
        if alpha < 1 { ctx.setAlpha(alpha) }
        ctx.translateBy(x: px, y: py)
        if rot != 0 { ctx.rotate(by: rot) }
        // CGContext.draw draws images upside-down in a flipped Y-down context, so flip Y locally (same as Beagle).
        ctx.scaleBy(x: flipX ? -1.0 : 1.0, y: -1.0)
        ctx.draw(img, in: CGRect(x: -dw * ax, y: -dh * (1.0 - ay), width: dw, height: dh))
        ctx.restoreGState()
    }

    private static func drawMojoSprite(_ set: [MojoSpriteId: CGImage], in ctx: CGContext, _ id: MojoSpriteId,
                                       cx: CGFloat, cy: CGFloat, sc: CGFloat, rot: CGFloat = 0, flipX: Bool = false, alpha: CGFloat = 1) {
        drawMojoSprite(set, in: ctx, id, px: cx, py: cy, ax: 0.5, ay: 0.5, sc: sc, rot: rot, flipX: flipX, alpha: alpha)
    }

    /// 4-point star (cheer particle). `size` is the outer radius.
    private static func drawMojoStar(in ctx: CGContext, center: CGPoint, size: CGFloat, color: CGColor, rot: CGFloat = 0) {
        let path = CGMutablePath()
        for k in 0..<8 {
            let ka = CGFloat(k) * (.pi / 4.0) + rot
            let rad = (k % 2 == 0) ? size : size * 0.40
            let pt = CGPoint(x: center.x + cos(ka) * rad, y: center.y + sin(ka) * rad)
            if k == 0 { path.move(to: pt) } else { path.addLine(to: pt) }
        }
        path.closeSubpath()
        ctx.setFillColor(color)
        ctx.addPath(path)
        ctx.fillPath()
    }

    /// Hand-drawn eighth note (♪) for the music cheer particles.
    private static func drawMojoNote(in ctx: CGContext, at p: CGPoint, size: CGFloat, color: CGColor, rot: CGFloat = 0) {
        ctx.saveGState()
        ctx.translateBy(x: p.x, y: p.y)
        ctx.rotate(by: rot)
        ctx.setFillColor(color)
        ctx.setStrokeColor(color)
        ctx.setLineWidth(max(1.5, size * 0.16))
        ctx.setLineCap(.round)
        // head
        ctx.fillEllipse(in: CGRect(x: -size * 0.42, y: size * 0.12, width: size * 0.62, height: size * 0.44))
        // stem
        ctx.move(to: CGPoint(x: size * 0.16, y: size * 0.34))
        ctx.addLine(to: CGPoint(x: size * 0.16, y: -size * 0.62))
        ctx.strokePath()
        // flag
        ctx.move(to: CGPoint(x: size * 0.16, y: -size * 0.62))
        ctx.addQuadCurve(to: CGPoint(x: size * 0.52, y: -size * 0.10), control: CGPoint(x: size * 0.56, y: -size * 0.46))
        ctx.strokePath()
        ctx.restoreGState()
    }

    private static func drawMojoSoftGlow(in ctx: CGContext, center: CGPoint, radius: CGFloat, color: NSColor) {
        guard let rgb = color.usingColorSpace(.sRGB) else { return }
        let colors = [rgb.withAlphaComponent(0.55).cgColor, rgb.withAlphaComponent(0.0).cgColor] as CFArray
        guard let grad = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors, locations: [0.0, 1.0]) else { return }
        ctx.saveGState()
        ctx.drawRadialGradient(grad, startCenter: center, startRadius: 0, endCenter: center, endRadius: max(1, radius), options: [])
        ctx.restoreGState()
    }

    /// Lightstick colour: skin override or the character default; on strong beats the hue drifts (blue sea → rainbow).
    private static func mojoLightstickColor(skin: SkinSpec, info: MojoCharacterInfo, physics: CatPhysics, huePhase: CGFloat) -> NSColor {
        let base = skin.mojoLightstickColor?.srgbNS
            ?? NSColor(srgbRed: CGFloat(info.lightstickRGB.0) / 255, green: CGFloat(info.lightstickRGB.1) / 255, blue: CGFloat(info.lightstickRGB.2) / 255, alpha: 1)
        let rainbow = min(1, max(0, (physics.musicIntensity - 0.55) / 0.45))
        guard rainbow > 0.01 else { return base }
        let wave = (sin(huePhase) + 1) * 0.5
        let rainbowColor = NSColor(srgbRed: wave, green: 1 - abs(huePhase.truncatingRemainder(dividingBy: 2)) * 0.5, blue: 1 - wave, alpha: 1)
        return blendColor(base, rainbowColor, t: rainbow * 0.75)
    }

    // Smoothed cheer strength (render-side state; driven by physics.time so it is reproducible in headless renders).
    private static var mojoCheerAlpha: CGFloat = 0
    private static var mojoCheerLastT: CGFloat = -1

    static func drawMojoScene(
        in ctx: CGContext,
        physics: CatPhysics,
        skin: SkinSpec,
        kbSkin: KeyboardSkinSpec,
        kbTheme: KeyboardTheme,
        eyeTheme: EyeColorTheme,
        showLegends: Bool,
        flipped: Bool,
        marquee: Bool
    ) {
        let scruff = max(0, min(1, physics.scruffDrag.value))
        let scruffS = smoothstep(0.0, 1.0, scruff)
        let lie = max(0, min(1, physics.lieIntensity.value))
        let sleepVal = max(lie, physics.sleepiness > 0.48 ? min(1.0, (physics.sleepiness - 0.48) / 0.35) : 0.0)
        let sleepS = smoothstep(0.0, 1.0, sleepVal) * (1.0 - scruffS)
        let anger = max(0, min(1, physics.angerIntensity.value))
        let happy = max(physics.petHeadIntensity, physics.petBodyIntensity)
        let t = physics.time
        let breath = sin(t * 2.3)
        let seatX = CatPhysics.seatAnchor.x + physics.bodyShiftX.value

        let deskV2Scale: CGFloat = 0.405
        let deskTx: CGFloat = 14.0 + physics.bodyShiftX.value
        let deskTy: CGFloat = 58.0 // desk sits a touch lower than Douni so the authentic low-set mouth stays visible above the keys

        // Same desk styling as Douni V2 / Beagle: retro grey by default, or the chosen .kurokb skin
        let useDefaultRetroGrey = (kbSkin.id == "builtin:0")
        let kbDeckColor = useDefaultRetroGrey ? NSColor(calibratedRed: 0.725, green: 0.733, blue: 0.733, alpha: 1.0) : kbSkin.deck.ns
        let kbBevelColor = useDefaultRetroGrey ? NSColor(calibratedRed: 0.608, green: 0.616, blue: 0.612, alpha: 1.0) : kbSkin.base.ns
        let kbKeyColor = useDefaultRetroGrey ? NSColor(calibratedRed: 0.698, green: 0.706, blue: 0.702, alpha: 1.0) : kbSkin.key.ns
        let kbAccentColor = useDefaultRetroGrey ? NSColor(calibratedRed: 0.658, green: 0.666, blue: 0.662, alpha: 1.0) : kbSkin.accent.ns
        let mouseBodyColor = useDefaultRetroGrey ? NSColor(calibratedRed: 0.745, green: 0.753, blue: 0.753, alpha: 1.0) : kbSkin.mouseBody.ns
        let mouseWheelColor = useDefaultRetroGrey ? NSColor(calibratedRed: 0.36, green: 0.35, blue: 0.34, alpha: 1.0) : kbSkin.wheel.ns
        let baseGlow = useDefaultRetroGrey ? NSColor(calibratedRed: 1.0, green: 0.84, blue: 0.24, alpha: 1.0) : eyeTheme.glowColor
        let glowBaseColor = anger > 0.05
            ? blendColor(baseGlow, NSColor(calibratedRed: 1.0, green: 0.34, blue: 0.14, alpha: 1.0), t: min(0.88, anger * 0.88))
            : baseGlow
        let ink = skin.palette.outline?.ns ?? douniInkColor
        let catLW: CGFloat = 10.8
        let kbLW: CGFloat = 12.6

        let impY = max(-0.4, min(1.3, physics.kbImpactY.value))
        let impT = max(-0.9, min(0.9, physics.kbImpactTilt.value))
        let leftPose = max(-1.08, min(1.08, physics.douniLeftRaise.value))
        let rightPose = max(-1.08, min(1.08, physics.douniRightRaise.value))
        let mouseBlend = max(0, min(1, physics.douniMouseBlend.value))
        let isTablet = physics.isTabletActive
        let typingActive = abs(leftPose) > 0.20 || abs(rightPose) > 0.20

        let mouseCenter = CGPoint(
            x: 168 + physics.mouseOffset.point.x * 5.2,
            y: 286 + physics.mouseOffset.point.y * 4.5
        )
        let mousePress = max(physics.mousePressLeft.value, max(physics.mousePressRight.value, physics.mousePressMiddle.value))
        let nibUV = douniTabletUV(from: physics.tabletNib.point)
        let v2Nib = v2TabletPoint(u: nibUV.u, v: nibUV.v)
        let tabletPress = max(0, min(1, physics.tabletPenPress.value))

        let set = mojoSprites(for: skin)
        guard !set.isEmpty else { return }
        let info = MojoAtlas.resolvedCharacter(for: skin.mojoId)

        // Plush metrics in V2Space (832x720), derived from the real opaque bounds of the body sprite
        let SM: CGFloat = 1.55 // seated plush scale inside V2Space (Beagle uses 1.76 for its head)
        let SL: CGFloat = 0.74 // lifted (canvas space)
        let SS: CGFloat = 0.80 // napping (canvas space)
        let bodyW: CGFloat = CGFloat(set[.body]?.width ?? 220) * SM
        let bodyH: CGFloat = CGFloat(set[.body]?.height ?? 210) * SM
        let gaze = physics.eyeGaze.point
        let music = physics.musicIntensity
        let beat = abs(sin(physics.musicPhase))

        // ---- Cheer (lightstick) strength: music / fast typing / petting / active keys ----
        let cheerTarget: CGFloat = (music > 0.04 || anger > 0.04 || happy > 0.12 || typingActive) ? 1 : 0
        if mojoCheerLastT >= 0 && t > mojoCheerLastT && t - mojoCheerLastT < 0.5 {
            let dt = t - mojoCheerLastT
            let rate: CGFloat = cheerTarget > mojoCheerAlpha ? 5.0 : 2.2
            mojoCheerAlpha += (cheerTarget - mojoCheerAlpha) * min(1.0, dt * rate)
        } else {
            mojoCheerAlpha = cheerTarget // first frame / headless seek: snap
        }
        mojoCheerLastT = t
        let cheerAlpha = max(0, min(1, mojoCheerAlpha))

        let drawV2DeskOnly: (CGFloat, CGFloat) -> Void = { alpha, dropY in
            guard alpha > 0.01 else { return }
            ctx.saveGState()
            ctx.setAlpha(alpha)
            ctx.translateBy(x: deskTx, y: deskTy + dropY)
            ctx.scaleBy(x: deskV2Scale, y: deskV2Scale)
            ctx.setLineCap(.round)
            ctx.setLineJoin(.round)
            if isTablet {
                drawDouniComicTablet(
                    in: ctx, physics: physics,
                    deckColor: kbDeckColor, bevelColor: kbBevelColor,
                    padColor: kbKeyColor, accentColor: kbAccentColor,
                    glowColor: glowBaseColor, eyeColor: eyeTheme.primaryColor,
                    ink: ink, lw: catLW, showParkedStylus: mouseBlend < 0.18
                )
            } else {
                drawDouniComicMouse(
                    in: ctx, center: mouseCenter,
                    pressLeft: physics.mousePressLeft.value,
                    pressRight: physics.mousePressRight.value,
                    pressMiddle: physics.mousePressMiddle.value,
                    bodyColor: mouseBodyColor, bevelColor: kbBevelColor,
                    wheelColor: mouseWheelColor, glowColor: glowBaseColor,
                    ink: ink, lw: catLW
                )
            }
            drawDouniV2Keyboard(
                in: ctx, physics: physics,
                deckColor: kbDeckColor, bevelColor: kbBevelColor,
                keyColor: kbKeyColor, accentColor: kbAccentColor,
                glowColor: glowBaseColor, marquee: marquee,
                ink: ink, lw: kbLW, impactY: impY, impactTilt: impT
            )
            ctx.restoreGState()
        }

        // Opaque art metrics of a body sprite: (centre x offset from the sprite centre, crown offset, width, height) × sc.
        let bodyMetrics: (MojoSpriteId, CGFloat) -> (CGFloat, CGFloat, CGFloat, CGFloat) = { bodyId, sc in
            let img = set[bodyId]
            let bb = img.map { mojoOpaqueBounds($0) } ?? CGRect(x: 0, y: 0, width: 220, height: 210)
            let cxOff = (bb.midX - CGFloat(img?.width ?? 220) / 2) * sc
            return (cxOff, bb.minY * sc, bb.width * sc, bb.height * sc)
        }
        // Password field focused: a gentle privacy shade (ink sunglasses bar) over the eyes — the only face overlay.
        let drawPrivacyShade: (CGFloat, CGFloat, CGFloat, MojoSpriteId) -> Void = { cx, bodyTopY, sc, bodyId in
            guard physics.passwordFieldFocused else { return }
            let m = bodyMetrics(bodyId, sc)
            let bcx = cx + m.0, bw = m.2, bh = m.3
            let eyeY = bodyTopY + m.1 + bh * 0.40
            let barW = bw * 0.56, barH = max(8, bh * 0.135)
            let r = CGRect(x: bcx - barW / 2, y: eyeY - barH / 2, width: barW, height: barH)
            ctx.saveGState()
            ctx.setShadow(offset: CGSize(width: 0, height: sc * 1.5), blur: sc * 4, color: NSColor.black.withAlphaComponent(0.28).cgColor)
            ctx.setFillColor(ink.cgColor)
            ctx.addPath(CGPath(roundedRect: r, cornerWidth: barH / 2, cornerHeight: barH / 2, transform: nil))
            ctx.fillPath()
            ctx.restoreGState()
            // glint
            ctx.setFillColor(NSColor.white.withAlphaComponent(0.55).cgColor)
            ctx.fillEllipse(in: CGRect(x: r.minX + barW * 0.10, y: r.minY + barH * 0.22, width: barW * 0.14, height: barH * 0.30))
            ctx.fillEllipse(in: CGRect(x: r.minX + barW * 0.60, y: r.minY + barH * 0.22, width: barW * 0.14, height: barH * 0.30))
        }
        // Napping: comic sleep bubble drifting up from the crown of `sleepBody`.
        let drawSleepBubble: (CGFloat, CGFloat, CGFloat, MojoSpriteId) -> Void = { cx, bodyTopY, sc, bodyId in
            let m = bodyMetrics(bodyId, sc)
            let bubSc = sc * (0.95 + 0.12 * sin(t * 2.2))
            drawMojoSprite(set, in: ctx, .bubble, cx: cx + m.0 + m.2 * 0.60, cy: bodyTopY + m.1 + m.3 * 0.06 + breath * 1.5 - abs(sin(t * 1.3)) * 3.0, sc: bubSc)
        }
        // Fast-typing anger mark bouncing beside the crown.
        let drawAngerMark: (CGFloat, CGFloat, CGFloat, MojoSpriteId) -> Void = { cx, bodyTopY, sc, bodyId in
            let m = bodyMetrics(bodyId, sc)
            let pulse: CGFloat = 1.0 + sin(t * 14.0) * 0.12
            let hop = abs(sin(t * 9.0)) * 4.0
            drawMojoSprite(set, in: ctx, .anger, cx: cx + m.0 + m.2 * 0.34, cy: bodyTopY + m.1 - sc * 10 - hop, sc: sc * 0.9 * pulse * (0.8 + 0.2 * min(1, anger * 3)), rot: sin(t * 9.0) * 0.15)
        }

        // (cx, spriteTopY, sc, rot, bodyId) — top accessory seated seamlessly on the crown of the opaque art:
        // the kTopAnchorY row (art bottom) is laid `embed` px *below* the crown so it sinks 6–10 px into the head,
        // and the accessory is drawn BEFORE the body so the overlap tucks behind it (never floats).
        let drawTopAcc: (CGFloat, CGFloat, CGFloat, CGFloat, MojoSpriteId, CGFloat) -> Void = { cx, bodyTopY, sc, rot, bodyId, embed in
            guard let acc = set[.topAcc] else { return }
            let m = bodyMetrics(bodyId, sc)
            let k = sc * info.topAccScale
            let ay = min(1, CGFloat(MojoAtlas.topAnchorY) / max(1, CGFloat(acc.height)))
            let nudge = mojoTopAccNudges[info.id] ?? (0, 0)
            drawMojoSprite(set, in: ctx, .topAcc, px: cx + m.0 + nudge.0 * sc, py: bodyTopY + m.1 + (embed + nudge.1) * sc,
                           ax: 0.5, ay: ay, sc: k, rot: rot)
        }

        // Short plush paw stretched from shoulder to tip. pawL's wrist is on its right end, pawR's on its left end;
        // both are laid along the shoulder→tip axis with the wrist end at the shoulder.
        let drawPaw: (CGPoint, CGPoint, Bool) -> Void = { sh, tip, isLeft in
            let dx = tip.x - sh.x, dy = tip.y - sh.y
            let dist = max(24.0, hypot(dx, dy))
            let img = isLeft ? set[.pawL] : set[.pawR]
            guard let img = img else { return }
            let pawSc = SM * 0.72
            let native = CGFloat(img.width) * pawSc * 0.90
            let lenScale = max(0.55, min(1.60, dist / native))
            ctx.saveGState()
            ctx.translateBy(x: (sh.x + tip.x) / 2, y: (sh.y + tip.y) / 2)
            ctx.rotate(by: atan2(dy, dx))
            ctx.scaleBy(x: (isLeft ? -1.0 : 1.0) * lenScale, y: 1.0)
            drawMojoSprite(set, in: ctx, isLeft ? .pawL : .pawR, px: 0, py: 0, ax: 0.5, ay: 0.5, sc: pawSc)
            ctx.restoreGState()
        }

        // Lightstick + glow + rising star/note particles (cheer). `k` is the sprite scale, `sway` the tilt in radians;
        // `layer` 0 = soft glow (behind the body), 1 = stick + particles (in front).
        let drawCheer: (CGPoint, CGFloat, CGFloat, CGFloat, Int) -> Void = { stickBase, k, sway, alpha, layer in
            guard alpha > 0.01, set[.lightstick] != nil, set[.lightstickGlow] != nil else { return }
            let stickH = CGFloat(set[.lightstick]!.height) * k
            let stickW = CGFloat(set[.lightstick]!.width) * k
            let color = mojoLightstickColor(skin: skin, info: info, physics: physics, huePhase: physics.musicPhase * 0.5)
            let breathe = 1.0 + music * 0.22 * beat + anger * 0.10 * sin(t * 14.0)
            ctx.saveGState()
            ctx.setAlpha(alpha)
            ctx.translateBy(x: stickBase.x, y: stickBase.y)
            ctx.rotate(by: sway)
            if layer == 0 {
                // Soft radial halo centred on the glowing tube (upper 62% of the stick) + tinted glow sprite.
                // The glow sprite shares the stick's EXACT (px, py, ax, ay, sc, rot): the atlas already lays both slots
                // on the same base line and horizontal centre, so the colour hugs the tube instead of drifting above it.
                drawMojoSoftGlow(in: ctx, center: CGPoint(x: 0, y: -stickH * 0.69), radius: stickW * 2.6 * breathe, color: color)
                ctx.saveGState()
                ctx.setAlpha(alpha * 0.85 * min(1, 0.45 + music))
                drawMojoSprite(set, in: ctx, .lightstickGlow, px: 0, py: 0, ax: 0.5, ay: 1.0, sc: k)
                ctx.restoreGState()
                ctx.restoreGState()
                return
            }
            drawMojoSprite(set, in: ctx, .lightstick, px: 0, py: 0, ax: 0.5, ay: 1.0, sc: k)
            // gentle highlight pulse on the stick tip on strong beats
            if music > 0.04 {
                ctx.saveGState()
                ctx.setAlpha(alpha * 0.35 * beat * music)
                drawMojoStar(in: ctx, center: CGPoint(x: 0, y: -stickH * 0.88), size: stickW * 0.45 * breathe, color: NSColor.white.cgColor, rot: t)
                ctx.restoreGState()
            }
            ctx.restoreGState()
            // 4 rising, twinkling stars / notes
            for i in 0..<4 {
                let phase = (t * 0.32 + CGFloat(i) * 0.25).truncatingRemainder(dividingBy: 1)
                let rise = phase * 150.0
                let px = stickBase.x + sin(phase * 6.0 + CGFloat(i) * 1.7) * 22.0 + CGFloat(i % 2) * 18.0 - 8.0 + sin(sway) * rise
                let py = stickBase.y - stickH * 0.75 - rise
                let twinkle = sin(phase * .pi)
                let a = alpha * twinkle * (0.6 + 0.4 * beat)
                let size: CGFloat = (i % 2 == 0 ? 11.0 : 8.5) * (0.8 + 0.4 * twinkle)
                ctx.setAlpha(a)
                if music > 0.04 && i % 2 == 1 {
                    drawMojoNote(in: ctx, at: CGPoint(x: px, y: py), size: size * 1.9, color: color.cgColor, rot: sin(phase * 5.0 + CGFloat(i)) * 0.35)
                } else {
                    drawMojoStar(in: ctx, center: CGPoint(x: px, y: py), size: size, color: color.cgColor, rot: phase * 2.0)
                }
            }
        }

        // ---------- Pose 5: Scruff-lifted dangling plush ----------
        if scruffS > 0.35 {
            drawV2DeskOnly(1.0 - smoothstep(0.0, 0.48, scruffS), scruffS * 28.0)
            let swing = max(-0.5, min(0.5, physics.scruffSwing.value))
            let hx = seatX - 18
            let hy: CGFloat = 158
            let accSwing = sin(t * 4.5) * 0.07 - swing * 0.22
            let lh = CGFloat(set[.liftBody]?.height ?? 210) * SL
            let lTop = -lh * 0.5
            // whole plush pendulums with the scruff swing
            ctx.saveGState()
            ctx.translateBy(x: hx, y: hy)
            ctx.rotate(by: swing * 0.16)
            drawTopAcc(0, lTop, SL, accSwing, .liftBody, 8)
            // paws hang from the sides of liftBody, wrists tucked behind the body, tips dangling with a light sway
            let m = bodyMetrics(.liftBody, SL)
            let sy = lTop + m.1 + m.3 * 0.60 + abs(sin(t * 3.4)) * 1.5
            let sway = sin(t * 4.2) * 7.0 + swing * 14.0
            drawPaw(CGPoint(x: m.0 - m.2 / 2 + SL * 12, y: sy), CGPoint(x: m.0 - m.2 / 2 - SL * 10 + sway, y: sy + SL * 62), true)
            drawPaw(CGPoint(x: m.0 + m.2 / 2 - SL * 12, y: sy), CGPoint(x: m.0 + m.2 / 2 + SL * 10 + sway, y: sy + SL * 62), false)
            drawMojoSprite(set, in: ctx, .liftBody, cx: 0, cy: 0, sc: SL)
            drawPrivacyShade(0, lTop, SL, .liftBody)
            ctx.restoreGState()
            return
        }

        // ---------- Pose 4: Curled-up napping plush ----------
        if sleepS > 0.45 {
            drawV2DeskOnly(1.0 - smoothstep(0.45, 0.80, sleepS), smoothstep(0.45, 0.80, sleepS) * 34.0)
            let slAlpha = smoothstep(0.45, 0.65, sleepS)
            let hx = seatX - 30
            let hy = 176 + breath * 0.7
            let lh = CGFloat(set[.sleepBody]?.height ?? 170) * SS
            ctx.saveGState()
            ctx.setAlpha(slAlpha)
            drawTopAcc(hx, hy - lh * 0.5, SS, 0, .sleepBody, 6)
            drawMojoSprite(set, in: ctx, .sleepBody, cx: hx, cy: hy, sc: SS)
            drawSleepBubble(hx, hy - lh * 0.5, SS, .sleepBody)
            ctx.restoreGState()
            return
        }

        // ---------- Poses 1 / 2 / 3 in Xiao Douni V2Space ----------
        let angerShakeX: CGFloat = anger > 0.08 ? sin(t * 42.0) * 3.2 * anger : 0
        let happyBounce = happy > 0.15 ? abs(sin(t * 7.5)) * 6.0 * smoothstep(0.15, 0.6, happy) : 0
        let musicSway = sin(physics.musicPhase * 0.5) * 0.05 * music
        let headBobY = abs(leftPose - rightPose) * 2.5 + breath * 1.6 + impY * 5.2 + anger * 5.0 - happyBounce
        let mouseTilt = max(-1, min(1, gaze.x)) * 0.035 // head tilts slightly towards the pointer
        let bodyTiltRad = -rightPose * 0.010 + leftPose * 0.012 + physics.headTilt.value * 0.10 + impT * 0.014 + musicSway + mouseTilt
        // Q-bouncy breathing: squash & stretch around the seat
        let stretch = 1.0 + breath * 0.016 + impY * 0.030 // squash & stretch: typing impact lands, then springs back
        let faceMode = anger > 0.15 ? "angry" : (happy > 0.15 ? "happy" : "idle")
        let accBob = sin(t * 2.3 - 0.5) * 0.04 + (leftPose - rightPose) * 0.05 + impY * 0.06

        ctx.saveGState()
        ctx.translateBy(x: deskTx, y: deskTy)
        ctx.scaleBy(x: deskV2Scale, y: deskV2Scale)
        ctx.setLineCap(.round)
        ctx.setLineJoin(.round)

        // 1. Comic mouse or graphic tablet beside the left paw
        if isTablet {
            drawDouniComicTablet(
                in: ctx, physics: physics,
                deckColor: kbDeckColor, bevelColor: kbBevelColor,
                padColor: kbKeyColor, accentColor: kbAccentColor,
                glowColor: glowBaseColor, eyeColor: eyeTheme.primaryColor,
                ink: ink, lw: catLW, showParkedStylus: mouseBlend < 0.18
            )
        } else {
            drawDouniComicMouse(
                in: ctx, center: mouseCenter,
                pressLeft: physics.mousePressLeft.value,
                pressRight: physics.mousePressRight.value,
                pressMiddle: physics.mousePressMiddle.value,
                bodyColor: mouseBodyColor, bevelColor: kbBevelColor,
                wheelColor: mouseWheelColor, glowColor: glowBaseColor,
                ink: ink, lw: catLW
            )
        }

        // 2. Lightstick (glow layer) behind the body, on the doll's right side
        let bx = 524 + angerShakeX + musicSway * 40.0
        let by = 254 + headBobY
        let bodyLeft = bx - bodyW / 2, bodyRight = bx + bodyW / 2
        let bodyTop = by - bodyH / 2 * stretch, bodyBottom = by + bodyH / 2 * stretch
        let stickBase = CGPoint(x: bodyRight + 10.0, y: bodyBottom - 14.0)
        let stickSway = sin(physics.musicPhase) * 0.26 * music + sin(t * 3.1) * 0.05
        drawCheer(stickBase, SM * 0.84, stickSway, cheerAlpha, 0)

        // 3. Body (behind the angled keyboard)
        ctx.saveGState()
        ctx.translateBy(x: bx, y: by)
        ctx.rotate(by: bodyTiltRad)
        ctx.scaleBy(x: 1.0 / stretch, y: stretch)
        drawTopAcc(0, -bodyH / 2, SM, accBob, .body, 8)
        drawMojoSprite(set, in: ctx, .body, cx: 0, cy: 0, sc: SM)
        ctx.restoreGState()

        // 4. Angled comic keyboard
        drawDouniV2Keyboard(
            in: ctx, physics: physics,
            deckColor: kbDeckColor, bevelColor: kbBevelColor,
            keyColor: kbKeyColor, accentColor: kbAccentColor,
            glowColor: glowBaseColor, marquee: marquee,
            ink: ink, lw: kbLW, impactY: impY, impactTilt: impT
        )

        // 5. Short paws: left paw rides the keyboard / mouse / tablet, right paw drums the keys
        let lTarget = CGPoint(x: physics.douniLeftKeyTarget.point.x + impT * 10.0, y: physics.douniLeftKeyTarget.point.y + impY * 8.5)
        let leftToolTarget = isTablet
            ? CGPoint(x: v2Nib.x + 14.0, y: v2Nib.y - 12.0 + tabletPress * 5.0)
            : CGPoint(x: mouseCenter.x + 10.0, y: mouseCenter.y - 2.0 + mousePress * 8.0)
        let lIdleSh = CGPoint(x: bodyLeft + 6, y: bodyTop + bodyH * 0.78), lIdleTip = CGPoint(x: 300, y: 362)
        let lSlamSh = CGPoint(x: bodyLeft + 6, y: bodyTop + bodyH * 0.78 + 4), lSlamTip = lTarget
        let lHighSh = CGPoint(x: bodyLeft + 10, y: bodyTop + bodyH * 0.72), lHighTip = CGPoint(x: 296, y: 292)
        let lMouseSh = CGPoint(x: bodyLeft + 6, y: bodyTop + bodyH * 0.72), lMouseTip = leftToolTarget
        let lTypT = max(0, min(1.05, abs(leftPose)))
        let lTypSh = leftPose >= 0 ? lerpPt(lIdleSh, lHighSh, lTypT) : lerpPt(lIdleSh, lSlamSh, lTypT)
        let lTypTip = leftPose >= 0 ? lerpPt(lIdleTip, lHighTip, lTypT) : lerpPt(lIdleTip, lSlamTip, lTypT)
        let lSh = mouseBlend > 0.01 ? lerpPt(lTypSh, lMouseSh, mouseBlend) : lTypSh
        let lTip = mouseBlend > 0.01 ? lerpPt(lTypTip, lMouseTip, mouseBlend) : lTypTip
        drawPaw(lSh, lTip, true)

        if isTablet && mouseBlend > 0.18 {
            let penAlpha = smoothstep(0.18, 0.42, mouseBlend)
            ctx.saveGState()
            ctx.setAlpha(penAlpha)
            ctx.translateBy(x: v2Nib.x, y: v2Nib.y + tabletPress * 4.0)
            ctx.rotate(by: -2.14 + physics.tabletPenTilt.value)
            drawDouniComicStylus(
                in: ctx, length: 124.0, accentColor: glowBaseColor,
                eyeColor: eyeTheme.primaryColor, ink: ink, lw: catLW, pressed: tabletPress
            )
            ctx.restoreGState()
        }

        // 6. Right paw (in front of the keyboard, below the chin)
        let rTarget = CGPoint(x: physics.douniRightKeyTarget.point.x + impT * 10.0, y: physics.douniRightKeyTarget.point.y + impY * 8.5)
        let rIdleSh = CGPoint(x: bodyRight - 6, y: bodyTop + bodyH * 0.86), rIdleTip = CGPoint(x: 452, y: 384)
        let rSlamSh = CGPoint(x: bodyRight - 6, y: bodyTop + bodyH * 0.86 + 4), rSlamTip = rTarget
        let rHighSh = CGPoint(x: bodyRight - 10, y: bodyTop + bodyH * 0.80), rHighTip = CGPoint(x: 492, y: 348)
        let rTypT = max(0, min(1.05, abs(rightPose)))
        let rSh = rightPose >= 0 ? lerpPt(rIdleSh, rHighSh, rTypT) : lerpPt(rIdleSh, rSlamSh, rTypT)
        let rTip = rightPose >= 0 ? lerpPt(rIdleTip, rHighTip, rTypT) : lerpPt(rIdleTip, rSlamTip, rTypT)
        drawPaw(rSh, rTip, false)

        // 7. Privacy shade / anger mark on the body (face itself is part of the authentic art)
        ctx.saveGState()
        ctx.translateBy(x: bx, y: by)
        ctx.rotate(by: bodyTiltRad)
        drawPrivacyShade(0, -bodyH / 2, SM, .body)
        if faceMode == "angry" { drawAngerMark(0, -bodyH / 2, SM, .body) }
        ctx.restoreGState()

        // 8. Lightstick stick + particles in front of the body (glow was drawn behind)
        drawCheer(stickBase, SM * 0.84, stickSway, cheerAlpha, 1)

        ctx.restoreGState()
    }
}

// MARK: - Live 2.5D STAYREAL Bubu pair (bubu-orange / bubu-blue) on the standard-cat engine
//
// `SkinSpec.isLiveMojo` routes these two dolls through the original 3D mechanical keyboard, jointed arms, 3D head
// turning and the full 12+ expression set (see the thin `skin.isLiveMojo` forwards in CatRenderer.swift). Everything
// below is pure vector art drawn in the 360x320 standard canvas in head / body local space — no atlas, no CatSettings.
//
// Proportions follow the official plush photos: a squat, wide velvet ball (≈116 × 95) sitting right behind the keyboard,
// an oversized fluffy three-leaf crown (≈76 × 50) fanned out from a tiny stem, two tall white embroidered eyes set very
// close together with big solid sky-blue irises (no ink frame), thick black `~` / `ω` mouth, and short chubby plush arms.
// No comic contour lines anywhere on the doll: volume comes from gradients + soft inner shadow + warm floor bounce,
// and the sticker rim is the stock `whiteOutline` pass.

extension CatRenderer {

    private struct LiveMojoPalette {
        let top: CGColor, mid: CGColor, bottom: CGColor
        let leaf: [CGColor]
        let blush: CGColor
        let iris: [CGColor]
        let stubbornBrows: Bool
    }

    private static func liveColor(_ hex: Int, _ alpha: CGFloat = 1.0) -> CGColor {
        NSColor(calibratedRed: CGFloat((hex >> 16) & 0xFF) / 255.0, green: CGFloat((hex >> 8) & 0xFF) / 255.0,
                blue: CGFloat(hex & 0xFF) / 255.0, alpha: alpha).cgColor
    }
    private static let liveMojoInk = NSColor(calibratedRed: 0.118, green: 0.102, blue: 0.094, alpha: 1.0) // #1E1A18
    private static let liveMojoInkCG = liveMojoInk.cgColor
    private static func liveAlpha(_ c: CGColor, _ a: CGFloat) -> CGColor {
        return (NSColor(cgColor: c) ?? .black).withAlphaComponent(a).cgColor
    }

    private static func livePalette(_ skin: SkinSpec) -> LiveMojoPalette {
        if skin.mojoId == "bubu-blue" {
            // Deep saturated STAYREAL royal cobalt blue, midnight navy crown leaves.
            return LiveMojoPalette(top: liveColor(0x3E5ED4), mid: liveColor(0x2442B5), bottom: liveColor(0x142A82),
                                   leaf: [liveColor(0x203160), liveColor(0x121E42), liveColor(0x0A1129)],
                                   blush: liveColor(0x6D86F0, 0.40),
                                   iris: [liveColor(0x26A4FF), liveColor(0x0966CC)], stubbornBrows: true)
        }
        return LiveMojoPalette(top: liveColor(0xFF8822), mid: liveColor(0xE86209), bottom: liveColor(0xBA4203),
                               leaf: [liveColor(0x88DA28), liveColor(0x4EA912), liveColor(0x2B6F08)],
                               blush: liveColor(0xFF6B78, 0.56),
                               iris: [liveColor(0x1D8DF2), liveColor(0x0857B8)], stubbornBrows: false)
    }

    private static func liveGrad(_ colors: [CGColor], _ locs: [CGFloat]) -> CGGradient? {
        CGGradient(colorsSpace: rgbColorSpace, colors: colors as CFArray, locations: locs)
    }

    // MARK: 3D-locked soft fluffy plush shader (ball, all 3 leaves, arms, paws, lifted oval)

    /// Seamless 160×160 procedural plush fleece wool tile, baked ONCE in memory (Red Line #3 safe).
    /// Dense, uniform, soft short-pile plush nap (coral fleece / teddy velvet) — unmistakably fuzzy at desktop
    /// scale without dirty blotches or scratch lines. Always drawn in 3D object-local space so it turns/nods with Bubu!
    private static let livePlushFleeceTile: CGImage? = {
        let size = 160
        guard let ctx = CGContext(data: nil, width: size, height: size, bitsPerComponent: 8, bytesPerRow: size * 4,
                                  space: rgbColorSpace, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        ctx.setFillColor(NSColor(calibratedWhite: 0.50, alpha: 1.0).cgColor)
        ctx.fill(CGRect(x: 0, y: 0, width: size, height: size))

        var seed: UInt64 = 0x57A9_8E1B_B0B0_2026
        func nextRand() -> CGFloat {
            seed = seed &* 6364136223846793005 &+ 1442695040888963407
            return CGFloat((seed >> 33) & 0x7FFF_FFFF) / CGFloat(0x7FFF_FFFF)
        }

        // Layer 1: tight uniform soft wool-fluff micro-puffs (small 1.4..2.6px soft fleece pile, never big blotches!)
        for _ in 0..<1100 {
            let x = nextRand() * CGFloat(size)
            let y = nextRand() * CGFloat(size)
            let r = 1.4 + nextRand() * 1.4
            let bright = nextRand() > 0.48
            let v: CGFloat = bright ? (0.68 + nextRand() * 0.16) : (0.28 + nextRand() * 0.14)
            ctx.setFillColor(NSColor(calibratedWhite: v, alpha: 0.30).cgColor)
            for ox in [-CGFloat(size), 0, CGFloat(size)] {
                for oy in [-CGFloat(size), 0, CGFloat(size)] {
                    let px = x + ox, py = y + oy
                    if px + r >= 0 && px - r <= CGFloat(size) && py + r >= 0 && py - r <= CGFloat(size) {
                        ctx.fillEllipse(in: CGRect(x: px - r, y: py - r, width: r * 2, height: r * 2))
                    }
                }
            }
        }

        // Layer 2: dense soft micro-fiber nap (crisp tiny 1.5..2.8px woolly tufts at varied soft angles)
        ctx.setLineCap(.round)
        for _ in 0..<2600 {
            let x = nextRand() * CGFloat(size)
            let y = nextRand() * CGFloat(size)
            let len = 1.5 + nextRand() * 1.6
            let ang = nextRand() * .pi * 2.0
            let dx = cos(ang) * len, dy = sin(ang) * len
            let bright = nextRand() > 0.45
            let v: CGFloat = bright ? (0.86 + nextRand() * 0.14) : (0.14 + nextRand() * 0.16)
            ctx.setStrokeColor(NSColor(calibratedWhite: v, alpha: bright ? 0.42 : 0.32).cgColor)
            ctx.setLineWidth(0.85 + nextRand() * 0.55)
            for ox in [-CGFloat(size), 0, CGFloat(size)] {
                for oy in [-CGFloat(size), 0, CGFloat(size)] {
                    let x0 = x + ox, y0 = y + oy
                    if max(x0, x0 + dx) >= -3 && min(x0, x0 + dx) <= CGFloat(size) + 3
                        && max(y0, y0 + dy) >= -3 && min(y0, y0 + dy) <= CGFloat(size) + 3 {
                        ctx.move(to: CGPoint(x: x0, y: y0))
                        ctx.addLine(to: CGPoint(x: x0 + dx, y: y0 + dy))
                        ctx.strokePath()
                    }
                }
            }
        }
        return ctx.makeImage()
    }()

    /// Tile the cached plush wool fleece texture anchored in **local 3D surface coordinates** (`offset` + `scaleX`),
    /// so every micro-fiber moves, turns, nods, squashes, and rotates WITH the plush doll (never stuck to screen!).
    private static func drawPlushGrainOverlay(in ctx: CGContext, rect: CGRect, offset: CGPoint = .zero,
                                              scaleX: CGFloat = 1.0, scaleY: CGFloat = 1.0, alpha: CGFloat = 0.72,
                                              blendMode: CGBlendMode = .softLight) {
        guard let tile = livePlushFleeceTile else { return }
        ctx.saveGState()
        // Anchor tile coordinate frame to the 3D surface center + head yaw/pitch shift!
        let cx = rect.midX + offset.x, cy = rect.midY + offset.y
        ctx.translateBy(x: cx, y: cy)
        if abs(scaleX - 1.0) > 0.001 || abs(scaleY - 1.0) > 0.001 {
            ctx.scaleBy(x: max(0.55, scaleX), y: max(0.55, scaleY))
        }
        let tileSz: CGFloat = 46.0
        let spanX = (rect.width / max(0.55, scaleX)) * 0.65 + abs(offset.x) + tileSz
        let spanY = (rect.height / max(0.55, scaleY)) * 0.65 + abs(offset.y) + tileSz
        let x0 = floor(-spanX / tileSz) * tileSz
        let y0 = floor(-spanY / tileSz) * tileSz

        ctx.setBlendMode(blendMode)
        ctx.setAlpha(alpha)
        var y = y0
        while y < spanY {
            var x = x0
            while x < spanX {
                ctx.draw(tile, in: CGRect(x: x, y: y, width: tileSz, height: tileSz))
                x += tileSz
            }
            y += tileSz
        }
        ctx.restoreGState()
    }

    /// Soft velvety edge feathering around a plush path: strokes the exact contour with soft low-alpha plush-toned
    /// blur (eliminates hard plastic cutout edge WITHOUT spiky comb-teeth lines!).
    private static func drawSoftPlushEdge(in ctx: CGContext, path: CGPath, edgeCol: CGColor, rimWidth: CGFloat = 1.6) {
        ctx.saveGState()
        ctx.setShadow(offset: .zero, blur: 1.8, color: liveAlpha(edgeCol, 0.55))
        ctx.setStrokeColor(liveAlpha(edgeCol, 0.42))
        ctx.setLineWidth(rimWidth)
        ctx.setLineJoin(.round)
        ctx.setLineCap(.round)
        ctx.addPath(path)
        ctx.strokePath()
        ctx.restoreGState()
    }

    /// Plump cotton-stuffed plush shader inside `path`: true 3D spherical radial cushion volume (puffed centre
    /// wrapping softly backward around all edges + cozy lower-belly grounding shadow + subtle bounce glow from
    /// the keyboard below + soft velvet peach-fuzz rim + 3D-locked wool fleece nap). Zero flat gradient, zero plastic!
    private static func liveVelvet(in ctx: CGContext, path: CGPath, pal: LiveMojoPalette, shadow: Bool = true,
                                   surfaceOffset: CGPoint = .zero, surfaceScaleX: CGFloat = 1.0,
                                   surfaceScaleY: CGFloat = 1.0) {
        let bb = path.boundingBox
        if bb.width < 1 || bb.height < 1 { return }
        if shadow {
            ctx.saveGState()
            ctx.setShadow(offset: CGSize(width: 0, height: 3.0), blur: 6.0, color: NSColor.black.withAlphaComponent(0.22).cgColor)
            ctx.setFillColor(pal.mid)
            ctx.addPath(path)
            ctx.fillPath()
            ctx.restoreGState()
        }
        ctx.saveGState()
        ctx.addPath(path)
        ctx.clip()

        let c = CGPoint(x: bb.midX, y: bb.midY)
        let aspectY = bb.height / max(1, bb.width)
        // Light pole tracks the 3D sphere subtly as Bubu turns/nods, centered high-front like a puffed cotton cushion
        let puffCenter = CGPoint(x: c.x - bb.width * 0.08 + surfaceOffset.x * 0.28,
                                 y: c.y - bb.height * 0.14 + surfaceOffset.y * 0.25)

        // 1. Base rich deep plush tone (edge wrap colour)
        ctx.setFillColor(pal.bottom)
        ctx.fill(bb)

        // 2. True 3D spherical cotton-stuffed radial dome: full puffed-out matte brightness wrapping smoothly
        //    from the front-upper puff (`pal.top`) -> lush mid-belly (`pal.mid`) -> curved back-edges (`pal.bottom`)!
        if let g = CGGradient(colorsSpace: rgbColorSpace,
                              colors: [pal.top, pal.top, pal.mid, pal.bottom] as CFArray,
                              locations: [0.0, 0.26, 0.68, 1.0]) {
            ctx.saveGState()
            ctx.translateBy(x: c.x, y: c.y)
            ctx.scaleBy(x: 1.0, y: aspectY)
            ctx.translateBy(x: -c.x, y: -c.y)
            let mappedPuff = CGPoint(x: puffCenter.x, y: c.y + (puffCenter.y - c.y) / max(0.35, aspectY))
            ctx.drawRadialGradient(g, startCenter: mappedPuff, startRadius: 0,
                                   endCenter: c, endRadius: bb.width * 0.56, options: [.drawsAfterEndLocation])
            ctx.restoreGState()
        }

        // 3. Broad, ultra-soft matte cotton puff lift across the front-upper bulge (gives unmistakable stuffed roundness
        //    without any sharp glossy plastic spotlight!)
        if let g = CGGradient(colorsSpace: rgbColorSpace,
                              colors: [NSColor.white.withAlphaComponent(0.16).cgColor,
                                       NSColor.white.withAlphaComponent(0.06).cgColor,
                                       NSColor.white.withAlphaComponent(0.0).cgColor] as CFArray,
                              locations: [0.0, 0.52, 1.0]) {
            ctx.saveGState()
            ctx.translateBy(x: puffCenter.x, y: puffCenter.y)
            ctx.scaleBy(x: 1.0, y: 0.86)
            ctx.drawRadialGradient(g, startCenter: .zero, startRadius: 0,
                                   endCenter: .zero, endRadius: bb.width * 0.44, options: [])
            ctx.restoreGState()
        }

        // 4. Soft bottom ambient occlusion crescent + subtle warm bounce light from the keyboard underneath
        if let g = CGGradient(colorsSpace: rgbColorSpace,
                              colors: [liveAlpha(pal.bottom, 0.0), liveAlpha(pal.bottom, 0.34), liveAlpha(pal.bottom, 0.46)] as CFArray,
                              locations: [0.58, 0.86, 1.0]) {
            ctx.saveGState()
            ctx.translateBy(x: c.x, y: c.y)
            ctx.scaleBy(x: 1.0, y: aspectY)
            ctx.translateBy(x: -c.x, y: -c.y)
            ctx.drawRadialGradient(g, startCenter: CGPoint(x: c.x, y: c.y - bb.width * 0.14),
                                   startRadius: 0, endCenter: c, endRadius: bb.width * 0.56, options: [.drawsAfterEndLocation])
            ctx.restoreGState()
        }
        // Gentle velvety rim scatter + soft keyboard bounce along lower curve (amplifies 3D stuffed sphere!)
        if let g = CGGradient(colorsSpace: rgbColorSpace,
                              colors: [NSColor.white.withAlphaComponent(0.0).cgColor,
                                       NSColor.white.withAlphaComponent(0.0).cgColor,
                                       NSColor.white.withAlphaComponent(0.18).cgColor,
                                       NSColor.white.withAlphaComponent(0.04).cgColor] as CFArray,
                              locations: [0.0, 0.72, 0.91, 1.0]) {
            ctx.saveGState()
            ctx.translateBy(x: c.x, y: c.y)
            ctx.scaleBy(x: 1.0, y: aspectY)
            ctx.translateBy(x: -c.x, y: -c.y)
            ctx.drawRadialGradient(g, startCenter: c, startRadius: 0,
                                   endCenter: c, endRadius: bb.width * 0.54, options: [.drawsAfterEndLocation])
            ctx.restoreGState()
        }

        // 5. 3D-anchored plush wool fleece nap texture (rotates/shifts in 3D with headYaw & headPitch!)
        drawPlushGrainOverlay(in: ctx, rect: bb, offset: surfaceOffset, scaleX: surfaceScaleX, scaleY: surfaceScaleY, alpha: 0.78)
        ctx.restoreGState()
    }

    // MARK: Body

    /// Sampled boundary points + outward normals of the plump cotton-stuffed round ball.
    private static func liveBallSamples(topY: CGFloat, bottomY: CGFloat, w: CGFloat, lieS: CGFloat, count: Int) -> [(pt: CGPoint, n: CGPoint)] {
        let h = bottomY - topY
        // Fuller, rounder stuffed-ball equator (`0.50` awake, gently settles to `0.54` when napping)
        let cy = topY + h * (0.50 + lieS * 0.04)
        let hUp = cy - topY, hLo = bottomY - cy
        let wUp = w * (0.99 - lieS * 0.03), wLo = w
        var out: [(pt: CGPoint, n: CGPoint)] = []
        out.reserveCapacity(count)
        for i in 0..<count {
            let th = CGFloat(i) / CGFloat(count) * .pi * 2.0
            let s = sin(th), c = cos(th)
            let rx = c >= 0 ? wUp : wLo
            let ry = c >= 0 ? hUp : hLo
            let pt = CGPoint(x: s * rx, y: cy - c * ry)
            let nx = s / max(1, rx), ny = -c / max(1, ry)
            let nl = max(0.0001, hypot(nx, ny))
            out.append((pt: pt, n: CGPoint(x: nx / nl, y: ny / nl)))
        }
        return out
    }

    /// Plump, ultra-round cotton-stuffed ball contour (ultra-delicate micro-fuzz so it looks tightly stuffed & round, never lumpy).
    private static func liveBallPath(topY: CGFloat, bottomY: CGFloat, w: CGFloat, lieS: CGFloat) -> CGPath {
        let n = 96
        let samples = liveBallSamples(topY: topY, bottomY: bottomY, w: w, lieS: lieS, count: n)
        let p = CGMutablePath()
        var pts: [CGPoint] = []
        pts.reserveCapacity(n)
        for (i, s) in samples.enumerated() {
            let fuzz = 0.50 + 0.30 * sin(CGFloat(i) * 2.7 + 0.4) + 0.20 * cos(CGFloat(i) * 5.3)
            let bump = (i % 2 == 0) ? (0.16 + fuzz * 0.14) : -(0.05 + fuzz * 0.04)
            pts.append(CGPoint(x: s.pt.x + s.n.x * bump, y: s.pt.y + s.n.y * bump))
        }
        let mid0 = CGPoint(x: (pts[n - 1].x + pts[0].x) * 0.5, y: (pts[n - 1].y + pts[0].y) * 0.5)
        p.move(to: mid0)
        for i in 0..<n {
            let next = pts[(i + 1) % n]
            let mid = CGPoint(x: (pts[i].x + next.x) * 0.5, y: (pts[i].y + next.y) * 0.5)
            p.addQuadCurve(to: mid, control: pts[i])
        }
        p.closeSubpath()
        return p
    }

    /// Seated Bubu: plump cotton-stuffed round plush ball bridging the crown to just behind the keyboard.
    static func drawLiveMojoSilhouette(in ctx: CGContext, seatX: CGFloat, seatY: CGFloat, head: CGPoint,
                                       physics: CatPhysics, skin: SkinSpec, outlineOnly: Bool) {
        let lieS = smoothstep(0.0, 1.0, max(0, min(1, physics.lieIntensity.value)))
        let squash = physics.bodySquash.value
        let sy = squash * (1.0 - lieS * KuroRig.lieSquash)
        let sx = (1.0 + (1.0 - squash) * KuroRig.squashWiden) * (1.0 + lieS * 0.08)
        let breath = physics.breathingOffset * (1.0 - lieS)
        let hs = skin.shape.headScale
        // Trimmer, neat cotton-stuffed STAYREAL radish ball (≈102 × 95, W:H ≈ 1.07) — plump without looking bloated!
        let w = 51.0 * hs * (1.0 + lieS * 0.09) / sx
        let ballH = (95.0 - lieS * 22.0) * hs
        let topY = ((head.y - seatY) - (48.0 - lieS * 10.5) * hs + breath * 0.5) / max(0.3, sy)
        let botY = topY + ballH / max(0.3, sy)
        let path = liveBallPath(topY: topY, bottomY: botY, w: w, lieS: lieS)

        let yawRad = physics.headYaw.value * KuroRig.yawPerUnit
        let pitchRad = physics.headPitch.value * KuroRig.pitchPerUnit
        let surfProj = projectHead3D(x: 0.0, y: 0.0, z: 32.0, yawRad: yawRad * 0.72, pitchRad: pitchRad * 0.78).pt
        let surfOffset = CGPoint(x: surfProj.x / max(0.5, sx), y: surfProj.y / max(0.5, sy))
        let surfScaleX = max(0.70, cos(yawRad * 0.65))
        let surfScaleY = max(0.78, cos(pitchRad * 0.55))

        ctx.saveGState()
        ctx.translateBy(x: seatX, y: seatY)
        ctx.rotate(by: physics.bodyTilt.value)
        ctx.scaleBy(x: sx, y: sy)
        if outlineOnly {
            guard whiteOutlineEnabled() else { ctx.restoreGState(); return }
            ctx.setStrokeColor(blackOutlineColor.cgColor)
            ctx.setLineWidth((blackOutlineWidth * 2.0) / max(0.6, min(sx, sy)))
            ctx.setLineJoin(.round)
            ctx.addPath(path)
            ctx.strokePath()
        } else {
            let pal = livePalette(skin)
            liveVelvet(in: ctx, path: path, pal: pal, shadow: false,
                       surfaceOffset: surfOffset, surfaceScaleX: surfScaleX, surfaceScaleY: surfScaleY)
            // Soft fuzzy plush rim feathering along the exact micro-fluff contour (no spiky hairs!)
            drawSoftPlushEdge(in: ctx, path: path, edgeCol: pal.mid, rimWidth: 1.5 / max(0.7, min(sx, sy)))
        }
        ctx.restoreGState()
    }

    /// Sticker white-outline toggle (read in CatRenderer so this file never touches the settings singleton).
    private static func whiteOutlineEnabled() -> Bool { stickerWhiteOutline }

    // MARK: Top accessory (oversized three-leaf crown)

    /// Organic varied STAYREAL 3-wave plush radish leaves (`宽窄不一三波浪加厚萝卜缨`):
    /// - Variant 0 (left): noticeably slimmer & slightly curved left, gentle asymmetric waves.
    /// - Variant 1 (center): tallest upright lush frond with staggered S-waves.
    /// - Variant 2 (right): widest, chubbiest broad frond with extra-plump rounded waves.
    private static func liveLeafPath(len: CGFloat, hw: CGFloat, variant: Int = 1) -> CGPath {
        // Distinct per-leaf personality: natural curvature, wave amplitudes, and vertical wave stagger
        let bend: CGFloat = (variant == 0) ? -0.15 : (variant == 2 ? 0.13 : 0.02)
        let rW1: CGFloat = (variant == 0) ? 0.84 : (variant == 2 ? 1.02 : 0.90)
        let rW2: CGFloat = (variant == 0) ? 1.02 : (variant == 2 ? 1.15 : 1.10)
        let rW3: CGFloat = (variant == 0) ? 0.86 : (variant == 2 ? 0.96 : 0.88)
        let lW1: CGFloat = (variant == 0) ? 0.96 : (variant == 2 ? 0.88 : 0.94)
        let lW2: CGFloat = (variant == 0) ? 1.16 : (variant == 2 ? 1.06 : 1.12)
        let lW3: CGFloat = (variant == 0) ? 0.94 : (variant == 2 ? 0.88 : 0.90)
        let rYShift: CGFloat = (variant == 0) ? 0.02 : (variant == 2 ? -0.02 : -0.01)
        let lYShift: CGFloat = (variant == 0) ? -0.02 : (variant == 2 ? 0.025 : 0.03)
        let topShift: CGFloat = (variant == 0) ? -hw * 0.14 : (variant == 2 ? hw * 0.12 : 0.0)

        func pt(_ nx: CGFloat, _ ny: CGFloat) -> CGPoint {
            // Subtle organic mid-rib bend so each leaf curves naturally instead of standing like a ruler
            let curveX = bend * sin(ny * .pi * 0.85) * hw
            return CGPoint(x: nx * hw + curveX, y: -ny * len)
        }

        let p = CGMutablePath()
        // Narrow pinched plush stalk root
        p.move(to: CGPoint(x: -hw * 0.19, y: 1.8))
        p.addQuadCurve(to: CGPoint(x: hw * 0.19, y: 1.8), control: CGPoint(x: 0, y: 3.2))

        // ---- RIGHT EDGE going UP: stalk -> Wave 1 -> pinch 1 -> Wave 2 -> pinch 2 -> round semicircular Wave 3 dome ----
        p.addCurve(to: pt(rW1, 0.31 + rYShift),
                   control1: pt(0.28, 0.11),
                   control2: pt(rW1, 0.18 + rYShift))
        p.addCurve(to: pt(rW1 * 0.77, 0.44 + rYShift),
                   control1: pt(rW1, 0.40 + rYShift),
                   control2: pt(rW1 * 0.77, 0.39 + rYShift))
        p.addCurve(to: pt(rW2, 0.59 + rYShift),
                   control1: pt(rW1 * 0.77, 0.49 + rYShift),
                   control2: pt(rW2, 0.48 + rYShift))
        p.addCurve(to: pt(rW2 * 0.75, 0.72 + rYShift),
                   control1: pt(rW2, 0.67 + rYShift),
                   control2: pt(rW2 * 0.75, 0.67 + rYShift))
        // Pure plump semicircular top dome (starts at 0.83 with circle-arc Bezier kappa ≈ 0.55 — zero flat roof!)
        let apexX = topShift + bend * hw * 0.45
        p.addCurve(to: pt(rW3 * 0.88, 0.83),
                   control1: pt(rW2 * 0.75, 0.77 + rYShift),
                   control2: pt(rW3 * 0.90, 0.77))
        p.addCurve(to: CGPoint(x: apexX, y: -len),
                   control1: pt(rW3 * 0.88, 0.935),
                   control2: CGPoint(x: apexX + hw * rW3 * 0.46, y: -len))

        // ---- LEFT EDGE going DOWN: round semicircular Wave 3 dome -> pinch 2 -> Wave 2 -> pinch 1 -> Wave 1 -> stalk ----
        p.addCurve(to: pt(-lW3 * 0.88, 0.83 + lYShift * 0.4),
                   control1: CGPoint(x: apexX - hw * lW3 * 0.46, y: -len),
                   control2: pt(-lW3 * 0.88, 0.935 + lYShift * 0.3))
        p.addCurve(to: pt(-lW2 * 0.74, 0.71 + lYShift),
                   control1: pt(-lW3 * 0.90, 0.77 + lYShift * 0.5),
                   control2: pt(-lW2 * 0.74, 0.76 + lYShift))
        p.addCurve(to: pt(-lW2, 0.57 + lYShift),
                   control1: pt(-lW2 * 0.74, 0.66 + lYShift),
                   control2: pt(-lW2, 0.66 + lYShift))
        p.addCurve(to: pt(-lW1 * 0.76, 0.42 + lYShift),
                   control1: pt(-lW2, 0.47 + lYShift),
                   control2: pt(-lW1 * 0.76, 0.47 + lYShift))
        p.addCurve(to: pt(-lW1, 0.29 + lYShift),
                   control1: pt(-lW1 * 0.76, 0.37 + lYShift),
                   control2: pt(-lW1, 0.37 + lYShift))
        p.addCurve(to: CGPoint(x: -hw * 0.19, y: 1.8),
                   control1: pt(-lW1, 0.17 + lYShift),
                   control2: pt(-0.28, 0.11))
        p.closeSubpath()
        return p
    }

    /// Thick, fuzzy, varied-width STAYREAL three-wave radish leaf crown with lively cat-ear 3D physics:
    /// - Clearly varied leaf widths (slim left 12.2 / tall medium center 15.0 / broad chubby right 19.0).
    /// - Plump 3D stuffed sidewall thickness bevel + dual cushion puffs flanking the central plush fold.
    /// - High-visibility 3D-locked wool fleece nap (`.softLight` + `.overlay`) so green leaves feel just as fuzzy as the body!
    static func drawLiveMojoTopAccessory(in ctx: CGContext, center: CGPoint, physics: CatPhysics, skin: SkinSpec, outlineOnly: Bool,
                                         yawRad: CGFloat, pitchRad: CGFloat, fold: CGFloat, twitch: CGFloat) {
        let pal = livePalette(skin)
        let lieS = smoothstep(0.0, 1.0, max(0, min(1, physics.lieIntensity.value)))
        let scruff = max(0.0, min(1.0, physics.scruffDrag.value))
        let liftScale: CGFloat = 1.0 - scruff * 0.22
        let crownY: CGFloat = (-47.5 + scruff * 4.5) + lieS * 11.5
        let foldOut = max(0.0, min(1.2, fold))
        let musicBounce = sin(physics.musicPhase * 2.0) * 0.14 * max(0, min(1, physics.musicIntensity))
        let squashLag = (1.0 - physics.bodySquash.value) * 0.65

        struct LeafSpec {
            let base: CGPoint
            let rot: CGFloat
            let len: CGFloat
            let hw: CGFloat
            let variant: Int
        }
        // Tight clustered crown stalk attachment (like official STAYREAL plush!)
        let leftBase = projectHead3D(x: -2.6, y: crownY + 2.0, z: -2.2, yawRad: yawRad, pitchRad: pitchRad).pt
        let midBase = projectHead3D(x: -0.4, y: crownY + 1.5, z: -0.6, yawRad: yawRad, pitchRad: pitchRad).pt
        let rightBase = projectHead3D(x: 2.8, y: crownY + 2.0, z: 0.8, yawRad: yawRad, pitchRad: pitchRad).pt
        let stemBase = projectHead3D(x: 0.0, y: crownY + 2.8, z: -1.6, yawRad: yawRad, pitchRad: pitchRad).pt

        // Generous, playful asynchronous sway + snappy cat-ear flicks + airplane fold + beat groove!
        let leftSway = sin(physics.time * 2.75) * 0.088 + sin(physics.time * 5.2 + 0.4) * 0.022
        let rightSway = -sin(physics.time * 2.45 + 1.05) * 0.095 - sin(physics.time * 4.8) * 0.022
        let midSway = sin(physics.time * 2.20 + 0.55) * 0.058

        // Natural asymmetric fan (left tilted slightly more, center upright, right broad & relaxed)
        let leftRot = -(0.54 + foldOut * 0.52 + squashLag) + twitch * 4.5 + leftSway - musicBounce
        let rightRot = +(0.45 + foldOut * 0.52 + squashLag) - twitch * 4.0 + rightSway + musicBounce
        let midRot = -0.04 + twitch * 2.2 + yawRad * 0.28 + midSway + musicBounce * 0.65

        // Balanced compact STAYREAL crown (~17% smaller so it never dwarfs the ball) with clearly varied widths!
        let leftLeaf = LeafSpec(base: leftBase, rot: leftRot, len: 42.0 * liftScale * (1.0 - foldOut * 0.07), hw: 10.4 * liftScale, variant: 0)
        let midLeaf = LeafSpec(base: midBase, rot: midRot, len: 50.5 * liftScale * (1.0 - foldOut * 0.10), hw: 12.6 * liftScale, variant: 1)
        let rightLeaf = LeafSpec(base: rightBase, rot: rightRot, len: 45.5 * liftScale * (1.0 - foldOut * 0.07), hw: 15.6 * liftScale, variant: 2)
        let orderedLeaves: [LeafSpec] = yawRad < -0.25 ? [rightLeaf, midLeaf, leftLeaf] : [leftLeaf, midLeaf, rightLeaf]

        let stem = CGMutablePath()
        stem.addRoundedRect(in: CGRect(x: -4.6, y: -8.0, width: 9.2, height: 9.6), cornerWidth: 3.0, cornerHeight: 3.0)

        if outlineOnly {
            guard whiteOutlineEnabled() else { return }
            ctx.saveGState()
            ctx.setStrokeColor(blackOutlineColor.cgColor)
            ctx.setLineWidth(blackOutlineWidth * 2.0)
            ctx.setLineJoin(.round)
            for l in orderedLeaves {
                ctx.saveGState()
                ctx.translateBy(x: center.x + l.base.x, y: center.y + l.base.y)
                ctx.rotate(by: l.rot)
                ctx.addPath(liveLeafPath(len: l.len, hw: l.hw, variant: l.variant))
                ctx.strokePath()
                ctx.restoreGState()
            }
            ctx.saveGState()
            ctx.translateBy(x: center.x + stemBase.x, y: center.y + stemBase.y)
            ctx.addPath(stem); ctx.strokePath()
            ctx.restoreGState()
            ctx.restoreGState()
            return
        }

        // Small pinched stem tucked into crown
        ctx.saveGState()
        ctx.translateBy(x: center.x + stemBase.x, y: center.y + stemBase.y)
        ctx.setFillColor(pal.leaf[1])
        ctx.addPath(stem)
        ctx.fillPath()
        ctx.restoreGState()

        for (idx, l) in orderedLeaves.enumerated() {
            let path = liveLeafPath(len: l.len, hw: l.hw, variant: l.variant)
            let leafRect = CGRect(x: -l.hw * 1.45, y: -l.len - 2, width: l.hw * 2.9, height: l.len + 6)
            ctx.saveGState()
            ctx.translateBy(x: center.x + l.base.x, y: center.y + l.base.y)
            ctx.rotate(by: l.rot)

            // 3D overlap shadow so thicker front wavy fronds pop cleanly off rear fronds
            if idx > 0 {
                ctx.saveGState()
                ctx.setShadow(offset: CGSize(width: -2.2, height: 1.8), blur: 4.5, color: liveAlpha(pal.leaf[2], 0.48))
                ctx.setFillColor(pal.leaf[2])
                ctx.addPath(path)
                ctx.fillPath()
                ctx.restoreGState()
            }

            ctx.saveGState()
            ctx.addPath(path)
            ctx.clip()

            // 1. Thick 3D stuffed plush sidewall base: rich deep velvety shade wraps all around the chunky padded rim!
            ctx.setFillColor(pal.leaf[2])
            ctx.fill(leafRect)

            // 2. Chunky raised cotton cushion core inset & shifted upper-left -> builds a genuine thick 3D stuffed sidewall!
            ctx.saveGState()
            ctx.translateBy(x: -2.0, y: -2.2)
            ctx.scaleBy(x: 0.84, y: 0.90)
            ctx.setShadow(offset: CGSize(width: 0.6, height: 0.8), blur: 5.0, color: liveAlpha(pal.leaf[1], 0.95))
            ctx.setFillColor(pal.leaf[1])
            ctx.addPath(path)
            ctx.fillPath()
            ctx.restoreGState()

            // 3. Saturated juicy plush cushion dome across the puffed front face (no washed-out milky white!)
            if let g = CGGradient(colorsSpace: rgbColorSpace,
                                  colors: [pal.leaf[0], pal.leaf[0], pal.leaf[1], liveAlpha(pal.leaf[2], 0.0)] as CFArray,
                                  locations: [0.0, 0.36, 0.72, 1.0]) {
                ctx.saveGState()
                ctx.translateBy(x: -l.hw * 0.26, y: -l.len * 0.64)
                ctx.scaleBy(x: 1.0, y: (l.len * 0.45) / max(1, l.hw))
                ctx.drawRadialGradient(g, startCenter: .zero, startRadius: 0,
                                       endCenter: .zero, endRadius: l.hw * 1.10, options: [])
                ctx.restoreGState()
            }

            // 4. Plump sunlit cotton swells on each of the 3 puffy wave pillows (saturated highlight, not milky!)
            if let g = CGGradient(colorsSpace: rgbColorSpace,
                                  colors: [pal.leaf[0], liveAlpha(pal.leaf[0], 0.0)] as CFArray,
                                  locations: [0.0, 1.0]) {
                for (wy, wr) in [(0.34, 0.56), (0.62, 0.72), (0.87, 0.66)] as [(CGFloat, CGFloat)] {
                    let c = CGPoint(x: -l.hw * 0.34, y: -l.len * wy)
                    ctx.drawRadialGradient(g, startCenter: c, startRadius: 0, endCenter: c, endRadius: l.hw * wr, options: [])
                }
                let rc = CGPoint(x: l.hw * 0.38, y: -l.len * 0.66)
                ctx.drawRadialGradient(g, startCenter: rc, startRadius: 0, endCenter: rc, endRadius: l.hw * 0.60, options: [])
            }
            if let g = CGGradient(colorsSpace: rgbColorSpace,
                                  colors: [NSColor.white.withAlphaComponent(0.11).cgColor, NSColor.white.withAlphaComponent(0.0).cgColor] as CFArray,
                                  locations: [0.0, 1.0]) {
                let c = CGPoint(x: -l.hw * 0.28, y: -l.len * 0.74)
                ctx.drawRadialGradient(g, startCenter: c, startRadius: 0, endCenter: c, endRadius: l.hw * 0.75, options: [])
            }

            // 5. Deep cushioned central plush tuck-fold groove (bold soft pillow indentation from stalk up to ~78%!)
            let crease = CGMutablePath()
            let bendOff = (l.variant == 0 ? -0.06 : (l.variant == 2 ? 0.08 : 0.05)) * l.hw
            crease.move(to: CGPoint(x: l.hw * 0.04, y: -l.len * 0.04))
            crease.addQuadCurve(to: CGPoint(x: l.hw * 0.10 + bendOff, y: -l.len * 0.77),
                                control: CGPoint(x: l.hw * 0.16 + bendOff, y: -l.len * 0.42))
            ctx.saveGState()
            ctx.setShadow(offset: CGSize(width: 1.2, height: 0.6), blur: 4.8, color: liveAlpha(pal.leaf[2], 0.92))
            ctx.setStrokeColor(liveAlpha(pal.leaf[2], 0.78))
            ctx.setLineWidth(4.0)
            ctx.setLineCap(.round)
            ctx.addPath(crease)
            ctx.strokePath()
            ctx.restoreGState()
            ctx.setStrokeColor(liveAlpha(pal.leaf[2], 0.68))
            ctx.setLineWidth(1.5)
            ctx.setLineCap(.round)
            ctx.addPath(crease)
            ctx.strokePath()

            // 6. Soft darkened inner thickness wrap around the outer perimeter (reinforces chunky 3D plush depth!)
            ctx.saveGState()
            ctx.setStrokeColor(liveAlpha(pal.leaf[2], 0.42))
            ctx.setLineWidth(3.0)
            ctx.setLineJoin(.round)
            ctx.addPath(path)
            ctx.strokePath()
            ctx.restoreGState()

            // 7. Rich 3D-locked wool fleece nap (dual softLight + subtle overlay for unmistakable fuzzy plush pile!)
            drawPlushGrainOverlay(in: ctx, rect: leafRect, scaleX: 0.85, scaleY: 0.85, alpha: 0.98, blendMode: .softLight)
            drawPlushGrainOverlay(in: ctx, rect: leafRect, offset: CGPoint(x: 6.0, y: -4.0),
                                  scaleX: 0.82, scaleY: 0.82, alpha: 0.28, blendMode: .overlay)
            ctx.restoreGState()

            // Soft thick velvety feathering around the exact 3-wave plush edge
            drawSoftPlushEdge(in: ctx, path: path, edgeCol: pal.leaf[2], rimWidth: 1.5)
            ctx.restoreGState()
        }
    }

    // MARK: Face

    /// Velvet eyelid: same body colour descending from the top of the white, with a soft dark lid edge.
    private static func liveEyelid(in ctx: CGContext, eye: CGRect, open: CGFloat, pal: LiveMojoPalette) {
        let lidY = eye.minY + eye.height * (1.0 - open)
        ctx.saveGState()
        ctx.addPath(CGPath(ellipseIn: eye, transform: nil))
        ctx.clip()
        ctx.clip(to: CGRect(x: eye.minX - 1, y: eye.minY - 1, width: eye.width + 2, height: max(0, lidY - eye.minY) + 1.2))
        if let g = liveGrad([pal.top, pal.mid], [0.0, 1.0]) {
            ctx.drawLinearGradient(g, start: CGPoint(x: eye.minX, y: eye.minY), end: CGPoint(x: eye.maxX, y: lidY), options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
        }
        ctx.setStrokeColor(liveAlpha(pal.bottom, 0.70))
        ctx.setLineWidth(1.3)
        ctx.setLineCap(.round)
        ctx.move(to: CGPoint(x: eye.minX - 1, y: lidY + 0.4))
        ctx.addQuadCurve(to: CGPoint(x: eye.maxX + 1, y: lidY + 0.4), control: CGPoint(x: eye.midX, y: lidY + 2.6))
        ctx.strokePath()
        ctx.restoreGState()
    }

    /// Full 3D expression face: two tall white embroidered eyes set close together + solid sky-blue irises +
    /// thick `~` / `ω` mouth, driven by every physics expression channel.
    static func drawLiveMojoFace(in ctx: CGContext, physics: CatPhysics, eyeTheme: EyeColorTheme, skin: SkinSpec,
                                 yawRad: CGFloat, pitchRad: CGFloat, scruffStartle: CGFloat, scruffWide: CGFloat, overrideSkinIris: Bool) {
        let pal = livePalette(skin)
        // Raised slightly (`y: -5.5`) so eyes + mouth sit optically dead-centre on the round plush ball!
        let face = projectHead3D(x: 0.0, y: -5.5, z: 24.0, yawRad: yawRad * 0.72, pitchRad: pitchRad * 0.78).pt
        let dizzy = max(0, min(1, max(physics.dizzyIntensity.value, physics.scruffDizzyIntensity.value)))
        let happy = physics.isHappyClosedEyes
        let squint = physics.isBlissfulSquint
        let hunt = max(0, min(1, max(physics.huntIntensity.value, scruffWide * 0.94)))
        let anger = max(0, min(1, physics.angerIntensity.value))
        let startle = max(scruffStartle, scruffWide)
        let yawn = max(0, min(1, physics.yawnAmount))
        let music = max(0, min(1, physics.musicIntensity))
        let password = physics.passwordFieldFocused
        let sleeping = physics.sleepiness >= 0.85

        // Two signature STAYREAL Bubu expressions:
        // 1) Fierce gritted-teeth smirk (Image #1): triggers on fast-typing anger bursts!
        let fierceGrin = (anger > 0.25) && dizzy < 0.28 && !password && !sleeping && !happy && !squint && yawn < 0.05 && startle < 0.25
        // 2) Starry-eyed excited laughing/singing mouth (Image #2):
        //    Triggers ONLY transiently on active cursor-chase hunting OR brief ~3.2s celebratory chorus bursts
        //    every ~25s while music plays (`musicPhase` advances at 5.86 rad/s → 146.5 rad ≈ 25s) — NEVER locks the face permanently!
        let musicCycle = abs(physics.musicPhase).truncatingRemainder(dividingBy: 146.5)
        let musicChorusBurst = (music > 0.55) && (musicCycle >= 0.8 && musicCycle <= 19.5)
        let starryExcited = ((physics.huntIntensity.value > 0.30) || musicChorusBurst)
            && !fierceGrin && dizzy < 0.28 && !password && !sleeping && !happy && !squint && yawn < 0.05 && startle < 0.25

        ctx.saveGState()
        ctx.translateBy(x: face.x, y: face.y)
        ctx.scaleBy(x: max(0.35, cos(yawRad)), y: max(0.55, cos(pitchRad)))

        // blush (brightens when happy or starry-excited; tucked snugly inside trimmer cheeks)
        ctx.setFillColor(pal.blush)
        ctx.fillEllipse(in: CGRect(x: -27.5, y: 7.0, width: 10.0, height: 5.6))
        ctx.fillEllipse(in: CGRect(x: 17.5, y: 7.0, width: 10.0, height: 5.6))
        if happy || squint || starryExcited {
            ctx.setFillColor(NSColor.white.withAlphaComponent(0.35).cgColor)
            ctx.fillEllipse(in: CGRect(x: -26.5, y: 7.5, width: 8.0, height: 4.6))
            ctx.fillEllipse(in: CGRect(x: 18.5, y: 7.5, width: 8.0, height: 4.6))
        }

        ctx.setLineCap(.round)
        ctx.setLineJoin(.round)
        let inkW: CGFloat = 4.2

        // ---- Mouth (y = +16.5, right under the eyes) ----
        let mouthY: CGFloat = 16.5
        if startle > 0.25 {
            // startled little `o` (scruff-lifted)
            let r: CGFloat = 3.4 + startle * 1.6
            ctx.setFillColor(liveMojoInkCG)
            ctx.fillEllipse(in: CGRect(x: -r, y: mouthY - r * 1.15, width: r * 2, height: r * 2.3))
            ctx.setFillColor(liveColor(0xD9463F))
            ctx.fillEllipse(in: CGRect(x: -r * 0.5, y: mouthY + r * 0.15, width: r, height: r * 0.9))
        } else if starryExcited {
            // Official STAYREAL Image #2: tall, deep asymmetric open joyful mouth with upward left flick + big pink heart-notched tongue!
            let beatOpen: CGFloat = 1.0 + (music > 0.38 ? sin(physics.musicPhase * 2.0) * 0.07 : 0.0)
            ctx.saveGState()
            ctx.translateBy(x: 0.0, y: mouthY + 4.8)
            ctx.scaleBy(x: 1.0, y: beatOpen)
            let mouth = CGMutablePath()
            // Upper lip starts slightly lower on left, sweeps cleanly across; left wall straighter/steeper, right cheek fuller & rounder
            mouth.move(to: CGPoint(x: -13.2, y: -5.8))
            mouth.addQuadCurve(to: CGPoint(x: 11.2, y: -6.4), control: CGPoint(x: -1.0, y: -4.0))
            mouth.addCurve(to: CGPoint(x: 1.6, y: 17.5), control1: CGPoint(x: 17.8, y: 0.8), control2: CGPoint(x: 16.8, y: 16.8))
            mouth.addCurve(to: CGPoint(x: -13.2, y: -5.8), control1: CGPoint(x: -10.8, y: 18.2), control2: CGPoint(x: -12.2, y: 5.0))
            mouth.closeSubpath()
            // Jet-black mouth interior
            ctx.setFillColor(liveMojoInkCG)
            ctx.addPath(mouth)
            ctx.fillPath()
            // Large rosy-pink heart-notched tongue filling the lower-right 68%, leaving the iconic black crescent upper-left!
            ctx.saveGState()
            ctx.addPath(mouth)
            ctx.clip()
            let tongue = CGMutablePath()
            tongue.move(to: CGPoint(x: -10.5, y: 19.0))
            // Left lobe rising smoothly into the unmistakable V/heart notch slightly left of centre
            tongue.addCurve(to: CGPoint(x: -1.4, y: 3.6), control1: CGPoint(x: -11.5, y: 4.5), control2: CGPoint(x: -5.5, y: -0.5))
            // Right lobe rising taller & fuller across the right cheek of the mouth
            tongue.addCurve(to: CGPoint(x: 15.0, y: 17.0), control1: CGPoint(x: 3.5, y: -3.2), control2: CGPoint(x: 16.0, y: 0.0))
            tongue.closeSubpath()
            ctx.setFillColor(liveColor(0xE47D94))
            ctx.addPath(tongue)
            ctx.fillPath()
            // Crisp dark embroidered line along the tongue's upper heart-notch edge
            ctx.setStrokeColor(liveMojoInkCG)
            ctx.setLineWidth(1.5)
            ctx.addPath(tongue)
            ctx.strokePath()
            ctx.restoreGState()
            // Thick dark embroidered lip outline + signature upward smile flick on the left corner
            ctx.setStrokeColor(liveMojoInkCG)
            ctx.setLineWidth(3.0)
            ctx.addPath(mouth)
            ctx.strokePath()
            ctx.move(to: CGPoint(x: -16.8, y: -9.2))
            ctx.addQuadCurve(to: CGPoint(x: -12.6, y: -5.6), control: CGPoint(x: -15.6, y: -6.2))
            ctx.strokePath()
            ctx.restoreGState()
        } else if fierceGrin {
            // Official STAYREAL Image #1: exact cheeky slanted wedge gritted-teeth smirk (narrower on left, taller/rounder on right, tilted up-right!)
            ctx.saveGState()
            ctx.translateBy(x: 1.5, y: mouthY + 1.5)
            let teeth = CGMutablePath()
            // Narrow rounded left tip -> sweeps UPWARD to the right -> plump tall rounded right side -> smooth lower arc back left
            teeth.move(to: CGPoint(x: -11.2, y: 0.4))
            teeth.addQuadCurve(to: CGPoint(x: 10.6, y: -4.8), control: CGPoint(x: -0.2, y: -2.0))
            teeth.addCurve(to: CGPoint(x: 11.0, y: 5.4), control1: CGPoint(x: 13.8, y: -4.2), control2: CGPoint(x: 14.4, y: 3.8))
            teeth.addQuadCurve(to: CGPoint(x: -10.8, y: 4.8), control: CGPoint(x: 0.2, y: 7.4))
            teeth.addCurve(to: CGPoint(x: -11.2, y: 0.4), control1: CGPoint(x: -13.0, y: 4.0), control2: CGPoint(x: -13.2, y: 1.2))
            teeth.closeSubpath()
            ctx.setFillColor(NSColor.white.cgColor)
            ctx.addPath(teeth)
            ctx.fillPath()
            // Clenched teeth bite line sweeping gently upward left-to-right across the center
            ctx.saveGState()
            ctx.addPath(teeth)
            ctx.clip()
            ctx.setStrokeColor(liveMojoInkCG)
            ctx.setLineWidth(1.8)
            ctx.move(to: CGPoint(x: -12.5, y: 2.6))
            ctx.addQuadCurve(to: CGPoint(x: 13.5, y: -0.4), control: CGPoint(x: 0.8, y: 1.8))
            ctx.strokePath()
            ctx.restoreGState()
            // Bold crisp black embroidered outer border matching official STAYREAL plush!
            ctx.setStrokeColor(liveMojoInkCG)
            ctx.setLineWidth(3.1)
            ctx.addPath(teeth)
            ctx.strokePath()
            ctx.restoreGState()
        } else if yawn > 0.03 && !password && dizzy < 0.28 {
            // big round yawn (y = +17.0): ink ring, deep mouth, small tongue — never touches the eyes
            let rr = 4.0 + yawn * 6.0
            let y = mouthY + 0.5 + yawn * 1.0
            ctx.setFillColor(liveMojoInkCG)
            ctx.fillEllipse(in: CGRect(x: -rr, y: y - rr * 0.95, width: rr * 2, height: rr * 1.9))
            ctx.setFillColor(liveColor(0x7A1E2B))
            ctx.fillEllipse(in: CGRect(x: -rr * 0.74, y: y - rr * 0.70, width: rr * 1.48, height: rr * 1.40))
            ctx.setFillColor(liveColor(0xE8606B))
            ctx.fillEllipse(in: CGRect(x: -rr * 0.45, y: y + rr * 0.10, width: rr * 0.9, height: rr * 0.62))
        } else if dizzy > 0.28 && !password {
            ctx.setStrokeColor(liveMojoInkCG)
            ctx.setLineWidth(3.0)
            ctx.move(to: CGPoint(x: -7.5, y: mouthY))
            ctx.addCurve(to: CGPoint(x: 7.5, y: mouthY), control1: CGPoint(x: -4.0, y: mouthY - 3.0), control2: CGPoint(x: 4.0, y: mouthY + 3.5))
            ctx.strokePath()
        } else {
            // signature thick round `ω` (±13.5)
            let lift: CGFloat = (happy ? 1.5 : 0.0) + (squint ? 1.0 : 0.0) + (sleeping ? 0.5 : 0)
            let spread = anger > 0.15 ? 0.80 : 1.0
            ctx.setStrokeColor(liveMojoInkCG)
            ctx.setLineWidth(inkW)
            ctx.move(to: CGPoint(x: -13.5 * spread, y: mouthY - 2.5 - lift))
            ctx.addCurve(to: CGPoint(x: 0, y: mouthY + 2.6 - lift),
                         control1: CGPoint(x: -12.0 * spread, y: mouthY + 6.0 - lift), control2: CGPoint(x: -4.0 * spread, y: mouthY + 6.6 - lift))
            ctx.addCurve(to: CGPoint(x: 13.5 * spread, y: mouthY - 2.5 - lift),
                         control1: CGPoint(x: 4.0 * spread, y: mouthY + 6.6 - lift), control2: CGPoint(x: 12.0 * spread, y: mouthY + 6.0 - lift))
            ctx.strokePath()
        }

        // ---- Eyes (centres x = ±11.2, y = -3; white rx 8.8 ry 13.8; iris rx 5.2 ry 8.8) ----
        let open = 1.0 - max(0.0, min(1.0, physics.effectiveEyeClosure))
        let gaze = physics.eyeGaze.point
        let gazeX = max(-1.0, min(1.0, gaze.x)) * 2.4
        let gazeY = max(-1.0, min(1.0, gaze.y)) * 3.2
        let grow = (hunt * 0.20 + startle * 0.12) // hunt / lifted: iris grows 1.2×
        let whiteRX = 8.8 + grow * 2.0, whiteRY = 13.8 + grow * 2.0
        let closedArc: (CGFloat) -> Void = { x in
            ctx.saveGState()
            ctx.translateBy(x: x, y: -1.0)
            ctx.setStrokeColor(liveMojoInkCG)
            ctx.setLineWidth(3.0)
            ctx.move(to: CGPoint(x: -7.0, y: -3.0))
            ctx.addQuadCurve(to: CGPoint(x: 7.0, y: -3.0), control: CGPoint(x: 0, y: 4.5))
            ctx.strokePath()
            ctx.restoreGState()
        }
        for x in [-11.2, 11.2] as [CGFloat] {
            if dizzy > 0.28 && !password {
                ctx.saveGState()
                ctx.translateBy(x: x, y: -3.0)
                ctx.setFillColor(NSColor.white.cgColor)
                ctx.fillEllipse(in: CGRect(x: -9.4, y: -9.4, width: 18.8, height: 18.8))
                ctx.setStrokeColor(liveAlpha(liveMojoInkCG, 0.35))
                ctx.setLineWidth(0.7)
                ctx.strokeEllipse(in: CGRect(x: -9.4, y: -9.4, width: 18.8, height: 18.8))
                ctx.setStrokeColor(liveMojoInkCG)
                ctx.setLineWidth(2.0)
                let spiral = CGMutablePath()
                let dir: CGFloat = x < 0 ? 1.0 : -1.0
                for step in 0...30 {
                    let t = CGFloat(step) / 30.0
                    let ang = t * .pi * 4.0 + physics.dizzyPhase * dir
                    let rad = 1.0 + t * 6.6
                    let pt = CGPoint(x: cos(ang) * rad, y: sin(ang) * rad)
                    if step == 0 { spiral.move(to: pt) } else { spiral.addLine(to: pt) }
                }
                ctx.addPath(spiral)
                ctx.strokePath()
                ctx.restoreGState()
                continue
            }
            if happy || squint {
                // happy `^ ^`
                ctx.saveGState()
                ctx.translateBy(x: x, y: -3.0)
                ctx.setStrokeColor(liveMojoInkCG)
                ctx.setLineWidth(3.4)
                ctx.move(to: CGPoint(x: -7.5, y: 3.0))
                ctx.addQuadCurve(to: CGPoint(x: 7.5, y: 3.0), control: CGPoint(x: 0, y: happy ? -6.5 : -4.0))
                ctx.strokePath()
                ctx.restoreGState()
                continue
            }
            if open <= 0.25 || password || sleeping {
                closedArc(x)
                continue
            }
            let eye = CGRect(x: x - whiteRX, y: -3.0 - whiteRY, width: whiteRX * 2, height: whiteRY * 2)
            // white embroidered oval, no ink frame — only a faint soft edge
            ctx.saveGState()
            ctx.setShadow(offset: CGSize(width: 0, height: 0.8), blur: 1.4, color: NSColor.black.withAlphaComponent(0.22).cgColor)
            ctx.setFillColor(NSColor.white.cgColor)
            ctx.fillEllipse(in: eye)
            ctx.restoreGState()
            ctx.saveGState()
            ctx.addPath(CGPath(ellipseIn: eye, transform: nil))
            ctx.clip()
            // solid sky-blue iris centred inside THIS eye (`x`, `-3.0`) + cursor gaze offset
            let irisRX = (5.2 + grow * 2.2), irisRY = (8.8 + grow * 2.8)
            let irisCX = x + gazeX, irisCY = -3.0 + gazeY
            let iris = CGRect(x: irisCX - irisRX, y: irisCY - irisRY, width: irisRX * 2, height: irisRY * 2)
            if let g = liveGrad([pal.iris[0], pal.iris[1]], [0.0, 1.0]) {
                ctx.saveGState()
                ctx.addPath(CGPath(ellipseIn: iris, transform: nil))
                ctx.clip()
                ctx.drawLinearGradient(g, start: CGPoint(x: irisCX, y: iris.minY), end: CGPoint(x: irisCX, y: iris.maxY), options: [])
                ctx.restoreGState()
            }
            ctx.setStrokeColor(liveAlpha(pal.iris[1], 0.55))
            ctx.setLineWidth(0.6)
            ctx.strokeEllipse(in: iris)
            if starryExcited {
                // Official STAYREAL Image #2: bold chunky golden 4-point sparkle star filling the cobalt-blue iris!
                let starPulse: CGFloat = 1.0 + sin(physics.time * 6.5 + (x < 0 ? 0.0 : 0.6)) * 0.08
                let starRx = irisRX * 1.00 * starPulse
                let starRy = irisRY * 0.92 * starPulse
                let star = CGMutablePath()
                for k in 0..<8 {
                    let ang = CGFloat(k) * (.pi / 4.0) - .pi / 2.0
                    let rMul: CGFloat = (k % 2 == 0) ? 1.0 : 0.40
                    let pt = CGPoint(x: irisCX + cos(ang) * starRx * rMul, y: irisCY + sin(ang) * starRy * rMul)
                    if k == 0 { star.move(to: pt) } else { star.addLine(to: pt) }
                }
                star.closeSubpath()
                ctx.setFillColor(liveColor(0xF5D61E))
                ctx.addPath(star)
                ctx.fillPath()
                ctx.setStrokeColor(liveColor(0xC89400, 0.85))
                ctx.setLineWidth(0.85)
                ctx.addPath(star)
                ctx.strokePath()
            } else {
                // one soft white highlight (upper left of THIS iris)
                let hs: CGFloat = 3.0 + grow * 1.2
                if let g = CGGradient(colorsSpace: rgbColorSpace,
                                      colors: [NSColor.white.cgColor, NSColor.white.withAlphaComponent(0.0).cgColor] as CFArray, locations: [0.0, 1.0]) {
                    let hc = CGPoint(x: irisCX - irisRX * 0.38, y: irisCY - irisRY * 0.42)
                    ctx.drawRadialGradient(g, startCenter: hc, startRadius: 0, endCenter: hc, endRadius: hs, options: [])
                }
            }
            // half-blink: same-colour plush eyelid pulled down inside the white (never squash the eyeball)
            if open < 0.98 {
                liveEyelid(in: ctx, eye: eye, open: open, pal: pal)
            }
            ctx.restoreGState()
            // embroidery edge
            ctx.setStrokeColor(NSColor.black.withAlphaComponent(0.16).cgColor)
            ctx.setLineWidth(0.7)
            ctx.strokeEllipse(in: eye)
        }

        // ---- Brows ----
        // Blue Bubu: signature cute slanted stubborn brows in calm idle/typing, hiding cleanly during starry/happy/sleep/startle/yawn
        // so EVERY expression reads clearly; both Bubus drop the full angled brow-hood slice when fast-typing angry (`anger > 0.20`)!
        let hideStubborn = starryExcited || happy || squint || sleeping || yawn > 0.12 || startle > 0.25
        let showStubborn = pal.stubbornBrows && !hideStubborn
        let angryBrows = anger > 0.15 ? min(1, (anger - 0.15) / 0.5) : 0.0
        if dizzy < 0.28 && !password && (showStubborn || angryBrows > 0.01) {
            let fierce = angryBrows
            let alpha: CGFloat = showStubborn ? 1.0 : angryBrows
            let raise: CGFloat = (1.0 - alpha) * 3.0
            for x in [-11.2, 11.2] as [CGFloat] {
                let sign: CGFloat = x < 0 ? -1.0 : 1.0
                // Calm Blue Bubu stubborn brows sit cleanly above the eyes; fierce anger drops & slants them hard across the upper eye!
                let calmLift: CGFloat = (showStubborn && fierce <= 0.20) ? -2.2 : 0.0
                let outer = CGPoint(x: x + sign * 10.0, y: -15.6 - fierce * 1.4 + raise + calmLift)
                let inner = CGPoint(x: x - sign * 7.8, y: -11.4 + fierce * 4.8 + raise * 1.2 + calmLift * 0.7)
                let ctrl = CGPoint(x: x + sign * 1.2, y: (outer.y + inner.y) * 0.5)
                ctx.saveGState()
                if alpha < 1 { ctx.setAlpha(alpha) }
                // Only slice the upper eye with the plush brow-hood when actively angry (`fierce > 0.20`) so idle/starry Blue Bubu stays expressive!
                if fierce > 0.20 {
                    let hood = CGMutablePath()
                    hood.move(to: CGPoint(x: outer.x, y: outer.y - 10.0))
                    hood.addLine(to: CGPoint(x: inner.x, y: inner.y - 12.0))
                    hood.addLine(to: inner)
                    hood.addQuadCurve(to: outer, control: ctrl)
                    hood.closeSubpath()
                    ctx.setFillColor(pal.top)
                    ctx.addPath(hood)
                    ctx.fillPath()
                }
                ctx.setStrokeColor(liveMojoInkCG)
                ctx.setLineWidth(3.3 + fierce * 0.9)
                ctx.move(to: outer)
                ctx.addQuadCurve(to: inner, control: ctrl)
                ctx.strokePath()
                ctx.restoreGState()
            }
        }

        // ---- 💢 anger mark (upper right): white sticker backing + bright red cross ----
        let angerShow = max(anger - 0.15, 0.0) / 0.85
        if angerShow > 0.01 {
            let pulse = 0.75 + 0.25 * sin(physics.time * 11.0)
            ctx.saveGState()
            ctx.translateBy(x: 31.0, y: -29.0)
            ctx.scaleBy(x: angerShow, y: angerShow)
            ctx.setLineCap(.round)
            let mark = CGMutablePath()
            for k in 0..<4 {
                let a = CGFloat(k) * (.pi / 2.0) + .pi / 4.0
                let dir = CGPoint(x: cos(a), y: sin(a))
                let nrm = CGPoint(x: -dir.y, y: dir.x)
                mark.move(to: CGPoint(x: dir.x * 3.0, y: dir.y * 3.0))
                mark.addQuadCurve(to: CGPoint(x: dir.x * 11.0, y: dir.y * 11.0), control: CGPoint(x: dir.x * 7.0 + nrm.x * 2.4, y: dir.y * 7.0 + nrm.y * 2.4))
            }
            ctx.setStrokeColor(NSColor.white.cgColor)
            ctx.setLineWidth(5.4)
            ctx.addPath(mark)
            ctx.strokePath()
            ctx.setStrokeColor(liveColor(0xE81C2E, 0.55 + 0.45 * pulse))
            ctx.setLineWidth(2.6)
            ctx.addPath(mark)
            ctx.strokePath()
            ctx.restoreGState()
        }
        let _ = eyeTheme; let _ = overrideSkinIris
        ctx.restoreGState()
    }

    // MARK: Arms

    /// Short chubby plush arm: same velvet material in every pose (seated, typing, mouse, pen, gamepad, cover,
    /// scruff) so lifted forearms are 100% identical to seated ones. No ink contour — a soft inner crease only.
    static func drawLiveMojoArm(in ctx: CGContext, arm: CGPath, left: [CGPoint], right: [CGPoint], paw: CGRect, skin: SkinSpec, frontPaw: Bool) {
        let pal = livePalette(skin)
        let bb = arm.boundingBox
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: 2.0), blur: 4.0, color: NSColor.black.withAlphaComponent(0.18).cgColor)
        ctx.setFillColor(pal.mid)
        ctx.addPath(arm)
        ctx.fillPath()
        ctx.restoreGState()
        ctx.saveGState()
        ctx.addPath(arm)
        ctx.clip()
        if let g = liveGrad([pal.top, pal.mid, pal.bottom], [0.0, 0.58, 1.0]) {
            ctx.drawLinearGradient(g, start: CGPoint(x: bb.minX, y: bb.minY), end: CGPoint(x: bb.maxX, y: bb.maxY), options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
        }
        // same plush wool fleece grain locked to the arm's moving shoulder (moves 100% with the arm!)
        let armAnchor = CGPoint(x: left[0].x - bb.midX, y: left[0].y - bb.midY)
        drawPlushGrainOverlay(in: ctx, rect: bb, offset: armAnchor, alpha: 0.76)
        // soft inner crease along the inner edge (lower ~60% of the arm)
        let inner = frontPaw ? right : left
        if inner.count > 3 {
            let crease = CGMutablePath()
            let i0 = Int(CGFloat(inner.count - 1) * 0.40)
            crease.move(to: inner[i0])
            for i in (i0 + 1)..<inner.count { crease.addLine(to: inner[i]) }
            ctx.setStrokeColor(liveAlpha(pal.bottom, 0.34))
            ctx.setLineWidth(1.5)
            ctx.setLineCap(.round)
            ctx.setLineJoin(.round)
            ctx.addPath(crease)
            ctx.strokePath()
        }
        ctx.restoreGState()

        // round puffy cotton paw (spherical 3D radial cushion shading + plush fleece locked to paw center)
        let pawIn = paw.insetBy(dx: paw.width * 0.06, dy: paw.height * 0.06)
        ctx.saveGState()
        ctx.addPath(CGPath(ellipseIn: paw, transform: nil))
        ctx.clip()
        ctx.setFillColor(pal.bottom)
        ctx.fill(paw)
        if let g = CGGradient(colorsSpace: rgbColorSpace,
                              colors: [pal.top, pal.top, pal.mid, pal.bottom] as CFArray,
                              locations: [0.0, 0.25, 0.68, 1.0]) {
            let pc = CGPoint(x: paw.midX, y: paw.midY)
            ctx.drawRadialGradient(g, startCenter: CGPoint(x: pc.x - paw.width * 0.14, y: pc.y - paw.height * 0.18),
                                   startRadius: 0, endCenter: pc, endRadius: max(paw.width, paw.height) * 0.60, options: [.drawsAfterEndLocation])
        }
        drawPlushGrainOverlay(in: ctx, rect: paw, offset: .zero, alpha: 0.72)
        ctx.restoreGState()
        // paw edge: a soft darker rim only (no ink)
        ctx.saveGState()
        ctx.setStrokeColor(liveAlpha(pal.bottom, 0.42))
        ctx.setLineWidth(1.0)
        ctx.strokeEllipse(in: pawIn)
        // two tiny toe creases
        ctx.setLineWidth(0.9)
        ctx.setStrokeColor(liveAlpha(pal.bottom, 0.55))
        for side in [-1.0, 1.0] as [CGFloat] {
            ctx.move(to: CGPoint(x: paw.midX + side * paw.width * 0.16, y: paw.maxY - paw.height * 0.30))
            ctx.addLine(to: CGPoint(x: paw.midX + side * paw.width * 0.16, y: paw.maxY - paw.height * 0.12))
            ctx.strokePath()
        }
        ctx.restoreGState()
        let _ = pawIn
    }

    // MARK: Scruff lift

    /// Pure smooth plump fluffy oval ball when lifted by the leaves — Bubu's essence is a fuzzy round plush ball
    /// gently stretched vertically by gravity (soft micro-fur perimeter, zero waist pinch, zero flat bottom shelf).
    static func liveMojoScruffPath(head: CGPoint, rumpX: CGFloat, bottomY: CGFloat, hipLagX: CGFloat, startle: CGFloat) -> CGPath {
        let top = head.y - 43.5
        let bot = min(bottomY, head.y + 60.0)
        let rx = 46.5 - startle * 1.5
        let midY = (top + bot) * 0.5
        let ry = (bot - top) * 0.5
        let lag = (rumpX - head.x) * 0.35 + hipLagX * 0.10
        let n = 96
        var pts: [CGPoint] = []
        pts.reserveCapacity(n)
        for i in 0..<n {
            let th = CGFloat(i) / CGFloat(n) * .pi * 2.0
            let s = sin(th), c = cos(th)
            let tDown = (1.0 - c) * 0.5 // 0 at top, 1 at bottom
            let cx = head.x + lag * tDown
            let fuzz = 0.50 + 0.30 * sin(CGFloat(i) * 2.7 + 0.4) + 0.20 * cos(CGFloat(i) * 5.3)
            let bump = (i % 2 == 0) ? (0.16 + fuzz * 0.14) : -(0.05 + fuzz * 0.04)
            pts.append(CGPoint(x: cx + s * (rx + bump), y: midY - c * (ry + bump)))
        }
        let p = CGMutablePath()
        let mid0 = CGPoint(x: (pts[n - 1].x + pts[0].x) * 0.5, y: (pts[n - 1].y + pts[0].y) * 0.5)
        p.move(to: mid0)
        for i in 0..<n {
            let next = pts[(i + 1) % n]
            let mid = CGPoint(x: (pts[i].x + next.x) * 0.5, y: (pts[i].y + next.y) * 0.5)
            p.addQuadCurve(to: mid, control: pts[i])
        }
        p.closeSubpath()
        return p
    }

    static func drawLiveMojoScruffBody(in ctx: CGContext, path: CGPath, head: CGPoint, physics: CatPhysics, skin: SkinSpec) {
        let yawRad = physics.headYaw.value * KuroRig.yawPerUnit
        let pitchRad = physics.headPitch.value * KuroRig.pitchPerUnit
        let surfProj = projectHead3D(x: 0.0, y: 0.0, z: 32.0, yawRad: yawRad * 0.72, pitchRad: pitchRad * 0.78).pt
        let pal = livePalette(skin)
        ctx.saveGState()
        ctx.translateBy(x: head.x, y: head.y)
        ctx.rotate(by: physics.headTilt.value * 0.35)
        ctx.translateBy(x: -head.x, y: -head.y)
        liveVelvet(in: ctx, path: path, pal: pal, shadow: false,
                   surfaceOffset: surfProj, surfaceScaleX: max(0.72, cos(yawRad * 0.65)),
                   surfaceScaleY: max(0.78, cos(pitchRad * 0.55)))
        drawSoftPlushEdge(in: ctx, path: path, edgeCol: pal.mid, rimWidth: 1.5)
        ctx.restoreGState()
    }

    // MARK: Music: straight Mayday lightstick

    /// Pure Mayday blue-sea sky colour; strong beats only breathe inside the blue-sea hue band (0.53 … 0.65).
    private static func liveLightstickColor(skin: SkinSpec, physics: CatPhysics) -> NSColor {
        let t = max(0, min(1, physics.musicIntensity))
        let base = skin.mojoLightstickColor?.srgbNS ?? NSColor(srgbRed: 0.118, green: 0.722, blue: 1.0, alpha: 1) // #1EB8FF
        let strong = max(0, min(1, (t - 0.55) / 0.45))
        guard strong > 0.01 else { return base }
        let wave = (sin(physics.musicPhase * 0.5) + 1) * 0.5
        let hue = 0.53 + wave * 0.12 // cyan-blue → sky blue → pale violet-blue, never yellow-green
        let shimmer = NSColor(hue: hue, saturation: 0.82 - wave * 0.18, brightness: 1.0, alpha: 1)
        return blendColor(base, shimmer, t: strong * 0.55)
    }

    /// Cheering with the EXACT approved straight Mayday concert lightstick sprite from `MojoAtlas`
    /// (`.lightstick` + `.lightstickGlow` at identical anchor/scale/rotation + blue-sea radial halo + rising notes).
    /// Drawn neatly beside Bubu's right side, swinging with `musicPhase`; kept while dragged.
    static func drawLiveMojoMusicLightstick(in ctx: CGContext, center: CGPoint, physics: CatPhysics, skin: SkinSpec) {
        let t = max(0, min(1, physics.musicIntensity))
        let pop = t * t * (3.0 - 2.0 * t)
        if pop < 0.01 { return }
        let set = mojoSprites(for: skin)
        guard let stickImg = set[.lightstick] else { return }

        let phase = physics.musicPhase
        let beat = 0.5 + 0.5 * sin(phase * 2.0)
        let glowColor = liveLightstickColor(skin: skin, physics: physics)

        // Position cleanly to the right of the trimmer round ball so it never covers Bubu's cheek or paw
        let hand = CGPoint(x: center.x + 68.0, y: center.y + 46.0)
        let sway = 0.24 + sin(phase * 1.15) * 0.32 * pop
        let targetH: CGFloat = 94.0
        let k = targetH / max(1.0, CGFloat(stickImg.height))
        let stickH = CGFloat(stickImg.height) * k
        let stickW = CGFloat(stickImg.width) * k
        let breathe = 1.0 + t * 0.18 * beat

        ctx.saveGState()
        ctx.setAlpha(pop)
        ctx.translateBy(x: hand.x, y: hand.y)
        ctx.rotate(by: sway)

        // 1. Soft blue-sea radial halo centred on the glowing upper tube + matching atlas glow sprite
        ctx.saveGState()
        ctx.setAlpha(pop * (0.58 + 0.32 * beat))
        drawMojoSoftGlow(in: ctx, center: CGPoint(x: 0, y: -stickH * 0.69), radius: max(30.0, stickW * 2.1) * breathe, color: glowColor)
        ctx.restoreGState()

        if set[.lightstickGlow] != nil {
            ctx.saveGState()
            ctx.setAlpha(pop * (0.72 + 0.22 * beat))
            drawMojoSprite(set, in: ctx, .lightstickGlow, px: 0, py: 0, ax: 0.5, ay: 1.0, sc: k)
            ctx.restoreGState()
        }

        // 2. Approved straight Mayday lightstick sprite at the EXACT same (px, py, ax, ay, sc)
        drawMojoSprite(set, in: ctx, .lightstick, px: 0, py: 0, ax: 0.5, ay: 1.0, sc: k)

        // 3. Subtle beat twinkle near the top dome
        ctx.saveGState()
        ctx.setAlpha(pop * 0.45 * beat)
        drawMojoStar(in: ctx, center: CGPoint(x: 0, y: -stickH * 0.88), size: 5.5 * breathe, color: NSColor.white.cgColor, rot: physics.time * 1.6)
        ctx.restoreGState()

        // 4. Four floating sky-blue notes & sparkles
        for i in 0..<4 {
            let a = phase * 0.9 + CGFloat(i) * (.pi * 0.5)
            let rise = ((physics.time * 22.0 + CGFloat(i) * 12.0).truncatingRemainder(dividingBy: 42.0))
            let nx = sin(a) * 18.0 + (i % 2 == 0 ? 10.0 : -10.0)
            let ny = -stickH * 0.82 - rise
            let fade = sin((rise / 42.0) * .pi)
            let col = (i % 2 == 0) ? glowColor.withAlphaComponent(0.95 * fade) : NSColor.white.withAlphaComponent(0.88 * fade)
            if i % 2 == 0 {
                drawMojoNote(in: ctx, at: CGPoint(x: nx, y: ny), size: 9.5, color: col.cgColor, rot: sin(a) * 0.3)
            } else {
                drawMojoStar(in: ctx, center: CGPoint(x: nx, y: ny), size: 4.2, color: col.cgColor, rot: a)
            }
        }
        ctx.restoreGState()
    }
}
