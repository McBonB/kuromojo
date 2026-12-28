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
        let armTop: CGColor
        let armMid: CGColor
        let armBottom: CGColor
        let stem: [CGColor]

        init(top: CGColor, mid: CGColor, bottom: CGColor, leaf: [CGColor], blush: CGColor, iris: [CGColor],
             stubbornBrows: Bool = false, arm: [CGColor]? = nil, stem: [CGColor]? = nil) {
            self.top = top; self.mid = mid; self.bottom = bottom
            self.leaf = leaf; self.blush = blush; self.iris = iris
            self.stubbornBrows = stubbornBrows
            self.armTop = arm?[0] ?? top
            self.armMid = arm?[1] ?? mid
            self.armBottom = arm?[2] ?? bottom
            self.stem = stem ?? [liveColor(0x784628), liveColor(0x5A321A), liveColor(0x3D1F0E)]
        }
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

    // <mojo-skins:generated> generated by scripts/gen-mojo-skins.py from shared/mojo-skins.json; edit that JSON, not this block
    struct SharedLeaf3WaveSpec {
        let bend, rW1, rW2, rW3, lW1, lW2, lW3, rYShift, lYShift, topShiftFactor: CGFloat
    }
    static let sharedLeaf3WaveSpecs: [SharedLeaf3WaveSpec] = [
        SharedLeaf3WaveSpec(bend: -0.15, rW1: 0.84, rW2: 1.02, rW3: 0.86, lW1: 0.96, lW2: 1.16, lW3: 0.94, rYShift: 0.02, lYShift: -0.02, topShiftFactor: -0.14),
        SharedLeaf3WaveSpec(bend: 0.02, rW1: 0.9, rW2: 1.1, rW3: 0.88, lW1: 0.94, lW2: 1.12, lW3: 0.9, rYShift: -0.01, lYShift: 0.03, topShiftFactor: 0.0),
        SharedLeaf3WaveSpec(bend: 0.13, rW1: 1.02, rW2: 1.15, rW3: 0.96, lW1: 0.88, lW2: 1.06, lW3: 0.88, rYShift: -0.02, lYShift: 0.025, topShiftFactor: 0.12),
    ]
    struct SharedBubuCrownSpec {
        let x, yOff, z, baseAngle, len, hw: CGFloat
        let variant: Int
    }
    static let sharedBubuCrownSpecs: [SharedBubuCrownSpec] = [
        SharedBubuCrownSpec(x: -2.6, yOff: 2.0, z: -2.2, baseAngle: -0.54, len: 47.5, hw: 11.6, variant: 0),
        SharedBubuCrownSpec(x: -0.4, yOff: 1.5, z: -0.6, baseAngle: -0.04, len: 58.4, hw: 14.3, variant: 1),
        SharedBubuCrownSpec(x: 2.8, yOff: 2.0, z: 0.8, baseAngle: 0.45, len: 51.8, hw: 18.0, variant: 2),
    ]
    struct SharedDollSpec {
        let id: String
        let stubbornBrows: Bool
        let topHex, midHex, bottomHex, cheekHex: Int
        let cheekAlpha: CGFloat
        let irisHex: [Int]
        let leafHex: [Int]
        let stemHex: [Int]
        let armHex: [Int]
        let baseW, baseH, topDrop: CGFloat
        let scruffTopY, scruffBotY, scruffW, scruffShW: CGFloat
        let lFracX, lFracY, rFracX, rFracY, idleBotX, w0, w1, flare: CGFloat
        let faceX, faceY, faceScale, eyeSep, whiteRX, whiteRY, irisRX, irisRY: CGFloat
        let coverLX, coverLY, coverRX, coverRY: CGFloat
        let dizzyHaloX, dizzyHaloY: CGFloat
    }
    static let sharedDollSpecs: [String: SharedDollSpec] = [
        "bubu-orange": SharedDollSpec(
            id: "bubu-orange", stubbornBrows: false,
            topHex: 0xFF8822, midHex: 0xE86209, bottomHex: 0xBA4203, cheekHex: 0xFF6B78, cheekAlpha: 0.56,
            irisHex: [0x1D8DF2, 0x0857B8], leafHex: [0x88DA28, 0x4EA912, 0x2B6F08],
            stemHex: [0x88DA28, 0x4EA912, 0x2B6F08], armHex: [0xFF8822, 0xE86209, 0xBA4203],
            baseW: 51.0, baseH: 95.0, topDrop: 48.0,
            scruffTopY: -43.5, scruffBotY: 58.0, scruffW: 46.5, scruffShW: 31.5,
            lFracX: -0.62, lFracY: 0.68, rFracX: 0.62, rFracY: 0.68,
            idleBotX: 28.0, w0: 17.5, w1: 14.2, flare: 6.0,
            faceX: 0.0, faceY: -5.5, faceScale: 1.0, eyeSep: 11.2,
            whiteRX: 8.8, whiteRY: 13.8, irisRX: 5.2, irisRY: 8.8,
            coverLX: -13.5, coverLY: -13.5, coverRX: 13.5, coverRY: -13.5,
            dizzyHaloX: 0.0, dizzyHaloY: -104.0
        ),
        "bubu-blue": SharedDollSpec(
            id: "bubu-blue", stubbornBrows: true,
            topHex: 0x3E5ED4, midHex: 0x2442B5, bottomHex: 0x142A82, cheekHex: 0x6D86F0, cheekAlpha: 0.4,
            irisHex: [0x26A4FF, 0x0966CC], leafHex: [0x203160, 0x121E42, 0x0A1129],
            stemHex: [0x203160, 0x121E42, 0x0A1129], armHex: [0x3E5ED4, 0x2442B5, 0x142A82],
            baseW: 51.0, baseH: 95.0, topDrop: 48.0,
            scruffTopY: -43.5, scruffBotY: 58.0, scruffW: 46.5, scruffShW: 31.5,
            lFracX: -0.62, lFracY: 0.68, rFracX: 0.62, rFracY: 0.68,
            idleBotX: 28.0, w0: 17.5, w1: 14.2, flare: 6.0,
            faceX: 0.0, faceY: -5.5, faceScale: 1.0, eyeSep: 11.2,
            whiteRX: 8.8, whiteRY: 13.8, irisRX: 5.2, irisRY: 8.8,
            coverLX: -13.5, coverLY: -13.5, coverRX: 13.5, coverRY: -13.5,
            dizzyHaloX: 0.0, dizzyHaloY: -104.0
        ),
        "acoustic-guitar": SharedDollSpec(
            id: "acoustic-guitar", stubbornBrows: false,
            topHex: 0xFFD23A, midHex: 0xF49E0E, bottomHex: 0xC66E04, cheekHex: 0xFF8C52, cheekAlpha: 0.36,
            irisHex: [0x16A64E, 0x066B2E], leafHex: [0x8E5D3E, 0x663E25, 0x3F2313],
            stemHex: [0x784B30, 0x52301B, 0x361C0E], armHex: [0xFFD23A, 0xF49E0E, 0xC66E04],
            baseW: 49.0, baseH: 98.0, topDrop: 48.0,
            scruffTopY: -48.0, scruffBotY: 52.0, scruffW: 48.0, scruffShW: 31.5,
            lFracX: -0.66, lFracY: 0.72, rFracX: 0.66, rFracY: 0.72,
            idleBotX: 29.0, w0: 17.5, w1: 14.2, flare: 6.0,
            faceX: 0.0, faceY: 10.2, faceScale: 0.87, eyeSep: 11.2,
            whiteRX: 9.8, whiteRY: 13.0, irisRX: 7.4, irisRY: 10.4,
            coverLX: -10.5, coverLY: 7.5, coverRX: 10.5, coverRY: 7.5,
            dizzyHaloX: 0.0, dizzyHaloY: -114.0
        ),
        "bass-bro": SharedDollSpec(
            id: "bass-bro", stubbornBrows: false,
            topHex: 0xCE1032, midHex: 0xA40824, bottomHex: 0x6E0416, cheekHex: 0xFF6B86, cheekAlpha: 0.38,
            irisHex: [0x168BF6, 0x095BC4], leafHex: [0x28262C, 0x17161A, 0x0B0A0E],
            stemHex: [0x28262C, 0x17161A, 0x0B0A0E], armHex: [0xCE1032, 0xA40824, 0x6E0416],
            baseW: 50.0, baseH: 96.0, topDrop: 47.0,
            scruffTopY: -40.0, scruffBotY: 58.0, scruffW: 49.0, scruffShW: 37.0,
            lFracX: -0.74, lFracY: 0.72, rFracX: 0.74, rFracY: 0.72,
            idleBotX: 36.5, w0: 17.5, w1: 14.2, flare: 6.0,
            faceX: 1.5, faceY: -1.2, faceScale: 0.9, eyeSep: 12.4,
            whiteRX: 10.2, whiteRY: 14.4, irisRX: 7.2, irisRY: 11.2,
            coverLX: -9.5, coverLY: -3.5, coverRX: 12.5, coverRY: -3.5,
            dizzyHaloX: 10.0, dizzyHaloY: -110.0
        ),
        "golden-shrimp": SharedDollSpec(
            id: "golden-shrimp", stubbornBrows: false,
            topHex: 0xFFE03E, midHex: 0xFFC416, bottomHex: 0xE29606, cheekHex: 0xFF8832, cheekAlpha: 0.42,
            irisHex: [0x1E1C1E, 0x0B0A0C], leafHex: [0xFA4C3A, 0xDE2618, 0xA4120A],
            stemHex: [0xFA4C3A, 0xDE2618, 0xA4120A], armHex: [0xFFE03E, 0xFFC416, 0xE29606],
            baseW: 58.5, baseH: 95.0, topDrop: 47.0,
            scruffTopY: -44.0, scruffBotY: 50.0, scruffW: 56.0, scruffShW: 28.0,
            lFracX: -0.48, lFracY: 0.82, rFracX: 0.48, rFracY: 0.82,
            idleBotX: 26.5, w0: 10.2, w1: 8.2, flare: 11.0,
            faceX: -26.0, faceY: -1.5, faceScale: 0.83, eyeSep: 12.2,
            whiteRX: 9.6, whiteRY: 12.8, irisRX: 6.8, irisRY: 9.8,
            coverLX: -35.0, coverLY: -4.0, coverRX: -17.0, coverRY: -4.0,
            dizzyHaloX: -26.0, dizzyHaloY: -58.0
        ),
        "green-apple": SharedDollSpec(
            id: "green-apple", stubbornBrows: false,
            topHex: 0x8EE82E, midHex: 0x66C416, bottomHex: 0x3D9008, cheekHex: 0xF0A414, cheekAlpha: 0.96,
            irisHex: [0x1E1C1E, 0x0B0A0C], leafHex: [0x34965A, 0x1F7442, 0x114B28],
            stemHex: [0x845638, 0x5E3820, 0x3C2010], armHex: [0x8EE82E, 0x66C416, 0x3D9008],
            baseW: 55.5, baseH: 92.0, topDrop: 46.0,
            scruffTopY: -44.0, scruffBotY: 52.0, scruffW: 54.5, scruffShW: 31.5,
            lFracX: -0.6, lFracY: 0.69, rFracX: 0.6, rFracY: 0.69,
            idleBotX: 28.5, w0: 17.5, w1: 14.2, flare: 6.0,
            faceX: 0.0, faceY: -1.5, faceScale: 0.98, eyeSep: 11.2,
            whiteRX: 10.5, whiteRY: 14.5, irisRX: 7.2, irisRY: 10.5,
            coverLX: -11.5, coverLY: -4.5, coverRX: 11.5, coverRY: -4.5,
            dizzyHaloX: -2.0, dizzyHaloY: -76.0
        ),
        "banana-bro": SharedDollSpec(
            id: "banana-bro", stubbornBrows: false,
            topHex: 0xFFE648, midHex: 0xF8C81C, bottomHex: 0xD89A08, cheekHex: 0xFF9666, cheekAlpha: 0.38,
            irisHex: [0x1E1C1E, 0x0B0A0C], leafHex: [0x7C634A, 0x5C4734, 0x3D2E20],
            stemHex: [0x7C634A, 0x5C4734, 0x3D2E20], armHex: [0xFFE648, 0xF8C81C, 0xD89A08],
            baseW: 69.5, baseH: 120.0, topDrop: 60.0,
            scruffTopY: -54.0, scruffBotY: 62.0, scruffW: 66.5, scruffShW: 31.5,
            lFracX: -0.44, lFracY: 0.74, rFracX: 0.42, rFracY: 0.72,
            idleBotX: 31.0, w0: 17.5, w1: 14.2, flare: 6.0,
            faceX: 21.0, faceY: 8.0, faceScale: 0.86, eyeSep: 11.2,
            whiteRX: 9.0, whiteRY: 10.2, irisRX: 5.6, irisRY: 6.4,
            coverLX: 11.5, coverLY: 6.5, coverRX: 30.5, coverRY: 6.5,
            dizzyHaloX: 37.0, dizzyHaloY: -82.0
        ),
        "watermelon-bro": SharedDollSpec(
            id: "watermelon-bro", stubbornBrows: false,
            topHex: 0xFA383C, midHex: 0xDE1E24, bottomHex: 0xAE0D16, cheekHex: 0xFF8C94, cheekAlpha: 0.3,
            irisHex: [0x1E1C1E, 0x0B0A0C], leafHex: [0x88E8A6, 0x5FD484, 0x36A45A],
            stemHex: [0x38A852, 0x238238, 0x145B24], armHex: [0x88E8A6, 0x5FD484, 0x36A45A],
            baseW: 67.5, baseH: 90.0, topDrop: 43.0,
            scruffTopY: -41.0, scruffBotY: 53.0, scruffW: 64.5, scruffShW: 40.0,
            lFracX: -0.6, lFracY: 0.68, rFracX: 0.6, rFracY: 0.68,
            idleBotX: 36.0, w0: 17.5, w1: 14.2, flare: 6.0,
            faceX: 0.0, faceY: -7.5, faceScale: 1.02, eyeSep: 13.0,
            whiteRX: 10.6, whiteRY: 13.4, irisRX: 6.0, irisRY: 7.6,
            coverLX: -12.5, coverLY: -11.5, coverRX: 12.5, coverRY: -11.5,
            dizzyHaloX: 0.0, dizzyHaloY: -54.0
        ),
    ]
    // </mojo-skins:generated>

    private static func livePalette(_ skin: SkinSpec) -> LiveMojoPalette {
        if let sp = sharedDollSpecs[skin.mojoId] {
            return LiveMojoPalette(
                top: liveColor(sp.topHex), mid: liveColor(sp.midHex), bottom: liveColor(sp.bottomHex),
                leaf: sp.leafHex.map { liveColor($0) },
                blush: liveColor(sp.cheekHex, sp.cheekAlpha),
                iris: sp.irisHex.map { liveColor($0) },
                stubbornBrows: sp.stubbornBrows,
                arm: sp.armHex.map { liveColor($0) },
                stem: sp.stemHex.map { liveColor($0) }
            )
        }
        switch skin.mojoId {
        case "bubu-blue":
            // Deep saturated STAYREAL royal cobalt blue, midnight navy crown leaves.
            return LiveMojoPalette(top: liveColor(0x3E5ED4), mid: liveColor(0x2442B5), bottom: liveColor(0x142A82),
                                   leaf: [liveColor(0x203160), liveColor(0x121E42), liveColor(0x0A1129)],
                                   blush: liveColor(0x6D86F0, 0.40),
                                   iris: [liveColor(0x26A4FF), liveColor(0x0966CC)], stubbornBrows: true)
        case "red-apple":
            // Official STAYREAL plush red apple (mojo_01.jpg): rich crimson velvet, single emerald plush leaf, black irises.
            return LiveMojoPalette(top: liveColor(0xF4363A), mid: liveColor(0xD61B20), bottom: liveColor(0x9E0D12),
                                   leaf: [liveColor(0x5EC848), liveColor(0x329426), liveColor(0x1B6014)],
                                   blush: liveColor(0xFFA0A8, 0.85),
                                   iris: [liveColor(0x24201E), liveColor(0x12100F)])
        case "green-apple":
            // Official STAYREAL plush Green Apple (Images #8-#10): vivid lime-apple green velvet,
            // deep forest-emerald embroidered-vein leaf, chunky cocoa stem, bold round mustard-orange cheeks!
            return LiveMojoPalette(top: liveColor(0x8EE82E), mid: liveColor(0x66C416), bottom: liveColor(0x3D9008),
                                   leaf: [liveColor(0x34965A), liveColor(0x1F7442), liveColor(0x114B28)],
                                   blush: liveColor(0xF0A414, 0.96),
                                   iris: [liveColor(0x1E1C1E), liveColor(0x0B0A0C)],
                                   stem: [liveColor(0x845638), liveColor(0x5E3820), liveColor(0x3C2010)])
        case "sweet-peach":
            // Official STAYREAL plush sweet peach (mojo_01.jpg): baby pink plush ball, twin flat lime leaves, coral hatch blush.
            return LiveMojoPalette(top: liveColor(0xFFD6DA), mid: liveColor(0xF9B2BC), bottom: liveColor(0xDF8492),
                                   leaf: [liveColor(0xA8E24E), liveColor(0x76BE24), liveColor(0x4B860F)],
                                   blush: liveColor(0xE86A74, 0.88),
                                   iris: [liveColor(0x24201E), liveColor(0x12100F)])
        case "shy-strawberry":
            // Official STAYREAL plush strawberry (mojo_13.jpg): deep berry magenta-red, chunky 5-petal green calyx cap, black irises.
            return LiveMojoPalette(top: liveColor(0xEA2448), mid: liveColor(0xC61234), bottom: liveColor(0x8D0722),
                                   leaf: [liveColor(0x5EC846), liveColor(0x329424), liveColor(0x1C6413)],
                                   blush: liveColor(0xFF92A8, 0.86),
                                   iris: [liveColor(0x24201E), liveColor(0x12100F)])
        case "watermelon-bro":
            // Official STAYREAL plush Watermelon Bro (Images #14-#16): juicy coral-red watermelon flesh,
            // fresh pastel-mint plush U-rind & matching mint arms, heavy coral-pink worried eyelids, 2 white sweat drops!
            let rind = [liveColor(0x88E8A6), liveColor(0x5FD484), liveColor(0x36A45A)]
            return LiveMojoPalette(top: liveColor(0xFA383C), mid: liveColor(0xDE1E24), bottom: liveColor(0xAE0D16),
                                   leaf: rind,
                                   blush: liveColor(0xFF8C94, 0.30),
                                   iris: [liveColor(0x1E1C1E), liveColor(0x0B0A0C)],
                                   arm: rind)
        case "banana-bro":
            // Official STAYREAL plush Banana Bro (Images #11-#13): bright warm sunny banana yellow coral fleece,
            // fuzzy cocoa-taupe crown stalk & left tip nub, glossy jet-black round irises.
            return LiveMojoPalette(top: liveColor(0xFFE648), mid: liveColor(0xF8C81C), bottom: liveColor(0xD89A08),
                                   leaf: [liveColor(0x7C634A), liveColor(0x5C4734), liveColor(0x3D2E20)],
                                   blush: liveColor(0xFF9666, 0.38),
                                   iris: [liveColor(0x1E1C1E), liveColor(0x0B0A0C)],
                                   stem: [liveColor(0x7C634A), liveColor(0x5C4734), liveColor(0x3D2E20)])
        case "cherry-twins":
            // Official STAYREAL plush cherry twins (mojo_01.jpg / mojo_09.jpg): plump magenta-plum twins, vibrant green Y-stems & leaf.
            return LiveMojoPalette(top: liveColor(0xD83A96), mid: liveColor(0xAC1E74), bottom: liveColor(0x761050),
                                   leaf: [liveColor(0x62CA46), liveColor(0x369824), liveColor(0x1E6614)],
                                   blush: liveColor(0xFF9AC8, 0.56),
                                   iris: [liveColor(0x24201E), liveColor(0x12100F)])
        case "little-chili":
            // Official STAYREAL plush little chili (mojo_12.jpg): velvety chili red, scalloped emerald calyx + red bow, big rosy cheeks.
            return LiveMojoPalette(top: liveColor(0xF4222C), mid: liveColor(0xCC0E1A), bottom: liveColor(0x8E050E),
                                   leaf: [liveColor(0x40BE52), liveColor(0x208C32), liveColor(0x105E1E)],
                                   blush: liveColor(0xEE8298, 0.90),
                                   iris: [liveColor(0x24201E), liveColor(0x12100F)])
        case "acoustic-guitar":
            // Official STAYREAL plush acoustic guitar (Image #1 & #2): warm golden honey-amber top,
            // rich chocolate-brown plush binding/neck/headstock, vibrant emerald-green embroidered irises!
            return LiveMojoPalette(top: liveColor(0xFFD23A), mid: liveColor(0xF49E0E), bottom: liveColor(0xC66E04),
                                   leaf: [liveColor(0x8E5D3E), liveColor(0x663E25), liveColor(0x3F2313)],
                                   blush: liveColor(0xFF8C52, 0.36),
                                   iris: [liveColor(0x16A64E), liveColor(0x066B2E)],
                                   stem: [liveColor(0x784B30), liveColor(0x52301B), liveColor(0x361C0E)])
        case "bass-bro":
            // Official STAYREAL plush bass guitar (Images #3-#5): deep rich ruby-crimson coral fleece,
            // jet-black velvet fretboard, vivid electric cobalt-blue embroidered left iris.
            return LiveMojoPalette(top: liveColor(0xCE1032), mid: liveColor(0xA40824), bottom: liveColor(0x6E0416),
                                   leaf: [liveColor(0x28262C), liveColor(0x17161A), liveColor(0x0B0A0E)],
                                   blush: liveColor(0xFF6B86, 0.38),
                                   iris: [liveColor(0x168BF6), liveColor(0x095BC4)])
        case "golden-shrimp":
            // Official STAYREAL plush Golden Shrimp (Images #6 & #7): rich golden-yellow coral fleece body,
            // coral-red heart tail fin (`leaf`), glossy jet-black embroidered irises.
            return LiveMojoPalette(top: liveColor(0xFFE03E), mid: liveColor(0xFFC416), bottom: liveColor(0xE29606),
                                   leaf: [liveColor(0xFA4C3A), liveColor(0xDE2618), liveColor(0xA4120A)],
                                   blush: liveColor(0xFF8832, 0.42),
                                   iris: [liveColor(0x1E1C1E), liveColor(0x0B0A0C)])
        case "pure-bunny":
            // Official STAYREAL Park Pure Bunny (ref_0_00.jpg): snowy cream plush white with soft cool-grey volume, denim overalls, rosy cheeks.
            return LiveMojoPalette(top: liveColor(0xFFFFFF), mid: liveColor(0xEFF2F7), bottom: liveColor(0xCBD4E2),
                                   leaf: [liveColor(0xFFFFFF), liveColor(0xEDF1F7), liveColor(0xC8D2E1)],
                                   blush: liveColor(0xF682A6, 0.85),
                                   iris: [liveColor(0x24201E), liveColor(0x12100F)])
        default:
            return LiveMojoPalette(top: liveColor(0xFF8822), mid: liveColor(0xE86209), bottom: liveColor(0xBA4203),
                                   leaf: [liveColor(0x88DA28), liveColor(0x4EA912), liveColor(0x2B6F08)],
                                   blush: liveColor(0xFF6B78, 0.56),
                                   iris: [liveColor(0x1D8DF2), liveColor(0x0857B8)], stubbornBrows: false)
        }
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

    /// Plump apple / peach ball contour with a gentle top dimple where the plush stem nestles in.
    private static func liveApplePath(topY: CGFloat, bottomY: CGFloat, w: CGFloat, lieS: CGFloat, dimple: CGFloat) -> CGPath {
        let h = bottomY - topY
        let cy = topY + h * (0.50 + lieS * 0.04)
        let hUp = cy - topY, hLo = bottomY - cy
        let wUp = w * (1.02 - lieS * 0.02), wLo = w * 0.96
        let n = 96
        var pts: [CGPoint] = []
        pts.reserveCapacity(n)
        for i in 0..<n {
            let th = CGFloat(i) / CGFloat(n) * .pi * 2.0
            let s = sin(th), c = cos(th)
            let rx = c >= 0 ? wUp : wLo
            let ry = c >= 0 ? hUp : hLo
            // Smooth top crown dimple centered at th = 0 (c ≈ +1)
            let dip = c > 0.35 ? pow((c - 0.35) / 0.65, 2.2) * dimple * (1.0 - lieS * 0.5) : 0.0
            // Very subtle bottom indentation on apples/peaches
            let botDip = c < -0.75 ? pow((-c - 0.75) / 0.25, 2.0) * 1.4 : 0.0
            let fuzz = 0.50 + 0.30 * sin(CGFloat(i) * 2.7 + 0.4) + 0.20 * cos(CGFloat(i) * 5.3)
            let bump = (i % 2 == 0) ? (0.16 + fuzz * 0.14) : -(0.05 + fuzz * 0.04)
            let px = s * (rx + bump)
            let py = cy - c * (ry + bump) + dip - botDip
            pts.append(CGPoint(x: px, y: py))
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

    /// Plump heart-tapered STAYREAL strawberry contour (full rounded berry shoulders tapering smoothly to a cute rounded tip).
    private static func liveStrawberryPath(topY: CGFloat, bottomY: CGFloat, w: CGFloat, lieS: CGFloat) -> CGPath {
        let h = bottomY - topY
        let cy = topY + h * (0.44 + lieS * 0.06)
        let hUp = cy - topY, hLo = bottomY - cy
        let n = 96
        var pts: [CGPoint] = []
        pts.reserveCapacity(n)
        for i in 0..<n {
            let th = CGFloat(i) / CGFloat(n) * .pi * 2.0
            let s = sin(th), c = cos(th)
            // Fuller upper shoulders (`c > 0`), tapering gracefully toward the rounded lower berry belly (`c < 0`)
            let taper: CGFloat = c >= 0 ? (1.03 - 0.06 * pow(c, 2.0)) : (1.03 - 0.24 * pow(-c, 1.35) * (1.0 - lieS * 0.45))
            let rx = w * taper
            let ry = c >= 0 ? hUp : hLo
            let fuzz = 0.50 + 0.30 * sin(CGFloat(i) * 2.7 + 0.4) + 0.20 * cos(CGFloat(i) * 5.3)
            let bump = (i % 2 == 0) ? (0.16 + fuzz * 0.14) : -(0.05 + fuzz * 0.04)
            pts.append(CGPoint(x: s * (rx + bump), y: cy - c * (ry + bump)))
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

    /// Official STAYREAL plush Watermelon Bro half-moon D-slice (Images #14-#16):
    /// straight-ish barely-arched plush top cut edge with rounded corners and a pure C2-smooth semicircular U-bottom!
    private static func liveWatermelonPath(topY: CGFloat, bottomY: CGFloat, w: CGFloat, lieS: CGFloat) -> CGPath {
        let h = bottomY - topY
        let topMidY = topY + h * (0.04 + lieS * 0.05)
        let cornerY = topMidY + h * 0.14
        let botY = bottomY
        let drop = botY - cornerY
        let p = CGMutablePath()
        // Smooth nearly-flat plush cut top edge (Images #14 & #16!)
        p.move(to: CGPoint(x: -w * 0.90, y: topMidY + 1.5))
        p.addQuadCurve(to: CGPoint(x: w * 0.90, y: topMidY + 1.5), control: CGPoint(x: 0, y: topMidY - 2.5))
        // Soft rounded upper-right plush corner -> pure C2-smooth semicircular U-belly
        p.addCurve(to: CGPoint(x: w, y: cornerY),
                   control1: CGPoint(x: w * 0.99, y: topMidY + 2.0),
                   control2: CGPoint(x: w * 1.01, y: cornerY - 4.0))
        p.addCurve(to: CGPoint(x: 0, y: botY),
                   control1: CGPoint(x: w * 0.99, y: cornerY + drop * 0.56),
                   control2: CGPoint(x: w * 0.55, y: botY))
        p.addCurve(to: CGPoint(x: -w, y: cornerY),
                   control1: CGPoint(x: -w * 0.55, y: botY),
                   control2: CGPoint(x: -w * 0.99, y: cornerY + drop * 0.56))
        p.addCurve(to: CGPoint(x: -w * 0.90, y: topMidY + 1.5),
                   control1: CGPoint(x: -w * 1.01, y: cornerY - 4.0),
                   control2: CGPoint(x: -w * 0.99, y: topMidY + 2.0))
        p.closeSubpath()
        return p
    }

    /// Official STAYREAL Watermelon Bro layered plush interior (Images #14-#16):
    /// subtle emerald outer rind edge -> fresh pastel-mint U-rim -> juicy coral-red watermelon flesh ->
    /// TWO big bright white satin-embroidered nervous sweat drops (`紧张兮兮`, ZERO black seeds!).
    private static func drawLiveWatermelonInterior(in ctx: CGContext, path: CGPath, topY: CGFloat, bottomY: CGFloat, w: CGFloat,
                                                   lieS: CGFloat, pal: LiveMojoPalette, surfOffset: CGPoint,
                                                   surfScaleX: CGFloat, surfScaleY: CGFloat) {
        let h = bottomY - topY
        ctx.saveGState()
        ctx.addPath(path)
        ctx.clip()

        // 1. Subtle deep emerald back-rind rim peeking around the outermost U-curve (Images #14 & #15!)
        let backRindPal = LiveMojoPalette(top: liveColor(0x38A852), mid: liveColor(0x238238), bottom: liveColor(0x145B24),
                                          leaf: pal.leaf, blush: pal.blush, iris: pal.iris)
        liveVelvet(in: ctx, path: path, pal: backRindPal, shadow: false,
                   surfaceOffset: surfOffset, surfaceScaleX: surfScaleX, surfaceScaleY: surfScaleY)

        // 2. Fresh pastel-mint front plush U-band inset ~3px from outer emerald edge (flush along top edge!)
        let mintPath = liveWatermelonPath(topY: topY - 2.0, bottomY: bottomY - 2.8, w: w - 2.6, lieS: lieS)
        let mintPal = LiveMojoPalette(top: pal.leaf[0], mid: pal.leaf[1], bottom: pal.leaf[2],
                                      leaf: pal.leaf, blush: pal.blush, iris: pal.iris)
        liveVelvet(in: ctx, path: mintPath, pal: mintPal, shadow: false,
                   surfaceOffset: surfOffset, surfaceScaleX: surfScaleX, surfaceScaleY: surfScaleY)

        // 3. Juicy coral-red plush watermelon flesh meeting the pastel-mint U-band cleanly!
        let fleshInset = max(11.0, w * 0.195)
        let fleshPath = liveWatermelonPath(topY: topY - 4.0, bottomY: bottomY - fleshInset, w: w - fleshInset * 0.94, lieS: lieS)
        liveVelvet(in: ctx, path: fleshPath, pal: pal, shadow: false,
                   surfaceOffset: surfOffset, surfaceScaleX: surfScaleX, surfaceScaleY: surfScaleY)

        // 4. TWO big bright white satin-embroidered nervous sweat teardrops (Images #14 & #16 — ZERO black seeds!)
        //    Right drop sits noticeably higher than left drop (exact STAYREAL asymmetry!).
        ctx.saveGState()
        ctx.addPath(fleshPath)
        ctx.clip()
        let drops: [(CGFloat, CGFloat, CGFloat, CGFloat)] = [
            (-w * 0.60, topY + h * 0.30, -0.06, 0.96),
            ( w * 0.60, topY + h * 0.21,  0.04, 1.06)
        ]
        for (dx, dy, rot, sc) in drops {
            ctx.saveGState()
            ctx.translateBy(x: dx + surfOffset.x * 0.60, y: dy + surfOffset.y * 0.50)
            ctx.rotate(by: rot)
            ctx.scaleBy(x: sc, y: sc)
            let drop = CGMutablePath()
            drop.move(to: CGPoint(x: 0.0, y: -8.5))
            drop.addCurve(to: CGPoint(x: 4.4, y: 4.5),
                          control1: CGPoint(x: 2.2, y: -4.0),
                          control2: CGPoint(x: 4.8, y: 0.5))
            drop.addCurve(to: CGPoint(x: 0.0, y: 8.2),
                          control1: CGPoint(x: 4.0, y: 7.4),
                          control2: CGPoint(x: 2.2, y: 8.2))
            drop.addCurve(to: CGPoint(x: -4.4, y: 4.5),
                          control1: CGPoint(x: -2.2, y: 8.2),
                          control2: CGPoint(x: -4.0, y: 7.4))
            drop.addCurve(to: CGPoint(x: 0.0, y: -8.5),
                          control1: CGPoint(x: -4.8, y: 0.5),
                          control2: CGPoint(x: -2.2, y: -4.0))
            drop.closeSubpath()
            ctx.setShadow(offset: CGSize(width: 0, height: 0.8), blur: 1.4, color: liveColor(0x6E060C, 0.28))
            ctx.setFillColor(liveColor(0xF8FAFC))
            ctx.addPath(drop); ctx.fillPath()
            ctx.setShadow(offset: .zero, blur: 0, color: nil)
            ctx.setStrokeColor(liveColor(0xD2DAE4, 0.85))
            ctx.setLineWidth(1.1)
            ctx.addPath(drop); ctx.strokePath()
            ctx.restoreGState()
        }
        ctx.restoreGState()
        ctx.restoreGState()
    }

    /// Subtle dark-berry embroidered strawberry seeds scattered around the berry cheeks (avoiding face center).
    private static func drawLiveStrawberrySeeds(in ctx: CGContext, path: CGPath, topY: CGFloat, bottomY: CGFloat, w: CGFloat,
                                                surfOffset: CGPoint) {
        let h = bottomY - topY
        let seeds: [(CGFloat, CGFloat, CGFloat)] = [
            (-w * 0.62, topY + h * 0.38, -0.18), (-w * 0.44, topY + h * 0.26, -0.10),
            (-w * 0.64, topY + h * 0.62, -0.24), (-w * 0.30, topY + h * 0.80, -0.12),
            (w * 0.62, topY + h * 0.38, 0.18), (w * 0.44, topY + h * 0.26, 0.10),
            (w * 0.64, topY + h * 0.62, 0.24), (w * 0.30, topY + h * 0.80, 0.12),
            (0.0, topY + h * 0.86, 0.0)
        ]
        ctx.saveGState()
        ctx.addPath(path)
        ctx.clip()
        ctx.setFillColor(liveColor(0x76061C, 0.72))
        for (sx, sy, rot) in seeds {
            ctx.saveGState()
            ctx.translateBy(x: sx + surfOffset.x * 0.65, y: sy + surfOffset.y * 0.55)
            ctx.rotate(by: rot)
            ctx.fillEllipse(in: CGRect(x: -1.6, y: -2.9, width: 3.2, height: 5.8))
            ctx.restoreGState()
        }
        ctx.restoreGState()
    }

    /// Official STAYREAL plush Banana Bro silhouette (Images #11-#13): sleek steeply-curved upright J-crescent!
    /// Continuous organic C2 curve from the upright right neck all the way into the softly-rounded upward-left banana tail tip
    /// (zero separate protruding tip stub — the cocoa-taupe plush tip is painted seamlessly clipped inside this contour!).
    private static func liveBananaPath(topY: CGFloat, bottomY: CGFloat, w: CGFloat, lieS: CGFloat) -> CGPath {
        let h = bottomY - topY
        let tipApex = CGPoint(x: -w * 0.96, y: topY + h * (0.54 + lieS * 0.07))
        let tipUpperSeam = CGPoint(x: -w * 0.78, y: topY + h * (0.535 + lieS * 0.07))
        let neckLeft = CGPoint(x: w * 0.36, y: topY + h * (0.08 + lieS * 0.08))
        let neckRight = CGPoint(x: w * 0.72, y: topY + h * (0.08 + lieS * 0.08))
        let slimBot = bottomY - h * 0.065
        let leftBelly = CGPoint(x: -w * 0.74, y: topY + h * (0.76 + lieS * 0.04))
        let p = CGMutablePath()
        // Smooth rounded upward-left banana tip apex -> upper tip shoulder -> concave inner J-curve up to right neck
        p.move(to: tipApex)
        p.addCurve(to: tipUpperSeam,
                   control1: CGPoint(x: -w * 0.92, y: topY + h * (0.485 + lieS * 0.072)),
                   control2: CGPoint(x: -w * 0.85, y: topY + h * (0.505 + lieS * 0.071)))
        p.addCurve(to: CGPoint(x: w * 0.14, y: topY + h * (0.48 + lieS * 0.06)),
                   control1: CGPoint(x: -w * 0.56, y: topY + h * (0.625 + lieS * 0.062)),
                   control2: CGPoint(x: -w * 0.04, y: topY + h * (0.60 + lieS * 0.06)))
        p.addCurve(to: neckLeft,
                   control1: CGPoint(x: w * 0.28, y: topY + h * (0.37 + lieS * 0.06)),
                   control2: CGPoint(x: w * 0.36, y: topY + h * (0.22 + lieS * 0.07)))
        // Across the top-right yellow neck seam (covered snugly by the wide cocoa-taupe plush crown stalk!)
        p.addQuadCurve(to: neckRight,
                       control: CGPoint(x: w * 0.54, y: topY + h * (0.05 + lieS * 0.08)))
        // Plump tall convex right back sweeping seamlessly into a sleek circular banana bottom
        p.addCurve(to: CGPoint(x: w * 0.74, y: topY + h * (0.50 + lieS * 0.04)),
                   control1: CGPoint(x: w * 0.84, y: topY + h * (0.24 + lieS * 0.06)),
                   control2: CGPoint(x: w * 0.84, y: topY + h * (0.37 + lieS * 0.05)))
        p.addCurve(to: CGPoint(x: -w * 0.04, y: slimBot),
                   control1: CGPoint(x: w * 0.62, y: topY + h * 0.79),
                   control2: CGPoint(x: w * 0.34, y: slimBot + 1.0))
        // Smooth organic lower-left belly tapering continuously up-left right back into tipApex!
        p.addCurve(to: leftBelly,
                   control1: CGPoint(x: -w * 0.36, y: slimBot - 0.5),
                   control2: CGPoint(x: -w * 0.58, y: topY + h * (0.87 + lieS * 0.02)))
        p.addCurve(to: tipApex,
                   control1: CGPoint(x: -w * 0.87, y: topY + h * (0.68 + lieS * 0.05)),
                   control2: CGPoint(x: -w * 1.00, y: topY + h * (0.60 + lieS * 0.065)))
        p.closeSubpath()
        return p
    }

    /// Official STAYREAL Banana Bro embroidered surface details (Images #11 & #12):
    /// TWO crisp raised tangerine-orange satin-stitched peel ridge lines + seamlessly integrated cocoa-taupe plush tail tip!
    private static func drawLiveBananaDetails(in ctx: CGContext, path: CGPath, topY: CGFloat, bottomY: CGFloat,
                                              w: CGFloat, lieS: CGFloat, pal: LiveMojoPalette, surfOffset: CGPoint) {
        let h = bottomY - topY
        let ox = surfOffset.x * 0.42
        let oy = surfOffset.y * 0.34
        ctx.saveGState()
        ctx.addPath(path)
        ctx.clip()
        ctx.setLineCap(.round)

        // Helper for raised satin-stitched orange peel ridge line (subtle warm groove shadow + bright tangerine thread)
        let drawRidge: (CGPath) -> Void = { rp in
            ctx.saveGState()
            ctx.translateBy(x: 0.4, y: 1.0)
            ctx.setStrokeColor(liveColor(0xA84A04, 0.38))
            ctx.setLineWidth(3.1)
            ctx.addPath(rp); ctx.strokePath()
            ctx.restoreGState()
            ctx.setStrokeColor(liveColor(0xEA7812, 0.96))
            ctx.setLineWidth(2.2)
            ctx.addPath(rp); ctx.strokePath()
        }

        // Ridge 1: long sweeping lower belly orange peel line from cocoa tail seam across bottom to under right face
        let lowerRidge = CGMutablePath()
        lowerRidge.move(to: CGPoint(x: -w * 0.74 + ox, y: topY + h * (0.68 + lieS * 0.04) + oy))
        lowerRidge.addCurve(to: CGPoint(x: w * 0.28 + ox, y: topY + h * 0.78 + oy),
                            control1: CGPoint(x: -w * 0.48 + ox, y: bottomY - h * 0.145 + oy),
                            control2: CGPoint(x: -w * 0.04 + ox, y: bottomY - h * 0.115 + oy))
        drawRidge(lowerRidge)

        // Ridge 2: upper-right neck peel ridge line sweeping along the upright right back edge
        let upperRidge = CGMutablePath()
        upperRidge.move(to: CGPoint(x: w * 0.56 + ox, y: topY + h * 0.16 + oy))
        upperRidge.addCurve(to: CGPoint(x: w * 0.64 + ox, y: topY + h * 0.48 + oy),
                            control1: CGPoint(x: w * 0.68 + ox, y: topY + h * 0.28 + oy),
                            control2: CGPoint(x: w * 0.70 + ox, y: topY + h * 0.39 + oy))
        drawRidge(upperRidge)

        // Seamlessly integrated cocoa-taupe plush tail tip (clipped strictly inside the organic tapered banana contour!)
        let seamTop = CGPoint(x: -w * 0.75, y: topY + h * (0.46 + lieS * 0.07))
        let seamMid = CGPoint(x: -w * 0.79, y: topY + h * (0.59 + lieS * 0.06))
        let seamBot = CGPoint(x: -w * 0.87, y: topY + h * (0.74 + lieS * 0.05))
        let tipCap = CGMutablePath()
        tipCap.move(to: seamTop)
        tipCap.addQuadCurve(to: seamBot, control: seamMid)
        tipCap.addLine(to: CGPoint(x: -w * 1.15, y: topY + h * 0.82))
        tipCap.addLine(to: CGPoint(x: -w * 1.15, y: topY + h * 0.38))
        tipCap.closeSubpath()

        ctx.saveGState()
        ctx.addPath(tipCap)
        ctx.clip()
        let tipRect = CGRect(x: -w * 1.04, y: topY + h * (0.46 + lieS * 0.06), width: w * 0.30, height: h * 0.28)
        if let tg = CGGradient(colorsSpace: rgbColorSpace, colors: pal.stem as CFArray, locations: [0.0, 0.52, 1.0]) {
            ctx.drawLinearGradient(tg,
                                   start: CGPoint(x: tipRect.minX + tipRect.width * 0.20, y: tipRect.minY),
                                   end: CGPoint(x: tipRect.maxX, y: tipRect.maxY),
                                   options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
        }
        drawPlushGrainOverlay(in: ctx, rect: tipRect, offset: surfOffset, alpha: 0.86)
        ctx.restoreGState()

        // Soft sewn plush seam line between yellow banana body and cocoa-taupe tail tip
        let seamPath = CGMutablePath()
        seamPath.move(to: seamTop)
        seamPath.addQuadCurve(to: seamBot, control: seamMid)
        ctx.setStrokeColor(liveColor(0x4A3626, 0.42))
        ctx.setLineWidth(1.5)
        ctx.addPath(seamPath)
        ctx.strokePath()

        ctx.restoreGState()
    }

    /// Twin snuggled round plush cherries (`mojo_01.jpg` / `mojo_09.jpg`) returned as left & right spheres + union path.
    private static func liveCherryTwinPaths(topY: CGFloat, bottomY: CGFloat, w: CGFloat, lieS: CGFloat) -> (left: CGPath, right: CGPath) {
        let h = bottomY - topY
        let ry = min(h * 0.46, 33.0 * (1.0 - lieS * 0.16))
        let rx = w * 0.54
        let cy = bottomY - ry
        let sep = rx * 0.87
        let lp = liveBallPath(topY: cy - ry, bottomY: cy + ry, w: rx, lieS: lieS * 0.5)
        var tL = CGAffineTransform(translationX: -sep, y: 0)
        var tR = CGAffineTransform(translationX: sep, y: 0)
        return (lp.copy(using: &tL) ?? lp, lp.copy(using: &tR) ?? lp)
    }

    /// Plump velvety tapered STAYREAL little chili pepper (`mojo_12.jpg`).
    private static func liveChiliPath(topY: CGFloat, bottomY: CGFloat, w: CGFloat, lieS: CGFloat) -> CGPath {
        let h = bottomY - topY
        let cy = topY + h * (0.44 + lieS * 0.06)
        let hUp = cy - topY, hLo = bottomY - cy
        let n = 96
        var pts: [CGPoint] = []
        pts.reserveCapacity(n)
        for i in 0..<n {
            let th = CGFloat(i) / CGFloat(n) * .pi * 2.0
            let s = sin(th), c = cos(th)
            let taper: CGFloat = c >= 0 ? (0.98 - 0.04 * c) : (0.98 - 0.26 * pow(-c, 1.25) * (1.0 - lieS * 0.45))
            // Subtle organic chili curve leaning playfully slightly right at the tip
            let curveX: CGFloat = c < 0 ? pow(-c, 1.6) * 4.5 * (1.0 - lieS * 0.7) : 0.0
            let rx = w * taper, ry = c >= 0 ? hUp : hLo
            let fuzz = 0.50 + 0.30 * sin(CGFloat(i) * 2.7 + 0.4) + 0.20 * cos(CGFloat(i) * 5.3)
            let bump = (i % 2 == 0) ? (0.16 + fuzz * 0.14) : -(0.05 + fuzz * 0.04)
            pts.append(CGPoint(x: s * (rx + bump) + curveX, y: cy - c * (ry + bump)))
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

    /// Official STAYREAL plush acoustic guitar figure-8 body (Image #1 & #2):
    /// narrower plump upper bout, soft pinched waist, generous round lower bout cradling the keyboard!
    private static func liveAcousticGuitarPath(topY: CGFloat, bottomY: CGFloat, w: CGFloat, lieS: CGFloat) -> CGPath {
        let h = bottomY - topY
        let neckY = topY + h * (0.04 + lieS * 0.05)
        let upperY = topY + h * 0.24
        let waistY = topY + h * 0.44
        let lowerY = topY + h * 0.72
        let upperW = w * 0.82
        let waistW = w * 0.72
        let lowerW = w * 1.00
        let p = CGMutablePath()
        p.move(to: CGPoint(x: -13.0, y: neckY))
        p.addLine(to: CGPoint(x: 13.0, y: neckY))
        p.addCurve(to: CGPoint(x: upperW, y: upperY),
                   control1: CGPoint(x: upperW * 0.62, y: neckY),
                   control2: CGPoint(x: upperW, y: neckY + h * 0.06))
        p.addCurve(to: CGPoint(x: waistW, y: waistY),
                   control1: CGPoint(x: upperW, y: upperY + h * 0.10),
                   control2: CGPoint(x: waistW, y: waistY - h * 0.08))
        p.addCurve(to: CGPoint(x: lowerW, y: lowerY),
                   control1: CGPoint(x: waistW, y: waistY + h * 0.09),
                   control2: CGPoint(x: lowerW, y: lowerY - h * 0.16))
        p.addCurve(to: CGPoint(x: 0.0, y: bottomY),
                   control1: CGPoint(x: lowerW, y: bottomY - h * 0.05),
                   control2: CGPoint(x: lowerW * 0.56, y: bottomY))
        p.addCurve(to: CGPoint(x: -lowerW, y: lowerY),
                   control1: CGPoint(x: -lowerW * 0.56, y: bottomY),
                   control2: CGPoint(x: -lowerW, y: bottomY - h * 0.05))
        p.addCurve(to: CGPoint(x: -waistW, y: waistY),
                   control1: CGPoint(x: -lowerW, y: lowerY - h * 0.16),
                   control2: CGPoint(x: -waistW, y: waistY + h * 0.09))
        p.addCurve(to: CGPoint(x: -upperW, y: upperY),
                   control1: CGPoint(x: -waistW, y: waistY - h * 0.08),
                   control2: CGPoint(x: -upperW, y: upperY + h * 0.10))
        p.addCurve(to: CGPoint(x: -13.0, y: neckY),
                   control1: CGPoint(x: -upperW, y: neckY + h * 0.06),
                   control2: CGPoint(x: -upperW * 0.62, y: neckY))
        p.closeSubpath()
        return p
    }

    /// Layered 1:1 STAYREAL acoustic guitar body: chocolate-brown plush outer binding sidewall + warm honey-amber velvet top +
    /// circular chocolate soundhole w/ rosette ring + 3 tortoiseshell splash patches + fretboard continuation & 4 white strings +
    /// embroidered chocolate-brown acoustic bridge w/ 3 white bridge pins (Image #1 & #2)!
    private static func drawLiveAcousticGuitarBody(in ctx: CGContext, path: CGPath, topY: CGFloat, bottomY: CGFloat, w: CGFloat,
                                                   lieS: CGFloat, pal: LiveMojoPalette, surfOffset: CGPoint,
                                                   surfScaleX: CGFloat, surfScaleY: CGFloat) {
        let h = bottomY - topY
        let brownPal = LiveMojoPalette(top: pal.leaf[0], mid: pal.leaf[1], bottom: pal.leaf[2],
                                       leaf: pal.leaf, blush: pal.blush, iris: pal.iris)
        ctx.saveGState()
        ctx.addPath(path)
        ctx.clip()

        // 1. Thick fuzzy chocolate-brown plush binding sidewall wrapping the entire acoustic guitar contour!
        liveVelvet(in: ctx, path: path, pal: brownPal, shadow: false,
                   surfaceOffset: surfOffset, surfaceScaleX: surfScaleX, surfaceScaleY: surfScaleY)

        // 2. Inset warm golden-amber plush guitar top face (leaving a crisp ~4.2px plush brown binding rim all around!)
        let inset: CGFloat = 4.2
        let innerTop = liveAcousticGuitarPath(topY: topY + inset * 0.9, bottomY: bottomY - inset, w: w - inset * 0.95, lieS: lieS)
        liveVelvet(in: ctx, path: innerTop, pal: pal, shadow: false,
                   surfaceOffset: surfOffset, surfaceScaleX: surfScaleX, surfaceScaleY: surfScaleY)

        // 3. All front guitar embroidery details clipped cleanly inside the golden-amber top face (3D tracked!)
        ctx.saveGState()
        ctx.addPath(innerTop)
        ctx.clip()

        let ox = surfOffset.x * 0.52, oy = surfOffset.y * 0.45
        let shCX = ox
        let shCY = topY + h * 0.25 + oy
        let shR: CGFloat = 15.2

        // 3a. Circular chocolate-brown plush soundhole + satin embroidered dark border + subtle rosette ring
        let shRect = CGRect(x: shCX - shR, y: shCY - shR, width: shR * 2, height: shR * 2)
        let shPath = CGPath(ellipseIn: shRect, transform: nil)
        let shPal = LiveMojoPalette(top: liveColor(0x70462B), mid: liveColor(0x56341E), bottom: liveColor(0x3B2111),
                                    leaf: pal.leaf, blush: pal.blush, iris: pal.iris)
        liveVelvet(in: ctx, path: shPath, pal: shPal, shadow: false, surfaceOffset: surfOffset)
        ctx.setStrokeColor(liveColor(0x3E2312, 0.92))
        ctx.setLineWidth(2.2)
        ctx.strokeEllipse(in: shRect)
        ctx.setStrokeColor(liveColor(0xD8A86C, 0.55))
        ctx.setLineWidth(0.9)
        ctx.strokeEllipse(in: shRect.insetBy(dx: 2.2, dy: 2.2))

        // 3b. Asymmetric dark tortoiseshell pickguard splashes on the RIGHT of the soundhole (exact 3-spot motif in Image #1 & #2!)
        let pickCol = liveColor(0x472615)
        let pickRim = liveColor(0x2E160A, 0.85)
        let pg1 = CGMutablePath()
        pg1.move(to: CGPoint(x: shCX + 18.0, y: shCY - 11.5))
        pg1.addCurve(to: CGPoint(x: shCX + 26.0, y: shCY + 1.5),
                     control1: CGPoint(x: shCX + 25.0, y: shCY - 8.5),
                     control2: CGPoint(x: shCX + 28.5, y: shCY - 2.5))
        pg1.addCurve(to: CGPoint(x: shCX + 16.0, y: shCY + 2.0),
                     control1: CGPoint(x: shCX + 23.0, y: shCY + 5.2),
                     control2: CGPoint(x: shCX + 17.5, y: shCY + 4.5))
        pg1.addCurve(to: CGPoint(x: shCX + 18.0, y: shCY - 11.5),
                     control1: CGPoint(x: shCX + 19.0, y: shCY - 2.5),
                     control2: CGPoint(x: shCX + 19.0, y: shCY - 7.5))
        pg1.closeSubpath()
        ctx.setFillColor(pickCol); ctx.addPath(pg1); ctx.fillPath()
        ctx.setStrokeColor(pickRim); ctx.setLineWidth(0.9); ctx.addPath(pg1); ctx.strokePath()

        let pg2 = CGMutablePath()
        pg2.move(to: CGPoint(x: shCX + 15.8, y: shCY + 5.0))
        pg2.addCurve(to: CGPoint(x: shCX + 12.6, y: shCY + 13.0), control1: CGPoint(x: shCX + 18.6, y: shCY + 8.0), control2: CGPoint(x: shCX + 16.8, y: shCY + 14.0))
        pg2.addCurve(to: CGPoint(x: shCX + 15.8, y: shCY + 5.0), control1: CGPoint(x: shCX + 10.2, y: shCY + 12.0), control2: CGPoint(x: shCX + 12.4, y: shCY + 7.0))
        pg2.closeSubpath()
        ctx.setFillColor(pickCol); ctx.addPath(pg2); ctx.fillPath()

        let pg3 = CGMutablePath()
        pg3.move(to: CGPoint(x: shCX + 22.4, y: shCY + 5.5))
        pg3.addCurve(to: CGPoint(x: shCX + 23.4, y: shCY + 17.5), control1: CGPoint(x: shCX + 26.4, y: shCY + 9.0), control2: CGPoint(x: shCX + 26.0, y: shCY + 16.0))
        pg3.addCurve(to: CGPoint(x: shCX + 22.4, y: shCY + 5.5), control1: CGPoint(x: shCX + 20.0, y: shCY + 18.2), control2: CGPoint(x: shCX + 19.4, y: shCY + 10.0))
        pg3.closeSubpath()
        ctx.setFillColor(pickCol); ctx.addPath(pg3); ctx.fillPath()

        // 3c. Fretboard strip descending from neck joint cleanly into center of soundhole + 4 white embroidered strings
        let fbRect = CGRect(x: shCX - 9.0, y: topY - 4.0, width: 18.0, height: (shCY - topY) + 5.0)
        let fbPath = CGPath(roundedRect: fbRect, cornerWidth: 2.0, cornerHeight: 2.0, transform: nil)
        liveVelvet(in: ctx, path: fbPath, pal: brownPal, shadow: false, surfaceOffset: surfOffset)
        ctx.setStrokeColor(liveColor(0x422514, 0.85))
        ctx.setLineWidth(1.2)
        ctx.addPath(fbPath); ctx.strokePath()
        ctx.setStrokeColor(NSColor.white.withAlphaComponent(0.86).cgColor)
        ctx.setLineWidth(1.1)
        ctx.move(to: CGPoint(x: shCX - 8.5, y: shCY - 7.5))
        ctx.addLine(to: CGPoint(x: shCX + 8.5, y: shCY - 7.5))
        ctx.strokePath()
        ctx.setStrokeColor(NSColor.white.withAlphaComponent(0.92).cgColor)
        ctx.setLineWidth(1.15)
        for k in 0..<4 {
            let sx = shCX + (CGFloat(k) - 1.5) * 4.1
            ctx.move(to: CGPoint(x: sx, y: topY - 4.0))
            ctx.addLine(to: CGPoint(x: sx, y: shCY + shR - 1.2))
            ctx.strokePath()
        }

        // 3d. Embroidered chocolate-brown acoustic guitar bridge below the mouth (curved smiling bar + dark saddle + 3 white pins!)
        let brY = bottomY - h * 0.135 + oy * 0.65
        let brPath = CGMutablePath()
        brPath.move(to: CGPoint(x: shCX - 22.0, y: brY - 4.2))
        brPath.addQuadCurve(to: CGPoint(x: shCX + 22.0, y: brY - 4.2), control: CGPoint(x: shCX, y: brY - 1.2))
        brPath.addCurve(to: CGPoint(x: shCX + 18.5, y: brY + 5.2), control1: CGPoint(x: shCX + 22.8, y: brY + 0.5), control2: CGPoint(x: shCX + 21.0, y: brY + 3.8))
        brPath.addQuadCurve(to: CGPoint(x: shCX - 18.5, y: brY + 5.2), control: CGPoint(x: shCX, y: brY + 11.6))
        brPath.addCurve(to: CGPoint(x: shCX - 22.0, y: brY - 4.2), control1: CGPoint(x: shCX - 21.0, y: brY + 3.8), control2: CGPoint(x: shCX - 22.8, y: brY + 0.5))
        brPath.closeSubpath()
        ctx.setFillColor(liveColor(0x8E5D3E))
        ctx.addPath(brPath); ctx.fillPath()
        ctx.setStrokeColor(liveColor(0x462614))
        ctx.setLineWidth(2.0)
        ctx.setLineJoin(.round)
        ctx.addPath(brPath); ctx.strokePath()
        ctx.setFillColor(liveColor(0x3D2111))
        let saddle = CGPath(roundedRect: CGRect(x: shCX - 11.0, y: brY + 1.2, width: 22.0, height: 3.4), cornerWidth: 1.5, cornerHeight: 1.5, transform: nil)
        ctx.addPath(saddle); ctx.fillPath()
        ctx.setStrokeColor(NSColor.white.withAlphaComponent(0.95).cgColor)
        ctx.setLineWidth(1.6)
        ctx.setLineCap(.round)
        for k in -1...1 {
            let px = shCX + CGFloat(k) * 5.6
            ctx.move(to: CGPoint(x: px, y: brY - 4.0))
            ctx.addLine(to: CGPoint(x: px, y: brY + 0.2))
            ctx.strokePath()
        }

        ctx.restoreGState()
        ctx.restoreGState()
    }

    /// Soft cotton-stuffed plush apple cushion silhouette (STAYREAL Images #8-#10):
    /// chubby wider-than-tall plush doll shape with ONLY a gentle ~3px fabric tuck under the stem (NOT a deep real-fruit cleft!).
    private static func liveRealApplePath(topY: CGFloat, bottomY: CGFloat, w: CGFloat, lieS: CGFloat) -> CGPath {
        let h = bottomY - topY
        let dimpleY = topY + h * (0.034 - lieS * 0.012)
        let cheekY = topY + h * (0.48 + lieS * 0.04)
        let p = CGMutablePath()
        // Gentle plush fabric tuck at top-center where the stem is sewn in
        p.move(to: CGPoint(x: 0.0, y: dimpleY))
        // Soft pillowy upper-right shoulder curving smoothly into chubby plush cheek
        p.addCurve(to: CGPoint(x: w * 0.44, y: topY),
                   control1: CGPoint(x: w * 0.15, y: dimpleY),
                   control2: CGPoint(x: w * 0.28, y: topY))
        p.addCurve(to: CGPoint(x: w * 1.01, y: cheekY),
                   control1: CGPoint(x: w * 0.78, y: topY),
                   control2: CGPoint(x: w * 1.02, y: topY + h * 0.22))
        // Plump cotton-stuffed rounded bottom
        p.addCurve(to: CGPoint(x: 0.0, y: bottomY),
                   control1: CGPoint(x: w * 1.00, y: topY + h * 0.78),
                   control2: CGPoint(x: w * 0.56, y: bottomY + 1.0))
        // Mirror left lower belly -> chubby left plush cheek
        p.addCurve(to: CGPoint(x: -w * 1.01, y: cheekY),
                   control1: CGPoint(x: -w * 0.56, y: bottomY + 1.0),
                   control2: CGPoint(x: -w * 1.00, y: topY + h * 0.78))
        // Soft pillowy upper-left shoulder back into the gentle plush stem tuck
        p.addCurve(to: CGPoint(x: -w * 0.44, y: topY),
                   control1: CGPoint(x: -w * 1.02, y: topY + h * 0.22),
                   control2: CGPoint(x: -w * 0.78, y: topY))
        p.addCurve(to: CGPoint(x: 0.0, y: dimpleY),
                   control1: CGPoint(x: -w * 0.28, y: topY),
                   control2: CGPoint(x: -w * 0.15, y: dimpleY))
        p.closeSubpath()
        return p
    }

    /// Official STAYREAL plush electric bass guitar body (Images #3-#5): tall plump left P-Bass horn,
    /// shorter rounded right cutaway horn, soft ergonomic waist, and chunky rounded lower bout!
    private static func liveBassBodyPath(topY: CGFloat, bottomY: CGFloat, w: CGFloat, lieS: CGFloat) -> CGPath {
        let h = bottomY - topY
        let neckY = topY + h * (0.21 + lieS * 0.05)
        let waistY = topY + h * 0.48
        let boutY = topY + h * 0.74
        let p = CGMutablePath()
        // Neck pocket sits slightly right-of-center to seat the right-tilted black fretboard cleanly
        p.move(to: CGPoint(x: -7.5, y: neckY))
        p.addLine(to: CGPoint(x: 14.5, y: neckY + 2.0))
        // Right cutaway horn (shorter, lower rounded P-Bass horn like Image #3!)
        p.addCurve(to: CGPoint(x: w * 0.84, y: topY + h * 0.19),
                   control1: CGPoint(x: 24.0, y: neckY + 3.0),
                   control2: CGPoint(x: w * 0.62, y: topY + h * 0.12))
        p.addCurve(to: CGPoint(x: w * 0.74, y: waistY),
                   control1: CGPoint(x: w * 1.04, y: topY + h * 0.27),
                   control2: CGPoint(x: w * 0.84, y: topY + h * 0.39))
        // Right waist swelling out into plump rounded lower bout
        p.addCurve(to: CGPoint(x: w * 0.98, y: boutY),
                   control1: CGPoint(x: w * 0.70, y: waistY + h * 0.10),
                   control2: CGPoint(x: w * 1.02, y: waistY + h * 0.14))
        // Plush flat-cushioned rounded bottom
        p.addCurve(to: CGPoint(x: 0.0, y: bottomY),
                   control1: CGPoint(x: w * 0.96, y: bottomY - h * 0.03),
                   control2: CGPoint(x: w * 0.46, y: bottomY + 1.0))
        p.addCurve(to: CGPoint(x: -w * 1.02, y: boutY),
                   control1: CGPoint(x: -w * 0.46, y: bottomY + 1.0),
                   control2: CGPoint(x: -w * 1.00, y: bottomY - h * 0.03))
        // Left lower bout curving smoothly up through soft left waist
        p.addCurve(to: CGPoint(x: -w * 0.78, y: waistY),
                   control1: CGPoint(x: -w * 1.04, y: waistY + h * 0.14),
                   control2: CGPoint(x: -w * 0.78, y: waistY + h * 0.08))
        // Tall chubby upright left P-Bass horn (noticeably taller than right horn, just like Image #3!)
        p.addCurve(to: CGPoint(x: -w * 0.62, y: topY - h * 0.01),
                   control1: CGPoint(x: -w * 0.94, y: topY + h * 0.30),
                   control2: CGPoint(x: -w * 0.96, y: topY + h * 0.04))
        p.addCurve(to: CGPoint(x: -7.5, y: neckY),
                   control1: CGPoint(x: -w * 0.30, y: topY - h * 0.05),
                   control2: CGPoint(x: -16.0, y: neckY + 2.0))
        p.closeSubpath()
        return p
    }

    /// Official STAYREAL raised satin-stitched Fender P-Bass pickguard + black 3-pole pickup + silver bridge bar (Images #3-#5).
    private static func drawLiveBassDetails(in ctx: CGContext, path: CGPath, topY: CGFloat, bottomY: CGFloat, w: CGFloat, surfOffset: CGPoint) {
        let h = bottomY - topY
        let ox = surfOffset.x * 0.45
        let oy = surfOffset.y * 0.38
        ctx.saveGState()
        ctx.addPath(path)
        ctx.clip()

        // 1. Sculpted raised cherry-crimson P-Bass pickguard wrapping around right horn, waist, teardrop lower-right lobe,
        //    and sweeping cleanly ABOVE the black pickup (exact silhouette from STAYREAL Images #3, #4, #5!)
        let pg = CGMutablePath()
        pg.move(to: CGPoint(x: -w * 0.34 + ox, y: topY + h * 0.24 + oy))
        // Under neck pocket over to right upper horn tip
        pg.addCurve(to: CGPoint(x: w * 0.74 + ox, y: topY + h * 0.25 + oy),
                    control1: CGPoint(x: 4.0 + ox, y: topY + h * 0.30 + oy),
                    control2: CGPoint(x: w * 0.56 + ox, y: topY + h * 0.18 + oy))
        // Hug right waist inward then flare into iconic lower-right teardrop control tail
        pg.addCurve(to: CGPoint(x: w * 0.62 + ox, y: topY + h * 0.52 + oy),
                    control1: CGPoint(x: w * 0.86 + ox, y: topY + h * 0.32 + oy),
                    control2: CGPoint(x: w * 0.62 + ox, y: topY + h * 0.42 + oy))
        pg.addCurve(to: CGPoint(x: w * 0.74 + ox, y: topY + h * 0.72 + oy),
                    control1: CGPoint(x: w * 0.64 + ox, y: topY + h * 0.59 + oy),
                    control2: CGPoint(x: w * 0.84 + ox, y: topY + h * 0.65 + oy))
        // Swoop gently across the lower center RIGHT ABOVE the black pickup
        pg.addCurve(to: CGPoint(x: w * 0.36 + ox, y: topY + h * 0.69 + oy),
                    control1: CGPoint(x: w * 0.64 + ox, y: topY + h * 0.80 + oy),
                    control2: CGPoint(x: w * 0.48 + ox, y: topY + h * 0.75 + oy))
        pg.addCurve(to: CGPoint(x: -w * 0.52 + ox, y: topY + h * 0.66 + oy),
                    control1: CGPoint(x: w * 0.10 + ox, y: topY + h * 0.64 + oy),
                    control2: CGPoint(x: -w * 0.28 + ox, y: topY + h * 0.67 + oy))
        // Curve up along the left side hugging outside the cobalt-blue eye back to left horn shoulder
        pg.addCurve(to: CGPoint(x: -w * 0.64 + ox, y: topY + h * 0.45 + oy),
                    control1: CGPoint(x: -w * 0.72 + ox, y: topY + h * 0.64 + oy),
                    control2: CGPoint(x: -w * 0.72 + ox, y: topY + h * 0.54 + oy))
        pg.addCurve(to: CGPoint(x: -w * 0.34 + ox, y: topY + h * 0.24 + oy),
                    control1: CGPoint(x: -w * 0.58 + ox, y: topY + h * 0.34 + oy),
                    control2: CGPoint(x: -w * 0.52 + ox, y: topY + h * 0.22 + oy))
        pg.closeSubpath()

        // Brighter cherry-magenta raised satin pickguard fill + plush grain + glossy satin-stitch rim!
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: 1.4), blur: 2.6, color: liveColor(0x46020E, 0.52))
        let pgPal = LiveMojoPalette(top: liveColor(0xE21644), mid: liveColor(0xC20E36), bottom: liveColor(0x980828),
                                    leaf: [], blush: liveColor(0x000000, 0), iris: [])
        liveVelvet(in: ctx, path: pg, pal: pgPal, shadow: false, surfaceOffset: surfOffset)
        ctx.restoreGState()
        // Outer recessed seam + thick shiny cherry-rose satin embroidery border (Image #4 & #5 close-up!)
        ctx.setLineJoin(.round)
        ctx.setStrokeColor(liveColor(0x74041C, 0.62))
        ctx.setLineWidth(3.0)
        ctx.addPath(pg); ctx.strokePath()
        ctx.setStrokeColor(liveColor(0xEE3C68, 0.90))
        ctx.setLineWidth(1.6)
        ctx.addPath(pg); ctx.strokePath()

        // 2. Chunky jet-black embroidered rectangular pickup bar w/ 3 crisp vertical white pole bars (Images #3 & #5!)
        let bx = surfOffset.x * 0.52 - 1.0
        let by = bottomY - h * 0.205 + surfOffset.y * 0.38
        let pickupRect = CGRect(x: bx - 17.5, y: by - 5.5, width: 35.0, height: 11.2)
        let pickupPath = CGPath(roundedRect: pickupRect, cornerWidth: 4.8, cornerHeight: 4.8, transform: nil)
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: 1.0), blur: 1.8, color: NSColor.black.withAlphaComponent(0.30).cgColor)
        ctx.setFillColor(liveColor(0x161418))
        ctx.addPath(pickupPath); ctx.fillPath()
        ctx.restoreGState()
        // 3 bold vertical white embroidered pole stripes slicing across the black pickup
        ctx.saveGState()
        ctx.addPath(pickupPath); ctx.clip()
        ctx.setStrokeColor(NSColor.white.withAlphaComponent(0.95).cgColor)
        ctx.setLineWidth(2.4)
        ctx.setLineCap(.butt)
        for k in [-1, 0, 1] {
            let sx = bx + CGFloat(k) * 7.8
            ctx.move(to: CGPoint(x: sx, y: by - 6.2))
            ctx.addLine(to: CGPoint(x: sx, y: by + 6.2))
            ctx.strokePath()
        }
        ctx.restoreGState()

        // 3. Sleek metallic-silver horizontal embroidered bridge bar directly below pickup
        let barRect = CGRect(x: bx - 14.5, y: by + 8.6, width: 29.0, height: 3.4)
        let barPath = CGPath(roundedRect: barRect, cornerWidth: 1.7, cornerHeight: 1.7, transform: nil)
        ctx.setFillColor(liveColor(0xC6CCD6))
        ctx.addPath(barPath); ctx.fillPath()
        ctx.setStrokeColor(liveColor(0x4C4A52, 0.75))
        ctx.setLineWidth(0.85)
        ctx.addPath(barPath); ctx.strokePath()
        ctx.restoreGState()
    }

    /// Computes Golden Shrimp's smooth continuous tail uncoil state (`0 = curled C-shrimp`, `1 = fluidly uncoiled prawn tail slapping keys!`).
    /// Golden Shrimp keeps its iconic curled C-shape plush silhouette at all times and types with slender shrimp arms!
    static func goldenShrimpTailUncoil(physics: CatPhysics, w: CGFloat, topY: CGFloat, bottomY: CGFloat)
        -> (u: CGFloat, tipCenter: CGPoint, tipAngle: CGFloat, innerTip: CGPoint, outerTip: CGPoint) {
        let h = bottomY - topY
        // Slim, progressively tapered shrimp tail neck entering the coral-red heart fin (natural prawn taper!)
        let rIn = CGPoint(x: w * 0.36, y: topY + h * 0.30)
        let rOut = CGPoint(x: w * 0.64, y: topY + h * 0.24)
        let rCenter = CGPoint(x: (rIn.x + rOut.x) * 0.5, y: (rIn.y + rOut.y) * 0.5)
        let rAngle: CGFloat = -1.78 // pointing up-slightly-left into the flaring heart tail fin
        return (0, rCenter, rAngle, rIn, rOut)
    }

    /// Official STAYREAL plush Golden Shrimp body (Images #6 & #7):
    /// Plump upright left head -> cozy curved belly -> progressively SLIMMER tapered right tail entering the red heart fin!
    private static func liveGoldenShrimpPath(topY: CGFloat, bottomY: CGFloat, w: CGFloat, lieS: CGFloat,
                                             uncoil u: CGFloat = 0,
                                             tipIn: CGPoint? = nil, tipOut: CGPoint? = nil) -> CGPath {
        let h = bottomY - topY
        func mix(_ a: CGPoint, _ b: CGPoint, _ t: CGFloat) -> CGPoint {
            CGPoint(x: a.x + (b.x - a.x) * t, y: a.y + (b.y - a.y) * t)
        }
        let p = CGMutablePath()
        // Start at top-center of left butter-cream head dome (ALWAYS steady & upright!)
        p.move(to: CGPoint(x: -w * 0.42, y: topY))

        if u < 0.005 {
            // Plump left head curving down into the cozy inner C-hollow, then tapering progressively thinner toward the tail!
            p.addCurve(to: CGPoint(x: w * 0.05, y: topY + h * 0.30),
                       control1: CGPoint(x: -w * 0.06, y: topY + h * 0.01),
                       control2: CGPoint(x: w * 0.09, y: topY + h * 0.14))
            p.addCurve(to: CGPoint(x: 0.0, y: topY + h * 0.56),
                       control1: CGPoint(x: w * 0.03, y: topY + h * 0.42),
                       control2: CGPoint(x: -w * 0.01, y: topY + h * 0.49))
            // Smooth inner U-hollow sweeping up into a SLIMMER inner tail edge (x = +0.36w)
            p.addCurve(to: CGPoint(x: w * 0.32, y: topY + h * 0.54),
                       control1: CGPoint(x: w * 0.04, y: topY + h * 0.67),
                       control2: CGPoint(x: w * 0.25, y: topY + h * 0.66))
            p.addCurve(to: CGPoint(x: w * 0.36, y: topY + h * 0.30),
                       control1: CGPoint(x: w * 0.38, y: topY + h * 0.46),
                       control2: CGPoint(x: w * 0.38, y: topY + h * 0.37))
            // Slim tapered tail tip seam (0.28w wide — noticeably narrower than belly & head!)
            p.addCurve(to: CGPoint(x: w * 0.64, y: topY + h * 0.24),
                       control1: CGPoint(x: w * 0.45, y: topY + h * 0.26),
                       control2: CGPoint(x: w * 0.55, y: topY + h * 0.24))
            // Outer right tail sweeping progressively wider down into the C2 circular lower belly!
            let eqY = topY + h * (0.52 + lieS * 0.03)
            let drop = bottomY - eqY
            p.addCurve(to: CGPoint(x: w * 0.88, y: eqY),
                       control1: CGPoint(x: w * 0.77, y: topY + h * 0.30),
                       control2: CGPoint(x: w * 0.88, y: eqY - drop * 0.32))
            // RIGHT QUADRANT of smooth circular outer belly (progressively wider from slim tail toward plump lower belly!)
            p.addCurve(to: CGPoint(x: -w * 0.04, y: bottomY),
                       control1: CGPoint(x: w * 0.88, y: eqY + drop * 0.58),
                       control2: CGPoint(x: w * 0.46, y: bottomY))
            // LEFT QUADRANT of plump rounded lower-left head & belly
            p.addCurve(to: CGPoint(x: -w * 0.97, y: topY + h * (0.49 + lieS * 0.03)),
                       control1: CGPoint(x: -w * 0.56, y: bottomY),
                       control2: CGPoint(x: -w * 0.97, y: eqY + drop * 0.56))
            // Smooth left cheek rising cleanly into the butter-cream crown
            p.addCurve(to: CGPoint(x: -w * 0.42, y: topY),
                       control1: CGPoint(x: -w * 0.97, y: topY + h * 0.20),
                       control2: CGPoint(x: -w * 0.76, y: topY - h * 0.01))
        } else {
            let sIn = tipIn ?? CGPoint(x: w * 0.86, y: bottomY - 16.0)
            let sOut = tipOut ?? CGPoint(x: w * 0.68, y: bottomY + 8.0)
            // Upper-right crown -> smooth plump waist transition (zero L-elbow!)
            let crownEnd = mix(CGPoint(x: w * 0.05, y: topY + h * 0.30),
                               CGPoint(x: w * 0.14, y: topY + h * 0.36), u)
            p.addCurve(to: crownEnd,
                       control1: CGPoint(x: -w * 0.04, y: topY + h * 0.01),
                       control2: mix(CGPoint(x: w * 0.09, y: topY + h * 0.14),
                                     CGPoint(x: w * 0.11, y: topY + h * 0.16), u))
            // Single silky C1-continuous dorsal prawn sweep right into `sIn`
            let dorsalC1 = mix(CGPoint(x: w * 0.02, y: topY + h * 0.62),
                               CGPoint(x: w * 0.26, y: topY + h * 0.58), u)
            let dorsalC2 = mix(CGPoint(x: w * 0.28, y: topY + h * 0.52),
                               CGPoint(x: sIn.x - w * 0.24, y: sIn.y - h * 0.14), u)
            p.addCurve(to: sIn, control1: dorsalC1, control2: dorsalC2)
            // Soft rounded tail-socket seam
            p.addLine(to: sOut)
            // ONE continuous, razor-smooth bottom arc from `sOut` -> belly nadir -> left cheek (exact collinear tangent!)
            let nadir = CGPoint(x: -w * 0.12, y: bottomY + 1.5)
            let eqY = topY + h * 0.48
            let drop = nadir.y - eqY
            p.addCurve(to: nadir,
                       control1: CGPoint(x: sOut.x - w * 0.34, y: sOut.y + h * 0.03),
                       control2: CGPoint(x: nadir.x + w * 0.38, y: nadir.y + 1.0))
            p.addCurve(to: CGPoint(x: -w * 0.97, y: eqY),
                       control1: CGPoint(x: nadir.x - w * 0.48, y: nadir.y - 1.2),
                       control2: CGPoint(x: -w * 0.97, y: eqY + drop * 0.56))
            p.addCurve(to: CGPoint(x: -w * 0.42, y: topY),
                       control1: CGPoint(x: -w * 0.97, y: topY + h * 0.20),
                       control2: CGPoint(x: -w * 0.76, y: topY - h * 0.01))
        }
        p.closeSubpath()
        return p
    }

    /// Official STAYREAL Golden Shrimp surface details (Images #6 & #7):
    /// 5 bold tangerine-orange tapered shrimp stripes (flowing organically along the arched tail when typing!) + fluffy butter-cream hair cap!
    private static func drawLiveGoldenShrimpDetails(in ctx: CGContext, path: CGPath, topY: CGFloat, bottomY: CGFloat,
                                                    w: CGFloat, surfOffset: CGPoint, uncoil u: CGFloat = 0,
                                                    tipCenter: CGPoint? = nil, tipAngle: CGFloat = 0.56) {
        let h = bottomY - topY
        let ox = surfOffset.x * 0.45
        let oy = surfOffset.y * 0.35
        ctx.saveGState()
        ctx.addPath(path)
        ctx.clip()

        // 1. Five bold tangerine-orange tapered plush shrimp stripes radiating from the outer curve (Images #6 & #7!)
        let stripePal = LiveMojoPalette(top: liveColor(0xFD8D20), mid: liveColor(0xF27210), bottom: liveColor(0xCC5004),
                                        leaf: [], blush: liveColor(0x000000, 0), iris: [])
        func drawStripe(_ a: CGPoint, _ b: CGPoint, _ tip: CGPoint) {
            let sp = CGMutablePath()
            sp.move(to: a)
            sp.addLine(to: b)
            sp.addQuadCurve(to: tip, control: CGPoint(x: (b.x + tip.x) * 0.5 + (tip.y - b.y) * 0.06,
                                                      y: (b.y + tip.y) * 0.5 - (tip.x - b.x) * 0.06))
            sp.addQuadCurve(to: a, control: CGPoint(x: (a.x + tip.x) * 0.5 - (tip.y - a.y) * 0.06,
                                                    y: (a.y + tip.y) * 0.5 + (tip.x - a.x) * 0.06))
            sp.closeSubpath()
            liveVelvet(in: ctx, path: sp, pal: stripePal, shadow: false, surfaceOffset: surfOffset)
        }
        // Stripe 1: lower-left cheek right below smile (steady with head)
        drawStripe(CGPoint(x: -w * 1.06 + ox, y: topY + h * 0.59 + oy),
                   CGPoint(x: -w * 0.90 + ox, y: topY + h * 0.80 + oy),
                   CGPoint(x: -w * 0.32 + ox, y: topY + h * 0.65 + oy))
        // Stripe 2: bottom-left curve (steady with head)
        drawStripe(CGPoint(x: -w * 0.62 + ox, y: bottomY + 6.0 + oy),
                   CGPoint(x: -w * 0.24 + ox, y: bottomY + 6.0 + oy),
                   CGPoint(x: -w * 0.08 + ox, y: topY + h * 0.71 + oy))
        if u > 0.35, let tc = tipCenter {
            // Stripes 3, 4, 5 wrap naturally perpendicular to the curved prawn spine (fanning smoothly along the arched tail!)
            let p0 = CGPoint(x: -w * 0.06, y: bottomY - h * 0.16)
            let p1 = CGPoint(x: (p0.x + tc.x) * 0.52, y: (p0.y + tc.y) * 0.50 - h * 0.06)
            for (idx, frac) in [0.22, 0.54, 0.84].enumerated() {
                let t = CGFloat(frac)
                let omt = 1.0 - t
                let cx = omt * omt * p0.x + 2 * omt * t * p1.x + t * t * tc.x + ox * 0.4
                let cy = omt * omt * p0.y + 2 * omt * t * p1.y + t * t * tc.y + oy * 0.4
                let tx = 2 * omt * (p1.x - p0.x) + 2 * t * (tc.x - p1.x)
                let ty = 2 * omt * (p1.y - p0.y) + 2 * t * (tc.y - p1.y)
                let len = max(1.0, hypot(tx, ty))
                let ux = tx / len, uy = ty / len
                // Outward ventral normal (`down-left`) and inward dorsal normal (`up-right`)
                let nx = -uy, ny = ux
                let hw: CGFloat = (idx == 0) ? 9.5 : (idx == 1 ? 8.8 : 7.5)
                let outDist: CGFloat = 24.0
                let inDist: CGFloat = (idx == 2) ? 10.5 : 13.5
                drawStripe(CGPoint(x: cx + nx * outDist - ux * hw, y: cy + ny * outDist - uy * hw),
                           CGPoint(x: cx + nx * outDist + ux * hw, y: cy + ny * outDist + uy * hw),
                           CGPoint(x: cx - nx * inDist, y: cy - ny * inDist))
            }
            let _ = tipAngle
        } else {
            // Stripe 3: bottom-center upright wedge
            drawStripe(CGPoint(x: -w * 0.02 + ox, y: bottomY + 6.0 + oy),
                       CGPoint(x: w * 0.34 + ox, y: bottomY + 6.0 + oy),
                       CGPoint(x: w * 0.14 + ox, y: topY + h * 0.68 + oy))
            // Stripe 4: lower-right diagonal wedge
            drawStripe(CGPoint(x: w * 0.62 + ox, y: topY + h * 0.96 + oy),
                       CGPoint(x: w * 0.96 + ox, y: topY + h * 0.70 + oy),
                       CGPoint(x: w * 0.30 + ox, y: topY + h * 0.63 + oy))
            // Stripe 5: right ascending tail horizontal wedge
            drawStripe(CGPoint(x: w * 1.06 + ox, y: topY + h * 0.57 + oy),
                       CGPoint(x: w * 1.02 + ox, y: topY + h * 0.38 + oy),
                       CGPoint(x: w * 0.32 + ox, y: topY + h * 0.46 + oy))
        }

        // 2. Fluffy pale-butter-cream wavy hair / tempura batter cap swooping diagonally over the left forehead (Images #6 & #7!)
        let cap = CGMutablePath()
        cap.move(to: CGPoint(x: -w * 1.10 + ox, y: topY - 10.0))
        cap.addLine(to: CGPoint(x: w * 0.22 + ox, y: topY - 10.0))
        cap.addLine(to: CGPoint(x: w * 0.16 + ox, y: topY + h * 0.55 + oy))
        // Wavy scalloped forehead hairline sweeping up-left across the right cheek, cresting over the left eye!
        cap.addCurve(to: CGPoint(x: -w * 0.28 + ox, y: topY + h * 0.34 + oy),
                     control1: CGPoint(x: -w * 0.04 + ox, y: topY + h * 0.50 + oy),
                     control2: CGPoint(x: -w * 0.12 + ox, y: topY + h * 0.34 + oy))
        cap.addCurve(to: CGPoint(x: -w * 0.64 + ox, y: topY + h * 0.21 + oy),
                     control1: CGPoint(x: -w * 0.44 + ox, y: topY + h * 0.34 + oy),
                     control2: CGPoint(x: -w * 0.50 + ox, y: topY + h * 0.20 + oy))
        cap.addCurve(to: CGPoint(x: -w * 1.08 + ox, y: topY + h * 0.35 + oy),
                     control1: CGPoint(x: -w * 0.80 + ox, y: topY + h * 0.22 + oy),
                     control2: CGPoint(x: -w * 0.94 + ox, y: topY + h * 0.31 + oy))
        cap.closeSubpath()

        let creamPal = LiveMojoPalette(top: liveColor(0xFFF3AC), mid: liveColor(0xFBE486), bottom: liveColor(0xE6C35A),
                                       leaf: [], blush: liveColor(0x000000, 0), iris: [])
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: 1.4), blur: 2.2, color: liveColor(0xC88A08, 0.28))
        liveVelvet(in: ctx, path: cap, pal: creamPal, shadow: false, surfaceOffset: surfOffset)
        ctx.restoreGState()
        ctx.restoreGState()
    }

    /// Official STAYREAL Park Pure Bunny (`ref_0_00.jpg`): royal-blue plush denim overalls bib & twin sunny-yellow buttons at lower belly.
    private static func drawLiveBunnyOveralls(in ctx: CGContext, path: CGPath, topY: CGFloat, bottomY: CGFloat, w: CGFloat, surfOffset: CGPoint) {
        let h = bottomY - topY
        let bibY = bottomY - h * 0.24 + surfOffset.y * 0.45
        ctx.saveGState()
        ctx.addPath(path)
        ctx.clip()
        // Denim bib + straps peeking cleanly from the lower plush belly
        let denim = CGMutablePath()
        denim.move(to: CGPoint(x: -w * 1.1, y: bottomY + 6.0))
        denim.addLine(to: CGPoint(x: -w * 1.1, y: bibY + 6.0))
        denim.addQuadCurve(to: CGPoint(x: w * 1.1, y: bibY + 6.0), control: CGPoint(x: surfOffset.x * 0.5, y: bibY - 4.5))
        denim.addLine(to: CGPoint(x: w * 1.1, y: bottomY + 6.0))
        denim.closeSubpath()
        let denimPal = LiveMojoPalette(top: liveColor(0x3B6FD6), mid: liveColor(0x2352B0), bottom: liveColor(0x16367C),
                                       leaf: [], blush: liveColor(0x000000, 0), iris: [])
        liveVelvet(in: ctx, path: denim, pal: denimPal, shadow: false, surfaceOffset: surfOffset)
        // Subtle denim white topstitch seam + twin sunny yellow buttons
        ctx.setStrokeColor(NSColor.white.withAlphaComponent(0.38).cgColor)
        ctx.setLineWidth(1.0)
        ctx.setLineDash(phase: 0, lengths: [3.0, 2.4])
        ctx.move(to: CGPoint(x: -w * 0.72, y: bibY + 4.5))
        ctx.addQuadCurve(to: CGPoint(x: w * 0.72, y: bibY + 4.5), control: CGPoint(x: surfOffset.x * 0.5, y: bibY - 1.5))
        ctx.strokePath()
        ctx.setLineDash(phase: 0, lengths: [])
        for side in [-1.0, 1.0] as [CGFloat] {
            let cx = side * 16.5 + surfOffset.x * 0.65
            let cy = bibY + 7.0
            ctx.setFillColor(liveColor(0xD89A08))
            ctx.fillEllipse(in: CGRect(x: cx - 4.4, y: cy - 4.2, width: 8.8, height: 8.8))
            ctx.setFillColor(liveColor(0xFFD944))
            ctx.fillEllipse(in: CGRect(x: cx - 3.8, y: cy - 4.0, width: 7.6, height: 7.6))
        }
        ctx.restoreGState()
    }

    /// Seated live MOJO plush body bridging the crown to just behind the keyboard.
    /// Shared silhouette geometry parameters for every live MOJO doll — used by BOTH `drawLiveMojoSilhouette`
    /// and `liveMojoBodyShoulders` so arms are 100% mathematically welded inside the plush body silhouette across
    /// all head pitch/yaw/breath/squash/sleep motions (zero floating shoulders!).
    static func liveMojoBodyMetrics(id: String) -> (baseW: CGFloat, baseH: CGFloat, topDrop: CGFloat) {
        if let sp = sharedDollSpecs[id] {
            return (sp.baseW, sp.baseH, sp.topDrop)
        }
        switch id {
        case "red-apple": return (51.5, 92.0, 46.5)
        case "green-apple": return (55.5, 92.0, 46.0)
        case "sweet-peach": return (53.0, 90.0, 45.5)
        case "shy-strawberry": return (51.0, 92.0, 46.0)
        case "watermelon-bro": return (67.5, 90.0, 43.0)
        case "banana-bro": return (69.5, 120.0, 60.0)
        case "cherry-twins": return (59.0, 80.0, 36.0)
        case "little-chili": return (46.0, 96.0, 48.0)
        case "acoustic-guitar": return (49.0, 98.0, 48.0)
        case "bass-bro": return (50.0, 96.0, 47.0)
        case "golden-shrimp": return (58.5, 95.0, 47.0)
        case "pure-bunny": return (50.5, 93.0, 46.5)
        default: return (51.0, 95.0, 48.0)
        }
    }

    /// Exact world-space left/right shoulder roots buried squarely INSIDE each doll's real body silhouette!
    static func liveMojoBodyShoulders(
        seatX: CGFloat, seatY: CGFloat, head: CGPoint, breath: CGFloat,
        physics: CatPhysics, skin: SkinSpec
    ) -> (left: CGPoint, right: CGPoint, idleBotX: CGFloat) {
        let lieS = smoothstep(0.0, 1.0, max(0, min(1, physics.lieIntensity.value)))
        let squash = physics.bodySquash.value
        let sy = squash * (1.0 - lieS * KuroRig.lieSquash)
        let sx = (1.0 + (1.0 - squash) * KuroRig.squashWiden) * (1.0 + lieS * 0.08)
        let hs = skin.shape.headScale
        let id = skin.mojoId
        let m = liveMojoBodyMetrics(id: id)
        let w = m.baseW * hs * (1.0 + lieS * 0.09) / sx
        let ballH = (m.baseH - lieS * 22.0) * hs
        let topY = ((head.y - seatY) - (m.topDrop - lieS * 10.5) * hs + breath * (1.0 - lieS) * 0.5) / max(0.3, sy)
        let botY = topY + ballH / max(0.3, sy)
        let h = botY - topY

        let lFracX: CGFloat, lFracY: CGFloat, rFracX: CGFloat, rFracY: CGFloat, idleBotX: CGFloat
        if let sp = sharedDollSpecs[id] {
            lFracX = sp.lFracX; lFracY = sp.lFracY; rFracX = sp.rFracX; rFracY = sp.rFracY; idleBotX = sp.idleBotX
        } else {
            lFracX = -0.62; lFracY = 0.68; rFracX = 0.62; rFracY = 0.68; idleBotX = 28.0
        }

        let c = cos(physics.bodyTilt.value), s = sin(physics.bodyTilt.value)
        func toWorld(_ lx: CGFloat, _ ly: CGFloat) -> CGPoint {
            let px = lx * sx, py = ly * sy
            return CGPoint(x: seatX + px * c - py * s, y: seatY + px * s + py * c)
        }
        return (
            left: toWorld(w * lFracX, topY + h * lFracY),
            right: toWorld(w * rFracX, topY + h * rFracY),
            idleBotX: idleBotX
        )
    }

    static func drawLiveMojoSilhouette(in ctx: CGContext, seatX: CGFloat, seatY: CGFloat, head: CGPoint,
                                       physics: CatPhysics, skin: SkinSpec, outlineOnly: Bool) {
        let lieS = smoothstep(0.0, 1.0, max(0, min(1, physics.lieIntensity.value)))
        let squash = physics.bodySquash.value
        let sy = squash * (1.0 - lieS * KuroRig.lieSquash)
        let sx = (1.0 + (1.0 - squash) * KuroRig.squashWiden) * (1.0 + lieS * 0.08)
        let breath = physics.breathingOffset * (1.0 - lieS)
        let hs = skin.shape.headScale
        let id = skin.mojoId

        let m = liveMojoBodyMetrics(id: id)
        let baseW = m.baseW
        let baseH = m.baseH
        let topDrop = m.topDrop

        let w = baseW * hs * (1.0 + lieS * 0.09) / sx
        let ballH = (baseH - lieS * 22.0) * hs
        let topY = ((head.y - seatY) - (topDrop - lieS * 10.5) * hs + breath * 0.5) / max(0.3, sy)
        let botY = topY + ballH / max(0.3, sy)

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

        if id == "cherry-twins" {
            let twins = liveCherryTwinPaths(topY: topY, bottomY: botY, w: w, lieS: lieS)
            if outlineOnly {
                guard whiteOutlineEnabled() else { ctx.restoreGState(); return }
                ctx.setStrokeColor(blackOutlineColor.cgColor)
                ctx.setLineWidth((blackOutlineWidth * 2.0) / max(0.6, min(sx, sy)))
                ctx.setLineJoin(.round)
                ctx.addPath(twins.left); ctx.strokePath()
                ctx.addPath(twins.right); ctx.strokePath()
            } else {
                let pal = livePalette(skin)
                liveVelvet(in: ctx, path: twins.left, pal: pal, shadow: false,
                           surfaceOffset: surfOffset, surfaceScaleX: surfScaleX, surfaceScaleY: surfScaleY)
                drawSoftPlushEdge(in: ctx, path: twins.left, edgeCol: pal.mid, rimWidth: 1.4 / max(0.7, min(sx, sy)))
                // Gentle contact shadow where right cherry snuggles against left cherry
                ctx.saveGState()
                ctx.setShadow(offset: CGSize(width: -2.5, height: 1.0), blur: 5.0, color: liveAlpha(pal.bottom, 0.45))
                ctx.setFillColor(pal.mid)
                ctx.addPath(twins.right); ctx.fillPath()
                ctx.restoreGState()
                liveVelvet(in: ctx, path: twins.right, pal: pal, shadow: false,
                           surfaceOffset: surfOffset, surfaceScaleX: surfScaleX, surfaceScaleY: surfScaleY)
                drawSoftPlushEdge(in: ctx, path: twins.right, edgeCol: pal.mid, rimWidth: 1.4 / max(0.7, min(sx, sy)))
            }
            ctx.restoreGState()
            return
        }

        let path: CGPath
        switch id {
        case "red-apple":
            path = liveApplePath(topY: topY, bottomY: botY, w: w, lieS: lieS, dimple: 5.5)
        case "green-apple":
            // Official STAYREAL Green Apple (Images #8-#10): smooth plump real apple silhouette with concave top stem dimple & zero sharp side corners!
            path = liveRealApplePath(topY: topY, bottomY: botY, w: w, lieS: lieS)
        case "sweet-peach":
            path = liveApplePath(topY: topY, bottomY: botY, w: w, lieS: lieS, dimple: 3.5)
        case "shy-strawberry":
            path = liveStrawberryPath(topY: topY, bottomY: botY, w: w, lieS: lieS)
        case "watermelon-bro":
            path = liveWatermelonPath(topY: topY, bottomY: botY, w: w, lieS: lieS)
        case "banana-bro":
            path = liveBananaPath(topY: topY, bottomY: botY, w: w, lieS: lieS)
        case "little-chili":
            path = liveChiliPath(topY: topY, bottomY: botY, w: w, lieS: lieS)
        case "acoustic-guitar":
            path = liveAcousticGuitarPath(topY: topY, bottomY: botY, w: w, lieS: lieS)
        case "bass-bro":
            path = liveBassBodyPath(topY: topY, bottomY: botY, w: w, lieS: lieS)
        case "golden-shrimp":
            let st = goldenShrimpTailUncoil(physics: physics, w: w, topY: topY, bottomY: botY)
            path = liveGoldenShrimpPath(topY: topY, bottomY: botY, w: w, lieS: lieS,
                                        uncoil: st.u, tipIn: st.innerTip, tipOut: st.outerTip)
        default:
            path = liveBallPath(topY: topY, bottomY: botY, w: w, lieS: lieS)
        }

        let pal = livePalette(skin)
        let bodyAttachAfterFill = (id == "banana-bro" || id == "bass-bro" || id == "golden-shrimp")
        let bodyAttachBeforeFill = (id == "acoustic-guitar" || id == "green-apple")
        let rimStrokeW = (blackOutlineWidth * 2.0) / max(0.6, min(sx, sy))

        if outlineOnly {
            guard whiteOutlineEnabled() else { ctx.restoreGState(); return }
            ctx.setStrokeColor(blackOutlineColor.cgColor)
            ctx.setLineWidth(rimStrokeW)
            ctx.setLineJoin(.round)
            if bodyAttachBeforeFill || bodyAttachAfterFill {
                drawLiveMojoBodyAttachments(in: ctx, id: id, topY: topY, bottomY: botY, w: w, lieS: lieS,
                                            physics: physics, pal: pal, surfOffset: surfOffset,
                                            outlineOnly: true, outlineWidth: rimStrokeW, isScruff: false)
            }
            ctx.addPath(path)
            ctx.strokePath()
        } else {
            if bodyAttachBeforeFill {
                drawLiveMojoBodyAttachments(in: ctx, id: id, topY: topY, bottomY: botY, w: w, lieS: lieS,
                                            physics: physics, pal: pal, surfOffset: surfOffset,
                                            outlineOnly: false, outlineWidth: rimStrokeW, isScruff: false)
            }
            if id == "watermelon-bro" {
                drawLiveWatermelonInterior(in: ctx, path: path, topY: topY, bottomY: botY, w: w, lieS: lieS,
                                           pal: pal, surfOffset: surfOffset, surfScaleX: surfScaleX, surfScaleY: surfScaleY)
                drawSoftPlushEdge(in: ctx, path: path, edgeCol: pal.leaf[1], rimWidth: 1.5 / max(0.7, min(sx, sy)))
            } else if id == "acoustic-guitar" {
                drawLiveAcousticGuitarBody(in: ctx, path: path, topY: topY, bottomY: botY, w: w, lieS: lieS,
                                           pal: pal, surfOffset: surfOffset, surfScaleX: surfScaleX, surfScaleY: surfScaleY)
                drawSoftPlushEdge(in: ctx, path: path, edgeCol: pal.leaf[2], rimWidth: 1.5 / max(0.7, min(sx, sy)))
            } else {
                liveVelvet(in: ctx, path: path, pal: pal, shadow: false,
                           surfaceOffset: surfOffset, surfaceScaleX: surfScaleX, surfaceScaleY: surfScaleY)
                if id == "green-apple" {
                    // Subtle plush fabric center seam running down from the sewn stem (official STAYREAL Image #10!)
                    ctx.saveGState()
                    ctx.addPath(path); ctx.clip()
                    let sx0 = surfOffset.x * 0.45
                    let dimpleY = topY + (botY - topY) * 0.034
                    ctx.setStrokeColor(liveColor(0x2E7404, 0.22))
                    ctx.setLineWidth(1.4)
                    ctx.setLineCap(.round)
                    ctx.move(to: CGPoint(x: sx0, y: dimpleY))
                    ctx.addLine(to: CGPoint(x: sx0, y: topY + (botY - topY) * 0.34))
                    ctx.strokePath()
                    ctx.setStrokeColor(liveColor(0xC6F878, 0.22))
                    ctx.setLineWidth(1.0)
                    ctx.move(to: CGPoint(x: sx0 + 1.4, y: dimpleY + 1.0))
                    ctx.addLine(to: CGPoint(x: sx0 + 1.4, y: topY + (botY - topY) * 0.32))
                    ctx.strokePath()
                    ctx.restoreGState()
                } else if id == "shy-strawberry" {
                    drawLiveStrawberrySeeds(in: ctx, path: path, topY: topY, bottomY: botY, w: w, surfOffset: surfOffset)
                } else if id == "banana-bro" {
                    drawLiveBananaDetails(in: ctx, path: path, topY: topY, bottomY: botY, w: w, lieS: lieS, pal: pal, surfOffset: surfOffset)
                } else if id == "bass-bro" {
                    drawLiveBassDetails(in: ctx, path: path, topY: topY, bottomY: botY, w: w, surfOffset: surfOffset)
                } else if id == "golden-shrimp" {
                    let st = goldenShrimpTailUncoil(physics: physics, w: w, topY: topY, bottomY: botY)
                    drawLiveGoldenShrimpDetails(in: ctx, path: path, topY: topY, bottomY: botY, w: w, surfOffset: surfOffset,
                                                uncoil: st.u, tipCenter: st.tipCenter, tipAngle: st.tipAngle)
                } else if id == "pure-bunny" {
                    drawLiveBunnyOveralls(in: ctx, path: path, topY: topY, bottomY: botY, w: w, surfOffset: surfOffset)
                }
                // Soft fuzzy plush rim feathering along the exact micro-fluff contour (no spiky hairs!)
                drawSoftPlushEdge(in: ctx, path: path, edgeCol: id == "pure-bunny" ? pal.bottom : pal.mid, rimWidth: 1.5 / max(0.7, min(sx, sy)))
            }
            if bodyAttachAfterFill {
                drawLiveMojoBodyAttachments(in: ctx, id: id, topY: topY, bottomY: botY, w: w, lieS: lieS,
                                            physics: physics, pal: pal, surfOffset: surfOffset,
                                            outlineOnly: false, outlineWidth: rimStrokeW, isScruff: false)
            }
        }
        ctx.restoreGState()
    }

    /// Rigid / body-anchored plush parts drawn IN BODY COORDINATE SPACE so they stay 100% welded to the body
    /// across extreme head yaw/pitch, squash, sleeping, dizzy tumble, and scruff lift (ZERO floating/detachment!).
    private static func drawLiveMojoBodyAttachments(
        in ctx: CGContext, id: String, topY: CGFloat, bottomY: CGFloat, w: CGFloat, lieS: CGFloat,
        physics: CatPhysics, pal: LiveMojoPalette, surfOffset: CGPoint,
        outlineOnly: Bool, outlineWidth: CGFloat, isScruff: Bool = false
    ) {
        let h = bottomY - topY
        let musicBounce = sin(physics.musicPhase * 2.0) * 0.12 * max(0, min(1, physics.musicIntensity))
        let twitch = physics.earTwitch.value * 0.045
        let foldOut = max(0, min(1.2, physics.earFold.value))
        let squashLag = (1.0 - physics.bodySquash.value) * 0.55

        // ---- 1. Banana Bro: cocoa-taupe crown stalk WELDED directly to liveBananaPath's upright right neck! ----
        // (Left cocoa-taupe tail tip is seamlessly integrated & clipped inside liveBananaPath in drawLiveBananaDetails!)
        if id == "banana-bro" {
            let bScale = (w / 69.5) * 1.15
            // Exact neck seam midpoint of liveBananaPath(topY, bottomY, w, lieS)
            let crownAnchor = CGPoint(x: w * 0.54, y: topY + h * (0.095 + lieS * 0.08))
            let stalk = CGMutablePath()
            stalk.move(to: CGPoint(x: -12.0 * bScale, y: 5.5))
            stalk.addCurve(to: CGPoint(x: -15.4 * bScale, y: -16.8 * bScale),
                           control1: CGPoint(x: -13.4 * bScale, y: -2.0 * bScale),
                           control2: CGPoint(x: -17.4 * bScale, y: -10.5 * bScale))
            stalk.addCurve(to: CGPoint(x: 15.2 * bScale, y: -17.8 * bScale),
                           control1: CGPoint(x: -9.8 * bScale, y: -23.0 * bScale),
                           control2: CGPoint(x: 9.5 * bScale, y: -24.0 * bScale))
            stalk.addCurve(to: CGPoint(x: 12.2 * bScale, y: 5.5),
                           control1: CGPoint(x: 17.6 * bScale, y: -11.2 * bScale),
                           control2: CGPoint(x: 14.0 * bScale, y: -2.0 * bScale))
            stalk.addQuadCurve(to: CGPoint(x: -12.0 * bScale, y: 5.5),
                               control: CGPoint(x: 0.0, y: 7.4))
            stalk.closeSubpath()

            let crownRot: CGFloat = -0.04 + sin(physics.time * 2.2) * 0.025 + musicBounce * 0.25
            ctx.saveGState()
            ctx.translateBy(x: crownAnchor.x, y: crownAnchor.y)
            ctx.rotate(by: crownRot)
            if outlineOnly {
                ctx.setStrokeColor(blackOutlineColor.cgColor)
                ctx.setLineWidth(outlineWidth)
                ctx.setLineJoin(.round)
                ctx.addPath(stalk)
                ctx.strokePath()
            } else {
                drawPlushStem(in: ctx, path: stalk, pal: pal)
            }
            ctx.restoreGState()
            return
        }

        // ---- 2. Acoustic Guitar: chocolate fretboard + 6-peg headstock WELDED to body top neck joint! ----
        if id == "acoustic-guitar" {
            let gSc: CGFloat = isScruff ? 0.88 : 1.0
            let anchor = CGPoint(x: surfOffset.x * 0.30, y: topY + h * (0.08 + lieS * 0.04))
            let rot = sin(physics.time * 2.35) * 0.032 + twitch * 1.1 + musicBounce * 0.55
            let neckH: CGFloat = 32.0 * gSc
            let hsY = -neckH
            let neckPath = CGMutablePath()
            neckPath.move(to: CGPoint(x: -13.5, y: 18.0))
            neckPath.addCurve(to: CGPoint(x: -11.0, y: hsY + 2.0), control1: CGPoint(x: -11.8, y: 2.0), control2: CGPoint(x: -10.5, y: hsY + 12.0))
            neckPath.addLine(to: CGPoint(x: 11.0, y: hsY + 2.0))
            neckPath.addCurve(to: CGPoint(x: 13.5, y: 18.0), control1: CGPoint(x: 10.5, y: hsY + 12.0), control2: CGPoint(x: 11.8, y: 2.0))
            neckPath.closeSubpath()
            let hsH: CGFloat = 34.0 * gSc
            let headPath = CGMutablePath()
            headPath.move(to: CGPoint(x: -11.2, y: hsY + 3.0))
            headPath.addCurve(to: CGPoint(x: -16.0, y: hsY - hsH * 0.72),
                              control1: CGPoint(x: -15.2, y: hsY - hsH * 0.14),
                              control2: CGPoint(x: -16.8, y: hsY - hsH * 0.45))
            headPath.addCurve(to: CGPoint(x: 0.0, y: hsY - hsH),
                              control1: CGPoint(x: -15.2, y: hsY - hsH * 0.96),
                              control2: CGPoint(x: -8.2, y: hsY - hsH))
            headPath.addCurve(to: CGPoint(x: 16.0, y: hsY - hsH * 0.72),
                              control1: CGPoint(x: 8.2, y: hsY - hsH),
                              control2: CGPoint(x: 15.2, y: hsY - hsH * 0.96))
            headPath.addCurve(to: CGPoint(x: 11.2, y: hsY + 3.0),
                              control1: CGPoint(x: 16.8, y: hsY - hsH * 0.45),
                              control2: CGPoint(x: 15.2, y: hsY - hsH * 0.14))
            headPath.closeSubpath()

            ctx.saveGState()
            ctx.translateBy(x: anchor.x, y: anchor.y)
            ctx.rotate(by: rot)
            if outlineOnly {
                ctx.setStrokeColor(blackOutlineColor.cgColor)
                ctx.setLineWidth(outlineWidth)
                ctx.setLineJoin(.round)
                ctx.addPath(neckPath); ctx.strokePath()
                ctx.addPath(headPath); ctx.strokePath()
            } else {
                let brownPal = LiveMojoPalette(top: pal.leaf[0], mid: pal.leaf[1], bottom: pal.leaf[2], leaf: pal.leaf, blush: pal.blush, iris: pal.iris)
                let darkHeadPal = LiveMojoPalette(top: liveColor(0x7B4E31), mid: liveColor(0x5A351F), bottom: liveColor(0x3B2011), leaf: pal.leaf, blush: pal.blush, iris: pal.iris)
                liveVelvet(in: ctx, path: neckPath, pal: brownPal, shadow: false)
                ctx.saveGState()
                ctx.addPath(neckPath); ctx.clip()
                ctx.setFillColor(liveColor(0x8E5D3D, 0.72))
                ctx.fill(CGRect(x: -8.6, y: hsY, width: 17.2, height: neckH + 16.0))
                ctx.setStrokeColor(NSColor.white.withAlphaComponent(0.84).cgColor)
                ctx.setLineWidth(1.05)
                for frac in [0.32, 0.68] as [CGFloat] {
                    let fy = 4.0 - frac * (neckH + 2.0)
                    ctx.move(to: CGPoint(x: -9.5, y: fy)); ctx.addLine(to: CGPoint(x: 9.5, y: fy)); ctx.strokePath()
                }
                ctx.setStrokeColor(NSColor.white.withAlphaComponent(0.92).cgColor)
                ctx.setLineWidth(1.15)
                for k in 0..<4 {
                    let sx = (CGFloat(k) - 1.5) * 4.2
                    ctx.move(to: CGPoint(x: sx, y: 16.0))
                    ctx.addLine(to: CGPoint(x: sx * 0.92, y: hsY))
                    ctx.strokePath()
                }
                ctx.restoreGState()
                drawSoftPlushEdge(in: ctx, path: neckPath, edgeCol: pal.leaf[2], rimWidth: 1.3)

                liveVelvet(in: ctx, path: headPath, pal: darkHeadPal, shadow: true)
                drawSoftPlushEdge(in: ctx, path: headPath, edgeCol: pal.leaf[2], rimWidth: 1.4)
                for row in 0..<3 {
                    let py = hsY - (6.8 + CGFloat(row) * 8.6) * gSc
                    for side in [-1.0, 1.0] as [CGFloat] {
                        let px = side * (6.2 + CGFloat(row) * 0.35)
                        ctx.setFillColor(liveColor(0xE2E8F0))
                        ctx.fillEllipse(in: CGRect(x: px - 3.2, y: py - 3.2, width: 6.4, height: 6.4))
                        ctx.setFillColor(liveColor(0x5A606C))
                        ctx.fillEllipse(in: CGRect(x: px - 2.0, y: py - 2.0, width: 4.0, height: 4.0))
                        ctx.setFillColor(NSColor.white.withAlphaComponent(0.65).cgColor)
                        ctx.fillEllipse(in: CGRect(x: px - 1.4, y: py - 1.6, width: 1.4, height: 1.4))
                    }
                }
            }
            ctx.restoreGState()
            return
        }

        // ---- 3. Bass Bro: right-slanted jet-black 3-string fretboard + crimson Fender headstock WELDED into body neck pocket! ----
        if id == "bass-bro" {
            let bassScale: CGFloat = isScruff ? 0.86 : 1.0
            let anchor = CGPoint(x: w * 0.08 + surfOffset.x * 0.25, y: topY + h * (0.20 + lieS * 0.04))
            let rot = 0.13 + sin(physics.time * 2.4) * 0.035 + twitch * 1.2 + musicBounce * 0.65
            let neckH: CGFloat = 35.0 * bassScale
            let neckPath = CGMutablePath()
            neckPath.move(to: CGPoint(x: -11.5 * bassScale, y: 12.0 * bassScale))
            neckPath.addLine(to: CGPoint(x: -9.0 * bassScale, y: -neckH))
            neckPath.addLine(to: CGPoint(x: 9.0 * bassScale, y: -neckH))
            neckPath.addLine(to: CGPoint(x: 11.5 * bassScale, y: 12.0 * bassScale))
            neckPath.closeSubpath()

            let hsY = -neckH
            let headPath = CGMutablePath()
            headPath.move(to: CGPoint(x: -9.5 * bassScale, y: hsY + 2.5 * bassScale))
            headPath.addCurve(to: CGPoint(x: -13.5 * bassScale, y: hsY - 19.0 * bassScale),
                              control1: CGPoint(x: -14.8 * bassScale, y: hsY - 4.0 * bassScale),
                              control2: CGPoint(x: -15.6 * bassScale, y: hsY - 12.0 * bassScale))
            headPath.addCurve(to: CGPoint(x: 3.5 * bassScale, y: hsY - 34.5 * bassScale),
                              control1: CGPoint(x: -11.0 * bassScale, y: hsY - 29.0 * bassScale),
                              control2: CGPoint(x: -5.0 * bassScale, y: hsY - 35.5 * bassScale))
            headPath.addCurve(to: CGPoint(x: 14.5 * bassScale, y: hsY - 20.5 * bassScale),
                              control1: CGPoint(x: 12.0 * bassScale, y: hsY - 33.5 * bassScale),
                              control2: CGPoint(x: 16.5 * bassScale, y: hsY - 27.0 * bassScale))
            headPath.addCurve(to: CGPoint(x: 12.5 * bassScale, y: hsY - 6.0 * bassScale),
                              control1: CGPoint(x: 12.0 * bassScale, y: hsY - 15.0 * bassScale),
                              control2: CGPoint(x: 14.8 * bassScale, y: hsY - 10.5 * bassScale))
            headPath.addCurve(to: CGPoint(x: 9.5 * bassScale, y: hsY + 2.5 * bassScale),
                              control1: CGPoint(x: 10.5 * bassScale, y: hsY - 2.0 * bassScale),
                              control2: CGPoint(x: 9.8 * bassScale, y: hsY + 0.5 * bassScale))
            headPath.closeSubpath()

            ctx.saveGState()
            ctx.translateBy(x: anchor.x, y: anchor.y)
            ctx.rotate(by: rot)
            if outlineOnly {
                ctx.setStrokeColor(blackOutlineColor.cgColor)
                ctx.setLineWidth(outlineWidth)
                ctx.setLineJoin(.round)
                ctx.addPath(neckPath); ctx.strokePath()
                ctx.addPath(headPath); ctx.strokePath()
            } else {
                let neckPal = LiveMojoPalette(top: pal.leaf[0], mid: pal.leaf[1], bottom: pal.leaf[2], leaf: pal.leaf, blush: pal.blush, iris: pal.iris)
                liveVelvet(in: ctx, path: neckPath, pal: neckPal, shadow: false)
                drawSoftPlushEdge(in: ctx, path: neckPath, edgeCol: pal.leaf[2], rimWidth: 1.0)
                ctx.saveGState()
                ctx.addPath(neckPath); ctx.clip()
                ctx.setStrokeColor(NSColor.white.withAlphaComponent(0.92).cgColor)
                ctx.setLineWidth(1.55)
                for frac in [0.18, 0.48, 0.78] as [CGFloat] {
                    let fy = 9.0 * bassScale - frac * (neckH + 8.0 * bassScale)
                    ctx.move(to: CGPoint(x: -13.0, y: fy)); ctx.addLine(to: CGPoint(x: 13.0, y: fy)); ctx.strokePath()
                }
                ctx.setStrokeColor(NSColor.white.withAlphaComponent(0.94).cgColor)
                ctx.setLineWidth(1.55)
                for k in [-1, 0, 1] {
                    let f = CGFloat(k)
                    ctx.move(to: CGPoint(x: f * 5.8 * bassScale, y: 12.5 * bassScale))
                    ctx.addLine(to: CGPoint(x: f * 4.7 * bassScale, y: -neckH - 1.0))
                    ctx.strokePath()
                }
                ctx.restoreGState()

                liveVelvet(in: ctx, path: headPath, pal: pal, shadow: true)
                drawSoftPlushEdge(in: ctx, path: headPath, edgeCol: pal.mid, rimWidth: 1.4)
                for k in 0..<3 {
                    let py = hsY - (8.8 + CGFloat(k) * 9.0) * bassScale
                    let px: CGFloat = (-3.6 + CGFloat(k) * 2.2) * bassScale
                    ctx.setFillColor(liveColor(0x464B54))
                    ctx.fillEllipse(in: CGRect(x: px - 3.6 * bassScale, y: py - 3.6 * bassScale, width: 7.2 * bassScale, height: 7.2 * bassScale))
                    ctx.setFillColor(liveColor(0xE2E6EE))
                    ctx.fillEllipse(in: CGRect(x: px - 2.6 * bassScale, y: py - 2.6 * bassScale, width: 5.2 * bassScale, height: 5.2 * bassScale))
                    ctx.setFillColor(liveColor(0xA6AEBA))
                    ctx.fillEllipse(in: CGRect(x: px - 1.2 * bassScale, y: py - 1.2 * bassScale, width: 2.4 * bassScale, height: 2.4 * bassScale))
                }
            }
            ctx.restoreGState()
            return
        }

        // ---- 4. Golden Shrimp: coral-red heart tail fin WELDED to slim tapered shrimp tail tip! ----
        if id == "golden-shrimp" {
            let tailScale: CGFloat = (isScruff ? 0.94 : 1.06) * (w / 58.5)
            let st = goldenShrimpTailUncoil(physics: physics, w: w, topY: topY, bottomY: bottomY)
            let idleSway = (st.u < 0.005) ? (sin(physics.time * 2.55) * 0.065 + twitch * 1.8 + musicBounce * 0.85) : 0.0
            let finRot = st.tipAngle + .pi * 0.5 + idleSway
            if outlineOnly {
                ctx.saveGState()
                ctx.setLineWidth(outlineWidth)
                drawGoldenShrimpHeartFin(in: ctx, origin: st.tipCenter, rot: finRot, scale: tailScale, pal: pal, outlineOnly: true)
                ctx.restoreGState()
            } else {
                drawGoldenShrimpHeartFin(in: ctx, origin: st.tipCenter, rot: finRot, scale: tailScale, pal: pal, outlineOnly: false)
            }
            return
        }

        // ---- 5. Green Apple: plump cocoa stem + huge V-vein emerald leaf WELDED to apple's top sewn dimple! ----
        if id == "green-apple" {
            let aSc: CGFloat = isScruff ? 0.90 : 1.0
            let stemAnchor = CGPoint(x: surfOffset.x * 0.45 - 1.0, y: topY + h * 0.065)
            let leafAnchor = CGPoint(x: stemAnchor.x + 5.5, y: stemAnchor.y - 4.0)
            let sway = sin(physics.time * 2.55) * 0.075 + sin(physics.time * 4.9 + 0.5) * 0.018
            let stemRot = -0.09 + twitch * 1.1 + sway * 0.35 + musicBounce * 0.30
            let leafRot = 1.44 + foldOut * 0.22 + squashLag * 0.35 - twitch * 2.8 + sway + musicBounce
            let leafLen: CGFloat = 65.0 * aSc, leafHW: CGFloat = 25.2 * aSc

            let stemPath = CGMutablePath()
            stemPath.move(to: CGPoint(x: -6.2 * aSc, y: 8.0))
            stemPath.addCurve(to: CGPoint(x: -6.4 * aSc, y: -25.0 * aSc),
                              control1: CGPoint(x: -6.5 * aSc, y: -5.0 * aSc),
                              control2: CGPoint(x: -7.6 * aSc, y: -16.0 * aSc))
            stemPath.addCurve(to: CGPoint(x: 6.0 * aSc, y: -24.2 * aSc),
                              control1: CGPoint(x: -3.6 * aSc, y: -29.8 * aSc),
                              control2: CGPoint(x: 3.6 * aSc, y: -29.2 * aSc))
            stemPath.addCurve(to: CGPoint(x: 5.8 * aSc, y: 8.0),
                              control1: CGPoint(x: 5.4 * aSc, y: -14.0 * aSc),
                              control2: CGPoint(x: 5.5 * aSc, y: -4.0 * aSc))
            stemPath.closeSubpath()
            let leafPath = livePlushOvalLeafPath(len: leafLen, hw: leafHW)

            if outlineOnly {
                ctx.saveGState()
                ctx.setStrokeColor(blackOutlineColor.cgColor)
                ctx.setLineWidth(outlineWidth)
                ctx.setLineJoin(.round)
                ctx.saveGState()
                ctx.translateBy(x: stemAnchor.x, y: stemAnchor.y)
                ctx.rotate(by: stemRot)
                ctx.addPath(stemPath); ctx.strokePath()
                ctx.restoreGState()
                ctx.saveGState()
                ctx.translateBy(x: leafAnchor.x, y: leafAnchor.y)
                ctx.rotate(by: leafRot)
                ctx.addPath(leafPath); ctx.strokePath()
                ctx.restoreGState()
                ctx.restoreGState()
                return
            }
            ctx.saveGState()
            ctx.translateBy(x: stemAnchor.x, y: stemAnchor.y)
            ctx.rotate(by: stemRot)
            drawPlushStem(in: ctx, path: stemPath, pal: pal)
            ctx.restoreGState()

            ctx.saveGState()
            ctx.translateBy(x: leafAnchor.x, y: leafAnchor.y)
            ctx.rotate(by: leafRot)
            drawThickPlushLeaf(in: ctx, path: leafPath, len: leafLen, hw: leafHW, pal: pal, drawCrease: false, dropShadow: true)
            ctx.saveGState()
            ctx.addPath(leafPath); ctx.clip()
            ctx.setLineCap(.round)
            let drawVeins: (CGColor, CGFloat, CGFloat) -> Void = { col, lw, dy in
                ctx.setStrokeColor(col)
                ctx.setLineWidth(lw)
                ctx.move(to: CGPoint(x: 0, y: -leafLen * 0.16 + dy))
                ctx.addLine(to: CGPoint(x: 0, y: -leafLen * 0.78 + dy))
                ctx.move(to: CGPoint(x: -1.8, y: -leafLen * 0.34 + dy))
                ctx.addLine(to: CGPoint(x: -leafHW * 0.56, y: -leafLen * 0.50 + dy))
                ctx.move(to: CGPoint(x: 1.8, y: -leafLen * 0.34 + dy))
                ctx.addLine(to: CGPoint(x: leafHW * 0.56, y: -leafLen * 0.50 + dy))
                ctx.move(to: CGPoint(x: -1.6, y: -leafLen * 0.54 + dy))
                ctx.addLine(to: CGPoint(x: -leafHW * 0.48, y: -leafLen * 0.69 + dy))
                ctx.move(to: CGPoint(x: 1.6, y: -leafLen * 0.54 + dy))
                ctx.addLine(to: CGPoint(x: leafHW * 0.48, y: -leafLen * 0.69 + dy))
                ctx.strokePath()
            }
            drawVeins(liveColor(0x52B87A, 0.32), 3.4, 1.0)
            drawVeins(liveColor(0x0D4020, 0.88), 2.1, 0.0)
            ctx.restoreGState()
            ctx.restoreGState()
            return
        }
    }

    /// Sticker white-outline toggle (read in CatRenderer so this file never touches the settings singleton).
    private static func whiteOutlineEnabled() -> Bool { stickerWhiteOutline }

    // MARK: Top accessory (oversized three-leaf crown)

    /// Organic varied STAYREAL 3-wave plush radish leaves (`宽窄不一三波浪加厚萝卜缨`):
    /// - Variant 0 (left): noticeably slimmer & slightly curved left, gentle asymmetric waves.
    /// - Variant 1 (center): tallest upright lush frond with staggered S-waves.
    /// - Variant 2 (right): widest, chubbiest broad frond with extra-plump rounded waves.
    private static func liveLeafPath(len: CGFloat, hw: CGFloat, variant: Int = 1) -> CGPath {
        // Distinct per-leaf personality driven directly from shared/mojo-skins.json
        let ls = sharedLeaf3WaveSpecs[max(0, min(2, variant))]
        let bend = ls.bend
        let rW1 = ls.rW1, rW2 = ls.rW2, rW3 = ls.rW3
        let lW1 = ls.lW1, lW2 = ls.lW2, lW3 = ls.lW3
        let rYShift = ls.rYShift, lYShift = ls.lYShift
        let topShift = ls.topShiftFactor * hw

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

    /// Reusable thick cotton-stuffed plush oval leaf shader (used for Apple leaf, Peach twin leaves, Strawberry calyx petals).
    private static func livePlushOvalLeafPath(len: CGFloat, hw: CGFloat) -> CGPath {
        let p = CGMutablePath()
        p.move(to: CGPoint(x: 0, y: 2.0))
        p.addCurve(to: CGPoint(x: hw, y: -len * 0.52),
                   control1: CGPoint(x: hw * 0.72, y: -len * 0.08),
                   control2: CGPoint(x: hw * 1.08, y: -len * 0.28))
        p.addCurve(to: CGPoint(x: 0, y: -len),
                   control1: CGPoint(x: hw * 0.96, y: -len * 0.80),
                   control2: CGPoint(x: hw * 0.45, y: -len))
        p.addCurve(to: CGPoint(x: -hw, y: -len * 0.52),
                   control1: CGPoint(x: -hw * 0.45, y: -len),
                   control2: CGPoint(x: -hw * 0.96, y: -len * 0.80))
        p.addCurve(to: CGPoint(x: 0, y: 2.0),
                   control1: CGPoint(x: -hw * 1.08, y: -len * 0.28),
                   control2: CGPoint(x: -hw * 0.72, y: -len * 0.08))
        p.closeSubpath()
        return p
    }

    private static func drawThickPlushLeaf(in ctx: CGContext, path: CGPath, len: CGFloat, hw: CGFloat, pal: LiveMojoPalette,
                                           drawCrease: Bool = true, dropShadow: Bool = false) {
        let leafRect = CGRect(x: -hw * 1.35, y: -len - 3, width: hw * 2.7, height: len + 8)
        if dropShadow {
            ctx.saveGState()
            ctx.setShadow(offset: CGSize(width: 0, height: 2.2), blur: 4.0, color: liveAlpha(pal.leaf[2], 0.46))
            ctx.setFillColor(pal.leaf[2])
            ctx.addPath(path)
            ctx.fillPath()
            ctx.restoreGState()
        }
        ctx.saveGState()
        ctx.addPath(path)
        ctx.clip()
        // Thick 3D stuffed sidewall base
        ctx.setFillColor(pal.leaf[2])
        ctx.fill(leafRect)
        // Raised inner cotton cushion core shifted upper-left
        ctx.saveGState()
        ctx.translateBy(x: -1.6, y: -1.8)
        ctx.scaleBy(x: 0.85, y: 0.90)
        ctx.setShadow(offset: CGSize(width: 0.5, height: 0.7), blur: 4.5, color: liveAlpha(pal.leaf[1], 0.95))
        ctx.setFillColor(pal.leaf[1])
        ctx.addPath(path)
        ctx.fillPath()
        ctx.restoreGState()
        // Juicy sunlit front pillow dome
        if let g = CGGradient(colorsSpace: rgbColorSpace,
                              colors: [pal.leaf[0], pal.leaf[0], pal.leaf[1], liveAlpha(pal.leaf[2], 0.0)] as CFArray,
                              locations: [0.0, 0.35, 0.72, 1.0]) {
            ctx.saveGState()
            ctx.translateBy(x: -hw * 0.22, y: -len * 0.58)
            ctx.scaleBy(x: 1.0, y: (len * 0.46) / max(1, hw))
            ctx.drawRadialGradient(g, startCenter: .zero, startRadius: 0, endCenter: .zero, endRadius: hw * 1.08, options: [])
            ctx.restoreGState()
        }
        if drawCrease {
            let crease = CGMutablePath()
            crease.move(to: CGPoint(x: 0, y: -len * 0.12))
            crease.addQuadCurve(to: CGPoint(x: hw * 0.06, y: -len * 0.76), control: CGPoint(x: hw * 0.12, y: -len * 0.44))
            ctx.saveGState()
            ctx.setShadow(offset: CGSize(width: 0.8, height: 0.5), blur: 3.6, color: liveAlpha(pal.leaf[2], 0.85))
            ctx.setStrokeColor(liveAlpha(pal.leaf[2], 0.72))
            ctx.setLineWidth(3.0)
            ctx.setLineCap(.round)
            ctx.addPath(crease)
            ctx.strokePath()
            ctx.restoreGState()
            ctx.setStrokeColor(liveAlpha(pal.leaf[2], 0.62))
            ctx.setLineWidth(1.2)
            ctx.setLineCap(.round)
            ctx.addPath(crease)
            ctx.strokePath()
        }
        // Soft darkened outer plush thickness wrap
        ctx.saveGState()
        ctx.setStrokeColor(liveAlpha(pal.leaf[2], 0.38))
        ctx.setLineWidth(2.6)
        ctx.setLineJoin(.round)
        ctx.addPath(path)
        ctx.strokePath()
        ctx.restoreGState()
        // 3D-locked coral fleece nap
        drawPlushGrainOverlay(in: ctx, rect: leafRect, scaleX: 0.85, scaleY: 0.85, alpha: 0.96, blendMode: .softLight)
        drawPlushGrainOverlay(in: ctx, rect: leafRect, offset: CGPoint(x: 5.0, y: -4.0), scaleX: 0.82, scaleY: 0.82, alpha: 0.26, blendMode: .overlay)
        ctx.restoreGState()
        drawSoftPlushEdge(in: ctx, path: path, edgeCol: pal.leaf[2], rimWidth: 1.4)
    }

    /// Thick plush brown stem helper (for Red Apple, Green Apple, Sweet Peach).
    private static func drawPlushStem(in ctx: CGContext, path: CGPath, pal: LiveMojoPalette) {
        let bb = path.boundingBox
        ctx.saveGState()
        ctx.addPath(path)
        ctx.clip()
        ctx.setFillColor(pal.stem[2])
        ctx.fill(bb)
        if let g = liveGrad([pal.stem[0], pal.stem[1], pal.stem[2]], [0.0, 0.55, 1.0]) {
            ctx.drawLinearGradient(g, start: CGPoint(x: bb.minX, y: bb.minY), end: CGPoint(x: bb.maxX, y: bb.maxY),
                                   options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
        }
        drawPlushGrainOverlay(in: ctx, rect: bb, scaleX: 0.82, scaleY: 0.82, alpha: 0.88, blendMode: .softLight)
        ctx.restoreGState()
        drawSoftPlushEdge(in: ctx, path: path, edgeCol: pal.stem[2], rimWidth: 1.2)
    }

    /// Character-dispatched plush top accessory with full cat-ear 3D physics (`earFold`, `earTwitch`, `musicPhase`).
    static func drawLiveMojoTopAccessory(in ctx: CGContext, center: CGPoint, physics: CatPhysics, skin: SkinSpec, outlineOnly: Bool,
                                         yawRad: CGFloat, pitchRad: CGFloat, fold: CGFloat, twitch: CGFloat) {
        let id = skin.mojoId
        // Characters whose structural parts are welded in BODY SPACE inside drawLiveMojoBodyAttachments (zero detachment!)
        if id == "watermelon-bro" || id == "banana-bro" || id == "acoustic-guitar" || id == "bass-bro" || id == "golden-shrimp" || id == "green-apple" {
            return
        }

        let pal = livePalette(skin)
        let lieS = smoothstep(0.0, 1.0, max(0, min(1, physics.lieIntensity.value)))
        let scruff = max(0.0, min(1.0, physics.scruffDrag.value))
        let liftScale: CGFloat = 1.0 - scruff * 0.18
        let foldOut = max(0.0, min(1.2, fold))
        let musicBounce = sin(physics.musicPhase * 2.0) * 0.14 * max(0, min(1, physics.musicIntensity))
        let squashLag = (1.0 - physics.bodySquash.value) * 0.60

        // ---- Green Apple (1:1 STAYREAL Images #8-#10): tall chunky curved cocoa stem rising out of the concave apple dimple +
        //      BIG plush forest-emerald leaf resting atop the upper-right shoulder with embroidered branching V-veins! ----
        if id == "green-apple" {
            let crownY: CGFloat = (-42.0 + scruff * 4.0) + lieS * 10.5
            let base = projectHead3D(x: -1.5, y: crownY, z: -1.0, yawRad: yawRad, pitchRad: pitchRad).pt
            let leafBase = projectHead3D(x: 4.5, y: crownY - 4.5, z: -0.5, yawRad: yawRad, pitchRad: pitchRad).pt
            let sway = sin(physics.time * 2.55) * 0.08 + sin(physics.time * 4.9 + 0.5) * 0.02
            let stemRot = -0.09 + twitch * 1.3 + sway * 0.40 + musicBounce * 0.35
            let leafRot = 1.44 + foldOut * 0.24 + squashLag * 0.40 - twitch * 3.4 + sway + musicBounce
            let leafLen: CGFloat = 65.0 * liftScale, leafHW: CGFloat = 25.2 * liftScale
            // Plump soft stuffed cocoa-brown plush stem tube matching the big plush leaf (STAYREAL Image #8 & #10!)
            let stemPath = CGMutablePath()
            stemPath.move(to: CGPoint(x: -6.2 * liftScale, y: 6.0))
            stemPath.addCurve(to: CGPoint(x: -6.4 * liftScale, y: -25.0 * liftScale),
                              control1: CGPoint(x: -6.5 * liftScale, y: -5.0 * liftScale),
                              control2: CGPoint(x: -7.6 * liftScale, y: -16.0 * liftScale))
            stemPath.addCurve(to: CGPoint(x: 6.0 * liftScale, y: -24.2 * liftScale),
                              control1: CGPoint(x: -3.6 * liftScale, y: -29.8 * liftScale),
                              control2: CGPoint(x: 3.6 * liftScale, y: -29.2 * liftScale))
            stemPath.addCurve(to: CGPoint(x: 5.8 * liftScale, y: 6.0),
                              control1: CGPoint(x: 5.4 * liftScale, y: -14.0 * liftScale),
                              control2: CGPoint(x: 5.5 * liftScale, y: -4.0 * liftScale))
            stemPath.closeSubpath()
            let leafPath = livePlushOvalLeafPath(len: leafLen, hw: leafHW)

            if outlineOnly {
                guard whiteOutlineEnabled() else { return }
                ctx.saveGState()
                ctx.setStrokeColor(blackOutlineColor.cgColor)
                ctx.setLineWidth(blackOutlineWidth * 2.0)
                ctx.setLineJoin(.round)
                ctx.saveGState()
                ctx.translateBy(x: center.x + base.x, y: center.y + base.y)
                ctx.rotate(by: stemRot)
                ctx.addPath(stemPath); ctx.strokePath()
                ctx.restoreGState()
                ctx.saveGState()
                ctx.translateBy(x: center.x + leafBase.x, y: center.y + leafBase.y)
                ctx.rotate(by: leafRot)
                ctx.addPath(leafPath); ctx.strokePath()
                ctx.restoreGState()
                ctx.restoreGState()
                return
            }
            ctx.saveGState()
            ctx.translateBy(x: center.x + base.x, y: center.y + base.y)
            ctx.rotate(by: stemRot)
            drawPlushStem(in: ctx, path: stemPath, pal: pal)
            ctx.restoreGState()

            ctx.saveGState()
            ctx.translateBy(x: center.x + leafBase.x, y: center.y + leafBase.y)
            ctx.rotate(by: leafRot)
            drawThickPlushLeaf(in: ctx, path: leafPath, len: leafLen, hw: leafHW, pal: pal, drawCrease: false, dropShadow: true)
            // Signature embroidered dark forest-green central vein + 2 pairs of branching V-veins (STAYREAL Images #8 & #10!)
            ctx.saveGState()
            ctx.addPath(leafPath); ctx.clip()
            ctx.setLineCap(.round)
            // Soft debossed shadow highlight under veins
            let drawVeins: (CGColor, CGFloat, CGFloat) -> Void = { col, lw, dy in
                ctx.setStrokeColor(col)
                ctx.setLineWidth(lw)
                // Central midrib vein
                ctx.move(to: CGPoint(x: 0, y: -leafLen * 0.16 + dy))
                ctx.addLine(to: CGPoint(x: 0, y: -leafLen * 0.78 + dy))
                // Pair 1 (lower branching V-veins)
                ctx.move(to: CGPoint(x: -1.8, y: -leafLen * 0.34 + dy))
                ctx.addLine(to: CGPoint(x: -leafHW * 0.56, y: -leafLen * 0.50 + dy))
                ctx.move(to: CGPoint(x: 1.8, y: -leafLen * 0.34 + dy))
                ctx.addLine(to: CGPoint(x: leafHW * 0.56, y: -leafLen * 0.50 + dy))
                // Pair 2 (upper branching V-veins)
                ctx.move(to: CGPoint(x: -1.6, y: -leafLen * 0.54 + dy))
                ctx.addLine(to: CGPoint(x: -leafHW * 0.48, y: -leafLen * 0.69 + dy))
                ctx.move(to: CGPoint(x: 1.6, y: -leafLen * 0.54 + dy))
                ctx.addLine(to: CGPoint(x: leafHW * 0.48, y: -leafLen * 0.69 + dy))
                ctx.strokePath()
            }
            drawVeins(liveColor(0x52B87A, 0.32), 3.4, 1.0)
            drawVeins(liveColor(0x0D4020, 0.88), 2.1, 0.0)
            ctx.restoreGState()
            ctx.restoreGState()
            return
        }

        // ---- Red Apple: visible plump curved brown stem (leaning slightly left) + ONE big plush emerald leaf right ----
        if id == "red-apple" {
            let crownY: CGFloat = (-44.5 + scruff * 4.0) + lieS * 10.5
            let base = projectHead3D(x: 0.0, y: crownY, z: -1.0, yawRad: yawRad, pitchRad: pitchRad).pt
            let sway = sin(physics.time * 2.55) * 0.08 + sin(physics.time * 4.9 + 0.5) * 0.02
            let stemRot = -0.14 + twitch * 1.4 + sway * 0.45 + musicBounce * 0.4
            let leafRot = (id == "red-apple" ? 0.96 : 0.90) + foldOut * 0.38 + squashLag * 0.55 - twitch * 3.8 + sway + musicBounce
            let leafLen: CGFloat = 35.0 * liftScale, leafHW: CGFloat = 14.5 * liftScale
            let stemPath = CGMutablePath()
            stemPath.move(to: CGPoint(x: -4.4, y: 5.0))
            stemPath.addQuadCurve(to: CGPoint(x: -4.0, y: -19.5 * liftScale), control: CGPoint(x: -5.4, y: -8.0 * liftScale))
            stemPath.addQuadCurve(to: CGPoint(x: 4.8, y: -19.0 * liftScale), control: CGPoint(x: 0.4, y: -22.5 * liftScale))
            stemPath.addQuadCurve(to: CGPoint(x: 4.2, y: 5.0), control: CGPoint(x: 3.4, y: -7.0 * liftScale))
            stemPath.closeSubpath()
            let leafPath = livePlushOvalLeafPath(len: leafLen, hw: leafHW)

            if outlineOnly {
                guard whiteOutlineEnabled() else { return }
                ctx.saveGState()
                ctx.setStrokeColor(blackOutlineColor.cgColor)
                ctx.setLineWidth(blackOutlineWidth * 2.0)
                ctx.setLineJoin(.round)
                ctx.saveGState()
                ctx.translateBy(x: center.x + base.x, y: center.y + base.y)
                ctx.rotate(by: stemRot)
                ctx.addPath(stemPath); ctx.strokePath()
                ctx.restoreGState()
                ctx.saveGState()
                ctx.translateBy(x: center.x + base.x + 3.0, y: center.y + base.y - 3.5)
                ctx.rotate(by: leafRot)
                ctx.addPath(leafPath); ctx.strokePath()
                ctx.restoreGState()
                ctx.restoreGState()
                return
            }
            ctx.saveGState()
            ctx.translateBy(x: center.x + base.x, y: center.y + base.y)
            ctx.rotate(by: stemRot)
            drawPlushStem(in: ctx, path: stemPath, pal: pal)
            ctx.restoreGState()

            ctx.saveGState()
            ctx.translateBy(x: center.x + base.x + 3.0, y: center.y + base.y - 3.5)
            ctx.rotate(by: leafRot)
            drawThickPlushLeaf(in: ctx, path: leafPath, len: leafLen, hw: leafHW, pal: pal, drawCrease: true, dropShadow: true)
            ctx.restoreGState()
            return
        }

        // ---- Sweet Peach: visible round plush brown nub ON TOP of TWO pillowy lime-green horizontal leaves (`mojo_01.jpg`) ----
        if id == "sweet-peach" {
            let crownY: CGFloat = (-46.0 + scruff * 4.0) + lieS * 10.5
            let base = projectHead3D(x: 0.0, y: crownY, z: -0.5, yawRad: yawRad, pitchRad: pitchRad).pt
            let lSway = sin(physics.time * 2.65) * 0.075
            let rSway = -sin(physics.time * 2.40 + 0.9) * 0.075
            let lRot = -(1.28 + foldOut * 0.25 + squashLag * 0.4) + twitch * 3.5 + lSway - musicBounce * 0.8
            let rRot = +(1.28 + foldOut * 0.25 + squashLag * 0.4) - twitch * 3.5 + rSway + musicBounce * 0.8
            let leafLen: CGFloat = 31.0 * liftScale, leafHW: CGFloat = 13.0 * liftScale
            let leafPath = livePlushOvalLeafPath(len: leafLen, hw: leafHW)
            let nub = CGPath(roundedRect: CGRect(x: -6.2, y: -13.5 * liftScale, width: 12.4, height: 13.5 * liftScale),
                             cornerWidth: 5.6, cornerHeight: 5.6, transform: nil)

            if outlineOnly {
                guard whiteOutlineEnabled() else { return }
                ctx.saveGState()
                ctx.setStrokeColor(blackOutlineColor.cgColor)
                ctx.setLineWidth(blackOutlineWidth * 2.0)
                ctx.setLineJoin(.round)
                for (dx, rot) in [(-2.0, lRot), (2.0, rRot)] as [(CGFloat, CGFloat)] {
                    ctx.saveGState()
                    ctx.translateBy(x: center.x + base.x + dx, y: center.y + base.y + 4.0)
                    ctx.rotate(by: rot)
                    ctx.addPath(leafPath); ctx.strokePath()
                    ctx.restoreGState()
                }
                ctx.saveGState()
                ctx.translateBy(x: center.x + base.x, y: center.y + base.y - 4.5)
                ctx.addPath(nub); ctx.strokePath()
                ctx.restoreGState()
                ctx.restoreGState()
                return
            }
            for (dx, rot) in [(-2.0, lRot), (2.0, rRot)] as [(CGFloat, CGFloat)] {
                ctx.saveGState()
                ctx.translateBy(x: center.x + base.x + dx, y: center.y + base.y + 4.0)
                ctx.rotate(by: rot)
                drawThickPlushLeaf(in: ctx, path: leafPath, len: leafLen, hw: leafHW, pal: pal, drawCrease: false, dropShadow: true)
                ctx.restoreGState()
            }
            // Round brown plush peach nub proudly perched ON TOP of the twin lime leaves (`mojo_01.jpg`!)
            ctx.saveGState()
            ctx.translateBy(x: center.x + base.x, y: center.y + base.y - 4.5)
            drawPlushStem(in: ctx, path: nub, pal: pal)
            ctx.restoreGState()
            return
        }

        // ---- Shy Strawberry: upright plush stem + back side petals (front draping 3 petals draw IN FRONT of berry forehead in drawLiveMojoFace!) ----
        if id == "shy-strawberry" {
            let crownY: CGFloat = (-43.5 + scruff * 4.0) + lieS * 10.5
            let base = projectHead3D(x: 0.0, y: crownY, z: 2.0, yawRad: yawRad * 0.72, pitchRad: pitchRad * 0.72).pt
            let sway = sin(physics.time * 2.60) * 0.065
            let stemRot = twitch * 2.2 + sway + musicBounce * 0.65
            let flair = foldOut * 0.24 + squashLag * 0.35
            let sidePetals: [(CGFloat, CGFloat, CGFloat, CGFloat)] = [
                (-3.0, -(1.32 - flair) + twitch * 2.6 + sway, 42.0 * liftScale, 14.2 * liftScale),
                (3.0, (1.32 - flair) - twitch * 2.6 - sway, 42.0 * liftScale, 14.2 * liftScale)
            ]
            let stemPath = CGMutablePath()
            stemPath.addRoundedRect(in: CGRect(x: -5.4, y: -19.5 * liftScale, width: 10.8, height: 21.5 * liftScale),
                                    cornerWidth: 4.5, cornerHeight: 4.5)
            if outlineOnly {
                guard whiteOutlineEnabled() else { return }
                ctx.saveGState()
                ctx.setStrokeColor(blackOutlineColor.cgColor)
                ctx.setLineWidth(blackOutlineWidth * 2.0)
                ctx.setLineJoin(.round)
                ctx.saveGState()
                ctx.translateBy(x: center.x + base.x, y: center.y + base.y)
                ctx.rotate(by: stemRot)
                ctx.addPath(stemPath); ctx.strokePath()
                ctx.restoreGState()
                for (dx, rot, len, hw) in sidePetals {
                    ctx.saveGState()
                    ctx.translateBy(x: center.x + base.x + dx, y: center.y + base.y + 1.0)
                    ctx.rotate(by: rot)
                    ctx.addPath(livePlushOvalLeafPath(len: len, hw: hw)); ctx.strokePath()
                    ctx.restoreGState()
                }
                ctx.restoreGState()
                return
            }
            ctx.saveGState()
            ctx.translateBy(x: center.x + base.x, y: center.y + base.y)
            ctx.rotate(by: stemRot)
            drawThickPlushLeaf(in: ctx, path: stemPath, len: 20.0 * liftScale, hw: 5.5, pal: pal, drawCrease: false, dropShadow: false)
            ctx.restoreGState()
            for (dx, rot, len, hw) in sidePetals {
                ctx.saveGState()
                ctx.translateBy(x: center.x + base.x + dx, y: center.y + base.y + 1.0)
                ctx.rotate(by: rot)
                drawThickPlushLeaf(in: ctx, path: livePlushOvalLeafPath(len: len, hw: hw), len: len, hw: hw, pal: pal, drawCrease: false, dropShadow: true)
                ctx.restoreGState()
            }
            return
        }

        // ---- Banana Bro (1:1 STAYREAL Images #11-#13): wide blocky fuzzy cocoa-taupe crown stalk atop the tall right neck
        //      + chubby rounded cocoa-taupe plush tip nub on the lower-left tip! ----
        if id == "banana-bro" {
            let bScale: CGFloat = liftScale * 1.15
            let crownY: CGFloat = (-50.0 + scruff * 5.0) + lieS * 12.0
            let base = projectHead3D(x: 37.5, y: crownY, z: 0.0, yawRad: yawRad * 0.5, pitchRad: pitchRad * 0.5).pt
            let tipBase = projectHead3D(x: -59.5, y: 9.0 + lieS * 8.0, z: 0.0, yawRad: yawRad * 0.45, pitchRad: pitchRad * 0.45).pt
            let sway = sin(physics.time * 2.4) * 0.06
            let rot = -0.06 + twitch * 2.4 + sway + musicBounce * 0.55
            // Wide chubby rounded-trapezoid cocoa-taupe plush crown stalk (slightly wider than neck, Images #11 & #12!)
            let stalk = CGMutablePath()
            stalk.move(to: CGPoint(x: -11.5 * bScale, y: 4.5))
            stalk.addCurve(to: CGPoint(x: -15.4 * bScale, y: -16.8 * bScale),
                           control1: CGPoint(x: -13.2 * bScale, y: -2.0 * bScale),
                           control2: CGPoint(x: -17.4 * bScale, y: -10.5 * bScale))
            stalk.addCurve(to: CGPoint(x: 15.2 * bScale, y: -17.8 * bScale),
                           control1: CGPoint(x: -9.8 * bScale, y: -23.0 * bScale),
                           control2: CGPoint(x: 9.5 * bScale, y: -24.0 * bScale))
            stalk.addCurve(to: CGPoint(x: 11.8 * bScale, y: 4.5),
                           control1: CGPoint(x: 17.6 * bScale, y: -11.2 * bScale),
                           control2: CGPoint(x: 13.8 * bScale, y: -2.0 * bScale))
            stalk.closeSubpath()

            // Chubby rounded cocoa-taupe plush tip cap seated flush on the lower-left banana tip (Image #11!)
            let nub = CGMutablePath()
            nub.move(to: CGPoint(x: 4.2, y: -10.2 * bScale))
            nub.addCurve(to: CGPoint(x: -14.8 * bScale, y: -1.8 * bScale),
                         control1: CGPoint(x: -5.5 * bScale, y: -12.8 * bScale),
                         control2: CGPoint(x: -15.4 * bScale, y: -9.0 * bScale))
            nub.addCurve(to: CGPoint(x: 2.0, y: 11.2 * bScale),
                         control1: CGPoint(x: -14.4 * bScale, y: 6.5 * bScale),
                         control2: CGPoint(x: -6.5 * bScale, y: 12.6 * bScale))
            nub.addQuadCurve(to: CGPoint(x: 4.2, y: -10.2 * bScale),
                             control: CGPoint(x: 6.5, y: 0.5))
            nub.closeSubpath()

            if outlineOnly {
                guard whiteOutlineEnabled() else { return }
                ctx.saveGState()
                ctx.setStrokeColor(blackOutlineColor.cgColor)
                ctx.setLineWidth(blackOutlineWidth * 2.0)
                ctx.setLineJoin(.round)
                ctx.saveGState()
                ctx.translateBy(x: center.x + base.x, y: center.y + base.y)
                ctx.rotate(by: rot)
                ctx.addPath(stalk); ctx.strokePath()
                ctx.restoreGState()
                ctx.saveGState()
                ctx.translateBy(x: center.x + tipBase.x, y: center.y + tipBase.y)
                ctx.rotate(by: -0.35)
                ctx.addPath(nub); ctx.strokePath()
                ctx.restoreGState()
                ctx.restoreGState()
                return
            }
            ctx.saveGState()
            ctx.translateBy(x: center.x + base.x, y: center.y + base.y)
            ctx.rotate(by: rot)
            drawPlushStem(in: ctx, path: stalk, pal: pal)
            ctx.restoreGState()

            ctx.saveGState()
            ctx.translateBy(x: center.x + tipBase.x, y: center.y + tipBase.y)
            ctx.rotate(by: -0.35)
            drawPlushStem(in: ctx, path: nub, pal: pal)
            ctx.restoreGState()
            return
        }

        // ---- Cherry Twins: twin curved thick plush green stems meeting in Y-apex + single plush leaf fanning left (`mojo_01.jpg`) ----
        if id == "cherry-twins" {
            let crownY: CGFloat = (-17.0 - scruff * 6.0) + lieS * 11.0
            let sway = sin(physics.time * 2.55) * 0.08 + musicBounce * 0.55
            let apex = projectHead3D(x: 6.0 + sway * 14.0, y: crownY - 40.0 * liftScale, z: 0.0, yawRad: yawRad * 0.6, pitchRad: pitchRad * 0.6).pt
            let lRoot = projectHead3D(x: -26.5, y: crownY + 2.0, z: 0.0, yawRad: yawRad * 0.5, pitchRad: pitchRad * 0.5).pt
            let rRoot = projectHead3D(x: 26.5, y: crownY + 2.0, z: 0.0, yawRad: yawRad * 0.5, pitchRad: pitchRad * 0.5).pt
            let stemW: CGFloat = 10.0 * liftScale
            let lCurve = CGMutablePath()
            lCurve.move(to: CGPoint(x: center.x + lRoot.x, y: center.y + lRoot.y))
            lCurve.addQuadCurve(to: CGPoint(x: center.x + apex.x, y: center.y + apex.y),
                                control: CGPoint(x: center.x + lRoot.x * 0.68, y: center.y + crownY - 24.0 * liftScale))
            let rCurve = CGMutablePath()
            rCurve.move(to: CGPoint(x: center.x + rRoot.x, y: center.y + rRoot.y))
            rCurve.addQuadCurve(to: CGPoint(x: center.x + apex.x, y: center.y + apex.y),
                                control: CGPoint(x: center.x + rRoot.x * 0.72, y: center.y + crownY - 24.0 * liftScale))
            let lStem = lCurve.copy(strokingWithWidth: stemW, lineCap: .round, lineJoin: .round, miterLimit: 2)
            let rStem = rCurve.copy(strokingWithWidth: stemW, lineCap: .round, lineJoin: .round, miterLimit: 2)
            let leafLen: CGFloat = 31.0 * liftScale, leafHW: CGFloat = 12.2 * liftScale
            let leafRot = -(1.12 + foldOut * 0.35 + squashLag * 0.45) + twitch * 3.8 + sway
            let leafPath = livePlushOvalLeafPath(len: leafLen, hw: leafHW)
            let capDot = CGPath(roundedRect: CGRect(x: center.x + apex.x - 7.5, y: center.y + apex.y - 6.5, width: 15.0, height: 11.5),
                                cornerWidth: 5.0, cornerHeight: 5.0, transform: nil)
            if outlineOnly {
                guard whiteOutlineEnabled() else { return }
                ctx.saveGState()
                ctx.setStrokeColor(blackOutlineColor.cgColor)
                ctx.setLineWidth(blackOutlineWidth * 2.0)
                ctx.setLineJoin(.round)
                ctx.addPath(lStem); ctx.strokePath()
                ctx.addPath(rStem); ctx.strokePath()
                ctx.addPath(capDot); ctx.strokePath()
                ctx.saveGState()
                ctx.translateBy(x: center.x + apex.x - 1.0, y: center.y + apex.y + 4.0)
                ctx.rotate(by: leafRot)
                ctx.addPath(leafPath); ctx.strokePath()
                ctx.restoreGState()
                ctx.restoreGState()
                return
            }
            let greenPal = LiveMojoPalette(top: pal.leaf[0], mid: pal.leaf[1], bottom: pal.leaf[2], leaf: pal.leaf, blush: pal.blush, iris: pal.iris)
            liveVelvet(in: ctx, path: lStem, pal: greenPal, shadow: false)
            liveVelvet(in: ctx, path: rStem, pal: greenPal, shadow: false)
            liveVelvet(in: ctx, path: capDot, pal: greenPal, shadow: false)
            drawSoftPlushEdge(in: ctx, path: lStem, edgeCol: pal.leaf[2], rimWidth: 1.2)
            drawSoftPlushEdge(in: ctx, path: rStem, edgeCol: pal.leaf[2], rimWidth: 1.2)
            ctx.saveGState()
            ctx.translateBy(x: center.x + apex.x - 1.0, y: center.y + apex.y + 4.0)
            ctx.rotate(by: leafRot)
            drawThickPlushLeaf(in: ctx, path: leafPath, len: leafLen, hw: leafHW, pal: pal, drawCrease: true, dropShadow: true)
            ctx.restoreGState()
            return
        }

        // ---- Little Chili: upright plush green chili stalk + puffy crimson ribbon bow (`mojo_12.jpg`, front scalloped calyx in drawLiveMojoFace!) ----
        if id == "little-chili" {
            let crownY: CGFloat = (-46.0 + scruff * 4.0) + lieS * 10.5
            let base = projectHead3D(x: 0.0, y: crownY, z: 0.0, yawRad: yawRad * 0.72, pitchRad: pitchRad * 0.72).pt
            let sway = sin(physics.time * 2.75) * 0.08
            let rot = 0.08 + twitch * 2.8 + sway + musicBounce * 0.65
            let stalk = CGMutablePath()
            stalk.move(to: CGPoint(x: -5.0, y: 4.0))
            stalk.addQuadCurve(to: CGPoint(x: -2.0, y: -23.0 * liftScale), control: CGPoint(x: -6.5, y: -10.0 * liftScale))
            stalk.addQuadCurve(to: CGPoint(x: 9.0, y: -21.0 * liftScale), control: CGPoint(x: 4.0, y: -27.5 * liftScale))
            stalk.addQuadCurve(to: CGPoint(x: 5.0, y: 4.0), control: CGPoint(x: 4.5, y: -9.0 * liftScale))
            stalk.closeSubpath()
            // Puffy red plush bow sitting playfully on the chili crown (exact detail from mojo_12.jpg!)
            let bowL = livePlushOvalLeafPath(len: 20.0 * liftScale, hw: 10.5 * liftScale)
            let bowR = livePlushOvalLeafPath(len: 20.0 * liftScale, hw: 10.5 * liftScale)
            let knot = CGPath(ellipseIn: CGRect(x: -6.0, y: -15.5 * liftScale, width: 12.0, height: 11.0), transform: nil)
            if outlineOnly {
                guard whiteOutlineEnabled() else { return }
                ctx.saveGState()
                ctx.setStrokeColor(blackOutlineColor.cgColor)
                ctx.setLineWidth(blackOutlineWidth * 2.0)
                ctx.setLineJoin(.round)
                ctx.translateBy(x: center.x + base.x, y: center.y + base.y)
                ctx.rotate(by: rot)
                ctx.addPath(stalk); ctx.strokePath()
                ctx.saveGState(); ctx.translateBy(x: 4.0, y: -8.0 * liftScale); ctx.rotate(by: -0.95); ctx.addPath(bowL); ctx.strokePath(); ctx.restoreGState()
                ctx.saveGState(); ctx.translateBy(x: 6.0, y: -8.0 * liftScale); ctx.rotate(by: 0.95); ctx.addPath(bowR); ctx.strokePath(); ctx.restoreGState()
                ctx.addPath(knot); ctx.strokePath()
                ctx.restoreGState()
                return
            }
            ctx.saveGState()
            ctx.translateBy(x: center.x + base.x, y: center.y + base.y)
            ctx.rotate(by: rot)
            drawThickPlushLeaf(in: ctx, path: stalk, len: 24.0 * liftScale, hw: 6.5, pal: pal, drawCrease: false, dropShadow: false)
            let bowPal = LiveMojoPalette(top: liveColor(0xFF4452), mid: liveColor(0xDF1828), bottom: liveColor(0x9C0814),
                                         leaf: [liveColor(0xFF4452), liveColor(0xDF1828), liveColor(0x9C0814)], blush: pal.blush, iris: pal.iris)
            ctx.saveGState(); ctx.translateBy(x: 4.0, y: -8.0 * liftScale); ctx.rotate(by: -0.95)
            drawThickPlushLeaf(in: ctx, path: bowL, len: 20.0 * liftScale, hw: 10.5 * liftScale, pal: bowPal, drawCrease: false, dropShadow: true)
            ctx.restoreGState()
            ctx.saveGState(); ctx.translateBy(x: 6.0, y: -8.0 * liftScale); ctx.rotate(by: 0.95)
            drawThickPlushLeaf(in: ctx, path: bowR, len: 20.0 * liftScale, hw: 10.5 * liftScale, pal: bowPal, drawCrease: false, dropShadow: true)
            ctx.restoreGState()
            liveVelvet(in: ctx, path: knot, pal: bowPal, shadow: true)
            ctx.restoreGState()
            return
        }

        // ---- Acoustic Guitar (Image #1 & #2): chunky chocolate-brown plush fretboard + 4 white strings + wide rounded headstock w/ 6 silver 3x2 tuning pegs ----
        if id == "acoustic-guitar" {
            let gSc: CGFloat = 1.0 - scruff * 0.16
            let crownY: CGFloat = (-43.0 + scruff * 1.0) + lieS * 11.0
            let base = projectHead3D(x: 0.0, y: crownY, z: -0.5, yawRad: yawRad * 0.55, pitchRad: pitchRad * 0.55).pt
            let sway = sin(physics.time * 2.35) * 0.05 + musicBounce * 0.85
            let rot = twitch * 2.2 + yawRad * 0.14 + sway
            let neckH: CGFloat = 30.0 * gSc
            let hsY = -neckH
            let neckPath = CGMutablePath()
            neckPath.move(to: CGPoint(x: -13.5, y: 14.0))
            neckPath.addCurve(to: CGPoint(x: -11.0, y: hsY + 2.0), control1: CGPoint(x: -11.8, y: 2.0), control2: CGPoint(x: -10.5, y: hsY + 12.0))
            neckPath.addLine(to: CGPoint(x: 11.0, y: hsY + 2.0))
            neckPath.addCurve(to: CGPoint(x: 13.5, y: 14.0), control1: CGPoint(x: 10.5, y: hsY + 12.0), control2: CGPoint(x: 11.8, y: 2.0))
            neckPath.closeSubpath()
            let hsH: CGFloat = 34.0 * gSc
            let headPath = CGMutablePath()
            headPath.move(to: CGPoint(x: -11.2, y: hsY + 3.0))
            headPath.addCurve(to: CGPoint(x: -16.0, y: hsY - hsH * 0.72),
                              control1: CGPoint(x: -15.2, y: hsY - hsH * 0.14),
                              control2: CGPoint(x: -16.8, y: hsY - hsH * 0.45))
            headPath.addCurve(to: CGPoint(x: 0.0, y: hsY - hsH),
                              control1: CGPoint(x: -15.2, y: hsY - hsH * 0.96),
                              control2: CGPoint(x: -8.2, y: hsY - hsH))
            headPath.addCurve(to: CGPoint(x: 16.0, y: hsY - hsH * 0.72),
                              control1: CGPoint(x: 8.2, y: hsY - hsH),
                              control2: CGPoint(x: 15.2, y: hsY - hsH * 0.96))
            headPath.addCurve(to: CGPoint(x: 11.2, y: hsY + 3.0),
                              control1: CGPoint(x: 16.8, y: hsY - hsH * 0.45),
                              control2: CGPoint(x: 15.2, y: hsY - hsH * 0.14))
            headPath.closeSubpath()

            if outlineOnly {
                guard whiteOutlineEnabled() else { return }
                ctx.saveGState()
                ctx.setStrokeColor(blackOutlineColor.cgColor)
                ctx.setLineWidth(blackOutlineWidth * 2.0)
                ctx.setLineJoin(.round)
                ctx.translateBy(x: center.x + base.x, y: center.y + base.y)
                ctx.rotate(by: rot)
                ctx.addPath(neckPath); ctx.strokePath()
                ctx.addPath(headPath); ctx.strokePath()
                ctx.restoreGState()
                return
            }
            let brownPal = LiveMojoPalette(top: pal.leaf[0], mid: pal.leaf[1], bottom: pal.leaf[2], leaf: pal.leaf, blush: pal.blush, iris: pal.iris)
            let darkHeadPal = LiveMojoPalette(top: liveColor(0x7B4E31), mid: liveColor(0x5A351F), bottom: liveColor(0x3B2011), leaf: pal.leaf, blush: pal.blush, iris: pal.iris)
            ctx.saveGState()
            ctx.translateBy(x: center.x + base.x, y: center.y + base.y)
            ctx.rotate(by: rot)
            liveVelvet(in: ctx, path: neckPath, pal: brownPal, shadow: false)
            ctx.saveGState()
            ctx.addPath(neckPath); ctx.clip()
            ctx.setFillColor(liveColor(0x8E5D3D, 0.72))
            ctx.fill(CGRect(x: -8.6, y: hsY, width: 17.2, height: neckH + 12.0))
            ctx.setStrokeColor(NSColor.white.withAlphaComponent(0.84).cgColor)
            ctx.setLineWidth(1.05)
            for frac in [0.32, 0.68] as [CGFloat] {
                let fy = 4.0 - frac * (neckH + 2.0)
                ctx.move(to: CGPoint(x: -9.5, y: fy)); ctx.addLine(to: CGPoint(x: 9.5, y: fy)); ctx.strokePath()
            }
            ctx.setStrokeColor(NSColor.white.withAlphaComponent(0.92).cgColor)
            ctx.setLineWidth(1.15)
            for k in 0..<4 {
                let sx = (CGFloat(k) - 1.5) * 4.2
                ctx.move(to: CGPoint(x: sx, y: 12.0))
                ctx.addLine(to: CGPoint(x: sx * 0.92, y: hsY))
                ctx.strokePath()
            }
            ctx.restoreGState()
            drawSoftPlushEdge(in: ctx, path: neckPath, edgeCol: pal.leaf[2], rimWidth: 1.3)

            liveVelvet(in: ctx, path: headPath, pal: darkHeadPal, shadow: true)
            drawSoftPlushEdge(in: ctx, path: headPath, edgeCol: pal.leaf[2], rimWidth: 1.4)
            for row in 0..<3 {
                let py = hsY - (6.8 + CGFloat(row) * 8.6) * gSc
                for side in [-1.0, 1.0] as [CGFloat] {
                    let px = side * (6.2 + CGFloat(row) * 0.35)
                    ctx.setFillColor(liveColor(0xE2E8F0))
                    ctx.fillEllipse(in: CGRect(x: px - 3.2, y: py - 3.2, width: 6.4, height: 6.4))
                    ctx.setFillColor(liveColor(0x5A606C))
                    ctx.fillEllipse(in: CGRect(x: px - 2.0, y: py - 2.0, width: 4.0, height: 4.0))
                    ctx.setFillColor(NSColor.white.withAlphaComponent(0.65).cgColor)
                    ctx.fillEllipse(in: CGRect(x: px - 1.4, y: py - 1.6, width: 1.4, height: 1.4))
                }
            }
            ctx.restoreGState()
            return
        }

        // ---- Bass Bro: right-slanted jet-black plush fretboard (3 white strings + 3 frets) + curved crimson Fender headstock w/ 3 silver pegs (Images #3-#5) ----
        if id == "bass-bro" {
            let bassScale: CGFloat = 1.0 - scruff * 0.22
            let crownY: CGFloat = (-28.5 + scruff * 7.0) + lieS * 10.5
            let base = projectHead3D(x: 3.5, y: crownY, z: -0.5, yawRad: yawRad * 0.55, pitchRad: pitchRad * 0.55).pt
            let sway = sin(physics.time * 2.4) * 0.052 + musicBounce * 0.95
            let rot = 0.13 + twitch * 2.4 + yawRad * 0.16 + sway
            let neckH: CGFloat = 35.0 * bassScale
            let neckPath = CGMutablePath()
            neckPath.move(to: CGPoint(x: -11.5 * bassScale, y: 12.0 * bassScale))
            neckPath.addLine(to: CGPoint(x: -9.0 * bassScale, y: -neckH))
            neckPath.addLine(to: CGPoint(x: 9.0 * bassScale, y: -neckH))
            neckPath.addLine(to: CGPoint(x: 11.5 * bassScale, y: 12.0 * bassScale))
            neckPath.closeSubpath()

            // Iconic chunky curved crimson Fender P-Bass headstock (Image #3!)
            let hsY = -neckH
            let headPath = CGMutablePath()
            headPath.move(to: CGPoint(x: -9.5 * bassScale, y: hsY + 2.5 * bassScale))
            headPath.addCurve(to: CGPoint(x: -13.5 * bassScale, y: hsY - 19.0 * bassScale),
                              control1: CGPoint(x: -14.8 * bassScale, y: hsY - 4.0 * bassScale),
                              control2: CGPoint(x: -15.6 * bassScale, y: hsY - 12.0 * bassScale))
            headPath.addCurve(to: CGPoint(x: 3.5 * bassScale, y: hsY - 34.5 * bassScale),
                              control1: CGPoint(x: -11.0 * bassScale, y: hsY - 29.0 * bassScale),
                              control2: CGPoint(x: -5.0 * bassScale, y: hsY - 35.5 * bassScale))
            headPath.addCurve(to: CGPoint(x: 14.5 * bassScale, y: hsY - 20.5 * bassScale),
                              control1: CGPoint(x: 12.0 * bassScale, y: hsY - 33.5 * bassScale),
                              control2: CGPoint(x: 16.5 * bassScale, y: hsY - 27.0 * bassScale))
            // Classic Fender concave wave on right lower headstock side
            headPath.addCurve(to: CGPoint(x: 12.5 * bassScale, y: hsY - 6.0 * bassScale),
                              control1: CGPoint(x: 12.0 * bassScale, y: hsY - 15.0 * bassScale),
                              control2: CGPoint(x: 14.8 * bassScale, y: hsY - 10.5 * bassScale))
            headPath.addCurve(to: CGPoint(x: 9.5 * bassScale, y: hsY + 2.5 * bassScale),
                              control1: CGPoint(x: 10.5 * bassScale, y: hsY - 2.0 * bassScale),
                              control2: CGPoint(x: 9.8 * bassScale, y: hsY + 0.5 * bassScale))
            headPath.closeSubpath()

            if outlineOnly {
                guard whiteOutlineEnabled() else { return }
                ctx.saveGState()
                ctx.setStrokeColor(blackOutlineColor.cgColor)
                ctx.setLineWidth(blackOutlineWidth * 2.0)
                ctx.setLineJoin(.round)
                ctx.translateBy(x: center.x + base.x, y: center.y + base.y)
                ctx.rotate(by: rot)
                ctx.addPath(neckPath); ctx.strokePath()
                ctx.addPath(headPath); ctx.strokePath()
                ctx.restoreGState()
                return
            }
            ctx.saveGState()
            ctx.translateBy(x: center.x + base.x, y: center.y + base.y)
            ctx.rotate(by: rot)

            // Jet-black fuzzy plush fretboard
            let neckPal = LiveMojoPalette(top: pal.leaf[0], mid: pal.leaf[1], bottom: pal.leaf[2], leaf: pal.leaf, blush: pal.blush, iris: pal.iris)
            liveVelvet(in: ctx, path: neckPath, pal: neckPal, shadow: false)
            drawSoftPlushEdge(in: ctx, path: neckPath, edgeCol: pal.leaf[2], rimWidth: 1.0)
            // Crisp bold embroidered white frets (3) & white vertical bass strings (3) matching Images #3 & #5!
            ctx.saveGState()
            ctx.addPath(neckPath)
            ctx.clip()
            ctx.setStrokeColor(NSColor.white.withAlphaComponent(0.92).cgColor)
            ctx.setLineWidth(1.55)
            for frac in [0.18, 0.48, 0.78] as [CGFloat] {
                let fy = 9.0 * bassScale - frac * (neckH + 8.0 * bassScale)
                ctx.move(to: CGPoint(x: -13.0, y: fy)); ctx.addLine(to: CGPoint(x: 13.0, y: fy)); ctx.strokePath()
            }
            ctx.setStrokeColor(NSColor.white.withAlphaComponent(0.94).cgColor)
            ctx.setLineWidth(1.55)
            for k in [-1, 0, 1] {
                let f = CGFloat(k)
                ctx.move(to: CGPoint(x: f * 5.8 * bassScale, y: 12.5 * bassScale))
                ctx.addLine(to: CGPoint(x: f * 4.7 * bassScale, y: -neckH - 1.0))
                ctx.strokePath()
            }
            ctx.restoreGState()

            // Plush crimson curved Fender bass headstock + 3 stacked metallic-silver embroidered tuning pegs
            liveVelvet(in: ctx, path: headPath, pal: pal, shadow: true)
            drawSoftPlushEdge(in: ctx, path: headPath, edgeCol: pal.mid, rimWidth: 1.4)
            for k in 0..<3 {
                let py = hsY - (8.8 + CGFloat(k) * 9.0) * bassScale
                let px: CGFloat = (-3.6 + CGFloat(k) * 2.2) * bassScale
                ctx.setFillColor(liveColor(0x464B54))
                ctx.fillEllipse(in: CGRect(x: px - 3.6 * bassScale, y: py - 3.6 * bassScale, width: 7.2 * bassScale, height: 7.2 * bassScale))
                ctx.setFillColor(liveColor(0xE2E6EE))
                ctx.fillEllipse(in: CGRect(x: px - 2.6 * bassScale, y: py - 2.6 * bassScale, width: 5.2 * bassScale, height: 5.2 * bassScale))
                ctx.setFillColor(liveColor(0xA6AEBA))
                ctx.fillEllipse(in: CGRect(x: px - 1.2 * bassScale, y: py - 1.2 * bassScale, width: 2.4 * bassScale, height: 2.4 * bassScale))
            }
            ctx.restoreGState()
            return
        }

        // ---- Golden Shrimp: intact plump heart-shaped coral-red plush tail fin w/ 3 dark crimson embroidered pill marks (Images #6 & #7) ----
        // At rest: perched upright on the curled C-shrimp tail.
        // When typing: follows the straightened shrimp body right down onto the keyboard to slap keys fast!
        if id == "golden-shrimp" {
            let tailScale: CGFloat = (1.0 - scruff * 0.16) * 1.12
            let st = goldenShrimpTailUncoil(physics: physics, w: 58.5, topY: -45.0, bottomY: 45.0)
            if st.u > 0.005 {
                let finOrigin = CGPoint(x: center.x + st.tipCenter.x, y: center.y + st.tipCenter.y)
                let finRot = st.tipAngle + .pi * 0.5
                drawGoldenShrimpHeartFin(in: ctx, origin: finOrigin, rot: finRot, scale: tailScale, pal: pal, outlineOnly: outlineOnly)
            } else {
                let tailY: CGFloat = (-27.0 + scruff * 4.0) + lieS * 9.5
                let base = projectHead3D(x: 23.0, y: tailY, z: -1.5, yawRad: yawRad * 0.60, pitchRad: pitchRad * 0.60).pt
                let sway = sin(physics.time * 2.55) * 0.085 + sin(physics.time * 4.9) * 0.022
                let rot = -0.15 + twitch * 3.2 + yawRad * 0.18 + sway + musicBounce * 1.15
                drawGoldenShrimpHeartFin(in: ctx, origin: CGPoint(x: center.x + base.x, y: center.y + base.y),
                                         rot: rot, scale: tailScale, pal: pal, outlineOnly: outlineOnly)
            }
            return
        }

        // ---- Pure Bunny: twin tall snowy-white plush bunny ears + signature mini STAYREAL carrot hairclip on left ear (`ref_0_00.jpg`) ----
        if id == "pure-bunny" {
            let crownY: CGFloat = (-42.0 + scruff * 4.0) + lieS * 10.5
            let lBase = projectHead3D(x: -16.5, y: crownY + 2.0, z: -1.0, yawRad: yawRad, pitchRad: pitchRad).pt
            let rBase = projectHead3D(x: 16.5, y: crownY + 2.0, z: -1.0, yawRad: yawRad, pitchRad: pitchRad).pt
            let lSway = sin(physics.time * 2.65) * 0.075
            let rSway = -sin(physics.time * 2.40 + 0.95) * 0.080
            let lRot = -(0.22 + foldOut * 0.58 + squashLag * 0.55) + twitch * 4.2 + lSway - musicBounce
            let rRot = +(0.22 + foldOut * 0.58 + squashLag * 0.55) - twitch * 4.0 + rSway + musicBounce
            let earLen: CGFloat = 46.0 * liftScale * (1.0 - foldOut * 0.06)
            let earHW: CGFloat = 12.2 * liftScale
            let earPath = CGMutablePath()
            earPath.move(to: CGPoint(x: -earHW * 0.72, y: 4.0))
            earPath.addCurve(to: CGPoint(x: -earHW, y: -earLen * 0.62),
                             control1: CGPoint(x: -earHW * 0.92, y: -earLen * 0.16),
                             control2: CGPoint(x: -earHW * 1.06, y: -earLen * 0.40))
            earPath.addCurve(to: CGPoint(x: 0.0, y: -earLen),
                             control1: CGPoint(x: -earHW * 0.96, y: -earLen * 0.90),
                             control2: CGPoint(x: -earHW * 0.52, y: -earLen))
            earPath.addCurve(to: CGPoint(x: earHW, y: -earLen * 0.62),
                             control1: CGPoint(x: earHW * 0.52, y: -earLen),
                             control2: CGPoint(x: earHW * 0.96, y: -earLen * 0.90))
            earPath.addCurve(to: CGPoint(x: earHW * 0.72, y: 4.0),
                             control1: CGPoint(x: earHW * 1.06, y: -earLen * 0.40),
                             control2: CGPoint(x: earHW * 0.92, y: -earLen * 0.16))
            earPath.closeSubpath()

            // Mini orange STAYREAL carrot hairclip pinned on the left bunny ear (`ref_0_00.jpg`!)
            let clipCarrot = CGPath(ellipseIn: CGRect(x: -11.5, y: -6.5, width: 22.0, height: 13.5), transform: nil)

            if outlineOnly {
                guard whiteOutlineEnabled() else { return }
                ctx.saveGState()
                ctx.setStrokeColor(blackOutlineColor.cgColor)
                ctx.setLineWidth(blackOutlineWidth * 2.0)
                ctx.setLineJoin(.round)
                for (b, rot) in [(lBase, lRot), (rBase, rRot)] as [(CGPoint, CGFloat)] {
                    ctx.saveGState()
                    ctx.translateBy(x: center.x + b.x, y: center.y + b.y)
                    ctx.rotate(by: rot)
                    ctx.addPath(earPath); ctx.strokePath()
                    ctx.restoreGState()
                }
                // Include carrot clip in white outline
                ctx.saveGState()
                ctx.translateBy(x: center.x + lBase.x, y: center.y + lBase.y)
                ctx.rotate(by: lRot)
                ctx.translateBy(x: -5.5, y: -15.5 * liftScale)
                ctx.rotate(by: -0.35)
                ctx.addPath(clipCarrot); ctx.strokePath()
                ctx.restoreGState()
                ctx.restoreGState()
                return
            }

            for (idx, item) in [(lBase, lRot), (rBase, rRot)].enumerated() {
                ctx.saveGState()
                ctx.translateBy(x: center.x + item.0.x, y: center.y + item.0.y)
                ctx.rotate(by: item.1)
                liveVelvet(in: ctx, path: earPath, pal: pal, shadow: false)
                drawSoftPlushEdge(in: ctx, path: earPath, edgeCol: pal.bottom, rimWidth: 1.5)
                // Pin signature mini orange STAYREAL Bubu carrot hairclip onto the left ear!
                if idx == 0 {
                    ctx.saveGState()
                    ctx.translateBy(x: -5.5, y: -15.5 * liftScale)
                    ctx.rotate(by: -0.35)
                    let carrotPal = LiveMojoPalette(top: liveColor(0xFF9632), mid: liveColor(0xEE6E10), bottom: liveColor(0xC24804),
                                                    leaf: [liveColor(0x5AC846), liveColor(0x2E9022), liveColor(0x185C12)], blush: pal.blush, iris: pal.iris)
                    // 3 tiny green plush leaf puffs on the right end of the mini carrot
                    for (dy, rotL) in [(-4.0, 0.65), (0.0, 1.55), (4.0, 2.35)] as [(CGFloat, CGFloat)] {
                        ctx.saveGState()
                        ctx.translateBy(x: 9.0, y: dy)
                        ctx.rotate(by: rotL)
                        let miniLeaf = livePlushOvalLeafPath(len: 8.5, hw: 3.4)
                        drawThickPlushLeaf(in: ctx, path: miniLeaf, len: 8.5, hw: 3.4, pal: carrotPal, drawCrease: false, dropShadow: false)
                        ctx.restoreGState()
                    }
                    liveVelvet(in: ctx, path: clipCarrot, pal: carrotPal, shadow: true)
                    ctx.restoreGState()
                }
                ctx.restoreGState()
            }
            return
        }

        // ---- Bubu Orange & Bubu Blue (100% unchanged approved 3-wave scalloped radish leaves!) ----
        let crownY: CGFloat = (-47.5 + scruff * 4.5) + lieS * 11.5
        let bubuLiftScale: CGFloat = 1.0 - scruff * 0.22
        let bubuSquashLag = (1.0 - physics.bodySquash.value) * 0.65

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
        let leftRot = -(0.54 + foldOut * 0.52 + bubuSquashLag) + twitch * 4.5 + leftSway - musicBounce
        let rightRot = +(0.45 + foldOut * 0.52 + bubuSquashLag) - twitch * 4.0 + rightSway + musicBounce
        let midRot = -0.04 + twitch * 2.2 + yawRad * 0.28 + midSway + musicBounce * 0.65

        // Gentle 5% trim from full STAYREAL plush crown while preserving pure round tops & varied widths
        let leftLeaf = LeafSpec(base: leftBase, rot: leftRot, len: 47.5 * bubuLiftScale * (1.0 - foldOut * 0.07), hw: 11.6 * bubuLiftScale, variant: 0)
        let midLeaf = LeafSpec(base: midBase, rot: midRot, len: 58.4 * bubuLiftScale * (1.0 - foldOut * 0.10), hw: 14.3 * bubuLiftScale, variant: 1)
        let rightLeaf = LeafSpec(base: rightBase, rot: rightRot, len: 51.8 * bubuLiftScale * (1.0 - foldOut * 0.07), hw: 18.0 * bubuLiftScale, variant: 2)
        let orderedLeaves: [LeafSpec] = yawRad < -0.25 ? [rightLeaf, midLeaf, leftLeaf] : [leftLeaf, midLeaf, rightLeaf]

        let stem = CGMutablePath()
        stem.addRoundedRect(in: CGRect(x: -5.3, y: -9.0, width: 10.6, height: 10.9), cornerWidth: 3.2, cornerHeight: 3.2)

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

    /// Front-draping plush green calyx cap drawn IN FRONT of the berry/chili forehead (matches `mojo_13.jpg` & `mojo_12.jpg` 1:1!).
    private static func drawLiveFrontCalyx(in ctx: CGContext, physics: CatPhysics, pal: LiveMojoPalette, isChili: Bool,
                                           yawRad: CGFloat, pitchRad: CGFloat) {
        let lieS = smoothstep(0.0, 1.0, max(0, min(1, physics.lieIntensity.value)))
        let scruff = max(0.0, min(1.0, physics.scruffDrag.value))
        let liftScale: CGFloat = 1.0 - scruff * 0.14
        let crownY: CGFloat = (isChili ? -43.5 : -42.5) + scruff * 0.5 + lieS * 10.0
        let base = projectHead3D(x: 0.0, y: crownY, z: 16.0, yawRad: yawRad * 0.72, pitchRad: pitchRad * 0.72).pt
        let sway = sin(physics.time * 2.6) * 0.045
        let petals: [(CGFloat, CGFloat, CGFloat, CGFloat, CGFloat, Bool)] = isChili ? [
            (-16.0, 3.0, -2.35 + sway, 26.0 * liftScale, 11.5 * liftScale, false),
            (16.0, 3.0, 2.35 - sway, 26.0 * liftScale, 11.5 * liftScale, false),
            (0.0, 2.0, .pi + sway * 0.5, 25.0 * liftScale, 14.5 * liftScale, true)
        ] : [
            (-15.5, 3.5, -2.28 + sway, 31.0 * liftScale, 12.6 * liftScale, true),
            (15.5, 3.5, 2.28 - sway, 31.0 * liftScale, 12.6 * liftScale, true),
            (0.0, 3.0, .pi + sway * 0.4, 29.0 * liftScale, 15.2 * liftScale, true)
        ]
        for (dx, dy, rot, len, hw, crease) in petals {
            ctx.saveGState()
            ctx.translateBy(x: base.x + dx, y: base.y + dy)
            ctx.rotate(by: rot)
            drawThickPlushLeaf(in: ctx, path: livePlushOvalLeafPath(len: len, hw: hw), len: len, hw: hw, pal: pal, drawCrease: crease, dropShadow: true)
            ctx.restoreGState()
        }
    }

    /// Reusable plump coral-red plush heart tail fin for Golden Shrimp (resting perch OR active tail-as-hand!).
    private static func drawGoldenShrimpHeartFin(in ctx: CGContext, origin: CGPoint, rot: CGFloat, scale s: CGFloat,
                                                 pal: LiveMojoPalette, outlineOnly: Bool) {
        let heart = CGMutablePath()
        heart.move(to: CGPoint(x: 0.0, y: 12.0 * s))
        heart.addCurve(to: CGPoint(x: -24.5 * s, y: -10.0 * s),
                       control1: CGPoint(x: -14.0 * s, y: 7.0 * s),
                       control2: CGPoint(x: -27.5 * s, y: 1.0 * s))
        heart.addCurve(to: CGPoint(x: -11.0 * s, y: -26.5 * s),
                       control1: CGPoint(x: -22.5 * s, y: -21.0 * s),
                       control2: CGPoint(x: -17.5 * s, y: -27.5 * s))
        heart.addCurve(to: CGPoint(x: 0.0, y: -17.0 * s),
                       control1: CGPoint(x: -4.5 * s, y: -25.5 * s),
                       control2: CGPoint(x: -2.0 * s, y: -20.5 * s))
        heart.addCurve(to: CGPoint(x: 14.5 * s, y: -28.0 * s),
                       control1: CGPoint(x: 2.5 * s, y: -21.5 * s),
                       control2: CGPoint(x: 7.5 * s, y: -28.5 * s))
        heart.addCurve(to: CGPoint(x: 24.5 * s, y: -9.5 * s),
                       control1: CGPoint(x: 22.5 * s, y: -27.5 * s),
                       control2: CGPoint(x: 27.5 * s, y: -19.5 * s))
        heart.addCurve(to: CGPoint(x: 0.0, y: 12.0 * s),
                       control1: CGPoint(x: 21.5 * s, y: 2.0 * s),
                       control2: CGPoint(x: 11.0 * s, y: 8.5 * s))
        heart.closeSubpath()

        if outlineOnly {
            guard whiteOutlineEnabled() else { return }
            ctx.saveGState()
            ctx.setStrokeColor(blackOutlineColor.cgColor)
            ctx.setLineWidth(blackOutlineWidth * 2.0)
            ctx.setLineJoin(.round)
            ctx.translateBy(x: origin.x, y: origin.y)
            ctx.rotate(by: rot)
            ctx.addPath(heart); ctx.strokePath()
            ctx.restoreGState()
            return
        }
        ctx.saveGState()
        ctx.translateBy(x: origin.x, y: origin.y)
        ctx.rotate(by: rot)
        let tailPal = LiveMojoPalette(top: pal.leaf[0], mid: pal.leaf[1], bottom: pal.leaf[2], leaf: pal.leaf, blush: pal.blush, iris: pal.iris)
        liveVelvet(in: ctx, path: heart, pal: tailPal, shadow: true)
        drawSoftPlushEdge(in: ctx, path: heart, edgeCol: pal.leaf[2], rimWidth: 1.4)
        let pills: [(CGFloat, CGFloat, CGFloat, CGFloat)] = [
            (-9.5 * s, -7.0 * s, -0.46, 10.5 * s),
            (0.5 * s, -9.5 * s, -0.14, 9.2 * s),
            (10.0 * s, -10.5 * s, 0.24, 11.2 * s)
        ]
        ctx.setFillColor(liveColor(0x8E0C0C, 0.90))
        for (px, py, ang, len) in pills {
            ctx.saveGState()
            ctx.translateBy(x: px, y: py)
            ctx.rotate(by: ang)
            let pill = CGPath(roundedRect: CGRect(x: -2.0 * s, y: -len * 0.5, width: 4.0 * s, height: len),
                              cornerWidth: 2.0 * s, cornerHeight: 2.0 * s, transform: nil)
            ctx.addPath(pill); ctx.fillPath()
            ctx.restoreGState()
        }
        ctx.restoreGState()
    }

    /// Subtle whole-body transform for Golden Shrimp:
    /// - Typing: head stays upright & steady on the left (only a tiny lively bounce) while the segmented body
    /// Golden Shrimp stays steady and curled while its two cute slender plush shrimp arms type & cover eyes!
    static func goldenShrimpBodyMotion(physics: CatPhysics, headCenter: CGPoint) -> (angle: CGFloat, dx: CGFloat, dy: CGFloat) {
        return (0, 0, 0)
    }

    /// Head-space `(hx, hy)` eye cover paw goals for each live MOJO character so shy password paws
    /// always land squarely over that character's actual eyes (not above them on guitar/strawberry/banana!).
    static func liveMojoCoverEyeGoals(skin: SkinSpec) -> (CGPoint, CGPoint) {
        switch skin.mojoId {
        case "acoustic-guitar":
            return (CGPoint(x: -10.5, y: 7.5), CGPoint(x: 10.5, y: 7.5))
        case "bass-bro":
            return (CGPoint(x: -9.5, y: -3.5), CGPoint(x: 12.5, y: -3.5))
        case "golden-shrimp":
            return (CGPoint(x: -35.0, y: -4.0), CGPoint(x: -17.0, y: -4.0))
        case "banana-bro":
            return (CGPoint(x: 11.5, y: 6.5), CGPoint(x: 30.5, y: 6.5))
        case "shy-strawberry":
            return (CGPoint(x: -12.0, y: 3.5), CGPoint(x: 12.0, y: 3.5))
        case "little-chili":
            return (CGPoint(x: -11.5, y: 0.0), CGPoint(x: 11.5, y: 0.0))
        case "watermelon-bro":
            return (CGPoint(x: -12.5, y: -11.5), CGPoint(x: 12.5, y: -11.5))
        case "green-apple":
            return (CGPoint(x: -11.5, y: -4.5), CGPoint(x: 11.5, y: -4.5))
        default:
            return (CGPoint(x: -13.5, y: -13.5), CGPoint(x: 13.5, y: -13.5))
        }
    }

    /// Full 3D expression face: character-faithful default face + all 12+ dynamic physics expressions!
    static func drawLiveMojoFace(in ctx: CGContext, physics: CatPhysics, eyeTheme: EyeColorTheme, skin: SkinSpec,
                                 yawRad: CGFloat, pitchRad: CGFloat, scruffStartle: CGFloat, scruffWide: CGFloat, overrideSkinIris: Bool) {
        let pal = livePalette(skin)
        let id = skin.mojoId

        // Front-draping plush calyx cap for Shy Strawberry & Little Chili (drawn in front of body, right above eyes!)
        if id == "shy-strawberry" || id == "little-chili" {
            drawLiveFrontCalyx(in: ctx, physics: physics, pal: pal, isChili: id == "little-chili", yawRad: yawRad, pitchRad: pitchRad)
        }

        // Cherry Twins: TWO synchronized live expressive faces, one on each snuggled cherry!
        if id == "cherry-twins" {
            let lieS = smoothstep(0.0, 1.0, max(0, min(1, physics.lieIntensity.value)))
            let scruff = max(0.0, min(1, physics.scruffDrag.value))
            let cy: CGFloat = (12.0 - scruff * 6.0) + lieS * 5.0
            for side in [-1.0, 1.0] as [CGFloat] {
                let cx: CGFloat = side * (26.5 - scruff * 2.5)
                let fp = projectHead3D(x: cx, y: cy, z: 22.0, yawRad: yawRad * 0.65, pitchRad: pitchRad * 0.72).pt
                ctx.saveGState()
                ctx.translateBy(x: fp.x, y: fp.y)
                ctx.scaleBy(x: 0.64 * max(0.42, cos(yawRad)), y: 0.64 * max(0.58, cos(pitchRad)))
                drawLiveMojoFaceUnit(in: ctx, physics: physics, skin: skin, pal: pal,
                                     scruffStartle: scruffStartle, scruffWide: scruffWide, isTwin: true, showAngerMark: side > 0)
                ctx.restoreGState()
            }
            let _ = eyeTheme; let _ = overrideSkinIris
            return
        }

        let faceX: CGFloat
        let faceY: CGFloat
        let faceScale: CGFloat
        if let sp = sharedDollSpecs[id] {
            faceX = sp.faceX; faceY = sp.faceY; faceScale = sp.faceScale
        } else {
            faceX = 0.0
            switch id {
            case "shy-strawberry": faceY = 5.5; faceScale = 0.96
            case "little-chili": faceY = 2.0; faceScale = 0.94
            case "pure-bunny": faceY = -7.5; faceScale = 0.98
            default: faceY = -5.5; faceScale = 1.0
            }
        }
        let face = projectHead3D(x: faceX, y: faceY, z: 24.0, yawRad: yawRad * 0.72, pitchRad: pitchRad * 0.78).pt
        ctx.saveGState()
        ctx.translateBy(x: face.x, y: face.y)
        if id == "golden-shrimp" || id == "banana-bro" {
            ctx.rotate(by: 0.07)
        }
        ctx.scaleBy(x: faceScale * max(0.35, cos(yawRad)), y: faceScale * max(0.55, cos(pitchRad)))
        drawLiveMojoFaceUnit(in: ctx, physics: physics, skin: skin, pal: pal,
                             scruffStartle: scruffStartle, scruffWide: scruffWide, isTwin: false, showAngerMark: true)
        ctx.restoreGState()
        let _ = eyeTheme; let _ = overrideSkinIris
    }

    /// Core live expression unit (drawn once per single doll, or twice in sync for Cherry Twins!).
    private static func drawLiveMojoFaceUnit(in ctx: CGContext, physics: CatPhysics, skin: SkinSpec, pal: LiveMojoPalette,
                                             scruffStartle: CGFloat, scruffWide: CGFloat, isTwin: Bool, showAngerMark: Bool) {
        let id = skin.mojoId
        let isWatermelon = (id == "watermelon-bro")
        let isStrawberry = (id == "shy-strawberry")
        let isApple = (id == "red-apple" || id == "green-apple")
        let isPeach = (id == "sweet-peach")
        let isBanana = (id == "banana-bro")
        let isChili = (id == "little-chili")
        let isBass = (id == "bass-bro")
        let isGuitar = (id == "acoustic-guitar")
        let isShrimp = (id == "golden-shrimp")
        let isBunny = (id == "pure-bunny")

        let dizzy = max(0, min(1, max(physics.dizzyIntensity.value, physics.scruffDizzyIntensity.value)))
        let password = physics.passwordFieldFocused || (physics.pluginPrivacyCover && physics.pluginPrivacyStyle != 2)
        let happy = physics.isHappyClosedEyes && !password
        let squint = physics.isBlissfulSquint && !password
        let hunt = max(0, min(1, max(physics.huntIntensity.value, scruffWide * 0.94)))
        let anger = max(0, min(1, physics.angerIntensity.value))
        let startle = max(scruffStartle, scruffWide)
        let yawn = max(0, min(1, physics.yawnAmount))
        let music = max(0, min(1, physics.musicIntensity))
        let sleeping = physics.sleepiness >= 0.85

        // Two signature STAYREAL expressions:
        // 1) Fierce gritted-teeth smirk (Image #1): triggers on fast-typing anger bursts!
        let fierceGrin = (anger > 0.25) && dizzy < 0.28 && !password && !sleeping && !happy && !squint && yawn < 0.05 && startle < 0.25
        // 2) Starry-eyed excited laughing/singing mouth (Image #2):
        //    Normal hunting (0.2..0.78 or alwaysHunt) dilates irises into big shiny boba eyes;
        //    starryExcited triggers on peak mouse-chase excitement (>0.78) OR brief ~3.2s chorus bursts while music plays!
        let musicCycle = abs(physics.musicPhase).truncatingRemainder(dividingBy: 146.5)
        let musicChorusBurst = (music > 0.55) && (musicCycle >= 0.8 && musicCycle <= 19.5)
        let starryExcited = ((!physics.isAlwaysHuntMode && physics.huntIntensity.value > 0.78) || musicChorusBurst)
            && !fierceGrin && dizzy < 0.28 && !password && !sleeping && !happy && !squint && yawn < 0.05 && startle < 0.25

        // Per-character official STAYREAL plush cheek blush
        if id == "red-apple" || isStrawberry || isPeach {
            let count = isPeach ? 3 : 2
            ctx.setStrokeColor(pal.blush)
            ctx.setLineWidth(isPeach ? 1.7 : 2.1)
            ctx.setLineCap(.round)
            for side in [-1.0, 1.0] as [CGFloat] {
                let bx: CGFloat = side * (isPeach ? 22.5 : 23.0)
                for k in 0..<count {
                    let dx = CGFloat(k - (count - 1) / 2) * (isPeach ? 3.4 : 4.2) + (count == 2 ? (k == 0 ? -1.8 : 1.8) : 0)
                    ctx.move(to: CGPoint(x: bx + dx - 1.2 * side, y: 10.5))
                    ctx.addLine(to: CGPoint(x: bx + dx + 1.5 * side, y: 5.5))
                    ctx.strokePath()
                }
            }
        } else if id == "green-apple" {
            // Official STAYREAL Green Apple (Images #8-#10): bold round golden-mustard embroidered cheek circles!
            let bx: CGFloat = 29.0
            let bw: CGFloat = 11.2, bh: CGFloat = 11.6
            for side in [-1.0, 1.0] as [CGFloat] {
                let r = CGRect(x: side * bx - bw * 0.5, y: 4.5, width: bw, height: bh)
                ctx.setFillColor(liveColor(0xEE9E12, 0.96))
                ctx.fillEllipse(in: r)
                ctx.setFillColor(liveColor(0xFFD04A, 0.48))
                ctx.fillEllipse(in: r.insetBy(dx: 2.2, dy: 2.4).offsetBy(dx: -0.6, dy: -0.8))
                ctx.setStrokeColor(liveColor(0xBD7206, 0.72))
                ctx.setLineWidth(1.0)
                ctx.strokeEllipse(in: r)
            }
        } else if isChili || isBunny {
            // Bold round plush cheek ovals (`mojo_12.jpg` Chili pink, `ref_0_00.jpg` Bunny rosy pink)
            let bx: CGFloat = isBunny ? 26.0 : 24.5
            let bw: CGFloat = isChili ? 12.0 : 10.5
            let bh: CGFloat = isChili ? 9.0 : 7.0
            ctx.setFillColor(pal.blush)
            ctx.fillEllipse(in: CGRect(x: -bx - bw * 0.5, y: 6.0, width: bw, height: bh))
            ctx.fillEllipse(in: CGRect(x: bx - bw * 0.5, y: 6.0, width: bw, height: bh))
        } else if !isWatermelon && !isBanana && !isBass && !isGuitar {
            let blushCol = password ? liveAlpha(pal.blush, 0.90) : pal.blush
            let bw: CGFloat = password ? 13.0 : 10.0
            let bh: CGFloat = password ? 7.2 : 5.6
            ctx.setFillColor(blushCol)
            ctx.fillEllipse(in: CGRect(x: -22.5 - bw * 0.5, y: 9.8 - bh * 0.5, width: bw, height: bh))
            ctx.fillEllipse(in: CGRect(x: 22.5 - bw * 0.5, y: 9.8 - bh * 0.5, width: bw, height: bh))
            if happy || squint || starryExcited {
                ctx.setFillColor(NSColor.white.withAlphaComponent(0.35).cgColor)
                ctx.fillEllipse(in: CGRect(x: -26.5, y: 7.5, width: 8.0, height: 4.6))
                ctx.fillEllipse(in: CGRect(x: 18.5, y: 7.5, width: 8.0, height: 4.6))
            }
        }

        ctx.setLineCap(.round)
        ctx.setLineJoin(.round)
        let inkW: CGFloat = 4.2

        // ---- Mouth (y = +16.5, right under the eyes) ----
        let mouthY: CGFloat = isBunny ? 10.5 : 16.5
        if startle > 0.25 {
            let r: CGFloat = 3.4 + startle * 1.6
            ctx.setFillColor(liveMojoInkCG)
            ctx.fillEllipse(in: CGRect(x: -r, y: mouthY - r * 1.15, width: r * 2, height: r * 2.3))
            ctx.setFillColor(liveColor(0xD9463F))
            ctx.fillEllipse(in: CGRect(x: -r * 0.5, y: mouthY + r * 0.15, width: r, height: r * 0.9))
        } else if starryExcited {
            let beatOpen: CGFloat = 1.0 + (music > 0.38 ? sin(physics.musicPhase * 2.0) * 0.07 : 0.0)
            ctx.saveGState()
            ctx.translateBy(x: 0.0, y: mouthY + 4.8)
            ctx.scaleBy(x: 1.0, y: beatOpen)
            let mouth = CGMutablePath()
            mouth.move(to: CGPoint(x: -13.2, y: -5.8))
            mouth.addQuadCurve(to: CGPoint(x: 11.2, y: -6.4), control: CGPoint(x: -1.0, y: -4.0))
            mouth.addCurve(to: CGPoint(x: 1.6, y: 17.5), control1: CGPoint(x: 17.8, y: 0.8), control2: CGPoint(x: 16.8, y: 16.8))
            mouth.addCurve(to: CGPoint(x: -13.2, y: -5.8), control1: CGPoint(x: -10.8, y: 18.2), control2: CGPoint(x: -12.2, y: 5.0))
            mouth.closeSubpath()
            ctx.setFillColor(liveMojoInkCG)
            ctx.addPath(mouth); ctx.fillPath()
            ctx.saveGState()
            ctx.addPath(mouth); ctx.clip()
            let tongue = CGMutablePath()
            tongue.move(to: CGPoint(x: -10.5, y: 19.0))
            tongue.addCurve(to: CGPoint(x: -1.4, y: 3.6), control1: CGPoint(x: -11.5, y: 4.5), control2: CGPoint(x: -5.5, y: -0.5))
            tongue.addCurve(to: CGPoint(x: 15.0, y: 17.0), control1: CGPoint(x: 3.5, y: -3.2), control2: CGPoint(x: 16.0, y: 0.0))
            tongue.closeSubpath()
            ctx.setFillColor(liveColor(0xE47D94))
            ctx.addPath(tongue); ctx.fillPath()
            ctx.setStrokeColor(liveMojoInkCG)
            ctx.setLineWidth(1.5)
            ctx.addPath(tongue); ctx.strokePath()
            ctx.restoreGState()
            ctx.setStrokeColor(liveMojoInkCG)
            ctx.setLineWidth(3.0)
            ctx.addPath(mouth); ctx.strokePath()
            ctx.move(to: CGPoint(x: -16.8, y: -9.2))
            ctx.addQuadCurve(to: CGPoint(x: -12.6, y: -5.6), control: CGPoint(x: -15.6, y: -6.2))
            ctx.strokePath()
            ctx.restoreGState()
        } else if fierceGrin {
            ctx.saveGState()
            ctx.translateBy(x: 1.5, y: mouthY + 1.5)
            let teeth = CGMutablePath()
            teeth.move(to: CGPoint(x: -11.2, y: 0.4))
            teeth.addQuadCurve(to: CGPoint(x: 10.6, y: -4.8), control: CGPoint(x: -0.2, y: -2.0))
            teeth.addCurve(to: CGPoint(x: 11.0, y: 5.4), control1: CGPoint(x: 13.8, y: -4.2), control2: CGPoint(x: 14.4, y: 3.8))
            teeth.addQuadCurve(to: CGPoint(x: -10.8, y: 4.8), control: CGPoint(x: 0.2, y: 7.4))
            teeth.addCurve(to: CGPoint(x: -11.2, y: 0.4), control1: CGPoint(x: -13.0, y: 4.0), control2: CGPoint(x: -13.2, y: 1.2))
            teeth.closeSubpath()
            ctx.setFillColor(NSColor.white.cgColor)
            ctx.addPath(teeth); ctx.fillPath()
            ctx.saveGState()
            ctx.addPath(teeth); ctx.clip()
            ctx.setStrokeColor(liveMojoInkCG)
            ctx.setLineWidth(1.8)
            ctx.move(to: CGPoint(x: -12.5, y: 2.6))
            ctx.addQuadCurve(to: CGPoint(x: 13.5, y: -0.4), control: CGPoint(x: 0.8, y: 1.8))
            ctx.strokePath()
            ctx.restoreGState()
            ctx.setStrokeColor(liveMojoInkCG)
            ctx.setLineWidth(3.1)
            ctx.addPath(teeth); ctx.strokePath()
            ctx.restoreGState()
        } else if yawn > 0.03 && !password && dizzy < 0.28 {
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
        } else if isWatermelon {
            // Official STAYREAL Watermelon Bro (Images #14 & #16): chunky bold black 3-peak trembling zigzag mouth!
            ctx.setStrokeColor(liveMojoInkCG)
            ctx.setLineWidth(4.5)
            let my = mouthY - 0.5
            ctx.move(to: CGPoint(x: -22.5, y: my + 4.2))
            ctx.addQuadCurve(to: CGPoint(x: -14.8, y: my - 3.4), control: CGPoint(x: -18.5, y: my - 3.8))
            ctx.addQuadCurve(to: CGPoint(x: -7.2, y: my + 4.0), control: CGPoint(x: -11.0, y: my + 4.6))
            ctx.addQuadCurve(to: CGPoint(x: 0.0, y: my - 3.6), control: CGPoint(x: -3.6, y: my - 4.0))
            ctx.addQuadCurve(to: CGPoint(x: 7.2, y: my + 4.0), control: CGPoint(x: 3.6, y: my + 4.6))
            ctx.addQuadCurve(to: CGPoint(x: 14.8, y: my - 3.4), control: CGPoint(x: 11.0, y: my - 3.8))
            ctx.addQuadCurve(to: CGPoint(x: 22.5, y: my + 4.2), control: CGPoint(x: 18.5, y: my + 4.4))
            ctx.strokePath()
        } else if isBanana {
            // Official STAYREAL Banana Bro (Images #11-#13): wide cheerful black crescent smile with upturned right wave
            // + iconic STRAIGHT VERTICAL turquoise-cyan embroidered snot bar (`流鼻涕`) dripping right across the smile!
            let my = mouthY - 2.5
            ctx.setStrokeColor(liveMojoInkCG)
            ctx.setLineWidth(4.0)
            ctx.move(to: CGPoint(x: -18.0, y: my - 8.0))
            ctx.addCurve(to: CGPoint(x: 4.5, y: my + 5.8),
                         control1: CGPoint(x: -16.5, y: my + 4.8),
                         control2: CGPoint(x: -4.5, y: my + 7.2))
            ctx.addQuadCurve(to: CGPoint(x: 18.5, y: my - 4.0),
                             control: CGPoint(x: 12.0, y: my + 3.2))
            ctx.strokePath()
            // Iconic straight vertical turquoise-teal embroidered snot bar (`Image #12`!)
            ctx.saveGState()
            ctx.translateBy(x: -1.4, y: my - 5.5)
            ctx.rotate(by: 0.05)
            let snot = CGPath(roundedRect: CGRect(x: -2.4, y: 0.0, width: 4.8, height: 21.0),
                              cornerWidth: 2.4, cornerHeight: 2.4, transform: nil)
            ctx.setFillColor(liveColor(0x28C4D4))
            ctx.addPath(snot); ctx.fillPath()
            ctx.setStrokeColor(liveColor(0x148A98, 0.88))
            ctx.setLineWidth(1.1)
            ctx.addPath(snot); ctx.strokePath()
            ctx.setFillColor(liveColor(0x88ECF4, 0.55))
            ctx.fill(CGRect(x: -0.9, y: 2.2, width: 1.4, height: 15.5))
            ctx.restoreGState()
        } else if isChili {
            // Official STAYREAL Little Chili (`mojo_12.jpg`): cheeky upturned smile with cute right cheek dimple hook!
            ctx.setStrokeColor(liveMojoInkCG)
            ctx.setLineWidth(3.6)
            ctx.move(to: CGPoint(x: -10.5, y: mouthY - 2.0))
            ctx.addQuadCurve(to: CGPoint(x: 8.5, y: mouthY - 1.5), control: CGPoint(x: -1.0, y: mouthY + 6.2))
            ctx.strokePath()
            ctx.move(to: CGPoint(x: 11.5, y: mouthY - 4.5))
            ctx.addQuadCurve(to: CGPoint(x: 10.5, y: mouthY + 3.2), control: CGPoint(x: 6.5, y: mouthY - 0.8))
            ctx.strokePath()
        } else if isGuitar {
            // Official STAYREAL Acoustic Guitar (Image #1 & #2): relaxed handlebar wavy mustache `~⌒~`
            // sitting cleanly above the brown embroidered bridge (soft center dome + gentle upturned ends!).
            let lift: CGFloat = (happy ? 1.2 : 0.0) + (squint ? 0.8 : 0.0)
            let my = mouthY - 2.0 - lift
            ctx.setStrokeColor(liveMojoInkCG)
            ctx.setLineWidth(4.2)
            ctx.move(to: CGPoint(x: -14.8, y: my - 0.6))
            ctx.addQuadCurve(to: CGPoint(x: -6.2, y: my + 1.4), control: CGPoint(x: -11.2, y: my + 2.6))
            ctx.addQuadCurve(to: CGPoint(x: 0.0, y: my - 2.0), control: CGPoint(x: -2.8, y: my - 2.0))
            ctx.addQuadCurve(to: CGPoint(x: 6.2, y: my + 1.4), control: CGPoint(x: 2.8, y: my - 2.0))
            ctx.addQuadCurve(to: CGPoint(x: 14.8, y: my - 0.6), control: CGPoint(x: 11.2, y: my + 2.6))
            ctx.strokePath()
        } else if isBass {
            // Official STAYREAL Bass Bro (Images #3 & #5): crisp slanted black smirk with small left corner tick
            // and ONE bright white embroidered triangular tooth filling ONLY the right corner!
            let my = mouthY - 0.6
            let tooth = CGMutablePath()
            tooth.move(to: CGPoint(x: -2.2, y: my - 0.8))
            tooth.addLine(to: CGPoint(x: 13.5, y: my - 5.2))
            tooth.addQuadCurve(to: CGPoint(x: 11.8, y: my + 5.6), control: CGPoint(x: 15.2, y: my + 0.8))
            tooth.addQuadCurve(to: CGPoint(x: -2.2, y: my - 0.8), control: CGPoint(x: 4.5, y: my + 3.6))
            tooth.closeSubpath()
            ctx.setFillColor(NSColor.white.cgColor)
            ctx.addPath(tooth); ctx.fillPath()
            ctx.setStrokeColor(liveMojoInkCG)
            ctx.setLineWidth(3.3)
            ctx.setLineJoin(.round)
            ctx.addPath(tooth); ctx.strokePath()
            // Left closed lip line extending smoothly from the tooth corner + tiny upward left cheek tick (Image #5!)
            ctx.setLineWidth(3.4)
            ctx.move(to: CGPoint(x: -12.6, y: my + 1.8))
            ctx.addLine(to: CGPoint(x: -1.8, y: my - 0.9))
            ctx.move(to: CGPoint(x: -13.8, y: my + 2.8))
            ctx.addLine(to: CGPoint(x: -10.8, y: my - 1.6))
            ctx.strokePath()
        } else if id == "green-apple" {
            // Official STAYREAL Green Apple (Images #8-#10): wide thick rounded black `v`-wave smile!
            let lift: CGFloat = (happy ? 1.4 : 0.0) + (squint ? 1.0 : 0.0)
            let my = mouthY - 1.5 - lift
            ctx.setStrokeColor(liveMojoInkCG)
            ctx.setLineWidth(4.1)
            ctx.move(to: CGPoint(x: -11.5, y: my - 1.0))
            ctx.addQuadCurve(to: CGPoint(x: 0.0, y: my + 4.4), control: CGPoint(x: -5.2, y: my - 0.6))
            ctx.addQuadCurve(to: CGPoint(x: 11.5, y: my - 1.0), control: CGPoint(x: 5.2, y: my - 0.6))
            ctx.strokePath()
        } else if isApple || isStrawberry {
            let lift: CGFloat = (happy ? 1.4 : 0.0) + (squint ? 1.0 : 0.0)
            ctx.setStrokeColor(liveMojoInkCG)
            ctx.setLineWidth(3.6)
            ctx.move(to: CGPoint(x: -6.8, y: mouthY - 2.6 - lift))
            ctx.addQuadCurve(to: CGPoint(x: 0.0, y: mouthY + 3.2 - lift), control: CGPoint(x: -3.2, y: mouthY + 2.4 - lift))
            ctx.addQuadCurve(to: CGPoint(x: 6.8, y: mouthY - 2.6 - lift), control: CGPoint(x: 3.2, y: mouthY + 2.4 - lift))
            ctx.strokePath()
        } else if isShrimp {
            // Official STAYREAL Golden Shrimp (Images #6 & #7): cute compact rounded thick black `u` smile!
            let lift: CGFloat = (happy ? 1.2 : 0.0) + (squint ? 0.8 : 0.0)
            let my = mouthY - 3.6 - lift
            ctx.setStrokeColor(liveMojoInkCG)
            ctx.setLineWidth(4.0)
            ctx.move(to: CGPoint(x: -5.8, y: my - 1.2))
            ctx.addQuadCurve(to: CGPoint(x: 5.8, y: my - 1.2), control: CGPoint(x: 0.0, y: my + 7.2))
            ctx.strokePath()
        } else if isPeach || isTwin {
            let lift: CGFloat = (happy ? 1.4 : 0.0) + (squint ? 1.0 : 0.0)
            ctx.setStrokeColor(liveMojoInkCG)
            ctx.setLineWidth(isTwin ? 4.2 : 3.5)
            ctx.move(to: CGPoint(x: -7.5, y: mouthY - 2.2 - lift))
            ctx.addQuadCurve(to: CGPoint(x: 7.5, y: mouthY - 2.2 - lift), control: CGPoint(x: 0.0, y: mouthY + 6.4 - lift))
            ctx.strokePath()
        } else {
            // signature thick round `ω` (±13.5 for Bubu, compact ±10.5 for Pure Bunny)
            let lift: CGFloat = (happy ? 1.5 : 0.0) + (squint ? 1.0 : 0.0) + (sleeping ? 0.5 : 0)
            let spread: CGFloat = (anger > 0.15 ? 0.80 : 1.0) * (isBunny ? 0.78 : 1.0)
            ctx.setStrokeColor(liveMojoInkCG)
            ctx.setLineWidth(isBunny ? 3.5 : inkW)
            ctx.move(to: CGPoint(x: -13.5 * spread, y: mouthY - 2.5 - lift))
            ctx.addCurve(to: CGPoint(x: 0, y: mouthY + 2.6 - lift),
                         control1: CGPoint(x: -12.0 * spread, y: mouthY + 6.0 - lift), control2: CGPoint(x: -4.0 * spread, y: mouthY + 6.6 - lift))
            ctx.addCurve(to: CGPoint(x: 13.5 * spread, y: mouthY - 2.5 - lift),
                         control1: CGPoint(x: 4.0 * spread, y: mouthY + 6.6 - lift), control2: CGPoint(x: 12.0 * spread, y: mouthY + 6.0 - lift))
            ctx.strokePath()
        }

        // ---- Eyes ----
        let open = 1.0 - max(0.0, min(1.0, physics.effectiveEyeClosure))
        let gaze = physics.eyeGaze.point
        let gazeX = max(-1.0, min(1.0, gaze.x)) * 2.4
        let gazeY = max(-1.0, min(1.0, gaze.y)) * 3.2
        let grow = (hunt * 0.20 + startle * 0.12)
        let isGreenApple = (id == "green-apple")
        let sharedFace = (!isTwin && !isBunny) ? sharedDollSpecs[id] : nil
        let eyeSep: CGFloat = sharedFace?.eyeSep ?? (isBunny ? 16.5 : (isTwin ? 13.0 : 11.2))
        let whiteRX = (sharedFace?.whiteRX ?? (isTwin ? 9.6 : 8.8)) + grow * 2.0
        let whiteRY = (sharedFace?.whiteRY ?? (isTwin ? 11.8 : 13.8)) + grow * 2.0
        let calmWinkRight = (isChili || isBass) && !starryExcited && !fierceGrin && startle < 0.25 && dizzy < 0.28 && !happy && !squint && !sleeping && !password && open > 0.25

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
        for x in [-eyeSep, eyeSep] as [CGFloat] {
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
            // Official Little Chili & Bass Bro (Images #3 & #5) signature right-eye wink!
            if calmWinkRight && x > 0 {
                ctx.saveGState()
                ctx.translateBy(x: x + 0.5, y: -1.5)
                ctx.setStrokeColor(liveMojoInkCG)
                ctx.setLineCap(.round)
                if isBass {
                    // Exact STAYREAL Bass Bro double-layered chunky curved wink + parallel arched brow directly above it (Image #5!)
                    ctx.setLineWidth(3.4)
                    // Lower thick curved wink arc `⌒`
                    ctx.move(to: CGPoint(x: -8.6, y: 1.6))
                    ctx.addQuadCurve(to: CGPoint(x: 9.6, y: 6.2), control: CGPoint(x: 1.8, y: -5.4))
                    ctx.strokePath()
                    // Upper thick parallel eyebrow arc hovering cleanly ~5px above it
                    ctx.setLineWidth(3.4)
                    ctx.move(to: CGPoint(x: -8.2, y: -3.4))
                    ctx.addQuadCurve(to: CGPoint(x: 9.0, y: -0.4), control: CGPoint(x: 1.4, y: -10.8))
                    ctx.strokePath()
                } else {
                    ctx.setLineWidth(3.6)
                    // Cute playful `⌒` wink (`mojo_12.jpg`)
                    ctx.move(to: CGPoint(x: -7.8, y: 1.5))
                    ctx.addQuadCurve(to: CGPoint(x: 8.2, y: 2.5), control: CGPoint(x: 0.2, y: -7.2))
                    ctx.strokePath()
                }
                ctx.restoreGState()
                continue
            }
            // Pure Bunny calm eyes (`ref_0_00.jpg`): wide-set solid glossy jet-black vertical ovals directly on snowy-white fur!
            if isBunny && !starryExcited {
                let bx = x + gazeX * 0.85, by = -3.0 + gazeY * 0.85
                let bRx: CGFloat = 6.2 + grow * 1.4, bRy: CGFloat = 9.4 + grow * 1.6
                let bEye = CGRect(x: bx - bRx, y: by - bRy, width: bRx * 2, height: bRy * 2)
                ctx.setFillColor(liveMojoInkCG)
                ctx.fillEllipse(in: bEye)
                ctx.setFillColor(NSColor.white.withAlphaComponent(0.92).cgColor)
                ctx.fillEllipse(in: CGRect(x: bx - bRx * 0.45, y: by - bRy * 0.56, width: 3.2, height: 4.0))
                if open < 0.98 {
                    liveEyelid(in: ctx, eye: bEye, open: open, pal: pal)
                }
                continue
            }

            let eye = CGRect(x: x - whiteRX, y: -3.0 - whiteRY, width: whiteRX * 2, height: whiteRY * 2)
            ctx.saveGState()
            ctx.setShadow(offset: CGSize(width: 0, height: 0.8), blur: 1.4, color: NSColor.black.withAlphaComponent(0.22).cgColor)
            ctx.setFillColor(NSColor.white.cgColor)
            ctx.fillEllipse(in: eye)
            ctx.restoreGState()
            ctx.saveGState()
            ctx.addPath(CGPath(ellipseIn: eye, transform: nil))
            ctx.clip()
            let irisRX = ((isWatermelon ? 6.0 : (isGreenApple ? 7.2 : (isGuitar ? 7.4 : (isBass ? 7.2 : (isShrimp ? 6.8 : (isBanana ? 5.6 : (isTwin ? 6.2 : 5.2))))))) + grow * 2.2), irisRY = ((isWatermelon ? 7.6 : (isGreenApple ? 10.5 : (isGuitar ? 10.4 : (isBass ? 11.2 : (isShrimp ? 9.8 : (isBanana ? 6.4 : (isTwin ? 7.8 : 8.8))))))) + grow * 2.8)
            let irisCX = x + gazeX, irisCY = -3.0 + gazeY - (isWatermelon && !starryExcited ? 1.2 : 0.0)
            let iris = CGRect(x: irisCX - irisRX, y: irisCY - irisRY, width: irisRX * 2, height: irisRY * 2)
            let irisCols: [CGColor] = starryExcited ? [liveColor(0x1D8DF2), liveColor(0x0857B8)] : [pal.iris[0], pal.iris[1]]
            if let g = liveGrad(irisCols, [0.0, 1.0]) {
                ctx.saveGState()
                ctx.addPath(CGPath(ellipseIn: iris, transform: nil))
                ctx.clip()
                ctx.drawLinearGradient(g, start: CGPoint(x: irisCX, y: iris.minY), end: CGPoint(x: irisCX, y: iris.maxY), options: [])
                ctx.restoreGState()
            }
            ctx.setStrokeColor(liveAlpha(irisCols[1], 0.55))
            ctx.setLineWidth(0.6)
            ctx.strokeEllipse(in: iris)
            if starryExcited {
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
                ctx.addPath(star); ctx.fillPath()
                ctx.setStrokeColor(liveColor(0xC89400, 0.85))
                ctx.setLineWidth(0.85)
                ctx.addPath(star); ctx.strokePath()
            } else {
                let hs: CGFloat = 3.0 + grow * 1.2
                if let g = CGGradient(colorsSpace: rgbColorSpace,
                                      colors: [NSColor.white.cgColor, NSColor.white.withAlphaComponent(0.0).cgColor] as CFArray, locations: [0.0, 1.0]) {
                    let hc = CGPoint(x: irisCX - irisRX * 0.38, y: irisCY - irisRY * 0.42)
                    ctx.drawRadialGradient(g, startCenter: hc, startRadius: 0, endCenter: hc, endRadius: hs, options: [])
                }
            }
            if isWatermelon && !starryExcited && startle < 0.25 && anger < 0.20 {
                // Official STAYREAL Watermelon Bro (Images #14 & #16): heavy coral-pink satin-embroidered worried eyelids
                // tilted in a classic anxious `八` angle (`/ \`: left lid higher toward center, right lid higher toward center)!
                let lidY = eye.minY + eye.height * (0.44 + (1.0 - open) * 0.44)
                let slope: CGFloat = (x < 0) ? -2.8 : 2.8 // `/` on left eye, `\` on right eye
                let lid = CGMutablePath()
                lid.move(to: CGPoint(x: eye.minX - 2.0, y: eye.minY - 2.0))
                lid.addLine(to: CGPoint(x: eye.maxX + 2.0, y: eye.minY - 2.0))
                lid.addLine(to: CGPoint(x: eye.maxX + 2.0, y: lidY + slope))
                lid.addLine(to: CGPoint(x: eye.minX - 2.0, y: lidY - slope))
                lid.closeSubpath()
                ctx.setFillColor(liveColor(0xF68599))
                ctx.addPath(lid); ctx.fillPath()
                // Crisp darker coral-pink satin-stitch border along the bottom lid crease + outer upper dome!
                ctx.setStrokeColor(liveColor(0xD44862, 0.92))
                ctx.setLineWidth(1.6)
                ctx.move(to: CGPoint(x: eye.minX - 1.0, y: lidY - slope))
                ctx.addLine(to: CGPoint(x: eye.maxX + 1.0, y: lidY + slope))
                ctx.strokePath()
                ctx.setStrokeColor(liveColor(0xFFD0D9, 0.65))
                ctx.setLineWidth(1.2)
                ctx.move(to: CGPoint(x: eye.minX + 1.5, y: lidY - slope - 1.5))
                ctx.addLine(to: CGPoint(x: eye.maxX - 1.5, y: lidY + slope - 1.5))
                ctx.strokePath()
            } else if open < 0.98 {
                liveEyelid(in: ctx, eye: eye, open: open, pal: pal)
            }
            ctx.restoreGState()
            if isWatermelon && !starryExcited && startle < 0.25 && anger < 0.20 {
                // Coral-pink satin outer stitch wrapping upper half of the eye dome (Images #14 & #16!)
                ctx.setStrokeColor(liveColor(0xDC556F, 0.85))
                ctx.setLineWidth(1.2)
                ctx.strokeEllipse(in: eye)
            } else {
                ctx.setStrokeColor(NSColor.black.withAlphaComponent(0.16).cgColor)
                ctx.setLineWidth(0.7)
                ctx.strokeEllipse(in: eye)
            }
        }

        // ---- Brows ----
        let hideStubborn = starryExcited || happy || squint || sleeping || yawn > 0.12 || startle > 0.25
        let showStubborn = pal.stubbornBrows && !hideStubborn
        let angryBrows = anger > 0.15 ? min(1, (anger - 0.15) / 0.5) : 0.0
        if dizzy < 0.28 && !password && (showStubborn || angryBrows > 0.01) {
            let fierce = angryBrows
            let alpha: CGFloat = showStubborn ? 1.0 : angryBrows
            let raise: CGFloat = (1.0 - alpha) * 3.0
            for x in [-eyeSep, eyeSep] as [CGFloat] {
                let sign: CGFloat = x < 0 ? -1.0 : 1.0
                let calmLift: CGFloat = (showStubborn && fierce <= 0.20) ? -2.2 : 0.0
                let outer = CGPoint(x: x + sign * 10.0, y: -15.6 - fierce * 1.4 + raise + calmLift)
                let inner = CGPoint(x: x - sign * 7.8, y: -11.4 + fierce * 4.8 + raise * 1.2 + calmLift * 0.7)
                let ctrl = CGPoint(x: x + sign * 1.2, y: (outer.y + inner.y) * 0.5)
                ctx.saveGState()
                if alpha < 1 { ctx.setAlpha(alpha) }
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
        let angerShow = showAngerMark ? max(anger - 0.15, 0.0) / 0.85 : 0.0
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
    }

    // MARK: Arms

    /// Short chubby plush arm: same velvet material in every pose (seated, typing, mouse, pen, gamepad, cover,
    /// scruff) so lifted forearms are 100% identical to seated ones. No ink contour — a soft inner crease only.
    static func drawLiveMojoArm(in ctx: CGContext, arm: CGPath, left: [CGPoint], right: [CGPoint], paw: CGRect, skin: SkinSpec, frontPaw: Bool) {
        let pal = livePalette(skin)
        let bb = arm.boundingBox
        // Subtle downward-only shadow so the shoulder root blends organically into the plush body (no hard dark cut seam!)
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: 2.2), blur: 3.0, color: NSColor.black.withAlphaComponent(0.10).cgColor)
        ctx.setFillColor(pal.armMid)
        ctx.addPath(arm)
        ctx.fillPath()
        ctx.restoreGState()
        ctx.saveGState()
        ctx.addPath(arm)
        ctx.clip()
        if let g = liveGrad([pal.armTop, pal.armMid, pal.armBottom], [0.0, 0.58, 1.0]) {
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
            ctx.setStrokeColor(liveAlpha(pal.armBottom, 0.34))
            ctx.setLineWidth(1.5)
            ctx.setLineCap(.round)
            ctx.setLineJoin(.round)
            ctx.addPath(crease)
            ctx.strokePath()
        }
        ctx.restoreGState()

        // Golden Shrimp: cute slender tangerine-coral plush shrimp claw mitten at the tip of the slender shrimp arm!
        if skin.mojoId == "golden-shrimp" {
            let clawTop = liveColor(0xFF8A38)
            let clawMid = liveColor(0xF66424)
            let clawBot = liveColor(0xD83A14)
            let clawRect = paw.insetBy(dx: -0.6, dy: -0.6)
            ctx.saveGState()
            ctx.addPath(CGPath(ellipseIn: clawRect, transform: nil))
            ctx.clip()
            ctx.setFillColor(clawBot)
            ctx.fill(clawRect)
            if let g = CGGradient(colorsSpace: rgbColorSpace,
                                  colors: [clawTop, clawMid, clawBot] as CFArray,
                                  locations: [0.0, 0.55, 1.0]) {
                let pc = CGPoint(x: clawRect.midX, y: clawRect.midY)
                ctx.drawRadialGradient(g, startCenter: CGPoint(x: pc.x - clawRect.width * 0.16, y: pc.y - clawRect.height * 0.18),
                                       startRadius: 0, endCenter: pc, endRadius: max(clawRect.width, clawRect.height) * 0.62, options: [.drawsAfterEndLocation])
            }
            drawPlushGrainOverlay(in: ctx, rect: clawRect, offset: .zero, alpha: 0.68)
            ctx.restoreGState()
            // Subtle cute V pincer-mitten notch + soft darker rim
            ctx.saveGState()
            ctx.setStrokeColor(liveAlpha(clawBot, 0.55))
            ctx.setLineWidth(1.0)
            ctx.strokeEllipse(in: clawRect.insetBy(dx: 0.5, dy: 0.5))
            ctx.setLineWidth(1.15)
            ctx.setLineCap(.round)
            ctx.setStrokeColor(liveColor(0x9E1E0A, 0.68))
            ctx.move(to: CGPoint(x: clawRect.midX, y: clawRect.maxY - clawRect.height * 0.34))
            ctx.addLine(to: CGPoint(x: clawRect.midX, y: clawRect.maxY - clawRect.height * 0.08))
            ctx.strokePath()
            ctx.restoreGState()
            return
        }

        // round puffy cotton paw (spherical 3D radial cushion shading + plush fleece locked to paw center)
        let pawIn = paw.insetBy(dx: paw.width * 0.06, dy: paw.height * 0.06)
        ctx.saveGState()
        ctx.addPath(CGPath(ellipseIn: paw, transform: nil))
        ctx.clip()
        ctx.setFillColor(pal.armBottom)
        ctx.fill(paw)
        if let g = CGGradient(colorsSpace: rgbColorSpace,
                              colors: [pal.armTop, pal.armTop, pal.armMid, pal.armBottom] as CFArray,
                              locations: [0.0, 0.25, 0.68, 1.0]) {
            let pc = CGPoint(x: paw.midX, y: paw.midY)
            ctx.drawRadialGradient(g, startCenter: CGPoint(x: pc.x - paw.width * 0.14, y: pc.y - paw.height * 0.18),
                                   startRadius: 0, endCenter: pc, endRadius: max(paw.width, paw.height) * 0.60, options: [.drawsAfterEndLocation])
        }
        drawPlushGrainOverlay(in: ctx, rect: paw, offset: .zero, alpha: 0.72)
        ctx.restoreGState()
        // paw edge: a soft darker rim only (no ink)
        ctx.saveGState()
        ctx.setStrokeColor(liveAlpha(pal.armBottom, 0.42))
        ctx.setLineWidth(1.0)
        ctx.strokeEllipse(in: pawIn)
        // two tiny toe creases
        ctx.setLineWidth(0.9)
        ctx.setStrokeColor(liveAlpha(pal.armBottom, 0.55))
        for side in [-1.0, 1.0] as [CGFloat] {
            ctx.move(to: CGPoint(x: paw.midX + side * paw.width * 0.16, y: paw.maxY - paw.height * 0.30))
            ctx.addLine(to: CGPoint(x: paw.midX + side * paw.width * 0.16, y: paw.maxY - paw.height * 0.12))
            ctx.strokePath()
        }
        ctx.restoreGState()
        let _ = pawIn
    }

    // MARK: Scruff lift

    private struct LiveMojoScruffMetrics {
        let cx: CGFloat
        let topY: CGFloat
        let bottomY: CGFloat
        let w: CGFloat
    }

    /// Single source of truth for scruff-lifted body geometry `(cx, topY, bottomY, w)`.
    /// Shared bit-for-bit across `liveMojoScruffPath`, `drawLiveMojoScruffOutline`, and `drawLiveMojoScruffBody`
    /// so asymmetric silhouettes (`banana-bro`, `golden-shrimp`, `bass-bro`, etc.) NEVER drift off-axis from
    /// `path.boundingBox` distortion during scruff lift!
    private static func liveMojoScruffMetrics(head: CGPoint, rumpX: CGFloat, bottomY: CGFloat, startle: CGFloat,
                                              skin: SkinSpec) -> LiveMojoScruffMetrics? {
        switch skin.mojoId {
        case "watermelon-bro":
            return LiveMojoScruffMetrics(cx: head.x + (rumpX - head.x) * 0.20, topY: head.y - 41.0, bottomY: min(bottomY, head.y + 53.0), w: 64.5 - startle * 1.5)
        case "banana-bro":
            return LiveMojoScruffMetrics(cx: head.x + (rumpX - head.x) * 0.20, topY: head.y - 54.0, bottomY: min(bottomY, head.y + 62.0), w: 66.5 - startle * 1.6)
        case "cherry-twins":
            return LiveMojoScruffMetrics(cx: head.x + (rumpX - head.x) * 0.20, topY: head.y - 26.0, bottomY: min(bottomY, head.y + 46.0), w: 54.0)
        case "acoustic-guitar":
            return LiveMojoScruffMetrics(cx: head.x + (rumpX - head.x) * 0.20, topY: head.y - 48.0, bottomY: min(bottomY, head.y + 52.0), w: 48.0 - startle * 1.2)
        case "bass-bro":
            return LiveMojoScruffMetrics(cx: head.x + (rumpX - head.x) * 0.20, topY: head.y - 40.0, bottomY: min(bottomY, head.y + 58.0), w: 49.0 - startle * 1.2)
        case "golden-shrimp":
            return LiveMojoScruffMetrics(cx: head.x + (rumpX - head.x) * 0.20, topY: head.y - 44.0, bottomY: min(bottomY, head.y + 50.0), w: 56.0 - startle * 1.4)
        case "green-apple":
            return LiveMojoScruffMetrics(cx: head.x + (rumpX - head.x) * 0.20, topY: head.y - 44.0, bottomY: min(bottomY, head.y + 52.0), w: 54.5 - startle * 1.4)
        case "little-chili":
            return LiveMojoScruffMetrics(cx: head.x + (rumpX - head.x) * 0.22, topY: head.y - 43.0, bottomY: min(bottomY, head.y + 62.0), w: 44.0 - startle * 1.2)
        case "shy-strawberry":
            return LiveMojoScruffMetrics(cx: head.x + (rumpX - head.x) * 0.22, topY: head.y - 42.0, bottomY: min(bottomY, head.y + 59.0), w: 47.0 - startle * 1.5)
        default:
            return nil
        }
    }

    /// Character-tailored smooth plump fluffy scruff-lifted body (zero ghost cat tail or flat cutoff).
    static func liveMojoScruffPath(head: CGPoint, rumpX: CGFloat, bottomY: CGFloat, hipLagX: CGFloat, startle: CGFloat,
                                   skin: SkinSpec) -> CGPath {
        let id = skin.mojoId
        if let m = liveMojoScruffMetrics(head: head, rumpX: rumpX, bottomY: bottomY, startle: startle, skin: skin) {
            if id == "cherry-twins" {
                let twins = liveCherryTwinPaths(topY: m.topY, bottomY: m.bottomY, w: m.w, lieS: 0)
                let combined = CGMutablePath()
                let tx = CGAffineTransform(translationX: m.cx, y: 0)
                combined.addPath(twins.left, transform: tx)
                combined.addPath(twins.right, transform: tx)
                return combined
            }
            let raw: CGPath
            switch id {
            case "watermelon-bro":  raw = liveWatermelonPath(topY: m.topY, bottomY: m.bottomY, w: m.w, lieS: 0)
            case "banana-bro":      raw = liveBananaPath(topY: m.topY, bottomY: m.bottomY, w: m.w, lieS: 0)
            case "acoustic-guitar": raw = liveAcousticGuitarPath(topY: m.topY, bottomY: m.bottomY, w: m.w, lieS: 0)
            case "bass-bro":        raw = liveBassBodyPath(topY: m.topY, bottomY: m.bottomY, w: m.w, lieS: 0)
            case "golden-shrimp":   raw = liveGoldenShrimpPath(topY: m.topY, bottomY: m.bottomY, w: m.w, lieS: 0)
            case "green-apple":     raw = liveRealApplePath(topY: m.topY, bottomY: m.bottomY, w: m.w, lieS: 0)
            case "little-chili":    raw = liveChiliPath(topY: m.topY, bottomY: m.bottomY, w: m.w, lieS: 0)
            case "shy-strawberry":  raw = liveStrawberryPath(topY: m.topY, bottomY: m.bottomY, w: m.w, lieS: 0)
            default:                raw = liveBallPath(topY: m.topY, bottomY: m.bottomY, w: m.w, lieS: 0)
            }
            var tx = CGAffineTransform(translationX: m.cx, y: 0)
            return raw.copy(using: &tx) ?? raw
        }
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

    static func drawLiveMojoScruffOutline(in ctx: CGContext, path: CGPath, head: CGPoint, rumpX: CGFloat, bottomY: CGFloat, startle: CGFloat, physics: CatPhysics, skin: SkinSpec, outlineWidth: CGFloat) {
        let id = skin.mojoId
        let pal = livePalette(skin)
        let bb = path.boundingBox
        let m = liveMojoScruffMetrics(head: head, rumpX: rumpX, bottomY: bottomY, startle: startle, skin: skin)
        let cx = m?.cx ?? bb.midX
        let topY = m?.topY ?? bb.minY
        let botY = m?.bottomY ?? bb.maxY
        let w = m?.w ?? (bb.width * 0.5)
        ctx.saveGState()
        ctx.translateBy(x: head.x, y: head.y)
        ctx.rotate(by: physics.headTilt.value * 0.35)
        ctx.translateBy(x: -head.x, y: -head.y)
        ctx.setStrokeColor(blackOutlineColor.cgColor)
        ctx.setLineWidth(outlineWidth)
        ctx.setLineJoin(.round)
        if id == "banana-bro" || id == "acoustic-guitar" || id == "bass-bro" || id == "golden-shrimp" || id == "green-apple" {
            ctx.saveGState()
            ctx.translateBy(x: cx, y: 0)
            drawLiveMojoBodyAttachments(in: ctx, id: id, topY: topY, bottomY: botY, w: w, lieS: 0,
                                        physics: physics, pal: pal, surfOffset: .zero,
                                        outlineOnly: true, outlineWidth: outlineWidth, isScruff: true)
            ctx.restoreGState()
        }
        ctx.addPath(path)
        ctx.strokePath()
        ctx.restoreGState()
    }

    static func drawLiveMojoScruffBody(in ctx: CGContext, path: CGPath, head: CGPoint, rumpX: CGFloat, bottomY: CGFloat, startle: CGFloat, physics: CatPhysics, skin: SkinSpec) {
        let yawRad = physics.headYaw.value * KuroRig.yawPerUnit
        let pitchRad = physics.headPitch.value * KuroRig.pitchPerUnit
        let surfProj = projectHead3D(x: 0.0, y: 0.0, z: 32.0, yawRad: yawRad * 0.72, pitchRad: pitchRad * 0.78).pt
        let pal = livePalette(skin)
        let id = skin.mojoId
        let bodyAttachAfterFill = (id == "banana-bro" || id == "bass-bro" || id == "golden-shrimp")
        let bodyAttachBeforeFill = (id == "acoustic-guitar" || id == "green-apple")
        ctx.saveGState()
        ctx.translateBy(x: head.x, y: head.y)
        ctx.rotate(by: physics.headTilt.value * 0.35)
        ctx.translateBy(x: -head.x, y: -head.y)
        let bb = path.boundingBox
        let m = liveMojoScruffMetrics(head: head, rumpX: rumpX, bottomY: bottomY, startle: startle, skin: skin)
        let cx = m?.cx ?? bb.midX
        let topY = m?.topY ?? bb.minY
        let botY = m?.bottomY ?? bb.maxY
        let w = m?.w ?? (bb.width * 0.5)
        if bodyAttachBeforeFill {
            ctx.saveGState()
            ctx.translateBy(x: cx, y: 0)
            drawLiveMojoBodyAttachments(in: ctx, id: id, topY: topY, bottomY: botY, w: w, lieS: 0,
                                        physics: physics, pal: pal, surfOffset: surfProj,
                                        outlineOnly: false, outlineWidth: blackOutlineWidth * 2.0, isScruff: true)
            ctx.restoreGState()
        }
        if id == "watermelon-bro" {
            ctx.saveGState()
            ctx.translateBy(x: cx, y: 0)
            let localPath = liveWatermelonPath(topY: topY, bottomY: botY, w: w, lieS: 0)
            drawLiveWatermelonInterior(in: ctx, path: localPath, topY: topY, bottomY: botY, w: w, lieS: 0,
                                       pal: pal, surfOffset: surfProj, surfScaleX: max(0.72, cos(yawRad * 0.65)),
                                       surfScaleY: max(0.78, cos(pitchRad * 0.55)))
            drawSoftPlushEdge(in: ctx, path: localPath, edgeCol: pal.leaf[1], rimWidth: 1.5)
            ctx.restoreGState()
        } else if id == "cherry-twins" {
            ctx.saveGState()
            ctx.translateBy(x: cx, y: 0)
            let twins = liveCherryTwinPaths(topY: topY, bottomY: botY, w: w, lieS: 0)
            liveVelvet(in: ctx, path: twins.left, pal: pal, shadow: false, surfaceOffset: surfProj)
            drawSoftPlushEdge(in: ctx, path: twins.left, edgeCol: pal.mid, rimWidth: 1.4)
            liveVelvet(in: ctx, path: twins.right, pal: pal, shadow: false, surfaceOffset: surfProj)
            drawSoftPlushEdge(in: ctx, path: twins.right, edgeCol: pal.mid, rimWidth: 1.4)
            ctx.restoreGState()
        } else if id == "acoustic-guitar" {
            ctx.saveGState()
            ctx.translateBy(x: cx, y: 0)
            let localPath = liveAcousticGuitarPath(topY: topY, bottomY: botY, w: w, lieS: 0)
            drawLiveAcousticGuitarBody(in: ctx, path: localPath, topY: topY, bottomY: botY, w: w, lieS: 0,
                                       pal: pal, surfOffset: surfProj, surfScaleX: max(0.72, cos(yawRad * 0.65)),
                                       surfScaleY: max(0.78, cos(pitchRad * 0.55)))
            drawSoftPlushEdge(in: ctx, path: localPath, edgeCol: pal.leaf[2], rimWidth: 1.5)
            ctx.restoreGState()
        } else {
            liveVelvet(in: ctx, path: path, pal: pal, shadow: false,
                       surfaceOffset: surfProj, surfaceScaleX: max(0.72, cos(yawRad * 0.65)),
                       surfaceScaleY: max(0.78, cos(pitchRad * 0.55)))
            if id == "shy-strawberry" {
                ctx.saveGState()
                ctx.translateBy(x: cx, y: 0)
                let localPath = liveStrawberryPath(topY: topY, bottomY: botY, w: w, lieS: 0)
                drawLiveStrawberrySeeds(in: ctx, path: localPath, topY: topY, bottomY: botY, w: w, surfOffset: surfProj)
                ctx.restoreGState()
            } else if id == "banana-bro" {
                ctx.saveGState()
                ctx.translateBy(x: cx, y: 0)
                let localPath = liveBananaPath(topY: topY, bottomY: botY, w: w, lieS: 0)
                drawLiveBananaDetails(in: ctx, path: localPath, topY: topY, bottomY: botY, w: w, lieS: 0, pal: pal, surfOffset: surfProj)
                ctx.restoreGState()
            } else if id == "bass-bro" {
                ctx.saveGState()
                ctx.translateBy(x: cx, y: 0)
                let localPath = liveBassBodyPath(topY: topY, bottomY: botY, w: w, lieS: 0)
                drawLiveBassDetails(in: ctx, path: localPath, topY: topY, bottomY: botY, w: w, surfOffset: surfProj)
                ctx.restoreGState()
            } else if id == "golden-shrimp" {
                ctx.saveGState()
                ctx.translateBy(x: cx, y: 0)
                let localPath = liveGoldenShrimpPath(topY: topY, bottomY: botY, w: w, lieS: 0)
                drawLiveGoldenShrimpDetails(in: ctx, path: localPath, topY: topY, bottomY: botY, w: w, surfOffset: surfProj)
                ctx.restoreGState()
            } else if id == "pure-bunny" {
                ctx.saveGState()
                ctx.translateBy(x: cx, y: 0)
                let localPath = liveBallPath(topY: topY, bottomY: botY, w: w, lieS: 0)
                drawLiveBunnyOveralls(in: ctx, path: localPath, topY: topY, bottomY: botY, w: w, surfOffset: surfProj)
                ctx.restoreGState()
            }
            drawSoftPlushEdge(in: ctx, path: path, edgeCol: id == "pure-bunny" ? pal.bottom : pal.mid, rimWidth: 1.5)
        }
        if bodyAttachAfterFill {
            ctx.saveGState()
            ctx.translateBy(x: cx, y: 0)
            drawLiveMojoBodyAttachments(in: ctx, id: id, topY: topY, bottomY: botY, w: w, lieS: 0,
                                        physics: physics, pal: pal, surfOffset: surfProj,
                                        outlineOnly: false, outlineWidth: blackOutlineWidth * 2.0, isScruff: true)
            ctx.restoreGState()
        }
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
        let stickSet = set[.lightstick] != nil ? set : (MojoAtlas.sprites(for: "bubu-orange") ?? [:])
        guard let stickImg = stickSet[.lightstick] else { return }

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

        if stickSet[.lightstickGlow] != nil {
            ctx.saveGState()
            ctx.setAlpha(pop * (0.72 + 0.22 * beat))
            drawMojoSprite(stickSet, in: ctx, .lightstickGlow, px: 0, py: 0, ax: 0.5, ay: 1.0, sc: k)
            ctx.restoreGState()
        }

        // 2. Approved straight Mayday lightstick sprite at the EXACT same (px, py, ax, ay, sc)
        drawMojoSprite(stickSet, in: ctx, .lightstick, px: 0, py: 0, ax: 0.5, ay: 1.0, sc: k)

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

    /// Orbiting golden dizzy halo stars drawn in character-local space (inside the fall/wobble transform!)
    /// anchored to each doll's true crown (`dizzyHaloX`, `dizzyHaloY`) from `shared/mojo-skins.json`.
    static func drawLiveMojoDizzyHalo(in ctx: CGContext, head: CGPoint, physics: CatPhysics, skin: SkinSpec, dizzy: CGFloat) {
        guard dizzy > 0.10 else { return }
        let spec = sharedDollSpecs[skin.mojoId] ?? sharedDollSpecs["bubu-orange"]!
        let hx = head.x + spec.dizzyHaloX
        let hy = head.y + spec.dizzyHaloY
        let da = min(1.0, (dizzy - 0.10) / 0.22)
        let ph = physics.dizzyPhase

        ctx.saveGState()
        ctx.translateBy(x: hx, y: hy)
        ctx.rotate(by: -0.08)
        ctx.setStrokeColor(NSColor(calibratedRed: 0.96, green: 0.62, blue: 0.04, alpha: 0.56 * da).cgColor)
        ctx.setLineWidth(1.6)
        ctx.setLineDash(phase: 0, lengths: [4.0, 4.0])
        ctx.strokeEllipse(in: CGRect(x: -27.0, y: -8.0, width: 54.0, height: 16.0))
        ctx.setLineDash(phase: 0, lengths: [])
        ctx.rotate(by: 0.08)

        for i in 0..<3 {
            let a = ph * 0.85 + CGFloat(i) * (.pi * 2.0 / 3.0)
            let sx = cos(a) * 27.0
            let sy = sin(a) * 8.0
            let depth = 0.78 + 0.28 * ((sin(a) + 1.0) * 0.5)
            let sz = 6.2 * depth
            let al = da * (0.70 + 0.30 * depth)
            ctx.saveGState()
            ctx.setAlpha(al)
            drawMojoStar(in: ctx, center: CGPoint(x: sx, y: sy), size: sz + 1.8, color: NSColor.white.cgColor, rot: a * 1.2)
            drawMojoStar(in: ctx, center: CGPoint(x: sx, y: sy), size: sz, color: liveColor(0xFFC815), rot: a * 1.2)
            ctx.restoreGState()
        }
        ctx.restoreGState()
    }
}
