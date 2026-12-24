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
