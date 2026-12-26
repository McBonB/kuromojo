// MojoRenderer.hpp — Windows port of Sources/MojoRenderer.swift (renderStyle "mojo").
//
// 19-slot sprite rig for the MOJO FAMILY plush dolls (shared/MojoAtlas.hpp) sharing the exact Xiao Douni V2 comic
// desk (keyboard / mouse / tablet) with `.douni` / `.beagle`, so `.kurokb` skins such as `mayday-blue-sea.kurokb`
// keep working. Everything is drawn in V2Space (832x720) under the same desk transform.
//
// The authentic STAYREAL 2D art already carries the signature face on `body` / `sleepBody` / `liftBody`, so this
// renderer never overlays the eye / mouth / blush slots: it only adds the top accessory (seamlessly seated on the
// crown, 6–10 px embedded and drawn behind the body), the symmetric short paws (lower half, never covering the face),
// the napping bubble, the fast-typing anger mark and the Mayday lightstick FX (glow + 4 rising stars / notes).
//
// Include AFTER CatRenderer.hpp: the scene is defined as inline `CatRenderer` members so it can reuse the private
// Douni V2 helpers (drawDouniV2Keyboard / drawDouniComicMouse / drawDouniComicTablet / drawDouniComicStylus) without
// duplicating them. Keep every constant in step with the Swift file (1:1 visual & motion alignment).
#pragma once
#include <windows.h>
#include <objidl.h>
#include <gdiplus.h>
#include <cmath>
#include <cstdint>
#include <cstring>
#include <array>
#include <map>
#include <memory>
#include <string>
#include <vector>
#include "../../shared/MojoAtlas.hpp"
#include "../../shared/SkinSpec.hpp"
#include "CatRenderer.hpp"  // declarations only; definitions below

// MARK: - Atlas cache

namespace mojo_render {

/// Decoded atlas per cache key ("skin:<id>" for a custom `mojoAtlasPng`, "char:<mojoId>" for the embedded PNG).
inline std::map<std::string, Gdiplus::Bitmap*>& atlasCache() {
    static std::map<std::string, Gdiplus::Bitmap*> cache;
    return cache;
}

struct Bounds { int minX = 0, minY = 0, maxX = -1, maxY = -1; };

/// Opaque bounds (alpha > 24) of every slot, in atlas image pixels (y-down), computed once per decoded bitmap.
inline std::map<Gdiplus::Bitmap*, std::array<Bounds, mojo_atlas::kSpriteCount>>& boundsCache() {
    static std::map<Gdiplus::Bitmap*, std::array<Bounds, mojo_atlas::kSpriteCount>> cache;
    return cache;
}

inline Gdiplus::Bitmap* decodePng(const uint8_t* data, size_t size) {
    if (!data || size < 8) return nullptr;
    HGLOBAL hMem = GlobalAlloc(GMEM_MOVEABLE, size);
    if (!hMem) return nullptr;
    void* ptr = GlobalLock(hMem);
    if (ptr) { std::memcpy(ptr, data, size); GlobalUnlock(hMem); }
    IStream* stream = nullptr;
    if (FAILED(CreateStreamOnHGlobal(hMem, TRUE, &stream)) || !stream) { GlobalFree(hMem); return nullptr; }
    Gdiplus::Bitmap* decoded = Gdiplus::Bitmap::FromStream(stream);
    if (!decoded || decoded->GetLastStatus() != Gdiplus::Ok) { delete decoded; stream->Release(); return nullptr; }
    // Materialise into a straight 32bppARGB copy so the IStream / HGLOBAL can be released immediately
    // (GDI+ would otherwise keep the stream alive for lazy decoders) and LockBits yields plain ARGB rows.
    Gdiplus::Bitmap* out = decoded->Clone(Gdiplus::Rect(0, 0, decoded->GetWidth(), decoded->GetHeight()), PixelFormat32bppARGB);
    delete decoded;
    stream->Release();
    if (!out || out->GetLastStatus() != Gdiplus::Ok) { delete out; return nullptr; }
    return out;
}

inline void computeBounds(Gdiplus::Bitmap* atlas, std::array<Bounds, mojo_atlas::kSpriteCount>& out) {
    using namespace Gdiplus;
    out.fill(Bounds{});
    if (!atlas) return;
    int w = atlas->GetWidth(), h = atlas->GetHeight();
    if (w <= 0 || h <= 0 || w > 2048 || h > 2048) return;
    // The cached atlases are already 32bppARGB (see decodePng); fall back to the slot rect if LockBits fails.
    BitmapData bd;
    Rect lock(0, 0, w, h);
    if (atlas->LockBits(&lock, ImageLockModeRead, PixelFormat32bppARGB, &bd) != Ok) return;
    const uint8_t* base = static_cast<const uint8_t*>(bd.Scan0);
    for (int s = 0; s < mojo_atlas::kSpriteCount; ++s) {
        const mojo_atlas::Rect& r = mojo_atlas::kRects[s];
        Bounds b;
        b.minX = r.w; b.minY = r.h; b.maxX = -1; b.maxY = -1;
        for (int y = 0; y < r.h; ++y) {
            const uint8_t* row = base + (size_t)(r.y + y) * bd.Stride + (size_t)r.x * 4;
            for (int x = 0; x < r.w; ++x) {
                if (row[x * 4 + 3] > 24) {
                    if (x < b.minX) b.minX = x;
                    if (x > b.maxX) b.maxX = x;
                    if (y < b.minY) b.minY = y;
                    if (y > b.maxY) b.maxY = y;
                }
            }
        }
        out[s] = b;
    }
    atlas->UnlockBits(&bd);
}

inline Gdiplus::Bitmap* bitmapFor(const SkinSpec& skin) {
    std::string key;
    const uint8_t* data = nullptr;
    size_t size = 0;
    if (!skin.mojoAtlasPng.empty()) {
        key = "skin:" + skin.id + ":" + std::to_string(skin.mojoAtlasPng.size());
        data = skin.mojoAtlasPng.data();
        size = skin.mojoAtlasPng.size();
    } else {
        const mojo_atlas::CharacterInfo& c = mojo_atlas::findCharacter(skin.mojoId);
        key = std::string("char:") + c.id;
        data = c.pngData;
        size = c.pngSize;
    }
    auto& cache = atlasCache();
    auto it = cache.find(key);
    if (it != cache.end()) return it->second;
    Gdiplus::Bitmap* bmp = decodePng(data, size);
    cache[key] = bmp;  // cache misses too, so a broken atlas is decoded once rather than every frame
    if (bmp) computeBounds(bmp, boundsCache()[bmp]);
    return bmp;
}

inline const std::array<Bounds, mojo_atlas::kSpriteCount>* boundsFor(Gdiplus::Bitmap* bmp) {
    auto it = boundsCache().find(bmp);
    return it == boundsCache().end() ? nullptr : &it->second;
}

/// Frees every decoded atlas (call on skin switch / library change / shutdown).
inline void purge() {
    for (auto& kv : atlasCache()) delete kv.second;
    atlasCache().clear();
    boundsCache().clear();
}

}  // namespace mojo_render

// MARK: - CatRenderer members (definitions; declared in CatRenderer.hpp)

inline Gdiplus::Bitmap* CatRenderer::getMojoAtlasBitmap(const SkinSpec& skin) { return mojo_render::bitmapFor(skin); }
inline void CatRenderer::purgeMojoAtlasCache() { mojo_render::purge(); }

/// Frees the MOJO atlas cache from outside the renderer (skin switch, library change).
inline void purgeMojoAtlasCache() { CatRenderer::purgeMojoAtlasCache(); }

inline void CatRenderer::drawMojoSprite(Gdiplus::Graphics& g, Gdiplus::Bitmap* atlas, mojo_atlas::SpriteId id,
                                        float px, float py, float ax, float ay, float sc,
                                        float rot, bool flipX, float alpha) {
    if (!atlas) return;
    const mojo_atlas::Rect& r = mojo_atlas::kRects[id];
    float dw = (float)r.w * sc, dh = (float)r.h * sc;
    Gdiplus::GraphicsState st = g.Save();
    g.TranslateTransform(px, py);
    if (rot != 0.0f) g.RotateTransform(rot * RadToDeg);
    if (flipX) g.ScaleTransform(-1.0f, 1.0f);
    Gdiplus::ImageAttributes ia;
    Gdiplus::ColorMatrix cm = { {
        { 1.0f, 0.0f, 0.0f, 0.0f, 0.0f },
        { 0.0f, 1.0f, 0.0f, 0.0f, 0.0f },
        { 0.0f, 0.0f, 1.0f, 0.0f, 0.0f },
        { 0.0f, 0.0f, 0.0f, alpha, 0.0f },
        { 0.0f, 0.0f, 0.0f, 0.0f, 1.0f }
    } };
    if (alpha < 0.999f) ia.SetColorMatrix(&cm, Gdiplus::ColorMatrixFlagsDefault, Gdiplus::ColorAdjustTypeBitmap);
    g.DrawImage(atlas, Gdiplus::RectF(-dw * ax, -dh * ay, dw, dh),
                (Gdiplus::REAL)r.x, (Gdiplus::REAL)r.y, (Gdiplus::REAL)r.w, (Gdiplus::REAL)r.h,
                Gdiplus::UnitPixel, alpha < 0.999f ? &ia : nullptr);
    g.Restore(st);
}

inline void CatRenderer::drawMojoSpriteCentered(Gdiplus::Graphics& g, Gdiplus::Bitmap* atlas, mojo_atlas::SpriteId id,
                                                float cx, float cy, float sc, float rot, bool flipX, float alpha) {
    drawMojoSprite(g, atlas, id, cx, cy, 0.5f, 0.5f, sc, rot, flipX, alpha);
}

/// Opaque bounding box of a slot (slot-local px, y-down). Falls back to (0, 0, r.w, r.h) when unknown.
inline Gdiplus::Rect CatRenderer::mojoOpaqueBounds(Gdiplus::Bitmap* atlas, mojo_atlas::SpriteId id) {
    const mojo_atlas::Rect& r = mojo_atlas::kRects[id];
    const auto* all = mojo_render::boundsFor(atlas);
    if (!all) return Gdiplus::Rect(0, 0, r.w, r.h);
    const mojo_render::Bounds& b = (*all)[id];
    if (b.maxX < 0) return Gdiplus::Rect(0, 0, r.w, r.h);
    return Gdiplus::Rect(b.minX, b.minY, b.maxX - b.minX + 1, b.maxY - b.minY + 1);
}

/// 4-point star (cheer particle). `size` is the outer radius.
inline void CatRenderer::drawMojoStar(Gdiplus::Graphics& g, float cx, float cy, float size, Gdiplus::Color color, float rot) {
    Gdiplus::PointF pts[8];
    for (int k = 0; k < 8; ++k) {
        float ka = (float)k * 0.7853981634f + rot;
        float rad = (k % 2 == 0) ? size : size * 0.40f;
        pts[k] = Gdiplus::PointF(cx + std::cos(ka) * rad, cy + std::sin(ka) * rad);
    }
    Gdiplus::GraphicsPath path;
    path.AddPolygon(pts, 8);
    Gdiplus::SolidBrush br(color);
    g.FillPath(&br, &path);
}

/// Hand-drawn eighth note for the music cheer particles.
inline void CatRenderer::drawMojoNote(Gdiplus::Graphics& g, float x, float y, float size, Gdiplus::Color color, float rot) {
    using namespace Gdiplus;
    GraphicsState st = g.Save();
    g.TranslateTransform(x, y);
    g.RotateTransform(rot * RadToDeg);
    SolidBrush fill(color);
    Pen pen(color, std::max(1.5f, size * 0.16f));
    pen.SetLineCap(LineCapRound, LineCapRound, DashCapRound);
    g.FillEllipse(&fill, RectF(-size * 0.42f, size * 0.12f, size * 0.62f, size * 0.44f));  // head
    // stem
    g.DrawLine(&pen, PointF(size * 0.16f, size * 0.34f), PointF(size * 0.16f, -size * 0.62f));
    // flag (cubic curve: GDI+ DrawBeziers requires 3n+1 points)
    PointF flag[4] = {
        PointF(size * 0.16f, -size * 0.62f),
        PointF(size * 0.44f, -size * 0.52f),
        PointF(size * 0.56f, -size * 0.34f),
        PointF(size * 0.52f, -size * 0.10f)
    };
    g.DrawBeziers(&pen, flag, 4);
    g.Restore(st);
}

/// Soft radial halo (0.55 → 0 alpha) centred on the glowing tube.
inline void CatRenderer::drawMojoSoftGlow(Gdiplus::Graphics& g, float cx, float cy, float radius, Gdiplus::Color color) {
    using namespace Gdiplus;
    float r = std::max(1.0f, radius);
    GraphicsPath halo;
    halo.AddEllipse(RectF(cx - r, cy - r, r * 2.0f, r * 2.0f));
    PathGradientBrush brush(&halo);
    brush.SetCenterPoint(PointF(cx, cy));
    Color center((BYTE)140, color.GetR(), color.GetG(), color.GetB());
    Color edge(0, color.GetR(), color.GetG(), color.GetB());
    int count = 1;
    brush.SetCenterColor(center);
    brush.SetSurroundColors(&edge, &count);
    brush.SetWrapMode(WrapModeClamp);
    g.FillPath(&brush, &halo);
}

/// Lightstick colour: skin override or the character default; on strong beats the hue drifts (blue sea → rainbow).
inline Gdiplus::Color CatRenderer::mojoLightstickColor(const SkinSpec& skin, const mojo_atlas::CharacterInfo& info,
                                                       const CatPhysics& physics, float huePhase) {
    using namespace Gdiplus;
    Color base = skin.mojoLightstickColor.set
        ? col(skin.mojoLightstickColor)
        : Color(255, info.lightstick_rgb[0], info.lightstick_rgb[1], info.lightstick_rgb[2]);
    float rainbow = std::clamp((physics.musicIntensity - 0.55f) / 0.45f, 0.0f, 1.0f);
    if (rainbow <= 0.01f) return base;
    float wave = (std::sin(huePhase) + 1.0f) * 0.5f;
    float hp = std::fmod(huePhase, 2.0f);
    Color rainbowColor(255, byteOf(wave), byteOf(1.0 - std::fabs(hp) * 0.5f), byteOf(1.0 - wave));
    return blendColor(base, rainbowColor, rainbow * 0.75f);
}

// Smoothed cheer strength (render-side state; driven by physics.time so it is reproducible in headless renders).
inline float& mojoCheerAlphaState() { static float v = 0.0f; return v; }
inline float& mojoCheerLastTState() { static float v = -1.0f; return v; }

// Per-character crown-seating nudge for `topAcc` (1x body px; dx → right, dy → down). The atlas slot is only
// 120 px tall with its anchor row at 112, so a 20+ px sink cannot be baked into the PNG without clipping the
// art — it is applied here in screen space instead, keeping `CharacterInfo` untouched.
inline void mojoTopAccNudge(const char* id, float& dx, float& dy) {
    dx = 0.0f; dy = 0.0f;
    if (!std::strcmp(id, "banana-bro")) { dx = 60.0f; dy = 20.0f; }  // brown stem centred on the banana tip, seated firmly on it
    else if (!std::strcmp(id, "bass-bro")) { dx = 0.0f; dy = 22.0f; } // neck bottom sinks seamlessly into the red bass body's top groove
}

inline void CatRenderer::drawMojoScene(Gdiplus::Graphics& g, const CatPhysics& physics, const SkinSpec& skin,
                                       const KeyboardSkinSpec& kbSkin, const CatSettings& settings) {
    using namespace Gdiplus;
    EyeColorTheme eyeTheme = settings.eyeTheme;
    float scruff = std::clamp(physics.scruffDrag.value, 0.0f, 1.0f);
    float scruffS = smoothstep(0.0f, 1.0f, scruff);
    float lie = std::clamp(physics.lieIntensity.value, 0.0f, 1.0f);
    float sleepVal = std::max(lie, physics.sleepiness > 0.48f ? std::min(1.0f, (physics.sleepiness - 0.48f) / 0.35f) : 0.0f);
    float sleepS = smoothstep(0.0f, 1.0f, sleepVal) * (1.0f - scruffS);
    float anger = std::clamp(physics.angerIntensity.value, 0.0f, 1.0f);
    float happy = std::max(physics.petHeadIntensity, physics.petBodyIntensity);
    float t = physics.time;
    float breath = std::sin(t * 2.3f);
    float seatX = CatPhysics::SeatAnchor.x + physics.bodyShiftX.value;

    constexpr float deskV2Scale = 0.405f;
    float deskTx = 14.0f + physics.bodyShiftX.value;
    constexpr float deskTy = 58.0f;  // desk sits a touch lower than Douni so the authentic low-set mouth stays visible above the keys

    // Same desk styling as Douni V2 / Beagle: retro grey by default, or the chosen .kurokb skin
    bool useDefaultRetroGrey = (kbSkin.id == "builtin:0");
    Color kbDeckColor     = useDefaultRetroGrey ? Color(255, 185, 187, 187) : col(kbSkin.deck);
    Color kbBevelColor    = useDefaultRetroGrey ? Color(255, 155, 157, 156) : col(kbSkin.base);
    Color kbKeyColor      = useDefaultRetroGrey ? Color(255, 178, 180, 179) : col(kbSkin.key);
    Color kbAccentColor   = useDefaultRetroGrey ? Color(255, 168, 170, 169) : col(kbSkin.accent);
    Color mouseBodyColor  = useDefaultRetroGrey ? Color(255, 190, 192, 192) : col(kbSkin.mouseBody);
    Color mouseWheelColor = useDefaultRetroGrey ? Color(255,  92,  89,  87) : col(kbSkin.wheel);
    Color baseGlow        = useDefaultRetroGrey ? Color(255, 255, 214,  61) : eyeGlow(eyeTheme);
    Color glowBaseColor   = (anger > 0.05f)
        ? blendColor(baseGlow, Color(255, 255, 87, 36), std::min(0.88f, anger * 0.88f))
        : baseGlow;
    Color ink = skin.palette.outline.set ? col(skin.palette.outline) : douniInkColor();
    constexpr float catLW = 10.8f;
    constexpr float kbLW = 12.6f;

    float impY = std::clamp(physics.kbImpactY.value, -0.4f, 1.3f);
    float impT = std::clamp(physics.kbImpactTilt.value, -0.9f, 0.9f);
    float leftPose = std::clamp(physics.douniLeftRaise.value, -1.08f, 1.08f);
    float rightPose = std::clamp(physics.douniRightRaise.value, -1.08f, 1.08f);
    float mouseBlend = std::clamp(physics.douniMouseBlend.value, 0.0f, 1.0f);
    bool isTablet = physics.isTabletActive;
    bool typingActive = std::fabs(leftPose) > 0.20f || std::fabs(rightPose) > 0.20f;

    Pt mouseCenter = {
        168.0f + physics.mouseOffset.point().x * 5.2f,
        286.0f + physics.mouseOffset.point().y * 4.5f
    };
    float mousePress = std::max(physics.mousePressLeft.value, std::max(physics.mousePressRight.value, physics.mousePressMiddle.value));
    Pt nibUV = douniTabletUV(physics.tabletNib.point());
    Pt v2Nib = v2TabletPoint(nibUV.x, nibUV.y);
    float tabletPress = std::clamp(physics.tabletPenPress.value, 0.0f, 1.0f);

    Bitmap* atlas = getMojoAtlasBitmap(skin);
    if (!atlas) return;  // broken atlas: nothing to draw (same as Swift `guard !set.isEmpty`)
    const mojo_atlas::CharacterInfo& info = mojo_atlas::findCharacter(skin.mojoId);

    // Plush metrics in V2Space (832x720), derived from the real opaque bounds of the body sprite
    constexpr float SM = 1.55f;  // seated plush scale inside V2Space (Beagle uses 1.76 for its head)
    constexpr float SL = 0.74f;  // lifted (canvas space)
    constexpr float SS = 0.80f;  // napping (canvas space)
    const float bodySpriteW = (float)mojo_atlas::kRects[mojo_atlas::body].w;
    const float bodySpriteH = (float)mojo_atlas::kRects[mojo_atlas::body].h;
    float bodyW = bodySpriteW * SM;
    float bodyH = bodySpriteH * SM;
    float gazeX = std::clamp(physics.eyeGaze.point().x, -1.0f, 1.0f);
    float music = physics.musicIntensity;
    float beat = std::fabs(std::sin(physics.musicPhase));

    auto drawV2DeskOnly = [&](float alpha, float dropY) {
        if (alpha <= 0.01f) return;
        drawWithRectLayerAlpha(g, 0.0f, 0.0f, 360.0f, 320.0f, alpha, [&](Graphics& lg) {
            GraphicsState gs = lg.Save();
            lg.TranslateTransform(deskTx, deskTy + dropY);
            lg.ScaleTransform(deskV2Scale, deskV2Scale);
            if (isTablet) {
                drawDouniComicTablet(lg, physics, kbDeckColor, kbBevelColor, kbKeyColor, kbAccentColor,
                                     glowBaseColor, eyePrimary(eyeTheme), ink, catLW, mouseBlend < 0.18f);
            } else {
                drawDouniComicMouse(lg, mouseCenter, physics.mousePressLeft.value, physics.mousePressRight.value,
                                    mouseBodyColor, kbBevelColor, mouseWheelColor, glowBaseColor, ink, catLW, physics.mousePressMiddle.value);
            }
            drawDouniV2Keyboard(lg, physics, kbDeckColor, kbBevelColor, kbKeyColor, kbAccentColor, glowBaseColor,
                                settings.showsKeyboardMarquee(), ink, kbLW, impY, impT);
            lg.Restore(gs);
        });
    };

    // ---- Cheer (lightstick) strength: music / fast typing / petting / active keys ----
    float cheerTarget = (music > 0.04f || anger > 0.04f || happy > 0.12f || typingActive) ? 1.0f : 0.0f;
    float& cheerState = mojoCheerAlphaState();
    float& cheerLastT = mojoCheerLastTState();
    if (cheerLastT >= 0.0f && t > cheerLastT && t - cheerLastT < 0.5f) {
        float dt = t - cheerLastT;
        float rate = cheerTarget > cheerState ? 5.0f : 2.2f;
        cheerState += (cheerTarget - cheerState) * std::min(1.0f, dt * rate);
    } else {
        cheerState = cheerTarget;  // first frame / headless seek: snap
    }
    cheerLastT = t;
    float cheerAlpha = std::clamp(cheerState, 0.0f, 1.0f);

    // Opaque art metrics of a body sprite: (centre x offset from the sprite centre, crown offset, width, height) × sc.
    auto bodyMetrics = [&](mojo_atlas::SpriteId bodyId, float sc, float& cxOff, float& topOff, float& w, float& h) {
        Rect bb = mojoOpaqueBounds(atlas, bodyId);
        float spriteW = (float)mojo_atlas::kRects[bodyId].w;
        cxOff = ((float)bb.X + bb.Width * 0.5f - spriteW * 0.5f) * sc;
        topOff = (float)bb.Y * sc;
        w = (float)bb.Width * sc;
        h = (float)bb.Height * sc;
    };
    // Password field focused: a gentle privacy shade (ink sunglasses bar) over the eyes — the only face overlay.
    auto drawPrivacyShade = [&](float cx, float bodyTopY, float sc, mojo_atlas::SpriteId bodyId) {
        if (!physics.passwordFieldFocused) return;
        float m0, m1, m2, m3;
        bodyMetrics(bodyId, sc, m0, m1, m2, m3);
        float bcx = cx + m0, bw = m2, bh = m3;
        float eyeY = bodyTopY + m1 + bh * 0.40f;
        float barW = bw * 0.56f, barH = std::max(8.0f, bh * 0.135f);
        RectF r(bcx - barW / 2, eyeY - barH / 2, barW, barH);
        GraphicsPath bar;
        float rr = barH / 2;
        bar.AddArc(r.X, r.Y, barH, barH, 180.0f, 90.0f);
        bar.AddArc(r.X + barW - barH, r.Y, barH, barH, 270.0f, 90.0f);
        bar.AddArc(r.X + barW - barH, r.Y + barH - barH, barH, barH, 0.0f, 90.0f);
        bar.AddArc(r.X, r.Y, barH, barH, 90.0f, 90.0f);
        bar.CloseFigure();
        SolidBrush shade(ink);
        g.FillPath(&shade, &bar);
        // glint
        SolidBrush glint(Color(140, 255, 255, 255));
        g.FillEllipse(&glint, RectF(r.X + barW * 0.10f, r.Y + barH * 0.22f, barW * 0.14f, barH * 0.30f));
        g.FillEllipse(&glint, RectF(r.X + barW * 0.60f, r.Y + barH * 0.22f, barW * 0.14f, barH * 0.30f));
    };
    // Napping: comic sleep bubble drifting up from the crown of `sleepBody`.
    auto drawSleepBubble = [&](Graphics& dg, float cx, float bodyTopY, float sc, mojo_atlas::SpriteId bodyId) {
        float m0, m1, m2, m3;
        bodyMetrics(bodyId, sc, m0, m1, m2, m3);
        float bubSc = sc * (0.95f + 0.12f * std::sin(t * 2.2f));
        drawMojoSpriteCentered(dg, atlas, mojo_atlas::bubble,
            cx + m0 + m2 * 0.60f, bodyTopY + m1 + m3 * 0.06f + breath * 1.5f - std::fabs(std::sin(t * 1.3f)) * 3.0f, bubSc);
    };
    // Fast-typing anger mark bouncing beside the crown.
    auto drawAngerMark = [&](float cx, float bodyTopY, float sc, mojo_atlas::SpriteId bodyId) {
        float m0, m1, m2, m3;
        bodyMetrics(bodyId, sc, m0, m1, m2, m3);
        float pulse = 1.0f + std::sin(t * 14.0f) * 0.12f;
        float hop = std::fabs(std::sin(t * 9.0f)) * 4.0f;
        drawMojoSpriteCentered(g, atlas, mojo_atlas::anger,
            cx + m0 + m2 * 0.34f, bodyTopY + m1 - sc * 10.0f - hop, sc * 0.9f * pulse * (0.8f + 0.2f * std::min(1.0f, anger * 3.0f)),
            std::sin(t * 9.0f) * 0.15f);
    };
    // (cx, spriteTopY, sc, rot, bodyId, embed) — top accessory seated seamlessly on the crown of the opaque art:
    // the kTopAnchorY row (art bottom) is laid `embed` px *below* the crown so it sinks 6–10 px into the head,
    // and the accessory is drawn BEFORE the body so the overlap tucks behind it (never floats).
    auto drawTopAcc = [&](Graphics& dg, float cx, float bodyTopY, float sc, float rot, mojo_atlas::SpriteId bodyId, float embed) {
        float m0, m1, m2, m3;
        bodyMetrics(bodyId, sc, m0, m1, m2, m3);
        float k = sc * ((float)info.top_acc_scale_permille / 1000.0f);
        float accH = (float)mojo_atlas::kRects[mojo_atlas::topAcc].h;
        float ay = std::min(1.0f, (float)mojo_atlas::kTopAnchorY / std::max(1.0f, accH));
        float ndx = 0.0f, ndy = 0.0f;
        mojoTopAccNudge(info.id, ndx, ndy);
        drawMojoSprite(dg, atlas, mojo_atlas::topAcc,
            cx + m0 + ndx * sc, bodyTopY + m1 + (embed + ndy) * sc, 0.5f, ay, k, rot);
    };
    // Short plush paw stretched from shoulder to tip. pawL's wrist is on its right end, pawR's on its left end;
    // both are laid along the shoulder→tip axis with the wrist end at the shoulder.
    auto drawPaw = [&](Pt sh, Pt tip, bool isLeft) {
        float dx = tip.x - sh.x, dy = tip.y - sh.y;
        float dist = std::max(24.0f, std::hypot(dx, dy));
        const mojo_atlas::Rect& img = mojo_atlas::kRects[isLeft ? mojo_atlas::pawL : mojo_atlas::pawR];
        float pawSc = SM * 0.72f;
        float native = (float)img.w * pawSc * 0.90f;
        float lenScale = std::clamp(dist / native, 0.55f, 1.60f);
        GraphicsState ps = g.Save();
        g.TranslateTransform((sh.x + tip.x) * 0.5f, (sh.y + tip.y) * 0.5f);
        g.RotateTransform(std::atan2(dy, dx) * RadToDeg);
        g.ScaleTransform((isLeft ? -1.0f : 1.0f) * lenScale, 1.0f);
        drawMojoSprite(g, atlas, isLeft ? mojo_atlas::pawL : mojo_atlas::pawR, 0.0f, 0.0f, 0.5f, 0.5f, pawSc);
        g.Restore(ps);
    };
    // Lightstick + glow + rising star/note particles (cheer). `k` is the sprite scale, `sway` the tilt in radians;
    // `layer` 0 = soft glow (behind the body), 1 = stick + particles (in front).
    auto drawCheer = [&](Pt stickBase, float k, float sway, float alpha, int layer) {
        if (alpha <= 0.01f) return;
        float stickH = (float)mojo_atlas::kRects[mojo_atlas::lightstick].h * k;
        float stickW = (float)mojo_atlas::kRects[mojo_atlas::lightstick].w * k;
        Color color = mojoLightstickColor(skin, info, physics, physics.musicPhase * 0.5f);
        float breathe = 1.0f + music * 0.22f * beat + anger * 0.10f * std::sin(t * 14.0f);
        if (layer == 0) {
            // Soft radial halo centred on the glowing tube (upper 62% of the stick) + tinted glow sprite.
            // The glow sprite shares the stick's EXACT (px, py, ax, ay, sc, rot): the atlas already lays both slots
            // on the same base line and horizontal centre, so the colour hugs the tube instead of drifting above it.
            GraphicsState gs = g.Save();
            g.TranslateTransform(stickBase.x, stickBase.y);
            g.RotateTransform(sway * RadToDeg);
            drawMojoSoftGlow(g, 0.0f, -stickH * 0.69f, stickW * 2.6f * breathe, color);
            drawMojoSprite(g, atlas, mojo_atlas::lightstickGlow, 0.0f, 0.0f, 0.5f, 1.0f, k, 0.0f, false,
                           alpha * 0.85f * std::min(1.0f, 0.45f + music));
            g.Restore(gs);
            return;
        }
        {
            GraphicsState gs = g.Save();
            g.TranslateTransform(stickBase.x, stickBase.y);
            g.RotateTransform(sway * RadToDeg);
            drawMojoSprite(g, atlas, mojo_atlas::lightstick, 0.0f, 0.0f, 0.5f, 1.0f, k, 0.0f, false, alpha);
            // gentle highlight pulse on the stick tip on strong beats
            if (music > 0.04f) {
                drawMojoStar(g, 0.0f, -stickH * 0.88f, stickW * 0.45f * breathe,
                             withColorAlpha(Color(255, 255, 255, 255), alpha * 0.35f * beat * music), t);
            }
            g.Restore(gs);
        }
        // 4 rising, twinkling stars / notes
        for (int i = 0; i < 4; ++i) {
            float fi = (float)i;
            float phase = std::fmod(t * 0.32f + fi * 0.25f, 1.0f);
            if (phase < 0.0f) phase += 1.0f;
            float rise = phase * 150.0f;
            float px = stickBase.x + std::sin(phase * 6.0f + fi * 1.7f) * 22.0f + (float)(i % 2) * 18.0f - 8.0f + std::sin(sway) * rise;
            float py = stickBase.y - stickH * 0.75f - rise;
            float twinkle = std::sin(phase * 3.14159265f);
            float a = alpha * twinkle * (0.6f + 0.4f * beat);
            float size = (i % 2 == 0 ? 11.0f : 8.5f) * (0.8f + 0.4f * twinkle);
            if (music > 0.04f && i % 2 == 1) {
                drawMojoNote(g, px, py, size * 1.9f, withColorAlpha(color, a), std::sin(phase * 5.0f + fi) * 0.35f);
            } else {
                drawMojoStar(g, px, py, size, withColorAlpha(color, a), phase * 2.0f);
            }
        }
    };

    // ---------- Pose 5: Scruff-lifted dangling plush ----------
    if (scruffS > 0.35f) {
        drawV2DeskOnly(1.0f - smoothstep(0.0f, 0.48f, scruffS), scruffS * 28.0f);
        float swing = std::clamp(physics.scruffSwing.value, -0.5f, 0.5f);
        float hx = seatX - 18.0f;
        float hy = 158.0f;
        float accSwing = std::sin(t * 4.5f) * 0.07f - swing * 0.22f;
        float lh = (float)mojo_atlas::kRects[mojo_atlas::liftBody].h * SL;
        float lTop = -lh * 0.5f;
        GraphicsState ls = g.Save();
        g.TranslateTransform(hx, hy);
        g.RotateTransform(swing * 0.16f * RadToDeg);
        drawTopAcc(g, 0.0f, lTop, SL, accSwing, mojo_atlas::liftBody, 8.0f);
        // paws hang from the sides of liftBody, wrists tucked behind the body, tips dangling with a light sway
        float m0, m1, m2, m3;
        bodyMetrics(mojo_atlas::liftBody, SL, m0, m1, m2, m3);
        float sy = lTop + m1 + m3 * 0.60f + std::fabs(std::sin(t * 3.4f)) * 1.5f;
        float sway = std::sin(t * 4.2f) * 7.0f + swing * 14.0f;
        drawPaw({ m0 - m2 / 2 + SL * 12.0f, sy }, { m0 - m2 / 2 - SL * 10.0f + sway, sy + SL * 62.0f }, true);
        drawPaw({ m0 + m2 / 2 - SL * 12.0f, sy }, { m0 + m2 / 2 + SL * 10.0f + sway, sy + SL * 62.0f }, false);
        drawMojoSpriteCentered(g, atlas, mojo_atlas::liftBody, 0.0f, 0.0f, SL);
        drawPrivacyShade(0.0f, lTop, SL, mojo_atlas::liftBody);
        g.Restore(ls);
        return;
    }

    // ---------- Pose 4: Curled-up napping plush ----------
    if (sleepS > 0.45f) {
        drawV2DeskOnly(1.0f - smoothstep(0.45f, 0.80f, sleepS), smoothstep(0.45f, 0.80f, sleepS) * 34.0f);
        float slAlpha = smoothstep(0.45f, 0.65f, sleepS);
        float hx = seatX - 30.0f;
        float hy = 176.0f + breath * 0.7f;
        float lh = (float)mojo_atlas::kRects[mojo_atlas::sleepBody].h * SS;
        drawWithRectLayerAlpha(g, 0.0f, 0.0f, 360.0f, 320.0f, slAlpha, [&](Graphics& lg) {
            drawTopAcc(lg, hx, hy - lh * 0.5f, SS, 0.0f, mojo_atlas::sleepBody, 6.0f);
            drawMojoSpriteCentered(lg, atlas, mojo_atlas::sleepBody, hx, hy, SS);
            drawSleepBubble(lg, hx, hy - lh * 0.5f, SS, mojo_atlas::sleepBody);
        });
        return;
    }

    // ---------- Poses 1 / 2 / 3 in Xiao Douni V2Space ----------
    float angerShakeX = anger > 0.08f ? std::sin(t * 42.0f) * 3.2f * anger : 0.0f;
    float happyBounce = happy > 0.15f ? std::fabs(std::sin(t * 7.5f)) * 6.0f * smoothstep(0.15f, 0.6f, happy) : 0.0f;
    float musicSway = std::sin(physics.musicPhase * 0.5f) * 0.05f * music;
    float headBobY = std::fabs(leftPose - rightPose) * 2.5f + breath * 1.6f + impY * 5.2f + anger * 5.0f - happyBounce;
    float mouseTilt = gazeX * 0.035f;  // head tilts slightly towards the pointer
    float bodyTiltRad = -rightPose * 0.010f + leftPose * 0.012f + physics.headTilt.value * 0.10f + impT * 0.014f + musicSway + mouseTilt;
    // Q-bouncy breathing: squash & stretch around the seat
    float stretch = 1.0f + breath * 0.016f + impY * 0.030f;  // typing impact lands, then springs back
    bool faceAngry = anger > 0.15f;
    float accBob = std::sin(t * 2.3f - 0.5f) * 0.04f + (leftPose - rightPose) * 0.05f + impY * 0.06f;

    GraphicsState v2st = g.Save();
    g.TranslateTransform(deskTx, deskTy);
    g.ScaleTransform(deskV2Scale, deskV2Scale);

    // 1. Comic mouse or graphic tablet beside the left paw
    if (isTablet) {
        drawDouniComicTablet(g, physics, kbDeckColor, kbBevelColor, kbKeyColor, kbAccentColor,
                             glowBaseColor, eyePrimary(eyeTheme), ink, catLW, mouseBlend < 0.18f);
    } else {
        drawDouniComicMouse(g, mouseCenter, physics.mousePressLeft.value, physics.mousePressRight.value,
                            mouseBodyColor, kbBevelColor, mouseWheelColor, glowBaseColor, ink, catLW, physics.mousePressMiddle.value);
    }

    // 2. Lightstick (glow layer) behind the body, on the doll's right side
    float bx = 524.0f + angerShakeX + musicSway * 40.0f;
    float by = 254.0f + headBobY;
    float bodyLeft = bx - bodyW / 2, bodyRight = bx + bodyW / 2;
    float bodyTop = by - bodyH / 2 * stretch, bodyBottom = by + bodyH / 2 * stretch;
    Pt stickBase = { bodyRight + 10.0f, bodyBottom - 14.0f };
    float stickSway = std::sin(physics.musicPhase) * 0.26f * music + std::sin(t * 3.1f) * 0.05f;
    drawCheer(stickBase, SM * 0.84f, stickSway, cheerAlpha, 0);

    // 3. Body (behind the angled keyboard)
    {
        GraphicsState bs = g.Save();
        g.TranslateTransform(bx, by);
        g.RotateTransform(bodyTiltRad * RadToDeg);
        g.ScaleTransform(1.0f / stretch, stretch);
        drawTopAcc(g, 0.0f, -bodyH / 2, SM, accBob, mojo_atlas::body, 8.0f);
        drawMojoSpriteCentered(g, atlas, mojo_atlas::body, 0.0f, 0.0f, SM);
        g.Restore(bs);
    }

    // 4. Angled comic keyboard
    drawDouniV2Keyboard(g, physics, kbDeckColor, kbBevelColor, kbKeyColor, kbAccentColor, glowBaseColor,
                        settings.showsKeyboardMarquee(), ink, kbLW, impY, impT);

    // 5. Short paws: left paw rides the keyboard / mouse / tablet, right paw drums the keys
    Pt lTarget = { physics.douniLeftKeyTarget.point().x + impT * 10.0f, physics.douniLeftKeyTarget.point().y + impY * 8.5f };
    Pt leftToolTarget = isTablet
        ? Pt{ v2Nib.x + 14.0f, v2Nib.y - 12.0f + tabletPress * 5.0f }
        : Pt{ mouseCenter.x + 10.0f, mouseCenter.y - 2.0f + mousePress * 8.0f };
    Pt lIdleSh = { bodyLeft + 6.0f, bodyTop + bodyH * 0.78f }, lIdleTip = { 300.0f, 362.0f };
    Pt lSlamSh = { bodyLeft + 6.0f, bodyTop + bodyH * 0.78f + 4.0f }, lSlamTip = lTarget;
    Pt lHighSh = { bodyLeft + 10.0f, bodyTop + bodyH * 0.72f }, lHighTip = { 296.0f, 292.0f };
    Pt lMouseSh = { bodyLeft + 6.0f, bodyTop + bodyH * 0.72f }, lMouseTip = leftToolTarget;
    float lTypT = std::clamp(std::fabs(leftPose), 0.0f, 1.05f);
    Pt lTypSh = leftPose >= 0.0f ? lerpPt(lIdleSh, lHighSh, lTypT) : lerpPt(lIdleSh, lSlamSh, lTypT);
    Pt lTypTip = leftPose >= 0.0f ? lerpPt(lIdleTip, lHighTip, lTypT) : lerpPt(lIdleTip, lSlamTip, lTypT);
    Pt lSh = mouseBlend > 0.01f ? lerpPt(lTypSh, lMouseSh, mouseBlend) : lTypSh;
    Pt lTip = mouseBlend > 0.01f ? lerpPt(lTypTip, lMouseTip, mouseBlend) : lTypTip;
    drawPaw(lSh, lTip, true);

    if (isTablet && mouseBlend > 0.18f) {
        float penAlpha = smoothstep(0.18f, 0.42f, mouseBlend);
        drawWithRectLayerAlpha(g, -40.0f, -40.0f, 440.0f, 440.0f, penAlpha, [&](Graphics& pg) {
            GraphicsState ps = pg.Save();
            pg.TranslateTransform(v2Nib.x, v2Nib.y + tabletPress * 4.0f);
            pg.RotateTransform((-2.14f + physics.tabletPenTilt.value) * RadToDeg);
            drawDouniComicStylus(pg, 124.0f, glowBaseColor, eyePrimary(eyeTheme), ink, catLW, tabletPress);
            pg.Restore(ps);
        });
    }

    // 6. Right paw (in front of the keyboard, below the chin)
    Pt rTarget = { physics.douniRightKeyTarget.point().x + impT * 10.0f, physics.douniRightKeyTarget.point().y + impY * 8.5f };
    Pt rIdleSh = { bodyRight - 6.0f, bodyTop + bodyH * 0.86f }, rIdleTip = { 452.0f, 384.0f };
    Pt rSlamSh = { bodyRight - 6.0f, bodyTop + bodyH * 0.86f + 4.0f }, rSlamTip = rTarget;
    Pt rHighSh = { bodyRight - 10.0f, bodyTop + bodyH * 0.80f }, rHighTip = { 492.0f, 348.0f };
    float rTypT = std::clamp(std::fabs(rightPose), 0.0f, 1.05f);
    Pt rSh = rightPose >= 0.0f ? lerpPt(rIdleSh, rHighSh, rTypT) : lerpPt(rIdleSh, rSlamSh, rTypT);
    Pt rTip = rightPose >= 0.0f ? lerpPt(rIdleTip, rHighTip, rTypT) : lerpPt(rIdleTip, rSlamTip, rTypT);
    drawPaw(rSh, rTip, false);

    // 7. Privacy shade / anger mark on the body (face itself is part of the authentic art)
    {
        GraphicsState bs = g.Save();
        g.TranslateTransform(bx, by);
        g.RotateTransform(bodyTiltRad * RadToDeg);
        drawPrivacyShade(0.0f, -bodyH / 2, SM, mojo_atlas::body);
        if (faceAngry) drawAngerMark(0.0f, -bodyH / 2, SM, mojo_atlas::body);
        g.Restore(bs);
    }

    // 8. Lightstick stick + particles in front of the body (glow was drawn behind)
    drawCheer(stickBase, SM * 0.84f, stickSway, cheerAlpha, 1);

    g.Restore(v2st);
}
