// MARK: - MOJO FAMILY Plush Doll Renderer (renderStyle "mojo") — Linux / Cairo
//
// 1:1 port of Sources/MojoRenderer.swift. Independent 19-slot sprite rig (shared/MojoAtlas.hpp) sharing the exact
// Xiao Douni V2 comic desk (keyboard / mouse / tablet) with `.douni` / `.beagle`, so `.kurokb` skins keep working.
// Everything is drawn in V2Space (832x720) under the same desk transform. Listening to music is shown with a
// cheering lightstick + floating notes instead of cat-ear headphones.
//
// The authentic STAYREAL 2D art already carries the face on `body` / `sleepBody` / `liftBody`, so this renderer
// never overlays the eye / mouth / blush slots: only the top accessory (drawn behind the body, seated on the crown),
// the symmetric short paws (lower half only, never covering the face), the napping bubble, the fast-typing anger
// mark and the Mayday lightstick FX.
//
// Include order: this header may be included on its own (it pulls in CatRenderer.hpp first) or from the tail of
// CatRenderer.hpp (which only forward-declares `drawMojoScene`). Both orders work; see the guard pair below.
#pragma once

#include "CatRenderer.hpp"

#include <cstring>
#include <string>
#include <unordered_map>

struct MojoBounds {
    double x = 0, y = 0, w = 0, h = 0;  // opaque art bbox in sprite pixels (y-down)
};

class MojoRenderer {
public:
    // ---- Atlas cache -------------------------------------------------------------------------
    // Key: "skin:<id>:<size>" for a custom `mojoAtlasPng`, "char:<id>" for the embedded character atlas.
    static std::string cacheKeyFor(const SkinSpec& skin) {
        if (!skin.mojoAtlasPng.empty()) return "skin:" + skin.id + ":" + std::to_string(skin.mojoAtlasPng.size());
        return "char:" + skin.mojoId;
    }

    static void purgeMojoAtlasCache() {
        for (auto& kv : g_cache()) {
            if (kv.second) cairo_surface_destroy(kv.second);
        }
        g_cache().clear();
        g_bounds().clear();
    }

    /// Decoded atlas surface for `skin` (custom `mojoAtlasPng` wins over the embedded character atlas); nullptr on failure.
    static cairo_surface_t* atlasFor(const SkinSpec& skin) {
        const std::string key = cacheKeyFor(skin);
        auto& cache = g_cache();
        auto it = cache.find(key);
        if (it != cache.end()) return it->second;
        cairo_surface_t* s = nullptr;
        if (!skin.mojoAtlasPng.empty()) {
            s = decodePng(skin.mojoAtlasPng.data(), skin.mojoAtlasPng.size());
        } else {
            const mojo_atlas::CharacterInfo& c = mojo_atlas::findCharacter(skin.mojoId);
            s = decodePng(c.pngData, c.pngSize);
        }
        cache[key] = s;  // negative results are cached too (a broken skin must not re-decode every frame)
        return s;
    }

    // ---- Per-character crown-seating nudge for `topAcc` (1x body px; dx → right, dy → down). ----------
    // The atlas slot is only 120 px tall with its anchor row at 112, so a 20+ px sink cannot be baked into the PNG
    // without clipping the art — applied here in screen space, keeping `CharacterInfo` untouched (Win/macOS ABI).
    struct Nudge { double dx, dy; };
    static const std::unordered_map<std::string, Nudge>& mojoTopAccNudges() {
        static const std::unordered_map<std::string, Nudge> table = {
            { "banana-bro", { 60, 20 } },  // brown stem centred on the banana tip (apex 60 px right of centre), seated on it
            { "bass-bro",   { 0, 22 } },   // neck bottom sinks seamlessly into the red bass body's top groove
        };
        return table;
    }
    static void topAccNudge(const std::string& id, double& dx, double& dy) {
        dx = 0; dy = 0;
        auto it = mojoTopAccNudges().find(id);
        if (it != mojoTopAccNudges().end()) { dx = it->second.dx; dy = it->second.dy; }
    }

    /// Opaque bounding box (alpha > 24) of one slot of the atlas, in y-down image pixels; cached per (surface, slot).
    static MojoBounds opaqueBounds(cairo_surface_t* atlas, mojo_atlas::SpriteId id) {
        const mojo_atlas::Rect& r = mojo_atlas::kRects[id];
        MojoBounds fallback = { 0, 0, (double)r.w, (double)r.h };
        if (!atlas || cairo_surface_status(atlas) != CAIRO_STATUS_SUCCESS) return fallback;
        cairo_surface_flush(atlas);
        unsigned char* data = cairo_image_surface_get_data(atlas);
        const int aw = cairo_image_surface_get_width(atlas);
        const int ah = cairo_image_surface_get_height(atlas);
        const int stride = cairo_image_surface_get_stride(atlas);
        cairo_format_t fmt = cairo_image_surface_get_format(atlas);
        if (!data || fmt != CAIRO_FORMAT_ARGB32 || r.x < 0 || r.y < 0 || r.x + r.w > aw || r.y + r.h > ah) return fallback;
        auto& bmap = g_bounds();
        const uint64_t key = (static_cast<uint64_t>(reinterpret_cast<uintptr_t>(atlas)) << 8) | (uint64_t)id;
        auto it = bmap.find(key);
        if (it != bmap.end()) return it->second;
        int minX = r.w, minY = r.h, maxX = -1, maxY = -1;
        for (int y = 0; y < r.h; ++y) {
            const unsigned char* row = data + (size_t)(r.y + y) * stride + (size_t)r.x * 4;
            for (int x = 0; x < r.w; ++x) {
                if (row[x * 4 + 3] > 24) {  // ARGB32 little-endian: B,G,R,A
                    if (x < minX) minX = x;
                    if (x > maxX) maxX = x;
                    if (y < minY) minY = y;
                    if (y > maxY) maxY = y;
                }
            }
        }
        MojoBounds b = fallback;
        if (maxX >= 0) b = { (double)minX, (double)minY, (double)(maxX - minX + 1), (double)(maxY - minY + 1) };
        bmap.emplace(key, b);
        return b;
    }

    // ---- Scene -------------------------------------------------------------------------------
    static void drawMojoScene(cairo_t* cr, const CatPhysics& physics, const SkinSpec& skin,
                              const KeyboardSkinSpec& kbSkin, const CatSettings& settings) {
        using PtD = CatRenderer::PtD;
        EyeColorTheme eyeTheme = settings.eyeTheme;
        const double scruff = std::clamp((double)physics.scruffDrag.value, 0.0, 1.0);
        const double scruffS = CatRenderer::smoothstepD(0.0, 1.0, scruff);
        const double lie = std::clamp((double)physics.lieIntensity.value, 0.0, 1.0);
        const double sleepVal = std::max(lie, physics.sleepiness > 0.48f ? std::min(1.0, ((double)physics.sleepiness - 0.48) / 0.35) : 0.0);
        const double sleepS = CatRenderer::smoothstepD(0.0, 1.0, sleepVal) * (1.0 - scruffS);
        const double anger = std::clamp((double)physics.angerIntensity.value, 0.0, 1.0);
        const double happy = std::max((double)physics.petHeadIntensity, (double)physics.petBodyIntensity);
        const double t = (double)physics.time;
        const double breath = std::sin(t * 2.3);
        const double seatX = CatPhysics::SeatAnchor.x + physics.bodyShiftX.value;

        constexpr double deskV2Scale = 0.405;
        const double deskTx = 14.0 + physics.bodyShiftX.value;
        constexpr double deskTy = 58.0;  // desk sits a touch lower than Douni so the low-set mouth stays visible above the keys

        // Same desk styling as Douni V2 / Beagle: retro grey by default, or the chosen .kurokb skin
        const bool useDefaultRetroGrey = (kbSkin.id == "builtin:0");
        RGBA kbDeckColor     = useDefaultRetroGrey ? RGBA{ 0.725, 0.733, 0.733, 1.0 } : CatRenderer::toRGBA(kbSkin.deck);
        RGBA kbBevelColor    = useDefaultRetroGrey ? RGBA{ 0.608, 0.616, 0.612, 1.0 } : CatRenderer::toRGBA(kbSkin.base);
        RGBA kbKeyColor      = useDefaultRetroGrey ? RGBA{ 0.698, 0.706, 0.702, 1.0 } : CatRenderer::toRGBA(kbSkin.key);
        RGBA kbAccentColor   = useDefaultRetroGrey ? RGBA{ 0.658, 0.666, 0.662, 1.0 } : CatRenderer::toRGBA(kbSkin.accent);
        RGBA mouseBodyColor  = useDefaultRetroGrey ? RGBA{ 0.745, 0.753, 0.753, 1.0 } : CatRenderer::toRGBA(kbSkin.mouseBody);
        RGBA mouseWheelColor = useDefaultRetroGrey ? RGBA{ 0.36, 0.35, 0.34, 1.0 } : CatRenderer::toRGBA(kbSkin.wheel);
        RGBA baseGlow        = useDefaultRetroGrey ? RGBA{ 1.0, 0.84, 0.24, 1.0 } : CatRenderer::eyeGlow(eyeTheme);
        RGBA glowBaseColor   = anger > 0.05
            ? CatRenderer::blend(baseGlow, RGBA{ 1.0, 0.34, 0.14, 1.0 }, std::min(0.88, anger * 0.88))
            : baseGlow;
        RGBA eyeCol = CatRenderer::eyePrimary(eyeTheme);
        RGBA ink = skin.palette.outline.set ? CatRenderer::toRGBA(skin.palette.outline) : CatRenderer::douniInkColor;
        constexpr double catLW = 10.8;
        constexpr double kbLW = 12.6;

        const double impY = std::clamp((double)physics.kbImpactY.value, -0.4, 1.3);
        const double impT = std::clamp((double)physics.kbImpactTilt.value, -0.9, 0.9);
        const double leftPose = std::clamp((double)physics.douniLeftRaise.value, -1.08, 1.08);
        const double rightPose = std::clamp((double)physics.douniRightRaise.value, -1.08, 1.08);
        const double mouseBlend = std::clamp((double)physics.douniMouseBlend.value, 0.0, 1.0);
        const bool isTablet = physics.isTabletActive;
        const bool typingActive = std::fabs(leftPose) > 0.20 || std::fabs(rightPose) > 0.20;

        const PtD mouseCenter = {
            168.0 + (double)physics.mouseOffset.point().x * 5.2,
            286.0 + (double)physics.mouseOffset.point().y * 4.5
        };
        const double mousePress = (double)std::max(physics.mousePressLeft.value, std::max(physics.mousePressRight.value, physics.mousePressMiddle.value));
        const auto nibUV = CatRenderer::douniTabletUV(physics.tabletNib.point());
        const PtD v2Nib = CatRenderer::v2TabletPointD(nibUV.first, nibUV.second);
        const double tabletPress = std::clamp((double)physics.tabletPenPress.value, 0.0, 1.0);
        const double gazeX = std::clamp((double)physics.eyeGaze.point().x, -1.0, 1.0);
        const double music = (double)physics.musicIntensity;
        const double beat = std::fabs(std::sin((double)physics.musicPhase));

        // Desk only (mouse / tablet + keyboard), optionally faded by `alpha` and dropped by `dropY` canvas px.
        auto drawV2Desk = [&](double alpha, double dropY) {
            if (alpha <= 0.01) return;
            cairo_save(cr);
            const bool grouped = alpha < 0.995;
            if (grouped) cairo_push_group(cr);
            cairo_translate(cr, deskTx, deskTy + dropY);
            cairo_scale(cr, deskV2Scale, deskV2Scale);
            cairo_set_line_cap(cr, CAIRO_LINE_CAP_ROUND);
            cairo_set_line_join(cr, CAIRO_LINE_JOIN_ROUND);
            if (isTablet) {
                CatRenderer::drawDouniComicTablet(cr, physics, kbDeckColor, kbBevelColor, kbKeyColor, kbAccentColor,
                                                  glowBaseColor, eyeCol, ink, catLW, mouseBlend < 0.18);
            } else {
                CatRenderer::drawDouniComicMouse(cr, mouseCenter, (double)physics.mousePressLeft.value, (double)physics.mousePressRight.value,
                                                 mouseBodyColor, kbBevelColor, mouseWheelColor, glowBaseColor, ink, catLW, (double)physics.mousePressMiddle.value);
            }
            CatRenderer::drawDouniV2Keyboard(cr, physics, kbDeckColor, kbBevelColor, kbKeyColor, kbAccentColor, glowBaseColor,
                                             settings.showsKeyboardMarquee(), ink, kbLW, impY, impT);
            if (grouped) {
                cairo_pop_group_to_source(cr);
                cairo_paint_with_alpha(cr, alpha);
            }
            cairo_restore(cr);
        };

        cairo_surface_t* atlas = atlasFor(skin);
        if (!atlas) { drawV2Desk(1.0, 0.0); return; }
        const mojo_atlas::CharacterInfo& info = mojo_atlas::findCharacter(skin.mojoId);
        const double topAccScale = (double)info.top_acc_scale_permille / 1000.0;
        const double slotW(mojo_atlas::kRects[mojo_atlas::body].w), slotH(mojo_atlas::kRects[mojo_atlas::body].h);

        // Plush metrics in V2Space (832x720), derived from the real opaque bounds of the body sprite
        constexpr double SM = 1.55;  // seated plush scale inside V2Space (Beagle uses 1.76 for its head)
        constexpr double SL = 0.74;  // lifted (canvas space)
        constexpr double SS = 0.80;  // napping (canvas space)
        const double bodyW = slotW * SM;
        const double bodyH = slotH * SM;

        // ---- Cheer (lightstick) strength: music / fast typing / petting / active keys ----
        const double cheerTarget = (music > 0.04 || anger > 0.04 || happy > 0.12 || typingActive) ? 1.0 : 0.0;
        double& cheerA = s_cheerAlpha();
        double& cheerT = s_cheerLastT();
        if (cheerT >= 0 && t > cheerT && t - cheerT < 0.5) {
            const double dt = t - cheerT;
            const double rate = cheerTarget > cheerA ? 5.0 : 2.2;
            cheerA += (cheerTarget - cheerA) * std::min(1.0, dt * rate);
        } else {
            cheerA = cheerTarget;  // first frame / headless seek: snap
        }
        cheerT = t;
        const double cheerAlpha = std::clamp(cheerA, 0.0, 1.0);

        // Opaque art metrics of a body sprite: (centre x offset from the sprite centre, crown offset, width, height) x sc.
        auto bodyMetrics = [&](mojo_atlas::SpriteId bodyId, double sc, double& cxOff, double& top, double& w, double& h) {
            const mojo_atlas::Rect& rr = mojo_atlas::kRects[bodyId];
            MojoBounds bb = opaqueBounds(atlas, bodyId);
            cxOff = (bb.x + bb.w * 0.5 - rr.w * 0.5) * sc;
            top = bb.y * sc;
            w = bb.w * sc;
            h = bb.h * sc;
        };

        // Password field focused: a gentle privacy shade (ink sunglasses bar) over the eyes — the only face overlay.
        auto drawPrivacyShade = [&](double cx, double bodyTopY, double sc, mojo_atlas::SpriteId bodyId) {
            if (!physics.passwordFieldFocused) return;
            double m0, m1, m2, m3;
            bodyMetrics(bodyId, sc, m0, m1, m2, m3);
            const double bcx = cx + m0, bw = m2, bh = m3;
            const double eyeY = bodyTopY + m1 + bh * 0.40;
            const double barW = bw * 0.56, barH = std::max(8.0, bh * 0.135);
            const double rx = bcx - barW / 2, ry = eyeY - barH / 2;
            // soft shadow
            cairo_save(cr);
            CatRenderer::setCol(cr, RGBA{ 0, 0, 0, 0.28 });
            roundedRect(cr, rx, ry + sc * 1.5, barW, barH, barH / 2);
            cairo_fill(cr);
            cairo_restore(cr);
            CatRenderer::setCol(cr, ink);
            roundedRect(cr, rx, ry, barW, barH, barH / 2);
            cairo_fill(cr);
            // glint
            CatRenderer::setCol(cr, RGBA{ 1, 1, 1, 0.55 });
            cairo_new_sub_path(cr);
            cairo_arc(cr, rx + barW * 0.10 + barW * 0.07, ry + barH * 0.22 + barH * 0.15, barH * 0.15, 0.0, 6.28318530717958);
            cairo_new_sub_path(cr);
            cairo_arc(cr, rx + barW * 0.60 + barW * 0.07, ry + barH * 0.22 + barH * 0.15, barH * 0.15, 0.0, 6.28318530717958);
            cairo_fill(cr);
        };
        // Napping: comic sleep bubble drifting up from the crown of `sleepBody`.
        auto drawSleepBubble = [&](double cx, double bodyTopY, double sc, mojo_atlas::SpriteId bodyId) {
            double m0, m1, m2, m3;
            bodyMetrics(bodyId, sc, m0, m1, m2, m3);
            const double bubSc = sc * (0.95 + 0.12 * std::sin(t * 2.2));
            drawSprite(cr, atlas, mojo_atlas::bubble, cx + m0 + m2 * 0.60,
                       bodyTopY + m1 + m3 * 0.06 + breath * 1.5 - std::fabs(std::sin(t * 1.3)) * 3.0, 0.5, 0.5, bubSc, 0.0, 1.0);
        };
        // Fast-typing anger mark bouncing beside the crown.
        auto drawAngerMark = [&](double cx, double bodyTopY, double sc, mojo_atlas::SpriteId bodyId) {
            double m0, m1, m2, m3;
            bodyMetrics(bodyId, sc, m0, m1, m2, m3);
            const double pulse = 1.0 + std::sin(t * 14.0) * 0.12;
            const double hop = std::fabs(std::sin(t * 9.0)) * 4.0;
            drawSprite(cr, atlas, mojo_atlas::anger, cx + m0 + m2 * 0.34, bodyTopY + m1 - sc * 10 - hop, 0.5, 0.5,
                       sc * 0.9 * pulse * (0.8 + 0.2 * std::min(1.0, anger * 3)), std::sin(t * 9.0) * 0.15, 1.0);
        };

        // (cx, spriteTopY, sc, rot, bodyId, embed) — top accessory seated seamlessly on the crown of the opaque art:
        // the kTopAnchorY row (art bottom) is laid `embed` px *below* the crown so it sinks into the head, and the
        // accessory is drawn BEFORE the body so the overlap tucks behind it (never floats).
        auto drawTopAcc = [&](double cx, double bodyTopY, double sc, double rot, mojo_atlas::SpriteId bodyId, double embed) {
            double m0, m1, m2, m3;
            bodyMetrics(bodyId, sc, m0, m1, m2, m3);
            const double k = sc * topAccScale;
            const double accH = (double)mojo_atlas::kRects[mojo_atlas::topAcc].h;
            const double ay = std::min(1.0, (double)mojo_atlas::kTopAnchorY / std::max(1.0, accH));
            double nx = 0, ny = 0;
            topAccNudge(info.id, nx, ny);
            drawSprite(cr, atlas, mojo_atlas::topAcc, cx + m0 + nx * sc, bodyTopY + m1 + (embed + ny) * sc, 0.5, ay, k, rot, 1.0);
        };

        // Short plush paw stretched from shoulder to tip. pawL's wrist is on its right end, pawR's on its left end;
        // both are laid along the shoulder→tip axis with the wrist end at the shoulder.
        auto drawPaw = [&](PtD sh, PtD tip, bool isLeft) {
            const double dx = tip.x - sh.x, dy = tip.y - sh.y;
            const double dist = std::max(24.0, std::hypot(dx, dy));
            const mojo_atlas::Rect& pr = mojo_atlas::kRects[isLeft ? mojo_atlas::pawL : mojo_atlas::pawR];
            const double pawSc = SM * 0.72;
            const double native = (double)pr.w * pawSc * 0.90;
            const double lenScale = std::clamp(dist / native, 0.55, 1.60);
            cairo_save(cr);
            cairo_translate(cr, (sh.x + tip.x) * 0.5, (sh.y + tip.y) * 0.5);
            cairo_rotate(cr, std::atan2(dy, dx));
            cairo_scale(cr, (isLeft ? -1.0 : 1.0) * lenScale, 1.0);
            drawSprite(cr, atlas, isLeft ? mojo_atlas::pawL : mojo_atlas::pawR, 0, 0, 0.5, 0.5, pawSc, 0.0, 1.0);
            cairo_restore(cr);
        };

        // Lightstick + glow + rising star/note particles (cheer). `k` is the sprite scale, `sway` the tilt in radians;
        // layer 0 = soft glow (behind the body), 1 = stick + particles (in front).
        auto drawCheer = [&](PtD stickBase, double k, double sway, double alpha, int layer) {
            if (alpha <= 0.01) return;
            const double stickH = (double)mojo_atlas::kRects[mojo_atlas::lightstick].h * k;
            const double stickW = (double)mojo_atlas::kRects[mojo_atlas::lightstick].w * k;
            const RGBA color = lightstickColor(skin, info, physics, (double)physics.musicPhase * 0.5);
            const double breathe = 1.0 + music * 0.22 * beat + anger * 0.10 * std::sin(t * 14.0);
            cairo_save(cr);
            cairo_translate(cr, stickBase.x, stickBase.y);
            cairo_rotate(cr, sway);
            if (layer == 0) {
                // Soft radial halo centred on the glowing tube (upper 62% of the stick) + tinted glow sprite.
                // The glow sprite shares the stick's EXACT (px, py, ax, ay, sc, rot): the atlas already lays both slots
                // on the same base line and horizontal centre, so the colour hugs the tube instead of drifting above it.
                drawSoftGlow(cr, 0.0, -stickH * 0.69, stickW * 2.6 * breathe, color);
                drawSprite(cr, atlas, mojo_atlas::lightstickGlow, 0, 0, 0.5, 1.0, k, 0.0, alpha * 0.85 * std::min(1.0, 0.45 + music));
                cairo_restore(cr);
                return;
            }
            drawSprite(cr, atlas, mojo_atlas::lightstick, 0, 0, 0.5, 1.0, k, 0.0, alpha);
            // gentle highlight pulse on the stick tip on strong beats
            if (music > 0.04) {
                cairo_save(cr);
                cairo_push_group(cr);
                drawStar(cr, 0.0, -stickH * 0.88, stickW * 0.45 * breathe, RGBA{ 1, 1, 1, 1 }, t);
                cairo_pop_group_to_source(cr);
                cairo_paint_with_alpha(cr, std::clamp(alpha * 0.35 * beat * music, 0.0, 1.0));
                cairo_restore(cr);
            }
            cairo_restore(cr);
            // 4 rising, twinkling stars / notes
            for (int i = 0; i < 4; ++i) {
                const double fi = (double)i;
                double phase = t * 0.32 + fi * 0.25;
                phase -= std::floor(phase);
                const double rise = phase * 150.0;
                const double px = stickBase.x + std::sin(phase * 6.0 + fi * 1.7) * 22.0 + (double)(i % 2) * 18.0 - 8.0 + std::sin(sway) * rise;
                const double py = stickBase.y - stickH * 0.75 - rise;
                const double twinkle = std::sin(phase * 3.14159265358979);
                const double a = std::clamp(alpha * twinkle * (0.6 + 0.4 * beat), 0.0, 1.0);
                const double size = (i % 2 == 0 ? 11.0 : 8.5) * (0.8 + 0.4 * twinkle);
                if (a <= 0.001) continue;
                cairo_save(cr);
                cairo_push_group(cr);
                if (music > 0.04 && i % 2 == 1) {
                    drawNote(cr, px, py, size * 1.9, color, std::sin(phase * 5.0 + fi) * 0.35);
                } else {
                    drawStar(cr, px, py, size, color, phase * 2.0);
                }
                cairo_pop_group_to_source(cr);
                cairo_paint_with_alpha(cr, a);
                cairo_restore(cr);
            }
        };

        // ---------- Pose 5: Scruff-lifted dangling plush ----------
        if (scruffS > 0.35) {
            drawV2Desk(1.0 - CatRenderer::smoothstepD(0.0, 0.48, scruffS), scruffS * 28.0);
            const double swing = std::clamp((double)physics.scruffSwing.value, -0.5, 0.5);
            const double hx = seatX - 18;
            constexpr double hy = 158;
            const double accSwing = std::sin(t * 4.5) * 0.07 - swing * 0.22;
            const double lh = (double)mojo_atlas::kRects[mojo_atlas::liftBody].h * SL;
            const double lTop = -lh * 0.5;
            cairo_save(cr);
            cairo_translate(cr, hx, hy);
            cairo_rotate(cr, swing * 0.16);
            drawTopAcc(0, lTop, SL, accSwing, mojo_atlas::liftBody, 8);
            // paws hang from the sides of liftBody, wrists tucked behind the body, tips dangling with a light sway
            double m0, m1, m2, m3;
            bodyMetrics(mojo_atlas::liftBody, SL, m0, m1, m2, m3);
            const double sy = lTop + m1 + m3 * 0.60 + std::fabs(std::sin(t * 3.4)) * 1.5;
            const double sway = std::sin(t * 4.2) * 7.0 + swing * 14.0;
            drawPaw({ m0 - m2 / 2 + SL * 12, sy }, { m0 - m2 / 2 - SL * 10 + sway, sy + SL * 62 }, true);
            drawPaw({ m0 + m2 / 2 - SL * 12, sy }, { m0 + m2 / 2 + SL * 10 + sway, sy + SL * 62 }, false);
            drawSprite(cr, atlas, mojo_atlas::liftBody, 0, 0, 0.5, 0.5, SL, 0.0, 1.0);
            drawPrivacyShade(0, lTop, SL, mojo_atlas::liftBody);
            cairo_restore(cr);
            return;
        }

        // ---------- Pose 4: Curled-up napping plush ----------
        if (sleepS > 0.45) {
            drawV2Desk(1.0 - CatRenderer::smoothstepD(0.45, 0.80, sleepS), CatRenderer::smoothstepD(0.45, 0.80, sleepS) * 34.0);
            const double slAlpha = CatRenderer::smoothstepD(0.45, 0.65, sleepS);
            const double hx = seatX - 30;
            const double hy = 176 + breath * 0.7;
            const double lh = (double)mojo_atlas::kRects[mojo_atlas::sleepBody].h * SS;
            cairo_save(cr);
            cairo_push_group(cr);
            drawTopAcc(hx, hy - lh * 0.5, SS, 0, mojo_atlas::sleepBody, 6);
            drawSprite(cr, atlas, mojo_atlas::sleepBody, hx, hy, 0.5, 0.5, SS, 0.0, 1.0);
            drawSleepBubble(hx, hy - lh * 0.5, SS, mojo_atlas::sleepBody);
            cairo_pop_group_to_source(cr);
            cairo_paint_with_alpha(cr, slAlpha);
            cairo_restore(cr);
            return;
        }

        // ---------- Poses 1 / 2 / 3 in Xiao Douni V2Space ----------
        const double angerShakeX = anger > 0.08 ? std::sin(t * 42.0) * 3.2 * anger : 0.0;
        const double happyBounce = happy > 0.15 ? std::fabs(std::sin(t * 7.5)) * 6.0 * CatRenderer::smoothstepD(0.15, 0.6, happy) : 0.0;
        const double musicSway = std::sin((double)physics.musicPhase * 0.5) * 0.05 * music;
        const double headBobY = std::fabs(leftPose - rightPose) * 2.5 + breath * 1.6 + impY * 5.2 + anger * 5.0 - happyBounce;
        const double mouseTilt = gazeX * 0.035;  // head tilts slightly towards the pointer
        const double bodyTiltRad = -rightPose * 0.010 + leftPose * 0.012 + (double)physics.headTilt.value * 0.10 + impT * 0.014 + musicSway + mouseTilt;
        // Q-bouncy breathing: squash & stretch around the seat
        const double stretch = 1.0 + breath * 0.016 + impY * 0.030;
        const bool angryFace = anger > 0.15;
        const double accBob = std::sin(t * 2.3 - 0.5) * 0.04 + (leftPose - rightPose) * 0.05 + impY * 0.06;

        cairo_save(cr);
        cairo_translate(cr, deskTx, deskTy);
        cairo_scale(cr, deskV2Scale, deskV2Scale);
        cairo_set_line_cap(cr, CAIRO_LINE_CAP_ROUND);
        cairo_set_line_join(cr, CAIRO_LINE_JOIN_ROUND);

        // 1. Comic mouse or graphic tablet beside the left paw
        if (isTablet) {
            CatRenderer::drawDouniComicTablet(cr, physics, kbDeckColor, kbBevelColor, kbKeyColor, kbAccentColor,
                                              glowBaseColor, eyeCol, ink, catLW, mouseBlend < 0.18);
        } else {
            CatRenderer::drawDouniComicMouse(cr, mouseCenter, (double)physics.mousePressLeft.value, (double)physics.mousePressRight.value,
                                             mouseBodyColor, kbBevelColor, mouseWheelColor, glowBaseColor, ink, catLW, (double)physics.mousePressMiddle.value);
        }

        // 2. Lightstick (glow layer) behind the body, on the doll's right side
        const double bx = 524 + angerShakeX + musicSway * 40.0;
        const double by = 254 + headBobY;
        const double bodyLeft = bx - bodyW / 2, bodyRight = bx + bodyW / 2;
        const double bodyTop = by - bodyH / 2 * stretch;
        const PtD stickBase = { bodyRight + 10.0, by + bodyH / 2 * stretch - 14.0 };
        const double stickSway = std::sin((double)physics.musicPhase) * 0.26 * music + std::sin(t * 3.1) * 0.05;
        drawCheer(stickBase, SM * 0.84, stickSway, cheerAlpha, 0);

        // 3. Body (behind the angled keyboard)
        cairo_save(cr);
        cairo_translate(cr, bx, by);
        cairo_rotate(cr, bodyTiltRad);
        cairo_scale(cr, 1.0 / stretch, stretch);
        drawTopAcc(0, -bodyH / 2, SM, accBob, mojo_atlas::body, 8);
        drawSprite(cr, atlas, mojo_atlas::body, 0, 0, 0.5, 0.5, SM, 0.0, 1.0);
        cairo_restore(cr);

        // 4. Angled comic keyboard
        CatRenderer::drawDouniV2Keyboard(cr, physics, kbDeckColor, kbBevelColor, kbKeyColor, kbAccentColor, glowBaseColor,
                                         settings.showsKeyboardMarquee(), ink, kbLW, impY, impT);

        // 5. Short paws: left paw rides the keyboard / mouse / tablet, right paw drums the keys
        const PtD lTarget = { (double)physics.douniLeftKeyTarget.point().x + impT * 10.0, (double)physics.douniLeftKeyTarget.point().y + impY * 8.5 };
        const PtD leftToolTarget = isTablet
            ? PtD{ v2Nib.x + 14.0, v2Nib.y - 12.0 + tabletPress * 5.0 }
            : PtD{ mouseCenter.x + 10.0, mouseCenter.y - 2.0 + mousePress * 8.0 };
        const PtD lIdleSh = { bodyLeft + 6, bodyTop + bodyH * 0.78 }, lIdleTip = { 300, 362 };
        const PtD lSlamSh = { bodyLeft + 6, bodyTop + bodyH * 0.78 + 4 }, lSlamTip = lTarget;
        const PtD lHighSh = { bodyLeft + 10, bodyTop + bodyH * 0.72 }, lHighTip = { 296, 292 };
        const PtD lMouseSh = { bodyLeft + 6, bodyTop + bodyH * 0.72 }, lMouseTip = leftToolTarget;
        const double lTypT = std::clamp(std::fabs(leftPose), 0.0, 1.05);
        PtD lSh = leftPose >= 0 ? CatRenderer::lerpPtD(lIdleSh, lHighSh, lTypT) : CatRenderer::lerpPtD(lIdleSh, lSlamSh, lTypT);
        PtD lTip = leftPose >= 0 ? CatRenderer::lerpPtD(lIdleTip, lHighTip, lTypT) : CatRenderer::lerpPtD(lIdleTip, lSlamTip, lTypT);
        if (mouseBlend > 0.01) {
            lSh = CatRenderer::lerpPtD(lSh, lMouseSh, mouseBlend);
            lTip = CatRenderer::lerpPtD(lTip, lMouseTip, mouseBlend);
        }
        drawPaw(lSh, lTip, true);

        if (isTablet && mouseBlend > 0.18) {
            const double penAlpha = CatRenderer::smoothstepD(0.18, 0.42, mouseBlend);
            cairo_save(cr);
            cairo_push_group(cr);
            cairo_translate(cr, v2Nib.x, v2Nib.y + tabletPress * 4.0);
            cairo_rotate(cr, -2.14 + (double)physics.tabletPenTilt.value);
            CatRenderer::drawDouniComicStylus(cr, 124.0, glowBaseColor, eyeCol, ink, catLW, tabletPress);
            cairo_pop_group_to_source(cr);
            cairo_paint_with_alpha(cr, penAlpha);
            cairo_restore(cr);
        }

        // 6. Right paw (in front of the keyboard, below the chin)
        const PtD rTarget = { (double)physics.douniRightKeyTarget.point().x + impT * 10.0, (double)physics.douniRightKeyTarget.point().y + impY * 8.5 };
        const PtD rIdleSh = { bodyRight - 6, bodyTop + bodyH * 0.86 }, rIdleTip = { 452, 384 };
        const PtD rSlamSh = { bodyRight - 6, bodyTop + bodyH * 0.86 + 4 }, rSlamTip = rTarget;
        const PtD rHighSh = { bodyRight - 10, bodyTop + bodyH * 0.80 }, rHighTip = { 492, 348 };
        const double rTypT = std::clamp(std::fabs(rightPose), 0.0, 1.05);
        const PtD rSh = rightPose >= 0 ? CatRenderer::lerpPtD(rIdleSh, rHighSh, rTypT) : CatRenderer::lerpPtD(rIdleSh, rSlamSh, rTypT);
        const PtD rTip = rightPose >= 0 ? CatRenderer::lerpPtD(rIdleTip, rHighTip, rTypT) : CatRenderer::lerpPtD(rIdleTip, rSlamTip, rTypT);
        drawPaw(rSh, rTip, false);

        // 7. Privacy shade / anger mark on the body (face itself is part of the authentic art)
        cairo_save(cr);
        cairo_translate(cr, bx, by);
        cairo_rotate(cr, bodyTiltRad);
        drawPrivacyShade(0, -bodyH / 2, SM, mojo_atlas::body);
        if (angryFace) drawAngerMark(0, -bodyH / 2, SM, mojo_atlas::body);
        cairo_restore(cr);

        // 8. Lightstick stick + particles in front of the body (glow was drawn behind)
        drawCheer(stickBase, SM * 0.84, stickSway, cheerAlpha, 1);

        cairo_restore(cr);
    }

private:
    struct MemReader { const unsigned char* data; size_t len; size_t pos; };

    static cairo_status_t memRead(void* closure, unsigned char* out, unsigned int length) {
        auto* r = static_cast<MemReader*>(closure);
        if (r->pos + length > r->len) return CAIRO_STATUS_READ_ERROR;
        std::memcpy(out, r->data + r->pos, length);
        r->pos += length;
        return CAIRO_STATUS_SUCCESS;
    }

    static cairo_surface_t* decodePng(const uint8_t* data, size_t len) {
        if (!data || len < 8) return nullptr;
        MemReader rd{ data, len, 0 };
        cairo_surface_t* s = cairo_image_surface_create_from_png_stream(memRead, &rd);
        if (!s || cairo_surface_status(s) != CAIRO_STATUS_SUCCESS) {
            if (s) cairo_surface_destroy(s);
            return nullptr;
        }
        return s;
    }

    static std::unordered_map<std::string, cairo_surface_t*>& g_cache() {
        static std::unordered_map<std::string, cairo_surface_t*> c;
        return c;
    }
    static std::unordered_map<uint64_t, MojoBounds>& g_bounds() {
        static std::unordered_map<uint64_t, MojoBounds> b;
        return b;
    }
    static double& s_cheerAlpha() { static double v = 0.0; return v; }
    static double& s_cheerLastT() { static double v = -1.0; return v; }

    /// Draw one atlas slot with pivot (ax, ay) at (px, py), scaled by `sc`, rotated by `rot` and optionally mirrored.
    static void drawSprite(cairo_t* cr, cairo_surface_t* atlas, mojo_atlas::SpriteId id,
                           double px, double py, double ax, double ay, double sc, double rot, double alpha) {
        if (!atlas || sc <= 0.0) return;
        const mojo_atlas::Rect& r = mojo_atlas::kRects[id];
        cairo_save(cr);
        cairo_translate(cr, px, py);
        if (rot != 0.0) cairo_rotate(cr, rot);
        cairo_scale(cr, sc, sc);
        cairo_rectangle(cr, -r.w * ax, -r.h * ay, (double)r.w, (double)r.h);
        cairo_clip(cr);
        cairo_set_source_surface(cr, atlas, -r.x - r.w * ax, -r.y - r.h * ay);
        if (alpha < 1.0) cairo_paint_with_alpha(cr, std::clamp(alpha, 0.0, 1.0));
        else cairo_paint(cr);
        cairo_restore(cr);
    }

    static void roundedRect(cairo_t* cr, double x, double y, double w, double h, double rad) {
        rad = std::min(rad, std::min(w, h) * 0.5);
        cairo_new_path(cr);
        cairo_move_to(cr, x + rad, y);
        cairo_line_to(cr, x + w - rad, y);
        cairo_arc(cr, x + w - rad, y + rad, rad, -1.57079632679490, 0.0);
        cairo_line_to(cr, x + w, y + h - rad);
        cairo_arc(cr, x + w - rad, y + h - rad, rad, 0.0, 1.57079632679490);
        cairo_line_to(cr, x + rad, y + h);
        cairo_arc(cr, x + rad, y + h - rad, rad, 1.57079632679490, 3.14159265358979);
        cairo_line_to(cr, x, y + rad);
        cairo_arc(cr, x + rad, y + rad, rad, 3.14159265358979, 4.71238898038469);
        cairo_close_path(cr);
    }

    /// 4-point star (cheer particle). `size` is the outer radius.
    static void drawStar(cairo_t* cr, double cx, double cy, double size, RGBA color, double rot) {
        cairo_new_path(cr);
        for (int k = 0; k < 8; ++k) {
            const double ka = (double)k * 0.78539816339745 + rot;
            const double rad = (k % 2 == 0) ? size : size * 0.40;
            const double x = cx + std::cos(ka) * rad, y = cy + std::sin(ka) * rad;
            if (k == 0) cairo_move_to(cr, x, y); else cairo_line_to(cr, x, y);
        }
        cairo_close_path(cr);
        CatRenderer::setCol(cr, color);
        cairo_fill(cr);
    }

    /// Hand-drawn eighth note (♪) for the music cheer particles.
    static void drawNote(cairo_t* cr, double x, double y, double size, RGBA color, double rot) {
        cairo_save(cr);
        cairo_translate(cr, x, y);
        cairo_rotate(cr, rot);
        CatRenderer::setCol(cr, color);
        cairo_set_line_width(cr, std::max(1.5, size * 0.16));
        cairo_set_line_cap(cr, CAIRO_LINE_CAP_ROUND);
        // head
        cairo_save(cr);
        cairo_translate(cr, -size * 0.11, size * 0.34);  // centre of rect(-0.42s, 0.12s, 0.62s, 0.44s)
        cairo_scale(cr, size * 0.31, size * 0.22);
        cairo_new_path(cr);
        cairo_arc(cr, 0, 0, 1.0, 0.0, 6.28318530717958);
        cairo_fill(cr);
        cairo_restore(cr);
        // stem
        cairo_new_path(cr);
        cairo_move_to(cr, size * 0.16, size * 0.34);
        cairo_line_to(cr, size * 0.16, -size * 0.62);
        cairo_stroke(cr);
        // flag
        cairo_move_to(cr, size * 0.16, -size * 0.62);
        cairo_curve_to(cr, size * 0.56, -size * 0.46, size * 0.54, -size * 0.28, size * 0.52, -size * 0.10);
        cairo_stroke(cr);
        cairo_restore(cr);
    }

    static void drawSoftGlow(cairo_t* cr, double cx, double cy, double radius, RGBA color) {
        cairo_pattern_t* grad = cairo_pattern_create_radial(cx, cy, 0.0, cx, cy, std::max(1.0, radius));
        if (!grad) return;
        cairo_pattern_add_color_stop_rgba(grad, 0.0, color.r, color.g, color.b, 0.55);
        cairo_pattern_add_color_stop_rgba(grad, 1.0, color.r, color.g, color.b, 0.0);
        cairo_set_source(cr, grad);
        cairo_paint(cr);
        cairo_pattern_destroy(grad);
    }

    /// Lightstick colour: skin override or the character default; on strong beats the hue drifts (blue sea → rainbow).
    static RGBA lightstickColor(const SkinSpec& skin, const mojo_atlas::CharacterInfo& info, const CatPhysics& physics, double huePhase) {
        RGBA base = skin.mojoLightstickColor.set
            ? CatRenderer::toRGBA(skin.mojoLightstickColor)
            : RGBA{ info.lightstick_rgb[0] / 255.0, info.lightstick_rgb[1] / 255.0, info.lightstick_rgb[2] / 255.0, 1.0 };
        const double rainbow = std::clamp(((double)physics.musicIntensity - 0.55) / 0.45, 0.0, 1.0);
        if (rainbow <= 0.01) return base;
        const double wave = (std::sin(huePhase) + 1.0) * 0.5;
        double rem = std::fmod(huePhase, 2.0);
        if (rem < 0) rem += 2.0;
        const RGBA rainbowColor = { wave, 1.0 - std::fabs(rem) * 0.5, 1.0 - wave, 1.0 };
        return CatRenderer::blend(base, rainbowColor, rainbow * 0.75);
    }

};

/// Thin free-function forwarders (the names used by CatRenderer::render and the Linux app).
inline void drawMojoScene(cairo_t* cr, const CatPhysics& physics, const SkinSpec& skin,
                          const KeyboardSkinSpec& kbSkin, const CatSettings& settings) {
    MojoRenderer::drawMojoScene(cr, physics, skin, kbSkin, settings);
}
inline void purgeMojoAtlasCache() { MojoRenderer::purgeMojoAtlasCache(); }
