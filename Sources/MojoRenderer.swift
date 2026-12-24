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

extension CatRenderer {

    /// Vector palette of one Bubu doll (matches assets/mojo-sources/bubu-*-sheet.jpg).
    private struct LiveMojoPalette {
        let top: CGColor, mid: CGColor, bottom: CGColor
        let leaf: [CGColor]
        let blush: CGColor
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
            return LiveMojoPalette(top: liveColor(0x4371EA), mid: liveColor(0x254BB8), bottom: liveColor(0x16338A),
                                   leaf: [liveColor(0x2C4373), liveColor(0x1B2B4F), liveColor(0x101B36)],
                                   blush: liveColor(0x6C86F0, 0.55), stubbornBrows: true)
        }
        return LiveMojoPalette(top: liveColor(0xFFA040), mid: liveColor(0xF97B1F), bottom: liveColor(0xDC5C0E),
                               leaf: [liveColor(0xA9E355), liveColor(0x6FBE2E), liveColor(0x4E941D)],
                               blush: liveColor(0xFF7F8A, 0.62), stubbornBrows: false)
    }

    private static func liveGrad(_ colors: [CGColor], _ locs: [CGFloat]) -> CGGradient? {
        CGGradient(colorsSpace: rgbColorSpace, colors: colors as CFArray, locations: locs)
    }

    // MARK: Body

    /// Round carrot plush body in seat-local space (ctx already translated to the seat, body tilt + squash applied).
    /// Local y: negative is up. `topY` is the crown, `12` the bottom hem.
    private static func liveBlobPath(topY: CGFloat, wTop: CGFloat, wBot: CGFloat, lieS: CGFloat) -> CGPath {
        let p = CGMutablePath()
        let bottom: CGFloat = 12.0
        let shoulderY = topY + wTop * 0.95
        let hemY = bottom - wBot * (0.55 + lieS * 0.25)
        p.move(to: CGPoint(x: 0, y: topY))
        p.addCurve(to: CGPoint(x: wTop, y: shoulderY), control1: CGPoint(x: wTop * 0.62, y: topY), control2: CGPoint(x: wTop, y: topY + wTop * 0.42))
        p.addCurve(to: CGPoint(x: wBot, y: hemY), control1: CGPoint(x: wTop * 1.02, y: shoulderY + (hemY - shoulderY) * 0.45), control2: CGPoint(x: wBot, y: shoulderY + (hemY - shoulderY) * 0.80))
        p.addCurve(to: CGPoint(x: 0, y: bottom), control1: CGPoint(x: wBot * 0.98, y: hemY + (bottom - hemY) * 0.75), control2: CGPoint(x: wBot * 0.55, y: bottom))
        p.addCurve(to: CGPoint(x: -wBot, y: hemY), control1: CGPoint(x: -wBot * 0.55, y: bottom), control2: CGPoint(x: -wBot * 0.98, y: hemY + (bottom - hemY) * 0.75))
        p.addCurve(to: CGPoint(x: -wTop, y: shoulderY), control1: CGPoint(x: -wBot, y: shoulderY + (hemY - shoulderY) * 0.80), control2: CGPoint(x: -wTop * 1.02, y: shoulderY + (hemY - shoulderY) * 0.45))
        p.addCurve(to: CGPoint(x: 0, y: topY), control1: CGPoint(x: -wTop, y: topY + wTop * 0.42), control2: CGPoint(x: -wTop * 0.62, y: topY))
        p.closeSubpath()
        return p
    }

    /// Shared plush shading: fill gradient, top-left highlight, bottom stripes, ink contour. Used by seated + scruff bodies.
    private static func liveShadeBody(in ctx: CGContext, path: CGPath, pal: LiveMojoPalette, top: CGFloat, bottom: CGFloat, halfW: CGFloat, outlineWidth: CGFloat, stripes: Bool = true) {
        ctx.saveGState()
        ctx.addPath(path)
        ctx.clip()
        if let g = liveGrad([pal.top, pal.mid, pal.bottom], [0.0, 0.52, 1.0]) {
            ctx.drawLinearGradient(g, start: CGPoint(x: -halfW * 0.35, y: top), end: CGPoint(x: halfW * 0.25, y: bottom), options: [])
        }
        // bottom-side soft shade so the doll reads as a 3D plush ball
        if let g = liveGrad([liveAlpha(pal.bottom, 0.0), liveAlpha(pal.bottom, 0.55)], [0.55, 1.0]) {
            ctx.drawLinearGradient(g, start: CGPoint(x: halfW * 0.1, y: top), end: CGPoint(x: halfW * 1.2, y: bottom), options: [])
        }
        // top-left warm highlight
        ctx.saveGState()
        ctx.translateBy(x: -halfW * 0.48, y: top + halfW * 0.52)
        ctx.rotate(by: -0.55)
        ctx.setFillColor(NSColor.white.withAlphaComponent(0.42).cgColor)
        ctx.fillEllipse(in: CGRect(x: -halfW * 0.17, y: -halfW * 0.10, width: halfW * 0.34, height: halfW * 0.20))
        ctx.fillEllipse(in: CGRect(x: -halfW * 0.30, y: halfW * 0.06, width: halfW * 0.10, height: halfW * 0.08))
        ctx.restoreGState()
        if stripes {
            // light carrot rings near the lower hem
            ctx.setStrokeColor(liveAlpha(pal.bottom, 0.38))
            ctx.setLineWidth(1.6)
            ctx.setLineCap(.round)
            for (i, dy) in [0.30, 0.46, 0.62].enumerated() {
                let y = bottom - (bottom - top) * CGFloat(dy)
                let inset = halfW * (0.42 + CGFloat(i) * 0.06)
                ctx.move(to: CGPoint(x: halfW * 0.18, y: y))
                ctx.addQuadCurve(to: CGPoint(x: halfW - inset * 0.55, y: y + 2.0), control: CGPoint(x: halfW * 0.62, y: y + 3.0))
                ctx.strokePath()
                ctx.move(to: CGPoint(x: -halfW * 0.22, y: y - 1.0))
                ctx.addQuadCurve(to: CGPoint(x: -halfW + inset * 0.60, y: y + 1.5), control: CGPoint(x: -halfW * 0.60, y: y + 2.5))
                ctx.strokePath()
            }
        }
        ctx.restoreGState()
        ctx.saveGState()
        ctx.setStrokeColor(liveMojoInkCG)
        ctx.setLineWidth(outlineWidth)
        ctx.setLineJoin(.round)
        ctx.addPath(path)
        ctx.strokePath()
        ctx.restoreGState()
    }

    /// Seated 2.5D carrot body: one round plush (no thin cat neck) bridging the crown to the seat hem; squashes with
    /// `lieIntensity` into the napping loaf on the keyboard. `outlineOnly` paints the sticker white rim.
    static func drawLiveMojoSilhouette(in ctx: CGContext, seatX: CGFloat, seatY: CGFloat, head: CGPoint,
                                       physics: CatPhysics, skin: SkinSpec, outlineOnly: Bool) {
        let lieS = smoothstep(0.0, 1.0, max(0, min(1, physics.lieIntensity.value)))
        let squash = physics.bodySquash.value
        let sy = squash * (1.0 - lieS * KuroRig.lieSquash)
        let sx = (1.0 + (1.0 - squash) * KuroRig.squashWiden) * (1.0 + lieS * 0.16)
        let breath = physics.breathingOffset * (1.0 - lieS)
        let hs = skin.shape.headScale
        let wTop = 50.0 * hs, wBot = (36.0 + lieS * 14.0) * hs
        // pre-compensate the squash so the crown stays glued to the head (and its leaf crown) while lying down
        let topY = ((head.y - seatY) - 42.0 * hs * (1.0 - lieS * 0.32) + breath * 0.5) / max(0.3, sy)
        let path = liveBlobPath(topY: topY, wTop: wTop / sx, wBot: wBot / sx, lieS: lieS)

        ctx.saveGState()
        ctx.translateBy(x: seatX, y: seatY)
        ctx.rotate(by: physics.bodyTilt.value)
        ctx.scaleBy(x: sx, y: sy)
        if outlineOnly {
            guard whiteOutlineEnabled() else { ctx.restoreGState(); return }
            ctx.setStrokeColor(blackOutlineColor.cgColor)
            ctx.setLineWidth((3.0 + blackOutlineWidth * 2.0) / max(0.6, min(sx, sy)))
            ctx.setLineJoin(.round)
            ctx.addPath(path)
            ctx.strokePath()
        } else {
            liveShadeBody(in: ctx, path: path, pal: livePalette(skin), top: topY, bottom: 12.0 / max(0.3, sy), halfW: wTop / sx, outlineWidth: 3.0 / max(0.6, sqrt(min(sx, sy))))
        }
        ctx.restoreGState()
    }

    /// Sticker white-outline toggle (read in CatRenderer so this file never touches the settings singleton).
    private static func whiteOutlineEnabled() -> Bool { stickerWhiteOutline }

    // MARK: Top accessory (three-leaf springy crown)

    /// One wavy leaf in a leaf-local frame (base at origin, tip at (0, -len)).
    private static func liveLeafPath(len: CGFloat, hw: CGFloat) -> CGPath {
        let p = CGMutablePath()
        p.move(to: CGPoint(x: -hw * 0.30, y: 1.5))
        p.addCurve(to: CGPoint(x: hw, y: -len * 0.38), control1: CGPoint(x: -hw * 0.1 + hw * 0.9, y: -len * 0.08), control2: CGPoint(x: hw * 1.25, y: -len * 0.22))
        p.addCurve(to: CGPoint(x: hw * 0.80, y: -len * 0.64), control1: CGPoint(x: hw * 0.92, y: -len * 0.50), control2: CGPoint(x: hw * 1.05, y: -len * 0.56))
        p.addCurve(to: CGPoint(x: 0, y: -len), control1: CGPoint(x: hw * 0.72, y: -len * 0.82), control2: CGPoint(x: hw * 0.40, y: -len * 1.0))
        p.addCurve(to: CGPoint(x: -hw * 0.80, y: -len * 0.64), control1: CGPoint(x: -hw * 0.40, y: -len * 1.0), control2: CGPoint(x: -hw * 0.72, y: -len * 0.82))
        p.addCurve(to: CGPoint(x: -hw, y: -len * 0.38), control1: CGPoint(x: -hw * 1.05, y: -len * 0.56), control2: CGPoint(x: -hw * 1.25, y: -len * 0.22))
        p.addCurve(to: CGPoint(x: -hw * 0.30, y: 1.5), control1: CGPoint(x: -hw * 0.9, y: -len * 0.08), control2: CGPoint(x: -hw * 0.4, y: -len * 0.02))
        p.closeSubpath()
        return p
    }

    /// Elastic three-leaf crown anchored on the head top (3D parallax via `projectHead3D`), swaying with earFold / earTwitch.
    static func drawLiveMojoTopAccessory(in ctx: CGContext, center: CGPoint, physics: CatPhysics, skin: SkinSpec, outlineOnly: Bool,
                                         yawRad: CGFloat, pitchRad: CGFloat, fold: CGFloat, twitch: CGFloat) {
        let pal = livePalette(skin)
        let lieS = smoothstep(0.0, 1.0, max(0, min(1, physics.lieIntensity.value)))
        let base = projectHead3D(x: 0.0, y: -33.5 + lieS * 13.0, z: -2.0, yawRad: yawRad, pitchRad: pitchRad).pt
        let foldK = 1.0 - fold * 0.28
        ctx.saveGState()
        ctx.translateBy(x: center.x + base.x, y: center.y + base.y)
        // a short stem + three leaves: centre tall, sides splayed
        let leaves: [(angle: CGFloat, len: CGFloat, hw: CGFloat, sway: CGFloat)] = [
            (-0.78 * foldK, 27.0 * foldK, 9.5, -1.0),
            (0.78 * foldK, 27.0 * foldK, 9.5, 1.0),
            (0.0, 33.0 * foldK, 10.5, 0.0),
        ]
        let stem = CGMutablePath()
        stem.addRect(CGRect(x: -2.6, y: -5.0, width: 5.2, height: 8.0))
        if outlineOnly {
            guard whiteOutlineEnabled() else { ctx.restoreGState(); return }
            ctx.setStrokeColor(blackOutlineColor.cgColor)
            ctx.setLineWidth(2.3 + blackOutlineWidth * 2.0)
            ctx.setLineJoin(.round)
            for l in leaves {
                ctx.saveGState()
                ctx.rotate(by: l.angle + twitch * l.sway * 1.6 + sin(physics.time * 3.1) * 0.03)
                ctx.addPath(liveLeafPath(len: l.len, hw: l.hw))
                ctx.strokePath()
                ctx.restoreGState()
            }
            ctx.addPath(stem); ctx.strokePath()
            ctx.restoreGState()
            return
        }
        for l in leaves {
            let path = liveLeafPath(len: l.len, hw: l.hw)
            ctx.saveGState()
            ctx.rotate(by: l.angle + twitch * l.sway * 1.6 + sin(physics.time * 3.1) * 0.03)
            ctx.addPath(path)
            ctx.clip()
            if let g = liveGrad([pal.leaf[0], pal.leaf[1], pal.leaf[2]], [0.0, 0.55, 1.0]) {
                ctx.drawLinearGradient(g, start: CGPoint(x: -l.hw, y: -l.len), end: CGPoint(x: l.hw * 0.6, y: 0), options: [])
            }
            ctx.restoreGState()
            // centre vein
            ctx.saveGState()
            ctx.rotate(by: l.angle + twitch * l.sway * 1.6 + sin(physics.time * 3.1) * 0.03)
            ctx.setStrokeColor(liveAlpha(pal.leaf[2], 0.55))
            ctx.setLineWidth(1.1)
            ctx.setLineCap(.round)
            ctx.move(to: CGPoint(x: 0, y: -2.0))
            ctx.addQuadCurve(to: CGPoint(x: 0, y: -l.len * 0.86), control: CGPoint(x: 1.0, y: -l.len * 0.45))
            ctx.strokePath()
            ctx.restoreGState()
            ctx.saveGState()
            ctx.rotate(by: l.angle + twitch * l.sway * 1.6 + sin(physics.time * 3.1) * 0.03)
            ctx.setStrokeColor(liveMojoInkCG)
            ctx.setLineWidth(2.3)
            ctx.setLineJoin(.round)
            ctx.addPath(path)
            ctx.strokePath()
            ctx.restoreGState()
        }
        ctx.setFillColor(pal.leaf[1])
        ctx.addPath(stem)
        ctx.fillPath()
        ctx.setStrokeColor(liveMojoInkCG)
        ctx.setLineWidth(2.3)
        ctx.addPath(stem)
        ctx.strokePath()
        ctx.restoreGState()
    }

    // MARK: Face

    /// Full 3D expression face: tall white eyes + sky-blue iris + `w` mouth, driven by every physics expression channel.
    static func drawLiveMojoFace(in ctx: CGContext, physics: CatPhysics, eyeTheme: EyeColorTheme, skin: SkinSpec,
                                 yawRad: CGFloat, pitchRad: CGFloat, scruffStartle: CGFloat, scruffWide: CGFloat, overrideSkinIris: Bool) {
        let pal = livePalette(skin)
        let face = projectHead3D(x: 0.0, y: 13.0, z: 22.0, yawRad: yawRad * 0.72, pitchRad: pitchRad * 0.78).pt
        let dizzy = max(0, min(1, max(physics.dizzyIntensity.value, physics.scruffDizzyIntensity.value)))
        let happy = physics.isHappyClosedEyes
        let squint = physics.isBlissfulSquint
        let hunt = max(0, min(1, max(physics.huntIntensity.value, scruffWide * 0.94)))
        let anger = max(0, min(1, physics.angerIntensity.value))
        let startle = max(scruffStartle, scruffWide)
        let yawn = max(0, min(1, physics.yawnAmount))
        let beat = physics.musicIntensity
        let password = physics.passwordFieldFocused

        // Yawn uses the stock 3D mouth (it projects itself in head space) — call it before entering the face frame.
        if yawn > 0.03 && !password && dizzy < 0.28 {
            ctx.saveGState()
            ctx.translateBy(x: 0, y: 9.5)
            ctx.scaleBy(x: 1.35, y: 1.35)
            ctx.translateBy(x: 0, y: -7.0)
            drawYawnMouth(in: ctx, yawRad: yawRad, pitchRad: pitchRad, yawn: yawn, skin: skin)
            ctx.restoreGState()
        }

        ctx.saveGState()
        ctx.translateBy(x: face.x, y: face.y)
        ctx.scaleBy(x: max(0.35, cos(yawRad)), y: max(0.55, cos(pitchRad)))

        // blush (brightens when happy)
        ctx.setFillColor(pal.blush)
        ctx.fillEllipse(in: CGRect(x: -27.0, y: 8.0, width: 10.0, height: 5.5))
        ctx.fillEllipse(in: CGRect(x: 17.0, y: 8.0, width: 10.0, height: 5.5))
        if happy || squint {
            ctx.setFillColor(NSColor.white.withAlphaComponent(0.35).cgColor)
            ctx.fillEllipse(in: CGRect(x: -26.0, y: 8.5, width: 8.0, height: 4.5))
            ctx.fillEllipse(in: CGRect(x: 18.0, y: 8.5, width: 8.0, height: 4.5))
        }

        ctx.setLineCap(.round)
        ctx.setLineJoin(.round)

        // Mouth
        let inkW: CGFloat = 2.0
        if startle > 0.25 || (hunt > 0.45 && !happy) {
            // startled little `o`
            let r: CGFloat = 2.6 + startle * 1.4
            ctx.setFillColor(liveMojoInkCG)
            ctx.fillEllipse(in: CGRect(x: -r, y: 12.5 - r * 1.25, width: r * 2, height: r * 2.5))
            ctx.setFillColor(liveColor(0xD9463F))
            ctx.fillEllipse(in: CGRect(x: -r * 0.45, y: 12.5 + r * 0.1, width: r * 0.9, height: r * 0.9))
        } else if yawn > 0.03 && !password && dizzy < 0.28 {
            // drawn above by the stock 3D yawn mouth
        } else if dizzy > 0.28 && !password {
            ctx.setStrokeColor(liveMojoInkCG)
            ctx.setLineWidth(inkW)
            ctx.move(to: CGPoint(x: -6.5, y: 13.0))
            ctx.addCurve(to: CGPoint(x: 6.5, y: 13.0), control1: CGPoint(x: -3.5, y: 9.5), control2: CGPoint(x: 3.5, y: 16.5))
            ctx.strokePath()
        } else {
            // signature soft `w`
            let lift: CGFloat = (happy ? 1.8 : 0.0) + (squint ? 1.0 : 0.0)
            ctx.setStrokeColor(liveMojoInkCG)
            ctx.setLineWidth(inkW + (happy ? 0.3 : 0.0))
            ctx.move(to: CGPoint(x: -7.0, y: 11.0 - lift))
            ctx.addCurve(to: CGPoint(x: 0, y: 12.6 - lift), control1: CGPoint(x: -6.2, y: 17.0 - lift), control2: CGPoint(x: -1.9, y: 17.6 - lift))
            ctx.addCurve(to: CGPoint(x: 7.0, y: 11.0 - lift), control1: CGPoint(x: 1.9, y: 17.6 - lift), control2: CGPoint(x: 6.2, y: 17.0 - lift))
            ctx.strokePath()
        }

        // Eyes
        let open = 1.0 - max(0.0, min(1.0, max(physics.effectiveEyeClosure, startle * 0.0)))
        let gaze = physics.eyeGaze.point
        let gazeX = max(-1.0, min(1.0, gaze.x)) * (2.2 - hunt * 0.9)
        let gazeY = max(-1.0, min(1.0, gaze.y)) * (2.8 - hunt * 1.2)
        let eyeRX = 7.2 + hunt * 1.0 + startle * 0.5
        let eyeRY = 9.4 + hunt * 1.0 + startle * 0.5
        for x in [-13.0, 13.0] as [CGFloat] {
            if dizzy > 0.28 && !password {
                ctx.saveGState()
                ctx.translateBy(x: x, y: 0)
                ctx.setFillColor(NSColor.white.cgColor)
                ctx.fillEllipse(in: CGRect(x: -8.6, y: -8.6, width: 17.2, height: 17.2))
                ctx.setStrokeColor(liveMojoInkCG)
                ctx.setLineWidth(inkW)
                ctx.strokeEllipse(in: CGRect(x: -8.6, y: -8.6, width: 17.2, height: 17.2))
                ctx.setLineWidth(1.7)
                let spiral = CGMutablePath()
                let dir: CGFloat = x < 0 ? 1.0 : -1.0
                for step in 0...30 {
                    let t = CGFloat(step) / 30.0
                    let ang = t * .pi * 4.0 + physics.dizzyPhase * dir
                    let rad = 1.0 + t * 6.2
                    let pt = CGPoint(x: cos(ang) * rad, y: sin(ang) * rad)
                    if step == 0 { spiral.move(to: pt) } else { spiral.addLine(to: pt) }
                }
                ctx.addPath(spiral)
                ctx.strokePath()
                ctx.restoreGState()
                continue
            }
            if happy || squint {
                ctx.saveGState()
                ctx.translateBy(x: x, y: 0)
                ctx.setStrokeColor(liveMojoInkCG)
                ctx.setLineWidth(inkW + 0.2)
                ctx.move(to: CGPoint(x: -7.0, y: 2.5))
                ctx.addQuadCurve(to: CGPoint(x: 7.0, y: 2.5), control: CGPoint(x: 0, y: happy ? -6.0 : -3.0))
                ctx.strokePath()
                ctx.restoreGState()
                continue
            }
            if open <= 0.025 || password {
                // `︶` sleeping / privacy-shut eye
                ctx.saveGState()
                ctx.translateBy(x: x, y: 1.0)
                ctx.setStrokeColor(liveMojoInkCG)
                ctx.setLineWidth(inkW + 0.2)
                ctx.move(to: CGPoint(x: -6.5, y: -1.5))
                ctx.addQuadCurve(to: CGPoint(x: 6.5, y: -1.5), control: CGPoint(x: 0, y: 5.0))
                ctx.strokePath()
                ctx.restoreGState()
                continue
            }
            ctx.saveGState()
            ctx.translateBy(x: x, y: 0)
            ctx.scaleBy(x: 1.0, y: open)
            let eyeRect = CGRect(x: -eyeRX, y: -eyeRY, width: eyeRX * 2, height: eyeRY * 2)
            ctx.setFillColor(NSColor.white.cgColor)
            ctx.fillEllipse(in: eyeRect)
            // iris + pupil + highlights clipped inside the white
            ctx.saveGState()
            ctx.addPath(CGPath(ellipseIn: eyeRect, transform: nil))
            ctx.clip()
            let irisRX = 3.5 * (1.0 + hunt * 0.22), irisRY = 6.1 * (1.0 + hunt * 0.18)
            let iris = CGRect(x: gazeX - irisRX, y: gazeY - irisRY, width: irisRX * 2, height: irisRY * 2)
            if let g = liveGrad([liveColor(0x5CC4FF), liveColor(0x1E7BE0)], [0.0, 1.0]) {
                ctx.saveGState()
                ctx.addPath(CGPath(ellipseIn: iris, transform: nil))
                ctx.clip()
                ctx.drawLinearGradient(g, start: CGPoint(x: 0, y: iris.minY), end: CGPoint(x: 0, y: iris.maxY), options: [])
                ctx.restoreGState()
            }
            ctx.setStrokeColor(liveColor(0x143C7A, 0.6))
            ctx.setLineWidth(0.8)
            ctx.strokeEllipse(in: iris)
            let pRX = 1.5 * (1.0 + hunt * 0.35), pRY = 3.8 * (1.0 + hunt * 0.30)
            ctx.setFillColor(liveColor(0x14243F))
            ctx.fillEllipse(in: CGRect(x: gazeX - pRX, y: gazeY - pRY, width: pRX * 2, height: pRY * 2))
            // twin highlights (bigger on hunt / startle)
            let hs: CGFloat = 1.25 + hunt * 0.5 + startle * 0.4
            ctx.setFillColor(NSColor.white.cgColor)
            ctx.fillEllipse(in: CGRect(x: gazeX - 2.2 - hs * 0.5, y: gazeY - 3.0 - hs * 0.5, width: hs, height: hs))
            ctx.fillEllipse(in: CGRect(x: gazeX + 0.9, y: gazeY + 1.2, width: hs * 0.55, height: hs * 0.55))
            ctx.restoreGState()
            ctx.setStrokeColor(liveMojoInkCG)
            ctx.setLineWidth(inkW)
            ctx.strokeEllipse(in: eyeRect)
            ctx.restoreGState()
        }

        // Stubborn inverted-`八` brows (blue Bubu): relaxed when petted / happy / sleepy, fierce when typing fast.
        if pal.stubbornBrows && dizzy < 0.28 && !password {
            let sleep = max(0, min(1, physics.sleepiness)) * 0.8
            let relax = max(happy ? 1.0 : 0.0, squint ? 1.0 : 0.0, sleep)
            let fierce = anger
            for x in [-13.5, 13.5] as [CGFloat] {
                let sign: CGFloat = x < 0 ? -1.0 : 1.0
                let outer = CGPoint(x: x + sign * 8.5, y: -12.5 - fierce * 1.0 + relax * 2.5)
                let inner = CGPoint(x: x - sign * 6.0, y: -9.0 + fierce * 3.0 + relax * 1.5)
                let ctrl = CGPoint(x: x + sign * 1.0, y: (outer.y + inner.y) * 0.5 - 0.8 + relax * 1.5)
                ctx.setStrokeColor(liveMojoInkCG)
                ctx.setLineWidth(2.6 + fierce * 0.8)
                ctx.move(to: outer)
                ctx.addQuadCurve(to: inner, control: ctrl)
                ctx.strokePath()
            }
        }

        // Pulsing red 💢 anger mark at the upper-right of the head
        let angerShow = max(anger - 0.28, 0.0) / 0.72
        if angerShow > 0.01 {
            let pulse = 0.70 + 0.30 * sin(physics.time * 11.0)
            ctx.saveGState()
            ctx.translateBy(x: 30.0, y: -27.0)
            ctx.scaleBy(x: angerShow, y: angerShow)
            ctx.setStrokeColor(liveColor(0xFF3B30, pulse))
            ctx.setLineWidth(2.6)
            ctx.setLineCap(.round)
            for k in 0..<4 {
                let a = CGFloat(k) * (.pi / 2.0) + .pi / 4.0
                let dir = CGPoint(x: cos(a), y: sin(a))
                let nrm = CGPoint(x: -dir.y, y: dir.x)
                ctx.move(to: CGPoint(x: dir.x * 3.0, y: dir.y * 3.0))
                ctx.addQuadCurve(to: CGPoint(x: dir.x * 10.0, y: dir.y * 10.0), control: CGPoint(x: dir.x * 6.5 + nrm.x * 2.2, y: dir.y * 6.5 + nrm.y * 2.2))
                ctx.strokePath()
            }
            ctx.restoreGState()
        }
        // music: tiny closed-mouth hum bounce (eyes already `^ ^` via happy) — nothing extra.
        let _ = beat; let _ = eyeTheme; let _ = overrideSkinIris
        ctx.restoreGState()
    }

    // MARK: Arms

    /// Plush jointed arm: same fill / paw / contour in every pose (seated, typing, mouse, pen, gamepad, cover, scruff).
    static func drawLiveMojoArm(in ctx: CGContext, arm: CGPath, left: [CGPoint], right: [CGPoint], paw: CGRect, skin: SkinSpec, frontPaw: Bool) {
        let pal = livePalette(skin)
        ctx.saveGState()
        ctx.addPath(arm)
        ctx.clip()
        if let g = liveGrad([pal.top, pal.mid, pal.bottom], [0.0, 0.55, 1.0]) {
            ctx.drawLinearGradient(g, start: left[0], end: right[0], options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
        }
        ctx.restoreGState()

        //饱满圆爪 (same material, slightly lighter dome)
        ctx.saveGState()
        ctx.addPath(CGPath(ellipseIn: paw, transform: nil))
        ctx.clip()
        if let g = liveGrad([pal.top, pal.mid], [0.0, 1.0]) {
            ctx.drawLinearGradient(g, start: CGPoint(x: paw.midX, y: paw.minY), end: CGPoint(x: paw.midX, y: paw.maxY), options: [])
        }
        ctx.setFillColor(NSColor.white.withAlphaComponent(0.30).cgColor)
        ctx.fillEllipse(in: CGRect(x: paw.minX + paw.width * 0.18, y: paw.minY + paw.height * 0.12, width: paw.width * 0.34, height: paw.height * 0.26))
        ctx.restoreGState()

        // outer contour from ~30% down the arm (shoulder end melts into the body)
        let ink = CGMutablePath()
        let i0 = max(1, Int(CGFloat(left.count - 1) * 0.30))
        ink.move(to: left[i0])
        for i in (i0 + 1)..<left.count { ink.addLine(to: left[i]) }
        for i in stride(from: right.count - 1, through: i0, by: -1) { ink.addLine(to: right[i]) }
        ctx.saveGState()
        ctx.setStrokeColor(liveMojoInkCG)
        ctx.setLineWidth(2.3)
        ctx.setLineJoin(.round)
        ctx.setLineCap(.round)
        ctx.addPath(ink)
        ctx.strokePath()
        // paw contour (closed ellipse, drawn over the arm contour so no seam shows)
        ctx.setLineWidth(frontPaw ? 2.3 : 2.3)
        ctx.strokeEllipse(in: paw)
        // two tiny toe ticks
        ctx.setLineWidth(1.0)
        ctx.setStrokeColor(liveAlpha(liveMojoInkCG, 0.55))
        for side in [-1.0, 1.0] as [CGFloat] {
            ctx.move(to: CGPoint(x: paw.midX + side * paw.width * 0.16, y: paw.maxY - paw.height * 0.30))
            ctx.addLine(to: CGPoint(x: paw.midX + side * paw.width * 0.16, y: paw.maxY - paw.height * 0.12))
            ctx.strokePath()
        }
        ctx.restoreGState()
    }

    // MARK: Scruff lift

    /// Tall round carrot hanging from the scruff: round crown around the head, gentle taper, rounded tip.
    static func liveMojoScruffPath(head: CGPoint, rumpX: CGFloat, bottomY: CGFloat, hipLagX: CGFloat, startle: CGFloat) -> CGPath {
        let top = head.y - 40.0
        let w = 40.0 - startle * 2.0
        let p = CGMutablePath()
        p.move(to: CGPoint(x: head.x, y: top))
        p.addCurve(to: CGPoint(x: head.x + w, y: head.y + 10.0), control1: CGPoint(x: head.x + w * 0.62, y: top), control2: CGPoint(x: head.x + w, y: head.y - 24.0))
        p.addCurve(to: CGPoint(x: rumpX + 15.0, y: bottomY - 14.0), control1: CGPoint(x: head.x + w * 0.98 + hipLagX * 0.5, y: head.y + 50.0), control2: CGPoint(x: rumpX + 16.0, y: bottomY - 40.0))
        p.addCurve(to: CGPoint(x: rumpX, y: bottomY), control1: CGPoint(x: rumpX + 15.0, y: bottomY - 5.0), control2: CGPoint(x: rumpX + 8.0, y: bottomY))
        p.addCurve(to: CGPoint(x: rumpX - 15.0, y: bottomY - 14.0), control1: CGPoint(x: rumpX - 8.0, y: bottomY), control2: CGPoint(x: rumpX - 15.0, y: bottomY - 5.0))
        p.addCurve(to: CGPoint(x: head.x - w, y: head.y + 10.0), control1: CGPoint(x: rumpX - 16.0, y: bottomY - 40.0), control2: CGPoint(x: head.x - w * 0.98 + hipLagX * 0.5, y: head.y + 50.0))
        p.addCurve(to: CGPoint(x: head.x, y: top), control1: CGPoint(x: head.x - w, y: head.y - 24.0), control2: CGPoint(x: head.x - w * 0.62, y: top))
        p.closeSubpath()
        return p
    }

    static func drawLiveMojoScruffBody(in ctx: CGContext, path: CGPath, head: CGPoint, physics: CatPhysics, skin: SkinSpec) {
        ctx.saveGState()
        ctx.translateBy(x: head.x, y: head.y)
        ctx.rotate(by: physics.headTilt.value * 0.35)
        ctx.translateBy(x: -head.x, y: -head.y)
        let bb = path.boundingBox
        liveShadeBody(in: ctx, path: path, pal: livePalette(skin), top: bb.minY, bottom: bb.maxY, halfW: bb.width * 0.5, outlineWidth: 3.0)
        ctx.restoreGState()
    }

    // MARK: Music: straight Mayday lightstick

    /// Cheering with a strictly straight, equal-width Mayday lightstick (white grip → silver ring → frosted dome tube
    /// with the glowing blue crown `M`). Drawn at the doll's right side, swinging with `musicPhase`; kept while dragged.
    static func drawLiveMojoMusicLightstick(in ctx: CGContext, center: CGPoint, physics: CatPhysics, skin: SkinSpec) {
        let t = max(0, min(1, physics.musicIntensity))
        let pop = t * t * (3.0 - 2.0 * t)
        if pop < 0.01 { return }
        let phase = physics.musicPhase
        let beat = 0.5 + 0.5 * sin(phase * 2.0)
        let info = MojoAtlas.characters.first { $0.id == skin.mojoId }
        let base = skin.mojoLightstickColor?.srgbNS
            ?? NSColor(srgbRed: 0.30, green: 0.66, blue: 1.0, alpha: 1.0)
        let rainbow = min(1, max(0, (t - 0.55) / 0.45))
        let hue = (phase * 0.11).truncatingRemainder(dividingBy: 1.0)
        let rainbowColor = NSColor(hue: hue < 0 ? hue + 1 : hue, saturation: 0.85, brightness: 1.0, alpha: 1.0)
        let glowColor = blendColor(base, rainbowColor, t: rainbow * 0.7)

        // pivot = the doll's right hand on the keyboard edge
        let hand = CGPoint(x: center.x + 62.0, y: center.y + 74.0)
        let sway = sin(phase * 1.0) * 0.42 * pop
        ctx.saveGState()
        ctx.setAlpha(pop)
        ctx.translateBy(x: hand.x, y: hand.y)
        ctx.rotate(by: sway)
        let k: CGFloat = 1.6
        ctx.scaleBy(x: k, y: k)

        let handleW: CGFloat = 10.0
        let handleH: CGFloat = 20.0
        let ringH: CGFloat = 2.4
        let tubeH: CGFloat = 30.0
        let tubeW: CGFloat = 9.6
        let tubeMidY = -(handleH + ringH + tubeH * 0.5)
        // soft blue-sea → rainbow halo around the frosted tube
        ctx.saveGState()
        ctx.setAlpha(pop * (0.55 + 0.35 * beat))
        drawMojoSoftGlow(in: ctx, center: CGPoint(x: 0, y: tubeMidY), radius: 30.0 + beat * 8.0, color: glowColor)
        ctx.restoreGState()
        // frosted glowing tube: straight equal-width cylinder with a dome cap
        let tube = CGMutablePath()
        tube.addRect(CGRect(x: -tubeW * 0.5, y: -(handleH + ringH + tubeH) + tubeW * 0.5, width: tubeW, height: tubeH - tubeW * 0.5))
        tube.addEllipse(in: CGRect(x: -tubeW * 0.5, y: -(handleH + ringH + tubeH), width: tubeW, height: tubeW))
        ctx.saveGState()
        ctx.addPath(tube)
        ctx.clip()
        ctx.setFillColor(NSColor.white.withAlphaComponent(0.92).cgColor)
        ctx.fill(CGRect(x: -tubeW, y: -(handleH + ringH + tubeH) - 1, width: tubeW * 2, height: tubeH + 2))
        ctx.setFillColor(glowColor.withAlphaComponent(0.80 + 0.20 * beat).cgColor)
        ctx.fill(CGRect(x: -tubeW, y: -(handleH + ringH + tubeH) - 1, width: tubeW * 2, height: tubeH + 2))
        ctx.restoreGState()
        ctx.setStrokeColor(liveMojoInkCG)
        ctx.setLineWidth(2.0)
        ctx.addPath(tube)
        ctx.strokePath()
        // silver metal ring
        ctx.setFillColor(NSColor(calibratedRed: 0.78, green: 0.81, blue: 0.86, alpha: 1.0).cgColor)
        ctx.fill(CGRect(x: -handleW * 0.5, y: -(handleH + ringH), width: handleW, height: ringH))
        // straight white grip: equal width top to bottom, rounded bottom cap only
        let grip = CGMutablePath()
        grip.move(to: CGPoint(x: -handleW * 0.5, y: -handleH))
        grip.addLine(to: CGPoint(x: handleW * 0.5, y: -handleH))
        grip.addLine(to: CGPoint(x: handleW * 0.5, y: -4.0))
        grip.addQuadCurve(to: CGPoint(x: 0, y: 2.5), control: CGPoint(x: handleW * 0.5, y: 2.5))
        grip.addQuadCurve(to: CGPoint(x: -handleW * 0.5, y: -4.0), control: CGPoint(x: -handleW * 0.5, y: 2.5))
        grip.closeSubpath()
        ctx.addPath(grip)
        ctx.setFillColor(NSColor.white.cgColor)
        ctx.fillPath()
        // side shading so the cylinder reads as 3D — straight bands, never a waist
        ctx.saveGState()
        ctx.addPath(grip)
        ctx.clip()
        if let g = liveGrad([NSColor.white.cgColor, NSColor(calibratedWhite: 0.86, alpha: 1).cgColor], [0.0, 1.0]) {
            ctx.drawLinearGradient(g, start: CGPoint(x: -handleW * 0.5, y: 0), end: CGPoint(x: handleW * 0.5, y: 0), options: [])
        }
        ctx.restoreGState()
        ctx.setStrokeColor(liveMojoInkCG)
        ctx.setLineWidth(2.0)
        ctx.addPath(grip)
        ctx.strokePath()
        // glowing blue crown "M" button on the grip
        let btn = CGRect(x: -3.2, y: -14.0, width: 6.4, height: 6.4)
        ctx.setFillColor(glowColor.cgColor)
        ctx.fillEllipse(in: btn)
        ctx.setStrokeColor(liveMojoInkCG)
        ctx.setLineWidth(1.2)
        ctx.strokeEllipse(in: btn)
        ctx.setStrokeColor(NSColor.white.cgColor)
        ctx.setLineWidth(1.1)
        ctx.move(to: CGPoint(x: -1.8, y: -8.9))
        ctx.addLine(to: CGPoint(x: -1.8, y: -12.4))
        ctx.addLine(to: CGPoint(x: 0, y: -10.3))
        ctx.addLine(to: CGPoint(x: 1.8, y: -12.4))
        ctx.addLine(to: CGPoint(x: 1.8, y: -8.9))
        ctx.strokePath()
        // four floating notes / sparkles
        for i in 0..<4 {
            let a = phase * 0.9 + CGFloat(i) * (.pi * 0.5)
            let nx = sin(a) * 22.0 + 4.0
            let ny = tubeMidY - 12.0 - ((phase * 14.0 + CGFloat(i) * 9.0).truncatingRemainder(dividingBy: 26.0))
            let col = (i % 2 == 0) ? glowColor.withAlphaComponent(0.95) : NSColor.white.withAlphaComponent(0.85)
            if i % 2 == 0 {
                drawMojoNote(in: ctx, at: CGPoint(x: nx, y: ny), size: 7.0, color: col.cgColor, rot: sin(a) * 0.3)
            } else {
                drawMojoStar(in: ctx, center: CGPoint(x: nx, y: ny), size: 3.4, color: col.cgColor, rot: a)
            }
        }
        ctx.restoreGState()
        let _ = info
    }
}
