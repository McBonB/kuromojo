// MojoRenderer.hpp — Windows GDI+ 1:1 Live 2.5D Coral-Fleece Plush Engine (renderStyle "mojo").
//
// Full parity port of macOS `Sources/MojoRenderer.swift` & Homepage `homepage/pet/mojo-live-renderer.js`:
//   - All 8 approved STAYREAL MOJO FAMILY plush dolls rendered live at 60fps in 2.5D:
//       1. bubu-orange      (橙色卜卜)
//       2. bubu-blue        (蓝色倔强卜)
//       3. acoustic-guitar  (木吉他弟)
//       4. bass-bro         (律动人心·贝斯弟)
//       5. golden-shrimp    (窝心暖暖·金多虾)
//       6. green-apple      (野蛮甜·青苹果)
//       7. banana-bro       (四处流香·香蕉哥)
//       8. watermelon-bro   (紧张西西·西瓜哥)
//   - 3D-locked procedural 48x48 coral-fleece wool nap tile moving with head yaw/pitch
//   - Native KuroCat 3D mechanical keyboard / mouse / tablet / back-view gamepad
//   - Exact body-space welded attachments & shoulders (0px drift on yaw/pitch/sleep/scruff lift)
//   - 12+ live expressions (eye-tracking, blink, pet ^ ^ + golden sparkles, fierce gritted teeth,
//     dizzy @ @ collapse + orbiting stars, shy password eye-cover, yawn/sleep Zzz, scruff lift o,
//     and straight Mayday concert lightstick cheering loaded from embedded MojoAtlas.hpp).
#pragma once
#include <windows.h>
#include <objidl.h>
#include <gdiplus.h>
#include <cmath>
#include <cstdint>
#include <cstring>
#include <algorithm>
#include <array>
#include <map>
#include <memory>
#include <string>
#include <vector>
#include "../../shared/MojoAtlas.hpp"
#include "../../shared/MojoGeometry.hpp"
#include "../../shared/SkinSpec.hpp"
#include "CatRenderer.hpp"

namespace mojo_render {
inline void addCubic(Gdiplus::GraphicsPath& path, float x1, float y1, float x2, float y2, float x3, float y3, float x4, float y4) {
    path.AddBezier(x1, y1, x2, y2, x3, y3, x4, y4);
}

inline float clampF(float v, float lo, float hi) { return v < lo ? lo : (v > hi ? hi : v); }
inline float maxF(float a, float b) { return a > b ? a : b; }
inline float minF(float a, float b) { return a < b ? a : b; }
inline float smoothstepF(float e0, float e1, float x) {
    float t = clampF((x - e0) / maxF(1e-5f, e1 - e0), 0.0f, 1.0f);
    return t * t * (3.0f - 2.0f * t);
}

inline Gdiplus::Color rgbHex(uint32_t hex, float alpha = 1.0f) {
    BYTE a = (BYTE)clampF(std::round(alpha * 255.0f), 0.0f, 255.0f);
    return Gdiplus::Color(a, (BYTE)((hex >> 16) & 0xFF), (BYTE)((hex >> 8) & 0xFF), (BYTE)(hex & 0xFF));
}

inline Gdiplus::Color blendRgbHex(uint32_t a, uint32_t b, float t, float alpha = 1.0f) {
    t = clampF(t, 0.0f, 1.0f);
    int r1 = (a >> 16) & 255, g1 = (a >> 8) & 255, b1 = a & 255;
    int r2 = (b >> 16) & 255, g2 = (b >> 8) & 255, b2 = b & 255;
    return Gdiplus::Color(
        (BYTE)clampF(std::round(alpha * 255.0f), 0.0f, 255.0f),
        (BYTE)(r1 + (r2 - r1) * t),
        (BYTE)(g1 + (g2 - g1) * t),
        (BYTE)(b1 + (b2 - b1) * t)
    );
}

using LivePalette = mojo_geo::Palette;
inline LivePalette paletteFor(const std::string& id) { return mojo_geo::paletteFor(id); }

// MARK: - Atlas cache (for approved straight Mayday concert lightstick PNG sprite)

inline std::map<std::string, Gdiplus::Bitmap*>& atlasCache() {
    static std::map<std::string, Gdiplus::Bitmap*> cache;
    return cache;
}

struct Bounds { int minX = 0, minY = 0, maxX = -1, maxY = -1; };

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
    BitmapData bd;
    Rect lock(0, 0, w, h);
    if (atlas->LockBits(&lock, ImageLockModeRead, PixelFormat32bppARGB, &bd) != Ok) return;
    const uint8_t* base = static_cast<const uint8_t*>(bd.Scan0);
    for (int s = 0; s < mojo_atlas::kSpriteCount; ++s) {
        const mojo_atlas::Rect& r = mojo_atlas::kRects[s];
        Bounds b; b.minX = r.w; b.minY = r.h; b.maxX = -1; b.maxY = -1;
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
    cache[key] = bmp;
    if (bmp) computeBounds(bmp, boundsCache()[bmp]);
    return bmp;
}

inline const std::array<Bounds, mojo_atlas::kSpriteCount>* boundsFor(Gdiplus::Bitmap* bmp) {
    auto it = boundsCache().find(bmp);
    return it == boundsCache().end() ? nullptr : &it->second;
}

// Neutral 160x160 grayscale wool heightmap (baked ONCE with shared seed from shared/mojo-skins.json)
// + per-surface-color mathematical W3C/CoreGraphics/Cairo Soft-Light fleece tile cache!
// Eliminates chalky white snow specks on dark navy Blue Bubu & dark crimson Bass Bro.
inline Gdiplus::Bitmap* neutralFleeceGrayscale() {
    static Gdiplus::Bitmap* gray = nullptr;
    if (gray) return gray;
    constexpr int sz = mojo_geo::kFleeceTileSize;
    gray = new Gdiplus::Bitmap(sz, sz, PixelFormat32bppARGB);
    Gdiplus::Graphics g(gray);
    g.SetSmoothingMode(Gdiplus::SmoothingModeHighQuality);
    g.Clear(Gdiplus::Color(255, 128, 128, 128));
    uint32_t s = mojo_geo::kFleeceTileSeed;
    auto rnd = [&]() -> float {
        s = (uint32_t)((uint64_t)s * 1664525ULL + 1013904223ULL);
        return (float)s / 4294967296.0f;
    };
    for (int i = 0; i < mojo_geo::kFleecePuffCount; ++i) {
        float x = rnd() * sz, y = rnd() * sz, r = 1.4f + rnd() * 1.4f;
        BYTE v = (rnd() > 0.48f) ? (BYTE)((0.68f + rnd() * 0.16f) * 255.0f) : (BYTE)((0.28f + rnd() * 0.14f) * 255.0f);
        Gdiplus::SolidBrush br(Gdiplus::Color(76, v, v, v));
        for (int ox = -sz; ox <= sz; ox += sz) {
            for (int oy = -sz; oy <= sz; oy += sz) {
                float px = x + ox, py = y + oy;
                if (px + r >= 0 && px - r <= sz && py + r >= 0 && py - r <= sz) {
                    g.FillEllipse(&br, px - r, py - r, r * 2.0f, r * 2.0f);
                }
            }
        }
    }
    for (int i = 0; i < mojo_geo::kFleeceFiberCount; ++i) {
        float x0 = rnd() * sz, y0 = rnd() * sz, len = 1.5f + rnd() * 1.6f, ang = rnd() * 6.2831853f;
        float dx = std::cos(ang) * len, dy = std::sin(ang) * len;
        bool bright = rnd() > 0.45f;
        BYTE v = bright ? (BYTE)((0.86f + rnd() * 0.14f) * 255.0f) : (BYTE)((0.14f + rnd() * 0.16f) * 255.0f);
        Gdiplus::Pen pen(Gdiplus::Color(bright ? 102 : 76, v, v, v), 0.85f + rnd() * 0.55f);
        pen.SetLineCap(Gdiplus::LineCapRound, Gdiplus::LineCapRound, Gdiplus::DashCapRound);
        for (int ox = -sz; ox <= sz; ox += sz) {
            for (int oy = -sz; oy <= sz; oy += sz) {
                float sx = x0 + ox, sy = y0 + oy;
                if (maxF(sx, sx + dx) >= -3 && minF(sx, sx + dx) <= sz + 3 &&
                    maxF(sy, sy + dy) >= -3 && minF(sy, sy + dy) <= sz + 3) {
                    g.DrawLine(&pen, sx, sy, sx + dx, sy + dy);
                }
            }
        }
    }
    return gray;
}

inline std::unordered_map<uint32_t, Gdiplus::Bitmap*>& fleeceTileCache() {
    static std::unordered_map<uint32_t, Gdiplus::Bitmap*> m;
    return m;
}

inline Gdiplus::Bitmap* fleeceTileForColor(uint32_t baseHex) {
    auto& cache = fleeceTileCache();
    auto it = cache.find(baseHex);
    if (it != cache.end()) return it->second;
    Gdiplus::Bitmap* src = neutralFleeceGrayscale();
    constexpr int sz = mojo_geo::kFleeceTileSize;
    Gdiplus::Bitmap* dst = new Gdiplus::Bitmap(sz, sz, PixelFormat32bppPARGB);
    Gdiplus::Rect rc(0, 0, sz, sz);
    Gdiplus::BitmapData sd{}, dd{};
    if (src->LockBits(&rc, Gdiplus::ImageLockModeRead, PixelFormat32bppARGB, &sd) == Gdiplus::Ok &&
        dst->LockBits(&rc, Gdiplus::ImageLockModeWrite, PixelFormat32bppPARGB, &dd) == Gdiplus::Ok) {
        const float br = ((baseHex >> 16) & 0xFF) / 255.0f;
        const float bg = ((baseHex >> 8) & 0xFF) / 255.0f;
        const float bb = (baseHex & 0xFF) / 255.0f;
        auto softLight = [](float b, float s) -> float {
            if (s <= 0.5f) return b - (1.0f - 2.0f * s) * b * (1.0f - b);
            float d = (b <= 0.25f) ? (((16.0f * b - 12.0f) * b + 4.0f) * b) : std::sqrt(b);
            return b + (2.0f * s - 1.0f) * (d - b);
        };
        for (int y = 0; y < sz; ++y) {
            const uint8_t* sRow = (const uint8_t*)sd.Scan0 + y * sd.Stride;
            uint8_t* dRow = (uint8_t*)dd.Scan0 + y * dd.Stride;
            for (int x = 0; x < sz; ++x) {
                const float gVal = sRow[x * 4] / 255.0f;  // B==G==R grayscale
                const float dev = std::fabs(gVal - 0.5f) * 2.0f;
                const float a = clampF(dev * 0.78f, 0.0f, 0.78f);
                const float nr = clampF(softLight(br, gVal), 0.0f, 1.0f);
                const float ng = clampF(softLight(bg, gVal), 0.0f, 1.0f);
                const float nb = clampF(softLight(bb, gVal), 0.0f, 1.0f);
                dRow[x * 4 + 0] = (uint8_t)(nb * a * 255.0f + 0.5f);
                dRow[x * 4 + 1] = (uint8_t)(ng * a * 255.0f + 0.5f);
                dRow[x * 4 + 2] = (uint8_t)(nr * a * 255.0f + 0.5f);
                dRow[x * 4 + 3] = (uint8_t)(a * 255.0f + 0.5f);
            }
        }
        dst->UnlockBits(&dd);
        src->UnlockBits(&sd);
    }
    cache[baseHex] = dst;
    return dst;
}

inline void purge() {
    for (auto& kv : atlasCache()) delete kv.second;
    atlasCache().clear();
    boundsCache().clear();
    for (auto& kv : fleeceTileCache()) delete kv.second;
    fleeceTileCache().clear();
}

// MARK: - 3D Projection & Path Helpers

struct PtF { float x, y; };

// Exact shared Rig.hpp 3D projection (matches macOS `CatRenderer.projectHead3D`: +pitch = nodding DOWN!)
inline PtF projectHead3D(float x, float y, float z, float yawRad, float pitchRad) {
    kurorig::Vec2 q = kurorig::projectHead3D(x, y, z, yawRad, pitchRad);
    return { q.x, q.y };
}

inline void addRoundedRect(Gdiplus::GraphicsPath& p, float x, float y, float w, float h, float r) {
    float rr = minF(r, minF(w * 0.5f, h * 0.5f));
    float d = rr * 2.0f;
    if (d < 0.2f) { p.AddRectangle(Gdiplus::RectF(x, y, w, h)); return; }
    p.StartFigure();
    p.AddArc(x, y, d, d, 180.0f, 90.0f);
    p.AddArc(x + w - d, y, d, d, 270.0f, 90.0f);
    p.AddArc(x + w - d, y + h - d, d, d, 0.0f, 90.0f);
    p.AddArc(x, y + h - d, d, d, 90.0f, 90.0f);
    p.CloseFigure();
}

// Convert quadratic Bezier (p0, q, p1) to exact cubic for GDI+ GraphicsPath::AddBezier
inline void addQuad(Gdiplus::GraphicsPath& p, PtF p0, PtF q, PtF p1) {
    float c1x = p0.x + (2.0f / 3.0f) * (q.x - p0.x);
    float c1y = p0.y + (2.0f / 3.0f) * (q.y - p0.y);
    float c2x = p1.x + (2.0f / 3.0f) * (q.x - p1.x);
    float c2y = p1.y + (2.0f / 3.0f) * (q.y - p1.y);
    addCubic(p, p0.x, p0.y, c1x, c1y, c2x, c2y, p1.x, p1.y);
}

// MARK: - Shared Geometry Adapter (`shared/MojoGeometry.hpp` -> Gdiplus::GraphicsPath)

struct GdipPathSink {
    Gdiplus::GraphicsPath& p;
    float cx = 0.0f, cy = 0.0f;
    void moveTo(double x, double y) { p.StartFigure(); cx = (float)x; cy = (float)y; }
    void lineTo(double x, double y) { p.AddLine(cx, cy, (float)x, (float)y); cx = (float)x; cy = (float)y; }
    void quadTo(double qx, double qy, double x, double y) {
        addQuad(p, { cx, cy }, { (float)qx, (float)qy }, { (float)x, (float)y });
        cx = (float)x; cy = (float)y;
    }
    void cubicTo(double c1x, double c1y, double c2x, double c2y, double x, double y) {
        addCubic(p, cx, cy, (float)c1x, (float)c1y, (float)c2x, (float)c2y, (float)x, (float)y);
        cx = (float)x; cy = (float)y;
    }
    void close() { p.CloseFigure(); }
};

template <typename Fn>
inline void buildFromShared(Gdiplus::GraphicsPath& p, Fn fn) {
    GdipPathSink sink{ p };
    fn(sink);
}

inline void buildBodyPathById(Gdiplus::GraphicsPath& p, const std::string& id, float topY, float botY, float w, float lieS) {
    GdipPathSink sink{ p };
    mojo_geo::traceBodyById(sink, id, topY, botY, w, lieS);
}

inline void buildLeaf3Wave(Gdiplus::GraphicsPath& p, float len, float hw, int variant) {
    GdipPathSink sink{ p };
    mojo_geo::traceLeaf3Wave(sink, len, hw, variant);
}

inline void buildOvalLeaf(Gdiplus::GraphicsPath& p, float len, float hw) {
    GdipPathSink sink{ p };
    mojo_geo::traceOvalLeaf(sink, len, hw);
}

// MARK: - Coral-Fleece Shading Primitives (1:1 macOS `liveVelvet` spherical cushion + 160->46px coral-fleece wool nap)

inline void fillPlushGrain(Gdiplus::Graphics& g, const Gdiplus::RectF& bb, float offX, float offY, float sx, float sy,
                           uint32_t baseHex = 0xE86209) {
    Gdiplus::Bitmap* tile = fleeceTileForColor(baseHex);
    if (!tile) return;
    Gdiplus::TextureBrush tb(tile, Gdiplus::WrapModeTile);
    Gdiplus::Matrix m;
    float cx = bb.X + bb.Width * 0.5f + offX;
    float cy = bb.Y + bb.Height * 0.5f + offY;
    constexpr float kTileScale = (float)mojo_geo::kFleeceTileDrawSize / (float)mojo_geo::kFleeceTileSize;
    m.Translate(cx, cy);
    m.Scale(maxF(0.55f, sx) * kTileScale, maxF(0.55f, sy) * kTileScale);
    tb.SetTransform(&m);
    g.FillRectangle(&tb, bb.X - 4.0f, bb.Y - 4.0f, bb.Width + 8.0f, bb.Height + 8.0f);
}

inline void fillVelvetPath(Gdiplus::Graphics& g, const Gdiplus::GraphicsPath& path,
                           uint32_t cTop, uint32_t cMid, uint32_t cBot, uint32_t cEdge,
                           float surfX, float surfY, float surfSX, float surfSY, bool withShadow = false) {
    using namespace Gdiplus;
    RectF bb; path.GetBounds(&bb);
    if (bb.Width < 1.0f || bb.Height < 1.0f) return;

    if (withShadow) {
        GraphicsState ss = g.Save();
        g.TranslateTransform(0.0f, 3.0f);
        SolidBrush sh(Color(52, 0, 0, 0));
        g.FillPath(&sh, &path);
        g.Restore(ss);
    }

    GraphicsState st = g.Save();
    g.SetClip(&path, CombineModeIntersect);

    // 1. Base rich deep plush tone (edge wrap colour)
    SolidBrush baseBr(rgbHex(cBot));
    g.FillRectangle(&baseBr, bb.X - 4.0f, bb.Y - 4.0f, bb.Width + 8.0f, bb.Height + 8.0f);

    // 2. True 3D spherical cotton-stuffed elliptical dome matching macOS `liveVelvet`:
    //    aspect-matched ellipse (endRadius = 0.56 * w/h), GDI+ stops run 0.0 (edge) -> 1.0 (center)
    float cx = bb.X + bb.Width * 0.5f, cy = bb.Y + bb.Height * 0.5f;
    float rx = bb.Width * 0.56f, ry = bb.Height * 0.56f;
    float puffX = clampF(cx - bb.Width * 0.08f + surfX * 0.28f, cx - rx * 0.70f, cx + rx * 0.70f);
    float puffY = clampF(cy - bb.Height * 0.14f + surfY * 0.25f, cy - ry * 0.70f, cy + ry * 0.70f);
    {
        GraphicsPath dome;
        dome.AddEllipse(cx - rx, cy - ry, rx * 2.0f, ry * 2.0f);
        PathGradientBrush pgb(&dome);
        pgb.SetCenterPoint(PointF(puffX, puffY));
        Color cols[4] = { rgbHex(cBot), rgbHex(cMid), rgbHex(cTop), rgbHex(cTop) };
        REAL pos[4] = { 0.0f, 0.32f, 0.74f, 1.0f };
        pgb.SetInterpolationColors(cols, pos, 4);
        g.FillPath(&pgb, &dome);
    }

    // 3. Broad matte cotton puff lift across front-upper bulge (soft 0.16 white, zero plastic spot)
    {
        float prx = bb.Width * 0.44f, pry = bb.Width * 0.44f * 0.86f;
        GraphicsPath puff;
        puff.AddEllipse(puffX - prx, puffY - pry, prx * 2.0f, pry * 2.0f);
        PathGradientBrush puffBr(&puff);
        puffBr.SetCenterPoint(PointF(puffX, puffY));
        Color pCols[3] = { Color(0, 255, 255, 255), Color(15, 255, 255, 255), Color(40, 255, 255, 255) };
        REAL pPos[3] = { 0.0f, 0.48f, 1.0f };
        puffBr.SetInterpolationColors(pCols, pPos, 3);
        g.FillPath(&puffBr, &puff);
    }

    // 4. Soft bottom ambient occlusion crescent + subtle velvety rim scatter (amplifies 3D stuffed sphere!)
    {
        GraphicsPath ao;
        ao.AddEllipse(cx - rx, cy - ry, rx * 2.0f, ry * 2.0f);
        PathGradientBrush aoBr(&ao);
        aoBr.SetCenterPoint(PointF(cx, cy - ry * 0.25f));
        Color aoCols[4] = { rgbHex(cBot, 0.40f), rgbHex(cBot, 0.22f), rgbHex(cBot, 0.0f), rgbHex(cBot, 0.0f) };
        REAL aoPos[4] = { 0.0f, 0.18f, 0.45f, 1.0f };
        aoBr.SetInterpolationColors(aoCols, aoPos, 4);
        g.FillPath(&aoBr, &ao);

        GraphicsPath rim;
        float rrx = bb.Width * 0.54f, rry = bb.Height * 0.54f;
        rim.AddEllipse(cx - rrx, cy - rry, rrx * 2.0f, rry * 2.0f);
        PathGradientBrush rimBr(&rim);
        rimBr.SetCenterPoint(PointF(cx, cy));
        Color rCols[4] = { Color(10, 255, 255, 255), Color(42, 255, 255, 255), Color(0, 255, 255, 255), Color(0, 255, 255, 255) };
        REAL rPos[4] = { 0.0f, 0.09f, 0.28f, 1.0f };
        rimBr.SetInterpolationColors(rCols, rPos, 4);
        g.FillPath(&rimBr, &rim);
    }

    // 5. 3D-locked Soft-Light coral-fleece wool nap calibrated to this plush color
    fillPlushGrain(g, bb, surfX, surfY, surfSX, surfSY, cMid);
    g.Restore(st);

    // Soft feathered rim
    Pen rimPen(rgbHex(cEdge, 0.42f), 1.5f);
    rimPen.SetLineJoin(LineJoinRound);
    g.DrawPath(&rimPen, &path);
}

inline void paintPlushStem(Gdiplus::Graphics& g, const Gdiplus::GraphicsPath& path, const uint32_t stemCols[3]) {
    using namespace Gdiplus;
    RectF bb; path.GetBounds(&bb);
    GraphicsState st = g.Save();
    g.SetClip(&path, CombineModeIntersect);
    LinearGradientBrush lg(PointF(bb.X, bb.Y), PointF(bb.X + bb.Width, bb.Y + bb.Height), rgbHex(stemCols[0]), rgbHex(stemCols[2]));
    Color cols[3] = { rgbHex(stemCols[0]), rgbHex(stemCols[1]), rgbHex(stemCols[2]) };
    REAL pos[3] = { 0.0f, 0.55f, 1.0f };
    lg.SetInterpolationColors(cols, pos, 3);
    g.FillRectangle(&lg, bb.X - 2.0f, bb.Y - 2.0f, bb.Width + 4.0f, bb.Height + 4.0f);
    fillPlushGrain(g, bb, 0.0f, 0.0f, 0.85f, 0.85f, stemCols[1]);
    g.Restore(st);
    Pen rim(rgbHex(stemCols[2], 0.46f), 1.15f);
    rim.SetLineJoin(LineJoinRound);
    g.DrawPath(&rim, &path);
}

inline void paintThickLeaf(Gdiplus::Graphics& g, const Gdiplus::GraphicsPath& path, float len, float hw,
                          const uint32_t leafCols[3], bool drawCrease, bool dropShadow, int variant) {
    using namespace Gdiplus;
    RectF bb(-hw * 1.4f, -len - 3.0f, hw * 2.8f, len + 8.0f);
    if (dropShadow) {
        GraphicsState ds = g.Save();
        g.TranslateTransform(-1.5f, 2.0f);
        SolidBrush sh(rgbHex(leafCols[2], 0.38f));
        g.FillPath(&sh, &path);
        g.Restore(ds);
    }
    GraphicsState st = g.Save();
    g.SetClip(&path, CombineModeIntersect);
    // Base mid-leaf fill + smooth 3D feathered cushion gradient (no hard unblurred inner step!)
    SolidBrush baseFill(rgbHex(leafCols[1]));
    g.FillRectangle(&baseFill, bb);
    {
        float rx = hw * 1.12f, ry = len * 0.58f;
        float cx = 0.0f, cy = -len * 0.50f;
        GraphicsPath cushion; cushion.AddEllipse(cx - rx, cy - ry, rx * 2.0f, ry * 2.0f);
        PathGradientBrush cb(&cushion);
        cb.SetCenterPoint(PointF(-hw * 0.22f, -len * 0.60f));
        Color dCols[4] = { rgbHex(leafCols[2]), rgbHex(leafCols[1]), rgbHex(leafCols[0]), rgbHex(leafCols[0]) };
        REAL dPos[4] = { 0.0f, 0.34f, 0.72f, 1.0f };
        cb.SetInterpolationColors(dCols, dPos, 4);
        g.FillPath(&cb, &cushion);
    }
    if (drawCrease) {
        float bendOff = (variant == 0 ? -0.06f : (variant == 2 ? 0.08f : 0.05f)) * hw;
        GraphicsPath cr;
        addQuad(cr, { hw * 0.04f, -len * 0.08f }, { hw * 0.14f + bendOff, -len * 0.44f }, { hw * 0.08f + bendOff, -len * 0.76f });
        Pen cp(rgbHex(leafCols[2], 0.62f), 2.6f);
        cp.SetLineCap(LineCapRound, LineCapRound, DashCapRound);
        g.DrawPath(&cp, &cr);
        Pen cp2(rgbHex(leafCols[2], 0.82f), 1.25f);
        cp2.SetLineCap(LineCapRound, LineCapRound, DashCapRound);
        g.DrawPath(&cp2, &cr);
    }
    Pen wrap(rgbHex(leafCols[2], 0.36f), 2.4f);
    wrap.SetLineJoin(LineJoinRound);
    g.DrawPath(&wrap, &path);
    fillPlushGrain(g, bb, 0.0f, 0.0f, 0.85f, 0.85f, leafCols[1]);
    g.Restore(st);
    Pen edge(rgbHex(leafCols[2], 0.42f), 1.35f);
    edge.SetLineJoin(LineJoinRound);
    g.DrawPath(&edge, &path);
}

// MARK: - Character-Specific Body Metrics, Interior Details & Welded Attachments (via shared/MojoGeometry.hpp)

using BodyMetrics = mojo_geo::BodyMetrics;
inline BodyMetrics bodyMetricsFor(const std::string& id) { return mojo_geo::bodyMetricsFor(id); }

inline void paintWatermelonInterior(Gdiplus::Graphics& g, float topY, float botY, float w, float lieS,
                                   const LivePalette& pal, float sx, float sy, float sSX, float sSY) {
    using namespace Gdiplus;
    float h = botY - topY;
    GraphicsPath outer; buildFromShared(outer, [&](auto& s) { mojo_geo::traceWatermelonPath(s, topY, botY, w, lieS); });
    GraphicsState st = g.Save();
    g.SetClip(&outer, CombineModeIntersect);
    fillVelvetPath(g, outer, 0x38A852, 0x238238, 0x145B24, 0x238238, sx, sy, sSX, sSY, false);
    GraphicsPath mint; buildFromShared(mint, [&](auto& s) { mojo_geo::traceWatermelonPath(s, topY - 2.0f, botY - 2.8f, w - 2.6f, lieS); });
    fillVelvetPath(g, mint, pal.leaf[0], pal.leaf[1], pal.leaf[2], pal.leaf[1], sx, sy, sSX, sSY, false);
    float fIn = maxF(11.0f, w * 0.195f);
    GraphicsPath flesh; buildFromShared(flesh, [&](auto& s) { mojo_geo::traceWatermelonPath(s, topY - 4.0f, botY - fIn, w - fIn * 0.94f, lieS); });
    fillVelvetPath(g, flesh, pal.top, pal.mid, pal.bottom, pal.mid, sx, sy, sSX, sSY, false);
    g.SetClip(&flesh, CombineModeIntersect);
    const float drops[2][4] = { { -w * 0.60f, topY + h * 0.30f, -3.4f, 0.96f }, { w * 0.60f, topY + h * 0.21f, 2.3f, 1.06f } };
    for (int i = 0; i < 2; ++i) {
        GraphicsState ds = g.Save();
        g.TranslateTransform(drops[i][0] + sx * 0.60f, drops[i][1] + sy * 0.50f);
        g.RotateTransform(drops[i][2]);
        g.ScaleTransform(drops[i][3], drops[i][3]);
        GraphicsPath td; buildFromShared(td, [&](auto& s) { mojo_geo::traceWatermelonSweatDrop(s); });
        SolidBrush wbr(Color(255, 248, 250, 252));
        Pen wpen(Color(216, 210, 218, 228), 1.1f);
        g.FillPath(&wbr, &td);
        g.DrawPath(&wpen, &td);
        g.Restore(ds);
    }
    g.Restore(st);
    Pen edge(rgbHex(pal.leaf[1], 0.42f), 1.4f);
    g.DrawPath(&edge, &outer);
}

inline void paintAcousticGuitarInterior(Gdiplus::Graphics& g, float topY, float botY, float w, float lieS,
                                       const LivePalette& pal, float sx, float sy, float sSX, float sSY) {
    using namespace Gdiplus;
    float h = botY - topY;
    GraphicsPath outer; buildFromShared(outer, [&](auto& s) { mojo_geo::traceAcousticGuitarPath(s, topY, botY, w, lieS); });
    GraphicsState st = g.Save();
    g.SetClip(&outer, CombineModeIntersect);
    fillVelvetPath(g, outer, pal.leaf[0], pal.leaf[1], pal.leaf[2], pal.leaf[2], sx, sy, sSX, sSY, false);
    const float inset = 4.2f;
    GraphicsPath inner; buildFromShared(inner, [&](auto& s) { mojo_geo::traceAcousticGuitarPath(s, topY + inset * 0.9f, botY - inset, w - inset * 0.95f, lieS); });
    fillVelvetPath(g, inner, pal.top, pal.mid, pal.bottom, pal.mid, sx, sy, sSX, sSY, false);
    g.SetClip(&inner, CombineModeIntersect);
    float shX = sx * 0.52f, shY = topY + h * 0.25f + sy * 0.45f;
    // Soundhole + rosette
    GraphicsPath shP; shP.AddEllipse(shX - 15.2f, shY - 15.2f, 30.4f, 30.4f);
    fillVelvetPath(g, shP, 0x70462B, 0x56341E, 0x3B2111, 0x3B2111, sx, sy, 1.0f, 1.0f, false);
    Pen holeRim(Color(235, 62, 35, 18), 2.2f);
    Pen rosPen(Color(140, 216, 168, 108), 0.9f);
    g.DrawEllipse(&holeRim, shX - 15.2f, shY - 15.2f, 30.4f, 30.4f);
    g.DrawEllipse(&rosPen, shX - 13.0f, shY - 13.0f, 26.0f, 26.0f);
    // 3 exact macOS organic curved tortoiseshell pickguard splashes
    SolidBrush pgBr(Color(255, 71, 38, 21));
    Pen pgRim(Color(216, 46, 22, 10), 0.9f);
    GraphicsPath pg1, pg2, pg3;
    buildFromShared(pg1, [&](auto& s) { mojo_geo::traceAcousticGuitarPickguard1(s, shX, shY); });
    buildFromShared(pg2, [&](auto& s) { mojo_geo::traceAcousticGuitarPickguard2(s, shX, shY); });
    buildFromShared(pg3, [&](auto& s) { mojo_geo::traceAcousticGuitarPickguard3(s, shX, shY); });
    g.FillPath(&pgBr, &pg1); g.DrawPath(&pgRim, &pg1);
    g.FillPath(&pgBr, &pg2);
    g.FillPath(&pgBr, &pg3);
    // Fretboard strip descending into soundhole + white fret + 4 white strings
    GraphicsPath fbP; addRoundedRect(fbP, shX - 9.0f, topY - 4.0f, 18.0f, (shY - topY) + 5.0f, 2.0f);
    fillVelvetPath(g, fbP, pal.leaf[0], pal.leaf[1], pal.leaf[2], pal.leaf[2], sx, sy, 1.0f, 1.0f, false);
    Pen fbRim(Color(216, 66, 37, 20), 1.2f); g.DrawPath(&fbRim, &fbP);
    Pen fretPen(Color(220, 255, 255, 255), 1.1f);
    g.DrawLine(&fretPen, shX - 8.5f, shY - 7.5f, shX + 8.5f, shY - 7.5f);
    Pen strPen(Color(235, 255, 255, 255), 1.15f);
    for (int k = 0; k < 4; ++k) {
        float sx2 = shX + ((float)k - 1.5f) * 4.1f;
        g.DrawLine(&strPen, sx2, topY - 4.0f, sx2, shY + 14.0f);
    }
    // Verbatim macOS smiling curved acoustic bridge + dark saddle + 3 white pins
    float brY = botY - h * 0.135f + sy * 0.45f * 0.65f;
    GraphicsPath br; buildFromShared(br, [&](auto& s) { mojo_geo::traceAcousticGuitarBridge(s, shX, brY); });
    SolidBrush brFill(rgbHex(0x8E5D3E));
    Pen brStroke(rgbHex(0x462614), 2.0f); brStroke.SetLineJoin(LineJoinRound);
    g.FillPath(&brFill, &br);
    g.DrawPath(&brStroke, &br);
    GraphicsPath sad; addRoundedRect(sad, shX - 11.0f, brY + 1.2f, 22.0f, 3.4f, 1.5f);
    SolidBrush sadBr(rgbHex(0x3D2111));
    g.FillPath(&sadBr, &sad);
    Pen pinPen(Color(242, 255, 255, 255), 1.6f);
    pinPen.SetLineCap(LineCapRound, LineCapRound, DashCapRound);
    for (int p = -1; p <= 1; ++p) {
        g.DrawLine(&pinPen, shX + p * 5.6f, brY - 4.0f, shX + p * 5.6f, brY + 0.2f);
    }
    g.Restore(st);
}

inline void paintCharacterBodyDetails(Gdiplus::Graphics& g, const std::string& id,
                                     float topY, float botY, float w, float lieS,
                                     const LivePalette& pal, float sx, float sy) {
    using namespace Gdiplus;
    float h = botY - topY, ox = sx * 0.45f, oy = sy * 0.36f;

    if (id == "green-apple") {
        float dimpleY = topY + h * 0.034f;
        Pen p1(Color(56, 46, 116, 4), 1.4f); p1.SetLineCap(LineCapRound, LineCapRound, DashCapRound);
        g.DrawLine(&p1, ox, dimpleY, ox, topY + h * 0.34f);
        Pen p2(Color(56, 198, 248, 120), 1.0f); p2.SetLineCap(LineCapRound, LineCapRound, DashCapRound);
        g.DrawLine(&p2, ox + 1.4f, dimpleY + 1.0f, ox + 1.4f, topY + h * 0.32f);
        return;
    }

    if (id == "banana-bro") {
        auto drawRidge = [&](const GraphicsPath& rp) {
            GraphicsState rs = g.Save();
            g.TranslateTransform(0.4f, 1.0f);
            Pen sp(Color(97, 168, 74, 4), 3.1f); sp.SetLineCap(LineCapRound, LineCapRound, DashCapRound);
            g.DrawPath(&sp, &rp);
            g.Restore(rs);
            Pen tp(Color(245, 234, 120, 18), 2.2f); tp.SetLineCap(LineCapRound, LineCapRound, DashCapRound);
            g.DrawPath(&tp, &rp);
        };
        float box = sx * 0.42f, boy = sy * 0.34f;
        GraphicsPath lr; buildFromShared(lr, [&](auto& s) { mojo_geo::traceBananaLowerRidge(s, topY, botY, w, lieS, box, boy); });
        drawRidge(lr);
        GraphicsPath ur; buildFromShared(ur, [&](auto& s) { mojo_geo::traceBananaUpperRidge(s, topY, botY, w, box, boy); });
        drawRidge(ur);

        GraphicsPath cap; buildFromShared(cap, [&](auto& s) { mojo_geo::traceBananaTailCap(s, topY, botY, w, lieS); });
        {
            GraphicsState cs = g.Save();
            g.SetClip(&cap, CombineModeIntersect);
            RectF tr(-w * 1.04f, topY + h * (0.46f + lieS * 0.06f), w * 0.30f, h * 0.28f);
            LinearGradientBrush tg(PointF(tr.X + tr.Width * 0.20f, tr.Y), PointF(tr.X + tr.Width, tr.Y + tr.Height),
                                   rgbHex(pal.stem[0]), rgbHex(pal.stem[2]));
            Color sc[3] = { rgbHex(pal.stem[0]), rgbHex(pal.stem[1]), rgbHex(pal.stem[2]) };
            REAL sp[3] = { 0.0f, 0.52f, 1.0f };
            tg.SetInterpolationColors(sc, sp, 3);
            g.FillRectangle(&tg, tr.X - 4.0f, tr.Y - 4.0f, tr.Width + 8.0f, tr.Height + 8.0f);
            fillPlushGrain(g, tr, sx, sy, 0.85f, 0.85f, pal.stem[1]);
            g.Restore(cs);
        }
        GraphicsPath seam; buildFromShared(seam, [&](auto& s) { mojo_geo::traceBananaTailSeam(s, topY, botY, w, lieS); });
        Pen seamPen(Color(108, 74, 54, 38), 1.5f);
        seamPen.SetLineCap(LineCapRound, LineCapRound, DashCapRound);
        g.DrawPath(&seamPen, &seam);
        return;
    }

    if (id == "bass-bro") {
        GraphicsPath pg; buildFromShared(pg, [&](auto& s) { mojo_geo::traceBassPickguard(s, topY, botY, w, ox, sy * 0.38f); });
        fillVelvetPath(g, pg, 0xE21644, 0xC20E36, 0x980828, 0x980828, sx, sy, 1.0f, 1.0f, false);
        Pen shP(Color(158, 116, 4, 28), 3.0f); shP.SetLineJoin(LineJoinRound); g.DrawPath(&shP, &pg);
        Pen hiP(Color(230, 238, 60, 104), 1.6f); hiP.SetLineJoin(LineJoinRound); g.DrawPath(&hiP, &pg);
        float bx = sx * 0.52f - 1.0f, by = botY - h * 0.205f + sy * 0.38f;
        GraphicsPath pu; addRoundedRect(pu, bx - 17.5f, by - 5.5f, 35.0f, 11.2f, 4.8f);
        SolidBrush puBr(Color(255, 22, 20, 24));
        g.FillPath(&puBr, &pu);
        {
            GraphicsState ps = g.Save();
            g.SetClip(&pu, CombineModeIntersect);
            Pen pole(Color(242, 255, 255, 255), 2.4f);
            for (int k = -1; k <= 1; ++k) g.DrawLine(&pole, bx + k * 7.8f, by - 6.2f, bx + k * 7.8f, by + 6.2f);
            g.Restore(ps);
        }
        GraphicsPath brBar; addRoundedRect(brBar, bx - 14.5f, by + 8.6f, 29.0f, 3.4f, 1.7f);
        SolidBrush sb(Color(255, 198, 204, 214));
        Pen sbp(Color(192, 76, 74, 82), 0.85f);
        g.FillPath(&sb, &brBar); g.DrawPath(&sbp, &brBar);
        return;
    }

    if (id == "golden-shrimp") {
        float soy = sy * 0.35f;
        auto drawStripe = [&](float ax, float ay, float bx, float by, float tx, float ty) {
            GraphicsPath sp; buildFromShared(sp, [&](auto& s) { mojo_geo::traceGoldenShrimpStripe(s, ax, ay, bx, by, tx, ty); });
            fillVelvetPath(g, sp, 0xFD8D20, 0xF27210, 0xCC5004, 0xCC5004, sx, sy, 1.0f, 1.0f, false);
        };
        drawStripe(-w * 1.06f + ox, topY + h * 0.59f + soy, -w * 0.90f + ox, topY + h * 0.80f + soy, -w * 0.32f + ox, topY + h * 0.65f + soy);
        drawStripe(-w * 0.62f + ox, botY + 6.0f + soy, -w * 0.24f + ox, botY + 6.0f + soy, -w * 0.08f + ox, topY + h * 0.71f + soy);
        drawStripe(-w * 0.02f + ox, botY + 6.0f + soy, w * 0.34f + ox, botY + 6.0f + soy, w * 0.14f + ox, topY + h * 0.68f + soy);
        drawStripe(w * 0.62f + ox, topY + h * 0.96f + soy, w * 0.96f + ox, topY + h * 0.70f + soy, w * 0.30f + ox, topY + h * 0.63f + soy);
        drawStripe(w * 1.06f + ox, topY + h * 0.57f + soy, w * 1.02f + ox, topY + h * 0.38f + soy, w * 0.32f + ox, topY + h * 0.46f + soy);
        GraphicsPath cap; buildFromShared(cap, [&](auto& s) { mojo_geo::traceGoldenShrimpHairCap(s, topY, botY, w, ox, soy); });
        fillVelvetPath(g, cap, 0xFFF3AC, 0xFBE486, 0xE6C35A, 0xE6C35A, sx, sy, 1.0f, 1.0f, false);
        return;
    }
}

inline void paintBodyAttachments(Gdiplus::Graphics& g, const std::string& id, float topY, float botY, float w, float lieS,
                                const CatPhysics& physics, const LivePalette& pal, float sOx,
                                bool outlineOnly, Gdiplus::Color rimCol, float outlineW, bool isScruff) {
    using namespace Gdiplus;
    float h = botY - topY, t = physics.time;
    float musicBounce = std::sin(physics.musicPhase * 2.0f) * 0.12f * clampF(physics.musicIntensity, 0.0f, 1.0f);
    float twitch = physics.earTwitch.value * 0.045f;
    float foldOut = clampF(physics.earFold.value, 0.0f, 1.2f);
    float squashLag = (1.0f - physics.bodySquash.value) * 0.55f;
    constexpr float R2D = 57.2957795f;
    auto strokeRim = [&](const GraphicsPath& p) {
        Pen rp(rimCol, outlineW); rp.SetLineJoin(LineJoinRound);
        g.DrawPath(&rp, &p);
    };

    if (id == "banana-bro") {
        float bS = (w / 69.5f) * 1.15f;
        float crownX = w * 0.54f, crownY = topY + h * (0.095f + lieS * 0.08f);
        float crownRot = (-0.04f + std::sin(t * 2.2f) * 0.025f + musicBounce * 0.25f) * R2D;
        GraphicsPath stalk; buildFromShared(stalk, [&](auto& s) { mojo_geo::traceBananaCrownStalk(s, bS); });
        GraphicsState st = g.Save();
        g.TranslateTransform(crownX, crownY);
        g.RotateTransform(crownRot);
        if (outlineOnly) strokeRim(stalk);
        else paintPlushStem(g, stalk, pal.stem);
        g.Restore(st);
        return;
    }

    if (id == "acoustic-guitar") {
        float gSc = isScruff ? 0.88f : 1.0f;
        float rot = (std::sin(t * 2.35f) * 0.032f + twitch * 1.1f + musicBounce * 0.55f) * R2D;
        float neckH = 32.0f * gSc, hsY = -neckH, hsH = 34.0f * gSc;
        GraphicsPath neck; buildFromShared(neck, [&](auto& s) { mojo_geo::traceAcousticGuitarNeck(s, neckH); });
        GraphicsPath head; buildFromShared(head, [&](auto& s) { mojo_geo::traceAcousticGuitarHeadstock(s, hsY, hsH); });
        GraphicsState st = g.Save();
        g.TranslateTransform(sOx * 0.30f, topY + h * (0.08f + lieS * 0.04f));
        g.RotateTransform(rot);
        if (outlineOnly) { strokeRim(neck); strokeRim(head); }
        else {
            fillVelvetPath(g, neck, pal.leaf[0], pal.leaf[1], pal.leaf[2], pal.leaf[2], 0, 0, 1, 1, false);
            {
                GraphicsState ns = g.Save();
                g.SetClip(&neck, CombineModeIntersect);
                SolidBrush fbOv(rgbHex(0x8E5D3D, 0.72f));
                g.FillRectangle(&fbOv, -8.6f, hsY, 17.2f, neckH + 16.0f);
                Pen fp(Color(214, 255, 255, 255), 1.05f);
                const float frets[2] = { 0.32f, 0.68f };
                for (float f : frets) { float fy = 4.0f - f * (neckH + 2.0f); g.DrawLine(&fp, -9.5f, fy, 9.5f, fy); }
                Pen sp(Color(235, 255, 255, 255), 1.15f);
                for (int gs = 0; gs < 4; ++gs) { float sx2 = (gs - 1.5f) * 4.2f; g.DrawLine(&sp, sx2, 16.0f, sx2 * 0.92f, hsY); }
                g.Restore(ns);
            }
            fillVelvetPath(g, head, 0x7B4E31, 0x5A351F, 0x3B2011, 0x3B2011, 0, 0, 1, 1, true);
            SolidBrush pegOut(Color(255, 226, 232, 240)), pegIn(Color(255, 90, 96, 108)), pegHi(Color(166, 255, 255, 255));
            for (int row = 0; row < 3; ++row) {
                float py = hsY - (6.8f + row * 8.6f) * gSc;
                for (int col = -1; col <= 1; col += 2) {
                    float px = col * (6.2f + row * 0.35f);
                    g.FillEllipse(&pegOut, px - 3.2f, py - 3.2f, 6.4f, 6.4f);
                    g.FillEllipse(&pegIn,  px - 2.0f, py - 2.0f, 4.0f, 4.0f);
                    g.FillEllipse(&pegHi,  px - 1.4f, py - 1.6f, 1.4f, 1.4f);
                }
            }
        }
        g.Restore(st);
        return;
    }

    if (id == "bass-bro") {
        float bSc = isScruff ? 0.86f : 1.0f;
        float rot = (0.13f + std::sin(t * 2.4f) * 0.035f + twitch * 1.2f + musicBounce * 0.65f) * R2D;
        float neckH = 35.0f * bSc, hsY = -neckH;
        GraphicsPath neck; buildFromShared(neck, [&](auto& s) { mojo_geo::traceBassNeck(s, bSc, neckH); });
        GraphicsPath head; buildFromShared(head, [&](auto& s) { mojo_geo::traceBassHeadstock(s, bSc, hsY); });
        GraphicsState st = g.Save();
        g.TranslateTransform(w * 0.08f + sOx * 0.25f, topY + h * (0.20f + lieS * 0.04f));
        g.RotateTransform(rot);
        if (outlineOnly) { strokeRim(neck); strokeRim(head); }
        else {
            fillVelvetPath(g, neck, pal.leaf[0], pal.leaf[1], pal.leaf[2], pal.leaf[2], 0, 0, 1, 1, false);
            {
                GraphicsState ns = g.Save();
                g.SetClip(&neck, CombineModeIntersect);
                Pen sp(Color(235, 255, 255, 255), 1.55f);
                const float frets[3] = { 0.18f, 0.48f, 0.78f };
                for (float f : frets) { float fy = 9.0f * bSc - f * (neckH + 8.0f * bSc); g.DrawLine(&sp, -13.0f, fy, 13.0f, fy); }
                for (int k = -1; k <= 1; ++k) g.DrawLine(&sp, k * 5.8f * bSc, 12.5f * bSc, k * 4.7f * bSc, hsY - 1.0f);
                g.Restore(ns);
            }
            fillVelvetPath(g, head, pal.top, pal.mid, pal.bottom, pal.bottom, 0, 0, 1, 1, true);
            SolidBrush b1(Color(255, 70, 75, 84)), b2(Color(255, 226, 230, 238)), b3(Color(255, 166, 174, 186));
            for (int p = 0; p < 3; ++p) {
                float py2 = hsY - (8.8f + p * 9.0f) * bSc, px2 = (-3.6f + p * 2.2f) * bSc;
                float r1 = 3.6f * bSc, r2 = 2.6f * bSc, r3 = 1.2f * bSc;
                g.FillEllipse(&b1, px2 - r1, py2 - r1, r1 * 2, r1 * 2);
                g.FillEllipse(&b2, px2 - r2, py2 - r2, r2 * 2, r2 * 2);
                g.FillEllipse(&b3, px2 - r3, py2 - r3, r3 * 2, r3 * 2);
            }
        }
        g.Restore(st);
        return;
    }

    if (id == "golden-shrimp") {
        float sSc = (isScruff ? 0.94f : 1.06f) * (w / 58.5f);
        float tipX = w * 0.50f, tipY = topY + h * 0.27f;
        float finRot = (-1.78f + 1.5707963f + std::sin(t * 2.55f) * 0.065f + twitch * 1.8f + musicBounce * 0.85f) * R2D;
        GraphicsPath heart; buildFromShared(heart, [&](auto& s) { mojo_geo::traceGoldenShrimpHeartFin(s, sSc); });
        GraphicsState st = g.Save();
        g.TranslateTransform(tipX, tipY);
        g.RotateTransform(finRot);
        if (outlineOnly) strokeRim(heart);
        else {
            fillVelvetPath(g, heart, pal.leaf[0], pal.leaf[1], pal.leaf[2], pal.leaf[2], 0, 0, 1, 1, true);
            const float pills[3][4] = {
                { -9.5f * sSc, -7.0f * sSc, -26.4f, 10.5f * sSc },
                {  0.5f * sSc, -9.5f * sSc,  -8.0f,  9.2f * sSc },
                { 10.0f * sSc, -10.5f * sSc, 13.8f, 11.2f * sSc }
            };
            SolidBrush pb(Color(230, 142, 12, 12));
            for (int i = 0; i < 3; ++i) {
                GraphicsState ps = g.Save();
                g.TranslateTransform(pills[i][0], pills[i][1]);
                g.RotateTransform(pills[i][2]);
                GraphicsPath pp; addRoundedRect(pp, -2 * sSc, -pills[i][3] * 0.5f, 4 * sSc, pills[i][3], 2 * sSc);
                g.FillPath(&pb, &pp);
                g.Restore(ps);
            }
        }
        g.Restore(st);
        return;
    }

    if (id == "green-apple") {
        float aSc = isScruff ? 0.90f : 1.0f;
        float stX = sOx * 0.45f - 1.0f, stY = topY + h * 0.065f;
        float sway = std::sin(t * 2.55f) * 0.075f + std::sin(t * 4.9f + 0.5f) * 0.018f;
        float stemRot = (-0.09f + twitch * 1.1f + sway * 0.35f + musicBounce * 0.30f) * R2D;
        float leafRot = (1.44f + foldOut * 0.22f + squashLag * 0.35f - twitch * 2.8f + sway + musicBounce) * R2D;
        float lLen = 65.0f * aSc, lHW = 25.2f * aSc;
        GraphicsPath stem; buildFromShared(stem, [&](auto& s) { mojo_geo::traceGreenAppleStem(s, aSc); });
        {
            GraphicsState st = g.Save();
            g.TranslateTransform(stX, stY); g.RotateTransform(stemRot);
            if (outlineOnly) strokeRim(stem); else paintPlushStem(g, stem, pal.stem);
            g.Restore(st);
        }
        GraphicsPath lf; buildOvalLeaf(lf, lLen, lHW);
        {
            GraphicsState st = g.Save();
            g.TranslateTransform(stX + 5.5f, stY - 4.0f); g.RotateTransform(leafRot);
            if (outlineOnly) strokeRim(lf);
            else {
                paintThickLeaf(g, lf, lLen, lHW, pal.leaf, false, true, 1);
                GraphicsState vs = g.Save();
                g.SetClip(&lf, CombineModeIntersect);
                auto drawVeins = [&](Color c, float lw, float dy) {
                    Pen vp(c, lw); vp.SetLineCap(LineCapRound, LineCapRound, DashCapRound);
                    g.DrawLine(&vp, 0.0f, -lLen * 0.16f + dy, 0.0f, -lLen * 0.78f + dy);
                    g.DrawLine(&vp, -1.8f, -lLen * 0.34f + dy, -lHW * 0.56f, -lLen * 0.50f + dy);
                    g.DrawLine(&vp,  1.8f, -lLen * 0.34f + dy,  lHW * 0.56f, -lLen * 0.50f + dy);
                    g.DrawLine(&vp, -1.6f, -lLen * 0.54f + dy, -lHW * 0.48f, -lLen * 0.69f + dy);
                    g.DrawLine(&vp,  1.6f, -lLen * 0.54f + dy,  lHW * 0.48f, -lLen * 0.69f + dy);
                };
                drawVeins(Color(82, 82, 184, 122), 3.4f, 1.0f);
                drawVeins(Color(224, 13, 64, 32), 2.1f, 0.0f);
                g.Restore(vs);
            }
            g.Restore(st);
        }
        return;
    }
}

// MARK: - Top Radish Leaves for Orange Bubu & Blue Bubu

inline void paintBubuLeaves(Gdiplus::Graphics& g, PtF center, const CatPhysics& physics, const LivePalette& pal,
                           bool outlineOnly, Gdiplus::Color rimCol, float outlineW, float yawRad, float pitchRad) {
    using namespace Gdiplus;
    if (std::strcmp(pal.id, "bubu-orange") != 0 && std::strcmp(pal.id, "bubu-blue") != 0) return;
    float lieS = smoothstepF(0.0f, 1.0f, clampF(physics.lieIntensity.value, 0.0f, 1.0f));
    float scruff = clampF(physics.scruffDrag.value, 0.0f, 1.0f);
    float foldOut = clampF(physics.earFold.value, 0.0f, 1.2f);
    float twitch = physics.earTwitch.value * 0.045f;
    float musicBounce = std::sin(physics.musicPhase * 2.0f) * 0.14f * clampF(physics.musicIntensity, 0.0f, 1.0f);
    float bLag = (1.0f - physics.bodySquash.value) * 0.65f;
    float t = physics.time;
    float crownY = (-47.5f + scruff * 4.5f) + lieS * 11.5f;
    float bSc = 1.0f - scruff * 0.22f;
    const auto& c0 = mojo_geo::kBubuCrownSpecs[0];
    const auto& c1 = mojo_geo::kBubuCrownSpecs[1];
    const auto& c2 = mojo_geo::kBubuCrownSpecs[2];
    PtF lBase = projectHead3D((float)c0.x, crownY + (float)c0.yOff, (float)c0.z, yawRad, pitchRad);
    PtF mBase = projectHead3D((float)c1.x, crownY + (float)c1.yOff, (float)c1.z, yawRad, pitchRad);
    PtF rBase = projectHead3D((float)c2.x, crownY + (float)c2.yOff, (float)c2.z, yawRad, pitchRad);
    float lSway = std::sin(t * 2.75f) * 0.088f + std::sin(t * 5.2f + 0.4f) * 0.022f;
    float rSway = -std::sin(t * 2.45f + 1.05f) * 0.095f - std::sin(t * 4.8f) * 0.022f;
    float mSway = std::sin(t * 2.20f + 0.55f) * 0.058f;
    struct LeafDef { PtF base; float rot, len, hw; int v; };
    LeafDef leaves[3] = {
        { lBase, (float)c0.baseAngle - (foldOut * 0.52f + bLag) + twitch * 4.5f + lSway - musicBounce, (float)c0.len * bSc * (1.0f - foldOut * 0.07f), (float)c0.hw * bSc, c0.variant },
        { mBase, (float)c1.baseAngle + twitch * 2.2f + yawRad * 0.28f + mSway + musicBounce * 0.65f,   (float)c1.len * bSc * (1.0f - foldOut * 0.10f), (float)c1.hw * bSc, c1.variant },
        { rBase, (float)c2.baseAngle + (foldOut * 0.52f + bLag) - twitch * 4.0f + rSway + musicBounce, (float)c2.len * bSc * (1.0f - foldOut * 0.07f), (float)c2.hw * bSc, c2.variant }
    };
    if (!outlineOnly) {
        PtF sBase = projectHead3D(0, crownY + 2.8f, -1.6f, yawRad, pitchRad);
        GraphicsPath stem; addRoundedRect(stem, center.x + sBase.x - 5.3f, center.y + sBase.y - 9.0f, 10.6f, 10.9f, 3.2f);
        SolidBrush sb(rgbHex(pal.leaf[1]));
        g.FillPath(&sb, &stem);
    }
    constexpr float R2D = 57.2957795f;
    for (int idx = 0; idx < 3; ++idx) {
        int i = (yawRad < -0.25f) ? (2 - idx) : idx;
        const LeafDef& l = leaves[i];
        GraphicsPath lp; buildLeaf3Wave(lp, l.len, l.hw, l.v);
        GraphicsState st = g.Save();
        g.TranslateTransform(center.x + l.base.x, center.y + l.base.y);
        g.RotateTransform(l.rot * R2D);
        if (outlineOnly) {
            Pen rp(rimCol, outlineW); rp.SetLineJoin(LineJoinRound);
            g.DrawPath(&rp, &lp);
        } else {
            paintThickLeaf(g, lp, l.len, l.hw, pal.leaf, true, i > 0, l.v);
        }
        g.Restore(st);
    }
}

// MARK: - Live 2.5D Facial Expressions (all 8 characters + 12+ dynamic moods)

inline void paintStar4(Gdiplus::Graphics& g, float cx, float cy, float size, Gdiplus::Color color, float rotRad = 0.0f) {
    Gdiplus::PointF pts[8];
    for (int k = 0; k < 8; ++k) {
        float a = k * 0.7853981634f + rotRad;
        float r = (k % 2 == 0) ? size : size * 0.38f;
        pts[k] = Gdiplus::PointF(cx + std::cos(a) * r, cy + std::sin(a) * r);
    }
    Gdiplus::SolidBrush br(color);
    g.FillPolygon(&br, pts, 8);
}

inline void paintLiveFace(Gdiplus::Graphics& g, PtF head, const CatPhysics& physics, const LivePalette& pal,
                         float yawRad, float pitchRad, float scruffStartle) {
    using namespace Gdiplus;
    std::string id = pal.id;
    float lie = clampF(physics.lieIntensity.value, 0.0f, 1.0f);
    float dizzy = clampF(maxF(physics.dizzyIntensity.value, physics.scruffDizzyIntensity.value), 0.0f, 1.0f);
    float anger = clampF(physics.angerIntensity.value, 0.0f, 1.0f);
    float pet = maxF(physics.petHeadIntensity, physics.petBodyIntensity);
    float music = clampF(physics.musicIntensity, 0.0f, 1.0f);
    float yawn = clampF(physics.yawnAmount, 0.0f, 1.0f);
    float open = 1.0f - clampF(physics.effectiveEyeClosure(), 0.0f, 1.0f);
    bool password = physics.passwordFieldFocused;
    bool sleeping = (physics.sleepiness >= 0.85f || lie > 0.76f) && scruffStartle < 0.1f && dizzy < 0.25f;
    bool happy = (pet > 0.25f) && !password && dizzy < 0.28f && anger < 0.25f && scruffStartle < 0.1f;
    bool fierce = (anger > 0.25f) && dizzy < 0.28f && !password && !sleeping && !happy && yawn < 0.05f && scruffStartle < 0.25f;
    float musicCycle = std::fmod(std::fabs(physics.musicPhase), 146.5f);
    bool musicChorus = (music > 0.55f) && (musicCycle >= 0.8f && musicCycle <= 19.5f);
    bool starry = (physics.huntIntensity.value > 0.78f || musicChorus) && !fierce && dizzy < 0.28f && !password && !sleeping && !happy && yawn < 0.05f && scruffStartle < 0.25f;
    bool isBlue = (id == "bubu-blue"), isGuitar = (id == "acoustic-guitar"), isBass = (id == "bass-bro");
    bool isShrimp = (id == "golden-shrimp"), isApple = (id == "green-apple"), isBanana = (id == "banana-bro");
    bool isWatermelon = (id == "watermelon-bro");

    // Shared face anchor from `shared/MojoGeometry.hpp`
    const mojo_geo::FaceAnchor fa = mojo_geo::faceAnchorFor(id);
    float fOffX = (float)fa.faceX, fOffY = (float)fa.faceY, fScale = (float)fa.faceScale;

    PtF fp = projectHead3D(fOffX, fOffY, 24.0f, yawRad * 0.72f, pitchRad * 0.78f);
    GraphicsState st = g.Save();
    g.TranslateTransform(head.x + fp.x, head.y + fp.y);
    g.RotateTransform(physics.headTilt.value * 57.2957795f * 0.45f + ((isShrimp || isBanana) ? 4.01f : 0.0f));
    g.ScaleTransform(fScale * maxF(0.35f, std::cos(yawRad)), fScale * maxF(0.55f, std::cos(pitchRad)));

    const Color INK(255, 30, 26, 24); // #1E1A18 verbatim macOS liveMojoInk
    float mouthY = 16.5f;

    // ---- Cheeks (verbatim macOS) ----
    if (isApple) {
        // Bold round golden-mustard embroidered cheek circles (STAYREAL Green Apple Images #8-#10)
        for (int side = -1; side <= 1; side += 2) {
            float rx = side * 29.0f - 5.6f, ry = 4.5f, bw = 11.2f, bh = 11.6f;
            SolidBrush b1(Color(245, 238, 158, 18)); g.FillEllipse(&b1, rx, ry, bw, bh);
            SolidBrush b2(Color(122, 255, 208, 74)); g.FillEllipse(&b2, rx + 1.6f, ry + 1.6f, bw - 4.4f, bh - 4.8f);
            Pen rim(Color(184, 189, 114, 6), 1.0f); g.DrawEllipse(&rim, rx, ry, bw, bh);
        }
    } else if (!isWatermelon && !isBanana && !isBass && !isGuitar) {
        float bw = password ? 13.0f : 10.0f, bh = password ? 7.2f : 5.6f;
        SolidBrush cb(rgbHex(pal.cheek, password ? 0.90f : pal.cheekAlpha));
        g.FillEllipse(&cb, -22.5f - bw * 0.5f, 9.8f - bh * 0.5f, bw, bh);
        g.FillEllipse(&cb,  22.5f - bw * 0.5f, 9.8f - bh * 0.5f, bw, bh);
        if (happy || starry) {
            SolidBrush hi(Color(90, 255, 255, 255));
            g.FillEllipse(&hi, -26.5f, 7.5f, 8.0f, 4.6f);
            g.FillEllipse(&hi,  18.5f, 7.5f, 8.0f, 4.6f);
        }
    }

    // ---- EYES (verbatim macOS tall glossy gradient eyes!) ----
    float gazeX = clampF(physics.eyeGaze.point().x, -1.0f, 1.0f) * 2.4f;
    float gazeY = clampF(physics.eyeGaze.point().y, -1.0f, 1.0f) * 3.2f;
    float hunt = clampF(maxF(physics.huntIntensity.value, scruffStartle * 0.94f), 0.0f, 1.0f);
    float grow = hunt * 0.20f + scruffStartle * 0.12f;
    float eyeSep  = (float)fa.eyeSep;
    float whiteRX = (float)fa.whiteRX + grow * 2.0f;
    float whiteRY = (float)fa.whiteRY + grow * 2.0f;
    float irisRX  = (float)fa.irisRX  + grow * 2.2f;
    float irisRY  = (float)fa.irisRY  + grow * 2.8f;
    bool calmWinkRight = isBass && !starry && !fierce && scruffStartle < 0.25f && dizzy < 0.28f && !happy && !sleeping && !password && open > 0.25f;

    auto drawSingleEye = [&](int side) {
        float ex = side * eyeSep, ey = -3.0f;
        if (dizzy > 0.28f && !password) {
            SolidBrush wb(Color(255, 255, 255, 255));
            Pen wRim(Color(90, 30, 26, 24), 0.7f);
            g.FillEllipse(&wb, ex - 9.4f, ey - 9.4f, 18.8f, 18.8f);
            g.DrawEllipse(&wRim, ex - 9.4f, ey - 9.4f, 18.8f, 18.8f);
            Pen sp(INK, 2.0f); sp.SetLineCap(LineCapRound, LineCapRound, DashCapRound);
            GraphicsPath spiral;
            float dir = (side < 0) ? 1.0f : -1.0f;
            float px0 = ex + std::cos(physics.dizzyPhase * dir), py0 = ey + std::sin(physics.dizzyPhase * dir);
            for (int k = 1; k <= 30; ++k) {
                float u = (float)k / 30.0f;
                float a = u * 12.5663706f + physics.dizzyPhase * dir;
                float r = 1.0f + u * 6.6f;
                float nx = ex + std::cos(a) * r, ny = ey + std::sin(a) * r;
                spiral.AddLine(px0, py0, nx, ny);
                px0 = nx; py0 = ny;
            }
            g.DrawPath(&sp, &spiral);
            return;
        }
        if (happy) {
            Pen hp(INK, 3.4f); hp.SetLineCap(LineCapRound, LineCapRound, DashCapRound);
            GraphicsPath arc;
            addQuad(arc, { ex - 7.5f, ey + 3.0f }, { ex, ey - 6.5f }, { ex + 7.5f, ey + 3.0f });
            g.DrawPath(&hp, &arc);
            return;
        }
        if (open <= 0.25f || password || sleeping) {
            Pen sp(INK, 3.0f); sp.SetLineCap(LineCapRound, LineCapRound, DashCapRound);
            GraphicsPath arc;
            addQuad(arc, { ex - 7.0f, -4.0f }, { ex, 3.5f }, { ex + 7.0f, -4.0f });
            g.DrawPath(&sp, &arc);
            return;
        }
        if (calmWinkRight && side > 0) {
            Pen wp(INK, 3.4f); wp.SetLineCap(LineCapRound, LineCapRound, DashCapRound);
            float wx = ex + 0.5f, wy = -1.5f;
            GraphicsPath a1; addQuad(a1, { wx - 8.6f, wy + 1.6f }, { wx + 1.8f, wy - 5.4f }, { wx + 9.6f, wy + 6.2f });
            GraphicsPath a2; addQuad(a2, { wx - 8.2f, wy - 3.4f }, { wx + 1.4f, wy - 10.8f }, { wx + 9.0f, wy - 0.4f });
            g.DrawPath(&wp, &a1); g.DrawPath(&wp, &a2);
            return;
        }

        // White sclera with soft downward drop shadow
        RectF eyeR(ex - whiteRX, ey - whiteRY, whiteRX * 2.0f, whiteRY * 2.0f);
        {
            SolidBrush sh(Color(48, 0, 0, 0));
            g.FillEllipse(&sh, eyeR.X, eyeR.Y + 0.9f, eyeR.Width, eyeR.Height);
            SolidBrush wbr(Color(255, 255, 255, 255));
            g.FillEllipse(&wbr, eyeR);
        }

        // Clipped glossy vertical-gradient iris + soft radial catchlight + optional eyelids
        {
            GraphicsPath eyeClip; eyeClip.AddEllipse(eyeR);
            GraphicsState es = g.Save();
            g.SetClip(&eyeClip, CombineModeIntersect);

            float icx = ex + gazeX, icy = ey + gazeY - (isWatermelon && !starry ? 1.2f : 0.0f);
            RectF irisR(icx - irisRX, icy - irisRY, irisRX * 2.0f, irisRY * 2.0f);
            uint32_t iTop = starry ? 0x1D8DF2 : pal.iris[0];
            uint32_t iBot = starry ? 0x0857B8 : pal.iris[1];
            {
                GraphicsPath ip; ip.AddEllipse(irisR);
                GraphicsState is = g.Save();
                g.SetClip(&ip, CombineModeIntersect);
                LinearGradientBrush ig(PointF(icx, irisR.Y), PointF(icx, irisR.Y + irisR.Height), rgbHex(iTop), rgbHex(iBot));
                g.FillRectangle(&ig, irisR.X - 1.0f, irisR.Y - 1.0f, irisR.Width + 2.0f, irisR.Height + 2.0f);
                g.Restore(is);
                Pen iRim(rgbHex(iBot, 0.55f), 0.6f);
                g.DrawEllipse(&iRim, irisR);
            }

            if (starry) {
                float pulse = 1.0f + std::sin(physics.time * 6.5f + (side < 0 ? 0.0f : 0.6f)) * 0.08f;
                float srx = irisRX * pulse, sry = irisRY * 0.92f * pulse;
                PointF pts[8];
                for (int k = 0; k < 8; ++k) {
                    float a = k * 0.7853981634f - 1.5707963268f;
                    float mul = (k % 2 == 0) ? 1.0f : 0.40f;
                    pts[k] = PointF(icx + std::cos(a) * srx * mul, icy + std::sin(a) * sry * mul);
                }
                SolidBrush sb(rgbHex(0xF5D61E));
                Pen sp(rgbHex(0xC89400, 0.85f), 0.85f);
                g.FillPolygon(&sb, pts, 8);
                g.DrawPolygon(&sp, pts, 8);
            } else {
                // Soft radial white catchlight (verbatim macOS!)
                float hs = 3.0f + grow * 1.2f;
                float hcx = icx - irisRX * 0.38f, hcy = icy - irisRY * 0.42f;
                GraphicsPath hp; hp.AddEllipse(hcx - hs, hcy - hs, hs * 2.0f, hs * 2.0f);
                PathGradientBrush hb(&hp);
                hb.SetCenterPoint(PointF(hcx, hcy));
                hb.SetCenterColor(Color(255, 255, 255, 255));
                Color hEdge(0, 255, 255, 255); int cnt = 1;
                hb.SetSurroundColors(&hEdge, &cnt);
                g.FillPath(&hb, &hp);
            }

            if (isWatermelon && !starry && scruffStartle < 0.25f && anger < 0.20f) {
                float lidY = eyeR.Y + eyeR.Height * (0.44f + (1.0f - open) * 0.44f);
                float slope = (side < 0) ? -2.8f : 2.8f;
                PointF lPts[4] = {
                    PointF(eyeR.X - 2.0f, eyeR.Y - 2.0f),
                    PointF(eyeR.X + eyeR.Width + 2.0f, eyeR.Y - 2.0f),
                    PointF(eyeR.X + eyeR.Width + 2.0f, lidY + slope),
                    PointF(eyeR.X - 2.0f, lidY - slope)
                };
                SolidBrush lb(rgbHex(0xF68599));
                g.FillPolygon(&lb, lPts, 4);
                Pen lp1(rgbHex(0xD44862, 0.92f), 1.6f);
                g.DrawLine(&lp1, eyeR.X - 1.0f, lidY - slope, eyeR.X + eyeR.Width + 1.0f, lidY + slope);
                Pen lp2(rgbHex(0xFFD0D9, 0.65f), 1.2f);
                g.DrawLine(&lp2, eyeR.X + 1.5f, lidY - slope - 1.5f, eyeR.X + eyeR.Width - 1.5f, lidY + slope - 1.5f);
            } else if (open < 0.98f) {
                // Smooth plush blink eyelid closing down from top
                float lidH = eyeR.Height * (1.0f - open);
                SolidBrush eb(rgbHex(pal.top));
                g.FillRectangle(&eb, eyeR.X - 2.0f, eyeR.Y - 2.0f, eyeR.Width + 4.0f, lidH + 2.0f);
                Pen ep(INK, 1.8f);
                g.DrawLine(&ep, eyeR.X - 1.0f, eyeR.Y + lidH, eyeR.X + eyeR.Width + 1.0f, eyeR.Y + lidH);
            }
            g.Restore(es);
        }

        // Crisp subtle outer sclera rim
        if (isWatermelon && !starry && scruffStartle < 0.25f && anger < 0.20f) {
            Pen sr(rgbHex(0xDC556F, 0.85f), 1.2f);
            g.DrawEllipse(&sr, eyeR);
        } else {
            Pen sr(Color(41, 0, 0, 0), 0.7f);
            g.DrawEllipse(&sr, eyeR);
        }
    };

    drawSingleEye(-1);
    drawSingleEye( 1);

    // ---- Brows (Blue Bubu stubborn brows + angry hooded brows) ----
    bool hideStubborn = starry || happy || sleeping || yawn > 0.12f || scruffStartle > 0.25f;
    bool showStubborn = isBlue && !hideStubborn;
    float angryBrows = anger > 0.15f ? minF(1.0f, (anger - 0.15f) / 0.5f) : 0.0f;
    if (dizzy < 0.28f && !password && (showStubborn || angryBrows > 0.01f)) {
        float a = showStubborn ? 1.0f : angryBrows;
        float raise = (1.0f - a) * 3.0f;
        for (int side = -1; side <= 1; side += 2) {
            float ex = side * eyeSep, sign = (float)side;
            float calmLift = (showStubborn && angryBrows <= 0.20f) ? -2.2f : 0.0f;
            PtF outer = { ex + sign * 10.0f, -15.6f - angryBrows * 1.4f + raise + calmLift };
            PtF inner = { ex - sign * 7.8f,  -11.4f + angryBrows * 4.8f + raise * 1.2f + calmLift * 0.7f };
            PtF ctrl  = { ex + sign * 1.2f,  (outer.y + inner.y) * 0.5f };
            if (angryBrows > 0.20f) {
                GraphicsPath hood;
                hood.StartFigure();
                hood.AddLine(outer.x, outer.y - 10.0f, inner.x, inner.y - 12.0f);
                hood.AddLine(inner.x, inner.y - 12.0f, inner.x, inner.y);
                addQuad(hood, inner, ctrl, outer);
                hood.CloseFigure();
                SolidBrush hb(rgbHex(pal.top, a));
                g.FillPath(&hb, &hood);
            }
            Pen bp(Color((BYTE)(255 * a), 30, 26, 24), 3.3f + angryBrows * 0.9f);
            bp.SetLineCap(LineCapRound, LineCapRound, DashCapRound);
            GraphicsPath brow; addQuad(brow, outer, ctrl, inner);
            g.DrawPath(&bp, &brow);
        }
    }

    // ---- 💢 Anger mark (upper right) ----
    float angerShow = maxF(anger - 0.15f, 0.0f) / 0.85f;
    if (angerShow > 0.01f) {
        float pulse = 0.75f + 0.25f * std::sin(physics.time * 11.0f);
        GraphicsState as = g.Save();
        g.TranslateTransform(31.0f, -29.0f);
        g.ScaleTransform(angerShow, angerShow);
        GraphicsPath mark;
        for (int k = 0; k < 4; ++k) {
            float ang = k * 1.5707963f + 0.78539816f;
            float dx = std::cos(ang), dy = std::sin(ang);
            float nx = -dy, ny = dx;
            mark.StartFigure();
            addQuad(mark, { dx * 3.0f, dy * 3.0f }, { dx * 7.0f + nx * 2.4f, dy * 7.0f + ny * 2.4f }, { dx * 11.0f, dy * 11.0f });
        }
        Pen wp(Color(255, 255, 255, 255), 5.4f); wp.SetLineCap(LineCapRound, LineCapRound, DashCapRound);
        Pen rp(rgbHex(0xE81C2E, 0.55f + 0.45f * pulse), 2.6f); rp.SetLineCap(LineCapRound, LineCapRound, DashCapRound);
        g.DrawPath(&wp, &mark); g.DrawPath(&rp, &mark);
        g.Restore(as);
    }

    // ---- MOUTH (verbatim macOS) ----
    Pen mPen(INK, 4.2f);
    mPen.SetLineCap(LineCapRound, LineCapRound, DashCapRound);
    mPen.SetLineJoin(LineJoinRound);

    if (scruffStartle > 0.25f) {
        float r = 3.4f + scruffStartle * 1.6f;
        SolidBrush ob(INK); g.FillEllipse(&ob, -r, mouthY - r * 1.15f, r * 2.0f, r * 2.3f);
        SolidBrush tb(rgbHex(0xD9463F)); g.FillEllipse(&tb, -r * 0.5f, mouthY + r * 0.15f, r, r * 0.9f);
    } else if (fierce) {
        GraphicsState fs = g.Save();
        g.TranslateTransform(1.5f, mouthY + 1.5f);
        GraphicsPath teeth;
        teeth.StartFigure();
        addQuad(teeth, { -11.2f, 0.4f }, { -0.2f, -2.0f }, { 10.6f, -4.8f });
        addCubic(teeth, 10.6f, -4.8f, 13.8f, -4.2f, 14.4f, 3.8f, 11.0f, 5.4f);
        addQuad(teeth, { 11.0f, 5.4f }, { 0.2f, 7.4f }, { -10.8f, 4.8f });
        addCubic(teeth, -10.8f, 4.8f, -13.0f, 4.0f, -13.2f, 1.2f, -11.2f, 0.4f);
        teeth.CloseFigure();
        SolidBrush wb(Color(255, 255, 255, 255)); g.FillPath(&wb, &teeth);
        {
            GraphicsState ts = g.Save(); g.SetClip(&teeth, CombineModeIntersect);
            Pen mid(INK, 1.8f);
            GraphicsPath ml; addQuad(ml, { -12.5f, 2.6f }, { 0.8f, 1.8f }, { 13.5f, -0.4f });
            g.DrawPath(&mid, &ml);
            g.Restore(ts);
        }
        Pen tp(INK, 3.1f); tp.SetLineJoin(LineJoinRound); g.DrawPath(&tp, &teeth);
        g.Restore(fs);
    } else if (starry) {
        float beatOpen = 1.0f + (music > 0.38f ? std::sin(physics.musicPhase * 2.0f) * 0.07f : 0.0f);
        GraphicsState ss = g.Save();
        g.TranslateTransform(0.0f, mouthY + 4.8f);
        g.ScaleTransform(1.0f, beatOpen);
        GraphicsPath om;
        om.StartFigure();
        addQuad(om, { -13.2f, -5.8f }, { -1.0f, -4.0f }, { 11.2f, -6.4f });
        addCubic(om, 11.2f, -6.4f, 17.8f, 0.8f, 16.8f, 16.8f, 1.6f, 17.5f);
        addCubic(om, 1.6f, 17.5f, -10.8f, 18.2f, -12.2f, 5.0f, -13.2f, -5.8f);
        om.CloseFigure();
        SolidBrush ib(INK); g.FillPath(&ib, &om);
        {
            GraphicsState ms = g.Save(); g.SetClip(&om, CombineModeIntersect);
            GraphicsPath tg;
            tg.StartFigure();
            addCubic(tg, -10.5f, 19.0f, -11.5f, 4.5f, -5.5f, -0.5f, -1.4f, 3.6f);
            addCubic(tg, -1.4f, 3.6f, 3.5f, -3.2f, 16.0f, 0.0f, 15.0f, 17.0f);
            tg.CloseFigure();
            SolidBrush tgb(rgbHex(0xE47D94)); g.FillPath(&tgb, &tg);
            Pen tgp(INK, 1.5f); g.DrawPath(&tgp, &tg);
            g.Restore(ms);
        }
        Pen omp(INK, 3.0f); omp.SetLineCap(LineCapRound, LineCapRound, DashCapRound); omp.SetLineJoin(LineJoinRound);
        g.DrawPath(&omp, &om);
        GraphicsPath dim; addQuad(dim, { -16.8f, -9.2f }, { -15.6f, -6.2f }, { -12.6f, -5.6f });
        g.DrawPath(&omp, &dim);
        g.Restore(ss);
    } else if (yawn > 0.03f && !password && dizzy < 0.28f) {
        float rr = 4.0f + yawn * 6.0f, yy = mouthY + 0.5f + yawn * 1.0f;
        SolidBrush ob(INK); g.FillEllipse(&ob, -rr, yy - rr * 0.95f, rr * 2, rr * 1.9f);
        SolidBrush ib(rgbHex(0x7A1E2B)); g.FillEllipse(&ib, -rr * 0.74f, yy - rr * 0.70f, rr * 1.48f, rr * 1.40f);
        SolidBrush tb(rgbHex(0xE8606B)); g.FillEllipse(&tb, -rr * 0.45f, yy + rr * 0.10f, rr * 0.90f, rr * 0.62f);
    } else if (dizzy > 0.28f && !password) {
        Pen dp(INK, 3.0f); dp.SetLineCap(LineCapRound, LineCapRound, DashCapRound);
        GraphicsPath dm; addCubic(dm, -7.5f, mouthY, -4.0f, mouthY - 3.0f, 4.0f, mouthY + 3.5f, 7.5f, mouthY);
        g.DrawPath(&dp, &dm);
    } else if (isWatermelon) {
        Pen zp(INK, 4.5f); zp.SetLineCap(LineCapRound, LineCapRound, DashCapRound); zp.SetLineJoin(LineJoinRound);
        float my = mouthY - 0.5f;
        GraphicsPath zz;
        addQuad(zz, { -22.5f, my + 4.2f }, { -18.5f, my - 3.8f }, { -14.8f, my - 3.4f });
        addQuad(zz, { -14.8f, my - 3.4f }, { -11.0f, my + 4.6f }, { -7.2f, my + 4.0f });
        addQuad(zz, { -7.2f, my + 4.0f },  { -3.6f, my - 4.0f },  { 0.0f, my - 3.6f });
        addQuad(zz, { 0.0f, my - 3.6f },   { 3.6f, my + 4.6f },   { 7.2f, my + 4.0f });
        addQuad(zz, { 7.2f, my + 4.0f },   { 11.0f, my - 3.8f },  { 14.8f, my - 3.4f });
        addQuad(zz, { 14.8f, my - 3.4f },  { 18.5f, my + 4.4f },  { 22.5f, my + 4.2f });
        g.DrawPath(&zp, &zz);
    } else if (isBanana) {
        float bmy = mouthY - 2.5f;
        Pen bp(INK, 4.0f); bp.SetLineCap(LineCapRound, LineCapRound, DashCapRound);
        GraphicsPath sm;
        addCubic(sm, -18.0f, bmy - 8.0f, -16.5f, bmy + 4.8f, -4.5f, bmy + 7.2f, 4.5f, bmy + 5.8f);
        addQuad(sm, { 4.5f, bmy + 5.8f }, { 12.0f, bmy + 3.2f }, { 18.5f, bmy - 4.0f });
        g.DrawPath(&bp, &sm);
        GraphicsState sn = g.Save();
        g.TranslateTransform(-1.4f, bmy - 5.5f); g.RotateTransform(2.86f);
        GraphicsPath snot; addRoundedRect(snot, -2.4f, 0.0f, 4.8f, 21.0f, 2.4f);
        SolidBrush sb(rgbHex(0x28C4D4)); Pen sp(rgbHex(0x148A98, 0.88f), 1.1f);
        g.FillPath(&sb, &snot); g.DrawPath(&sp, &snot);
        SolidBrush hi(rgbHex(0x88ECF4, 0.55f)); g.FillRectangle(&hi, -0.9f, 2.2f, 1.4f, 15.5f);
        g.Restore(sn);
    } else if (isGuitar) {
        float gmy = mouthY - 2.0f - (happy ? 1.2f : 0.0f);
        Pen gp(INK, 4.2f); gp.SetLineCap(LineCapRound, LineCapRound, DashCapRound);
        GraphicsPath mu;
        addQuad(mu, { -14.8f, gmy - 0.6f }, { -11.2f, gmy + 2.6f }, { -6.2f, gmy + 1.4f });
        addQuad(mu, { -6.2f, gmy + 1.4f },  { -2.8f, gmy - 2.0f },  { 0.0f, gmy - 2.0f });
        addQuad(mu, { 0.0f, gmy - 2.0f },   { 2.8f, gmy - 2.0f },   { 6.2f, gmy + 1.4f });
        addQuad(mu, { 6.2f, gmy + 1.4f },   { 11.2f, gmy + 2.6f },  { 14.8f, gmy - 0.6f });
        g.DrawPath(&gp, &mu);
    } else if (isBass) {
        float smy = mouthY - 0.6f;
        GraphicsPath tooth;
        tooth.StartFigure();
        tooth.AddLine(-2.2f, smy - 0.8f, 13.5f, smy - 5.2f);
        addQuad(tooth, { 13.5f, smy - 5.2f }, { 15.2f, smy + 0.8f }, { 11.8f, smy + 5.6f });
        addQuad(tooth, { 11.8f, smy + 5.6f }, { 4.5f, smy + 3.6f }, { -2.2f, smy - 0.8f });
        tooth.CloseFigure();
        SolidBrush wb(Color(255, 255, 255, 255));
        Pen bp(INK, 3.3f); bp.SetLineCap(LineCapRound, LineCapRound, DashCapRound); bp.SetLineJoin(LineJoinRound);
        g.FillPath(&wb, &tooth); g.DrawPath(&bp, &tooth);
        g.DrawLine(&bp, -12.6f, smy + 1.8f, -1.8f, smy - 0.9f);
        g.DrawLine(&bp, -13.8f, smy + 2.8f, -10.8f, smy - 1.6f);
    } else if (isApple) {
        float amy = mouthY - 1.5f - (happy ? 1.4f : 0.0f);
        Pen ap(INK, 4.1f); ap.SetLineCap(LineCapRound, LineCapRound, DashCapRound);
        GraphicsPath vm;
        addQuad(vm, { -11.5f, amy - 1.0f }, { -5.2f, amy - 0.6f }, { 0.0f, amy + 4.4f });
        addQuad(vm, { 0.0f, amy + 4.4f },   { 5.2f, amy - 0.6f },  { 11.5f, amy - 1.0f });
        g.DrawPath(&ap, &vm);
    } else if (isShrimp) {
        float shmy = mouthY - 3.6f - (happy ? 1.2f : 0.0f);
        Pen sp(INK, 4.0f); sp.SetLineCap(LineCapRound, LineCapRound, DashCapRound);
        GraphicsPath um; addQuad(um, { -5.8f, shmy - 1.2f }, { 0.0f, shmy + 7.2f }, { 5.8f, shmy - 1.2f });
        g.DrawPath(&sp, &um);
    } else {
        // Verbatim macOS Bubu wide thick round `ω` (±13.5, 4.2px cubic curves!)
        float lift = (happy ? 1.5f : 0.0f) + (sleeping ? 0.5f : 0.0f);
        float spread = (anger > 0.15f) ? 0.80f : 1.0f;
        GraphicsPath om;
        addCubic(om, -13.5f * spread, mouthY - 2.5f - lift, -12.0f * spread, mouthY + 6.0f - lift, -4.0f * spread, mouthY + 6.6f - lift, 0.0f, mouthY + 2.6f - lift);
        addCubic(om, 0.0f, mouthY + 2.6f - lift, 4.0f * spread, mouthY + 6.6f - lift, 12.0f * spread, mouthY + 6.0f - lift, 13.5f * spread, mouthY - 2.5f - lift);
        g.DrawPath(&mPen, &om);
    }
    g.Restore(st);
}

// MARK: - Articulated Plush Arms, Exact Body-Space Shoulders & Cover Eyes

inline void paintPlushArm(Gdiplus::Graphics& g, PtF p0, PtF p1, PtF p2, float w0, float w1,
                         const LivePalette& pal, bool outlineOnly, Gdiplus::Color rimCol, float outlineW) {
    using namespace Gdiplus;
    constexpr int steps = 12;
    mojo_geo::Pt2 rightE[steps + 1], leftE[steps + 1];
    GraphicsPath armPath;
    buildFromShared(armPath, [&](auto& s) {
        mojo_geo::tracePlushArm(s, { p0.x, p0.y }, { p1.x, p1.y }, { p2.x, p2.y }, w0, w1, rightE, leftE);
    });

    float pr = w1 * 0.62f;
    if (outlineOnly) {
        Pen rp(rimCol, outlineW); rp.SetLineJoin(LineJoinRound); rp.SetLineCap(LineCapRound, LineCapRound, DashCapRound);
        g.DrawPath(&rp, &armPath);
        g.DrawEllipse(&rp, p2.x - pr, p2.y - pr, pr * 2, pr * 2);
        return;
    }
    RectF bb; armPath.GetBounds(&bb);
    {
        GraphicsState sh = g.Save();
        g.TranslateTransform(0.0f, 2.0f);
        SolidBrush sb(Color(24, 0, 0, 0)); g.FillPath(&sb, &armPath);
        g.Restore(sh);
    }
    {
        GraphicsState st = g.Save();
        g.SetClip(&armPath, CombineModeIntersect);
        LinearGradientBrush ag(PointF(bb.X, bb.Y), PointF(bb.X + bb.Width, bb.Y + bb.Height), rgbHex(pal.armTop), rgbHex(pal.armBottom));
        Color ac[3] = { rgbHex(pal.armTop), rgbHex(pal.armMid), rgbHex(pal.armBottom) };
        REAL ap[3] = { 0.0f, 0.58f, 1.0f };
        ag.SetInterpolationColors(ac, ap, 3);
        g.FillRectangle(&ag, bb.X - 2, bb.Y - 2, bb.Width + 4, bb.Height + 4);
        fillPlushGrain(g, bb, p0.x - (bb.X + bb.Width * 0.5f), p0.y - (bb.Y + bb.Height * 0.5f), 1.0f, 1.0f, pal.armMid);
        Pen crPen(rgbHex(pal.armBottom, 0.34f), 1.5f);
        crPen.SetLineCap(LineCapRound, LineCapRound, DashCapRound);
        int i0 = (int)(steps * 0.40f);
        for (int i = i0; i < steps; ++i) {
            g.DrawLine(&crPen, (float)rightE[i].x, (float)rightE[i].y, (float)rightE[i + 1].x, (float)rightE[i + 1].y);
        }
        g.Restore(st);
    }
    // Round paw ball (or tangerine-coral mini claw for Golden Shrimp!)
    if (std::strcmp(pal.id, "golden-shrimp") == 0) {
        float cr = pr * 1.06f;
        GraphicsPath cp; cp.AddEllipse(p2.x - cr, p2.y - cr, cr * 2, cr * 2);
        PathGradientBrush cb(&cp);
        cb.SetCenterPoint(PointF(p2.x - cr * 0.24f, p2.y - cr * 0.28f));
        Color cc[3] = { rgbHex(0xD83A14), rgbHex(0xF66424), rgbHex(0xFF8A38) };
        REAL cpos[3] = { 0.0f, 0.52f, 1.0f };
        cb.SetInterpolationColors(cc, cpos, 3);
        g.FillPath(&cb, &cp);
        Pen crRim(rgbHex(0xD83A14, 0.58f), 1.0f); g.DrawEllipse(&crRim, p2.x - cr, p2.y - cr, cr * 2, cr * 2);
        Pen notch(rgbHex(0x9E1E0A, 0.70f), 1.15f); notch.SetLineCap(LineCapRound, LineCapRound, DashCapRound);
        g.DrawLine(&notch, p2.x, p2.y + cr * 0.28f, p2.x, p2.y + cr * 0.85f);
        return;
    }
    GraphicsPath paw; paw.AddEllipse(p2.x - pr, p2.y - pr, pr * 2, pr * 2);
    {
        GraphicsState ps = g.Save();
        g.SetClip(&paw, CombineModeIntersect);
        SolidBrush pbBase(rgbHex(pal.armBottom));
        g.FillRectangle(&pbBase, p2.x - pr - 2.0f, p2.y - pr - 2.0f, pr * 2.0f + 4.0f, pr * 2.0f + 4.0f);
        GraphicsPath dome; dome.AddEllipse(p2.x - pr * 1.2f, p2.y - pr * 1.2f, pr * 2.4f, pr * 2.4f);
        PathGradientBrush pb(&dome);
        pb.SetCenterPoint(PointF(p2.x - pr * 0.28f, p2.y - pr * 0.36f));
        Color pc[4] = { rgbHex(pal.armBottom), rgbHex(pal.armMid), rgbHex(pal.armTop), rgbHex(pal.armTop) };
        REAL ppos[4] = { 0.0f, 0.32f, 0.75f, 1.0f };
        pb.SetInterpolationColors(pc, ppos, 4);
        g.FillPath(&pb, &dome);
        fillPlushGrain(g, RectF(p2.x - pr, p2.y - pr, pr * 2.0f, pr * 2.0f), 0.0f, 0.0f, 1.0f, 1.0f, pal.armMid);
        g.Restore(ps);
    }
    Pen prRim(rgbHex(pal.armBottom, 0.42f), 1.0f);
    g.DrawEllipse(&prRim, p2.x - pr * 0.94f, p2.y - pr * 0.94f, pr * 1.88f, pr * 1.88f);
    Pen toeP(rgbHex(pal.armBottom, 0.55f), 0.95f);
    toeP.SetLineCap(LineCapRound, LineCapRound, DashCapRound);
    for (int side = -1; side <= 1; side += 2) {
        g.DrawLine(&toeP, p2.x + side * pr * 0.32f, p2.y + pr * 0.40f, p2.x + side * pr * 0.32f, p2.y + pr * 0.76f);
    }
}

struct BodyShoulders { PtF ls, rs; float idleX, w0, w1, flare; };

inline BodyShoulders bodyShouldersFor(float seatX, float seatY, PtF head, const CatPhysics& physics, const std::string& id) {
    float lieS = smoothstepF(0.0f, 1.0f, clampF(physics.lieIntensity.value, 0.0f, 1.0f));
    float squash = physics.bodySquash.value;
    float sy = squash * (1.0f - lieS * kurorig::LieSquash);
    float sx = (1.0f + (1.0f - squash) * kurorig::SquashWiden) * (1.0f + lieS * 0.08f);
    float breath = std::sin(physics.time * 2.1f) * 1.6f * (1.0f - lieS);
    BodyMetrics m = bodyMetricsFor(id);
    float w = (float)m.baseW * (1.0f + lieS * 0.09f) / maxF(0.5f, sx);
    float ballH = (float)m.baseH - lieS * 22.0f;
    float topY = ((head.y - seatY) - ((float)m.topDrop - lieS * 10.5f) + breath * 0.5f) / maxF(0.3f, sy);
    float botY = topY + ballH / maxF(0.3f, sy), h = botY - topY;
    const mojo_geo::ShoulderSpec sh = mojo_geo::shoulderSpecFor(id);
    float c = std::cos(physics.bodyTilt.value), s = std::sin(physics.bodyTilt.value);
    auto toW = [&](float lx, float ly) -> PtF {
        float px = lx * sx, py = ly * sy;
        return { seatX + px * c - py * s, seatY + px * s + py * c };
    };
    return { toW(w * (float)sh.lFracX, topY + h * (float)sh.lFracY),
             toW(w * (float)sh.rFracX, topY + h * (float)sh.rFracY),
             (float)sh.idleBotX, (float)sh.w0, (float)sh.w1, (float)sh.flare };
}

inline void paintBodySilhouette(Gdiplus::Graphics& g, float seatX, float seatY, PtF head,
                               const CatPhysics& physics, const LivePalette& pal,
                               bool outlineOnly, Gdiplus::Color rimCol) {
    using namespace Gdiplus;
    std::string id = pal.id;
    float lieS = smoothstepF(0.0f, 1.0f, clampF(physics.lieIntensity.value, 0.0f, 1.0f));
    float squash = physics.bodySquash.value;
    float sy = squash * (1.0f - lieS * kurorig::LieSquash);
    float sx = (1.0f + (1.0f - squash) * kurorig::SquashWiden) * (1.0f + lieS * 0.08f);
    float breath = std::sin(physics.time * 2.1f) * 1.6f * (1.0f - lieS);
    BodyMetrics m = bodyMetricsFor(id);
    float w = (float)m.baseW * (1.0f + lieS * 0.09f) / maxF(0.5f, sx);
    float ballH = (float)m.baseH - lieS * 22.0f;
    float topY = ((head.y - seatY) - ((float)m.topDrop - lieS * 10.5f) + breath * 0.5f) / maxF(0.3f, sy);
    float botY = topY + ballH / maxF(0.3f, sy);
    float yawRad = physics.headYaw.value * kurorig::YawPerUnit;
    float pitchRad = physics.headPitch.value * kurorig::PitchPerUnit;
    PtF sp = projectHead3D(0, 0, 32.0f, yawRad * 0.72f, pitchRad * 0.78f);
    float sOx = sp.x / maxF(0.5f, sx), sOy = sp.y / maxF(0.5f, sy);
    float sSX = maxF(0.70f, std::cos(yawRad * 0.65f)), sSY = maxF(0.78f, std::cos(pitchRad * 0.55f));
    float rimW = 6.2f / maxF(0.6f, minF(sx, sy));
    bool attachBefore = mojo_geo::attachesBeforeFill(id);
    bool attachAfter = mojo_geo::attachesAfterFill(id);

    GraphicsPath bodyPath; buildBodyPathById(bodyPath, id, topY, botY, w, lieS);
    GraphicsState st = g.Save();
    g.TranslateTransform(seatX, seatY);
    g.RotateTransform(physics.bodyTilt.value * 57.2957795f);
    g.ScaleTransform(sx, sy);

    if (outlineOnly) {
        if (attachBefore || attachAfter) {
            paintBodyAttachments(g, id, topY, botY, w, lieS, physics, pal, sOx, true, rimCol, rimW, false);
        }
        Pen rp(rimCol, rimW); rp.SetLineJoin(LineJoinRound);
        g.DrawPath(&rp, &bodyPath);
    } else {
        if (attachBefore) paintBodyAttachments(g, id, topY, botY, w, lieS, physics, pal, sOx, false, rimCol, rimW, false);
        if (id == "watermelon-bro") {
            paintWatermelonInterior(g, topY, botY, w, lieS, pal, sOx, sOy, sSX, sSY);
        } else if (id == "acoustic-guitar") {
            paintAcousticGuitarInterior(g, topY, botY, w, lieS, pal, sOx, sOy, sSX, sSY);
        } else {
            fillVelvetPath(g, bodyPath, pal.top, pal.mid, pal.bottom, pal.mid, sOx, sOy, sSX, sSY, false);
            GraphicsState cs = g.Save();
            g.SetClip(&bodyPath, CombineModeIntersect);
            paintCharacterBodyDetails(g, id, topY, botY, w, lieS, pal, sOx, sOy);
            g.Restore(cs);
        }
        if (attachAfter) paintBodyAttachments(g, id, topY, botY, w, lieS, physics, pal, sOx, false, rimCol, rimW, false);
    }
    g.Restore(st);
}

// MARK: - Scruff-Lift Exact Geometry (0px crown/neck/tail drift across all 8 dolls!)

inline void paintScruffBody(Gdiplus::Graphics& g, PtF head, const CatPhysics& physics, const LivePalette& pal,
                           bool outlineOnly, Gdiplus::Color rimCol) {
    using namespace Gdiplus;
    std::string id = pal.id;
    const mojo_geo::ScruffMetrics sm = mojo_geo::scruffMetricsFor(id);
    float topY = (float)sm.topY, botY = (float)sm.botY, w = (float)sm.w;
    float rimW = 6.2f;
    bool attachBefore = mojo_geo::attachesBeforeFill(id);
    bool attachAfter = mojo_geo::attachesAfterFill(id);

    GraphicsPath bodyPath; buildBodyPathById(bodyPath, id, topY, botY, w, 0.0f);
    GraphicsState st = g.Save();
    g.TranslateTransform(head.x, head.y);
    g.RotateTransform(physics.headTilt.value * 57.2957795f * 0.35f);

    if (outlineOnly) {
        if (attachBefore || attachAfter) paintBodyAttachments(g, id, topY, botY, w, 0.0f, physics, pal, 0.0f, true, rimCol, rimW, true);
        Pen rp(rimCol, rimW); rp.SetLineJoin(LineJoinRound);
        g.DrawPath(&rp, &bodyPath);
    } else {
        if (attachBefore) paintBodyAttachments(g, id, topY, botY, w, 0.0f, physics, pal, 0.0f, false, rimCol, rimW, true);
        if (id == "watermelon-bro") {
            paintWatermelonInterior(g, topY, botY, w, 0.0f, pal, 0, 0, 1, 1);
        } else if (id == "acoustic-guitar") {
            paintAcousticGuitarInterior(g, topY, botY, w, 0.0f, pal, 0, 0, 1, 1);
        } else {
            fillVelvetPath(g, bodyPath, pal.top, pal.mid, pal.bottom, pal.mid, 0, 0, 1, 1, false);
            GraphicsState cs = g.Save();
            g.SetClip(&bodyPath, CombineModeIntersect);
            paintCharacterBodyDetails(g, id, topY, botY, w, 0.0f, pal, 0, 0);
            g.Restore(cs);
        }
        if (attachAfter) paintBodyAttachments(g, id, topY, botY, w, 0.0f, physics, pal, 0.0f, false, rimCol, rimW, true);
    }
    g.Restore(st);
}

// MARK: - Effects: Bright Pet Sparkles, Dizzy Orbiting Stars, Sleep Zzz, Password Cover-Eyes

inline void paintPetSparkles(Gdiplus::Graphics& g, const CatPhysics& physics) {
    using namespace Gdiplus;
    for (const auto& sp : physics.sparkles) {
        if (sp.isSleepZ) continue;
        float life = clampF(sp.age / maxF(0.01f, sp.lifetime), 0.0f, 1.0f);
        float a = std::sin(life * 3.14159265f);
        if (a <= 0.02f) continue;
        float r = 5.6f * (1.15f + 0.35f * a);
        GraphicsState st = g.Save();
        g.TranslateTransform(sp.position.x, sp.position.y);
        g.RotateTransform((life - 0.5f) * 46.0f);
        // Warm golden halo
        GraphicsPath halo; halo.AddEllipse(-r * 1.6f, -r * 1.6f, r * 3.2f, r * 3.2f);
        PathGradientBrush hb(&halo);
        hb.SetCenterColor(Color((BYTE)(115 * a), 255, 214, 46));
        Color he(0, 255, 214, 46); int cnt = 1; hb.SetSurroundColors(&he, &cnt);
        g.FillPath(&hb, &halo);
        paintStar4(g, 0, 0, r + 2.0f, Color((BYTE)(255 * a), 255, 255, 255));
        paintStar4(g, 0, 0, r + 0.7f, Color((BYTE)(255 * a), 217, 119, 6));
        paintStar4(g, 0, 0, r - 0.4f, Color((BYTE)(255 * a), 255, 214, 46));
        g.Restore(st);
    }
}

inline void paintDizzyHaloStars(Gdiplus::Graphics& g, float wx, float wy, const CatPhysics& physics, float dizzy, float dizzyFall) {
    using namespace Gdiplus;
    if (dizzy < 0.12f) return;
    float da = minF(1.0f, (dizzy - 0.10f) / 0.22f);
    float lift = 42.0f + dizzyFall * 10.0f;
    GraphicsState st = g.Save();
    g.TranslateTransform(wx, wy - lift);
    Pen ring(Color((BYTE)(108 * da), 255, 214, 46), 1.6f);
    ring.SetDashStyle(DashStyleDash);
    g.DrawEllipse(&ring, -27.0f, -8.0f, 54.0f, 16.0f);
    for (int i = 0; i < 3; ++i) {
        float a = physics.dizzyPhase * 0.85f + i * 2.0943951f;
        float sx = std::cos(a) * 27.0f, sy = std::sin(a) * 8.0f;
        float depth = 0.78f + 0.28f * ((std::sin(a) + 1.0f) * 0.5f);
        float sz = 6.2f * depth;
        float al = da * (0.7f + 0.3f * depth);
        paintStar4(g, sx, sy, sz + 1.8f, Color((BYTE)(255 * al), 255, 255, 255), a * 1.2f);
        paintStar4(g, sx, sy, sz,        Color((BYTE)(255 * al), 255, 212, 38),  a * 1.2f);
    }
    g.Restore(st);
}

inline void paintSleepZzz(Gdiplus::Graphics& g, PtF head, const CatPhysics& physics) {
    using namespace Gdiplus;
    float s = maxF(physics.sleepiness, physics.lieIntensity.value);
    if (s < 0.65f || physics.scruffDrag.value > 0.1f) return;
    float alpha = clampF((s - 0.65f) / 0.30f, 0.0f, 1.0f);
    FontFamily fam(L"Segoe UI");
    for (int i = 0; i < 3; ++i) {
        float phase = std::fmod(physics.time * 0.45f + i * 0.33f, 1.0f);
        float a = alpha * std::sin(phase * 3.14159265f);
        if (a <= 0.04f) continue;
        float x = head.x + 38.0f + phase * 20.0f + std::sin(phase * 6.0f) * 4.0f;
        float y = head.y - 26.0f - phase * 42.0f;
        float fsz = 10.0f + phase * 6.0f;
        Font font(&fam, fsz, FontStyleBold, UnitPixel);
        SolidBrush sh(Color((BYTE)(220 * a), 255, 255, 255));
        SolidBrush br(Color((BYTE)(235 * a), 56, 130, 246));
        g.DrawString(L"Z", 1, &font, PointF(x + 1.0f, y + 1.0f), &sh);
        g.DrawString(L"Z", 1, &font, PointF(x, y), &br);
    }
}

inline float& coverEyesSmoothState() { static float v = 0.0f; return v; }
inline float& coverEyesLastTState() { static float v = -1.0f; return v; }

inline void coverEyeGoals(const std::string& id, PtF& lOut, PtF& rOut) {
    const mojo_geo::CoverEyeGoals cg = mojo_geo::coverEyeGoalsFor(id);
    lOut = { (float)cg.lx, (float)cg.ly };
    rOut = { (float)cg.rx, (float)cg.ry };
}

}  // namespace mojo_render

// MARK: - CatRenderer members (compat + main drawMojoScene entry point)

inline Gdiplus::Bitmap* CatRenderer::getMojoAtlasBitmap(const SkinSpec& skin) { return mojo_render::bitmapFor(skin); }
inline void CatRenderer::purgeMojoAtlasCache() { mojo_render::purge(); }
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

inline Gdiplus::Rect CatRenderer::mojoOpaqueBounds(Gdiplus::Bitmap* atlas, mojo_atlas::SpriteId id) {
    const mojo_atlas::Rect& r = mojo_atlas::kRects[id];
    const auto* all = mojo_render::boundsFor(atlas);
    if (!all) return Gdiplus::Rect(0, 0, r.w, r.h);
    const mojo_render::Bounds& b = (*all)[id];
    if (b.maxX < 0) return Gdiplus::Rect(0, 0, r.w, r.h);
    return Gdiplus::Rect(b.minX, b.minY, b.maxX - b.minX + 1, b.maxY - b.minY + 1);
}

inline void CatRenderer::drawMojoStar(Gdiplus::Graphics& g, float cx, float cy, float size, Gdiplus::Color color, float rot) {
    mojo_render::paintStar4(g, cx, cy, size, color, rot);
}

inline void CatRenderer::drawMojoNote(Gdiplus::Graphics& g, float x, float y, float size, Gdiplus::Color color, float rot) {
    using namespace Gdiplus;
    GraphicsState st = g.Save();
    g.TranslateTransform(x, y);
    g.RotateTransform(rot * RadToDeg);
    SolidBrush fill(color);
    Pen pen(color, mojo_render::maxF(1.5f, size * 0.16f));
    pen.SetLineCap(LineCapRound, LineCapRound, DashCapRound);
    g.FillEllipse(&fill, RectF(-size * 0.42f, size * 0.12f, size * 0.62f, size * 0.44f));
    g.DrawLine(&pen, PointF(size * 0.16f, size * 0.34f), PointF(size * 0.16f, -size * 0.62f));
    PointF flag[4] = {
        PointF(size * 0.16f, -size * 0.62f), PointF(size * 0.44f, -size * 0.52f),
        PointF(size * 0.56f, -size * 0.34f), PointF(size * 0.52f, -size * 0.10f)
    };
    g.DrawBeziers(&pen, flag, 4);
    g.Restore(st);
}

inline void CatRenderer::drawMojoSoftGlow(Gdiplus::Graphics& g, float cx, float cy, float radius, Gdiplus::Color color) {
    using namespace Gdiplus;
    float r = mojo_render::maxF(1.0f, radius);
    GraphicsPath halo; halo.AddEllipse(RectF(cx - r, cy - r, r * 2.0f, r * 2.0f));
    PathGradientBrush brush(&halo);
    brush.SetCenterPoint(PointF(cx, cy));
    Color center((BYTE)148, color.GetR(), color.GetG(), color.GetB());
    Color edge(0, color.GetR(), color.GetG(), color.GetB());
    int count = 1;
    brush.SetCenterColor(center);
    brush.SetSurroundColors(&edge, &count);
    brush.SetWrapMode(WrapModeClamp);
    g.FillPath(&brush, &halo);
}

inline Gdiplus::Color CatRenderer::mojoLightstickColor(const SkinSpec& skin, const mojo_atlas::CharacterInfo& info,
                                                       const CatPhysics& physics, float /*huePhase*/) {
    using namespace Gdiplus;
    Color base = skin.mojoLightstickColor.set
        ? col(skin.mojoLightstickColor)
        : Color(255, info.lightstick_rgb[0], info.lightstick_rgb[1], info.lightstick_rgb[2]);
    float strong = mojo_render::clampF((physics.musicIntensity - 0.55f) / 0.45f, 0.0f, 1.0f);
    if (strong <= 0.01f) return base;
    float wave = (std::sin(physics.musicPhase * 0.5f) + 1.0f) * 0.5f;
    Color shimmer = mojo_render::blendRgbHex(0x1EB8FF, 0x7CE0FF, wave);
    return blendColor(base, shimmer, strong * 0.55f);
}

// Legacy anchor compat symbol (kept for scripts/check-mojo.sh cross-port contract).
inline void mojoTopAccNudge(const char* id, float& dx, float& dy) {
    dx = 0.0f; dy = 0.0f;
    if (!std::strcmp(id, "banana-bro")) { dx = 60.0f; dy = 20.0f; }
    else if (!std::strcmp(id, "bass-bro")) { dx = 0.0f; dy = 22.0f; }
}

inline void CatRenderer::drawMojoScene(Gdiplus::Graphics& g, const CatPhysics& physics, const SkinSpec& skin,
                                       const KeyboardSkinSpec& kbSkin, const CatSettings& settings) {
    using namespace Gdiplus;
    using namespace mojo_render;

    // Gamma-correct compositing for plush radial gradients, fleece wool nap & crisp anti-aliased outlines!
    CompositingQuality prevCQ = g.GetCompositingQuality();
    g.SetCompositingQuality(CompositingQualityHighQuality);
    struct CQGuard { Graphics& gr; CompositingQuality q; ~CQGuard() { gr.SetCompositingQuality(q); } } cqGuard{ g, prevCQ };

    const LivePalette pal = paletteFor(skin.mojoId);
    const std::string id = pal.id;
    const kuro_outline::RGB outRgb = kuro_outline::parseOrDefault(settings.outlineColor);
    const Color rimCol(248, outRgb.r, outRgb.g, outRgb.b);
    const bool drawRim = settings.whiteOutline;
    const float rimW = 6.2f;

    float t = physics.time;
    float scruff = clampF(physics.scruffDrag.value, 0.0f, 1.0f);
    float lie = clampF(physics.lieIntensity.value, 0.0f, 1.0f);
    float lieS = lie * lie * (3.0f - 2.0f * lie);
    float dizzy = clampF(physics.dizzyIntensity.value, 0.0f, 1.0f);
    float dizzyFallRaw = clampF((dizzy - 0.38f) / 0.58f, 0.0f, 1.0f);
    float dizzyFall = dizzyFallRaw * dizzyFallRaw * (3.0f - 2.0f * dizzyFallRaw);
    float preWobble = clampF((dizzy - 0.08f) / 0.30f, 0.0f, 1.0f) * (1.0f - dizzyFall);
    float fallAngleRad = -dizzyFall * 1.44f + std::sin(t * 9.5f) * 0.16f * preWobble;
    float fallShiftX = dizzyFall * 46.0f;
    float fallShiftY = dizzyFall * 16.0f;
    float anger = clampF(physics.angerIntensity.value, 0.0f, 1.0f);
    float angerShakeX = (anger > 0.12f && dizzy < 0.2f) ? std::sin(t * 46.0f) * 2.4f * anger : 0.0f;

    // Smooth password cover-eyes state
    float covTarget = (physics.passwordFieldFocused && scruff < 0.1f && dizzy < 0.2f) ? 1.0f : 0.0f;
    float& covVal = coverEyesSmoothState();
    float& covT = coverEyesLastTState();
    if (covT >= 0.0f && t > covT && t - covT < 0.5f) {
        covVal += (covTarget - covVal) * minF(1.0f, (t - covT) * 10.0f);
    } else {
        covVal = covTarget;
    }
    covT = t;
    float coverP = clampF(covVal, 0.0f, 1.0f);

    // Helper: draw approved straight Mayday concert lightstick sprite from embedded bubu-orange atlas!
    auto drawLiveLightstick = [&](PtF center) {
        float m = clampF(physics.musicIntensity, 0.0f, 1.0f);
        float pop = m * m * (3.0f - 2.0f * m);
        if (pop < 0.01f) return;
        SkinSpec stickSkin = SkinSpec::builtInMojo("bubu-orange");
        Bitmap* stickAtlas = getMojoAtlasBitmap(stickSkin);
        if (!stickAtlas) return;
        const mojo_atlas::CharacterInfo& info = mojo_atlas::findCharacter("bubu-orange");
        const mojo_atlas::Rect& sr = mojo_atlas::kRects[mojo_atlas::lightstick];
        float phase = physics.musicPhase;
        float beat = 0.5f + 0.5f * std::sin(phase * 2.0f);
        Color glowCol = mojoLightstickColor(skin, info, physics, phase * 0.5f);
        float handX = center.x + 68.0f, handY = center.y + 46.0f;
        float sway = 0.24f + std::sin(phase * 1.15f) * 0.32f * pop;
        float targetH = 94.0f;
        float k = targetH / maxF(1.0f, (float)sr.h);
        float stickH = (float)sr.h * k, stickW = (float)sr.w * k;
        float breathe = 1.0f + m * 0.18f * beat;

        GraphicsState ls = g.Save();
        g.TranslateTransform(handX, handY);
        g.RotateTransform(sway * RadToDeg);
        drawMojoSoftGlow(g, 0.0f, -stickH * 0.69f, maxF(30.0f, stickW * 2.1f) * breathe, glowCol);
        drawMojoSprite(g, stickAtlas, mojo_atlas::lightstickGlow, 0, 0, 0.5f, 1.0f, k, 0.0f, false, pop * (0.72f + 0.22f * beat));
        drawMojoSprite(g, stickAtlas, mojo_atlas::lightstick, 0, 0, 0.5f, 1.0f, k, 0.0f, false, pop);
        drawMojoStar(g, 0.0f, -stickH * 0.88f, 5.5f * breathe, Color((BYTE)(120 * pop * beat), 255, 255, 255), t * 1.6f);
        for (int i = 0; i < 4; ++i) {
            float a = phase * 0.9f + i * 1.5707963f;
            float rise = std::fmod(t * 22.0f + i * 12.0f, 42.0f);
            float nx = std::sin(a) * 18.0f + (i % 2 == 0 ? 10.0f : -10.0f);
            float ny = -stickH * 0.82f - rise;
            float fade = std::sin((rise / 42.0f) * 3.14159265f);
            if (i % 2 == 0) drawMojoNote(g, nx, ny, 9.5f, Color((BYTE)(242 * pop * fade), glowCol.GetR(), glowCol.GetG(), glowCol.GetB()), std::sin(a) * 0.3f);
            else drawMojoStar(g, nx, ny, 4.2f, Color((BYTE)(224 * pop * fade), 255, 255, 255), a);
        }
        g.Restore(ls);
    };

    // ---- Scruff-Lifted Pose ----
    if (scruff > 0.04f) {
        float deskAlpha = 1.0f - smoothstepF(0.0f, 0.55f, scruff);
        if (deskAlpha > 0.02f) {
            drawWithRectLayerAlpha(g, 0.0f, 0.0f, 360.0f, 320.0f, deskAlpha, [&](Graphics& lg) {
                GraphicsState ds = lg.Save();
                lg.TranslateTransform(0.0f, scruff * 26.0f);
                if (physics.isTabletActive) drawTablet(lg, physics, settings.keyboardTheme, settings.eyeTheme);
                else drawMouse(lg, physics, kbSkin);
                drawKeyboard(lg, physics, kbSkin, settings.eyeTheme, settings.showKeyLegends, settings.showsKeyboardMarquee(), settings.flipHorizontal);
                lg.Restore(ds);
            });
        }
        float swing = clampF(physics.scruffSwing.value, -0.55f, 0.55f);
        float tallDrop = (id == "acoustic-guitar" || id == "bass-bro") ? 18.0f : 0.0f;
        PtF head = { CatPhysics::SeatAnchor.x + physics.bodyShiftX.value, 122.0f - scruff * 10.0f + tallDrop };
        float yawRad = physics.headYaw.value * kurorig::YawPerUnit * 0.5f;
        float pitchRad = physics.headPitch.value * kurorig::PitchPerUnit * 0.5f;
        bool isSh = (id == "golden-shrimp");
        float scW0 = isSh ? 9.6f : 15.0f, scW1 = isSh ? 8.0f : 12.5f;
        float shW = (float)mojo_geo::scruffMetricsFor(id).shW;
        float sway = std::sin(t * 4.5f) * 6.0f + swing * 18.0f;
        PtF ls = { head.x - shW, head.y + 18.0f }, rs = { head.x + shW, head.y + 18.0f };
        PtF lt = { head.x - (shW + 5.0f) + sway, head.y + 62.0f }, rt = { head.x + (shW + 5.0f) + sway, head.y + 62.0f };
        PtF lm = { (ls.x + lt.x) * 0.5f - 3.0f, (ls.y + lt.y) * 0.5f };
        PtF rm = { (rs.x + rt.x) * 0.5f + 3.0f, (rs.y + rt.y) * 0.5f };

        GraphicsState sc = g.Save();
        g.TranslateTransform(head.x, head.y - 42.0f);
        g.RotateTransform(swing * 0.32f * RadToDeg);
        g.TranslateTransform(-head.x, -(head.y - 42.0f));
        if (drawRim) {
            paintBubuLeaves(g, head, physics, pal, true, rimCol, rimW, yawRad, pitchRad);
            paintScruffBody(g, head, physics, pal, true, rimCol);
            paintPlushArm(g, ls, lm, lt, scW0, scW1, pal, true, rimCol, rimW);
            paintPlushArm(g, rs, rm, rt, scW0, scW1, pal, true, rimCol, rimW);
        }
        paintBubuLeaves(g, head, physics, pal, false, rimCol, rimW, yawRad, pitchRad);
        paintScruffBody(g, head, physics, pal, false, rimCol);
        paintPlushArm(g, ls, lm, lt, scW0, scW1, pal, false, rimCol, rimW);
        paintPlushArm(g, rs, rm, rt, scW0, scW1, pal, false, rimCol, rimW);
        paintLiveFace(g, head, physics, pal, yawRad, pitchRad, scruff);
        drawLiveLightstick(head);
        g.Restore(sc);
        paintPetSparkles(g, physics);
        return;
    }

    // ---- Seated / Typing / Gamepad / Sleep / Dizzy Scene ----
    float breath = std::sin(t * 2.1f) * 1.6f;
    float seatX = CatPhysics::SeatAnchor.x + physics.bodyShiftX.value + angerShakeX;
    float seatY = CatPhysics::SeatAnchor.y + lieS * 10.0f;
    PtF head = {
        seatX + physics.bodyTilt.value * 32.0f + physics.headYaw.value * kurorig::HeadShiftPerYaw - lieS * 3.0f,
        178.0f + physics.headOffsetY.value + physics.headPitch.value * 4.8f + breath * 1.1f + lieS * 28.0f
    };
    float yawRad = physics.headYaw.value * kurorig::YawPerUnit;
    float pitchRad = physics.headPitch.value * kurorig::PitchPerUnit;
    const bool holdingGamepad = skin.supportsGamepad() && physics.holdsGamepad();

    // 1. Native 3D Desktop Peripherals (exact same mechanical keyboard / mouse / tablet as macOS!)
    if (!holdingGamepad) {
        if (physics.isTabletActive) {
            drawTablet(g, physics, settings.keyboardTheme, settings.eyeTheme);
            if (!physics.leftPawOnMouse || dizzy > 0.35f || lie > 0.45f) {
                drawParkedStylus(g, settings.keyboardTheme, settings.eyeTheme);
            }
        } else {
            drawMouse(g, physics, kbSkin);
        }
        drawKeyboard(g, physics, kbSkin, settings.eyeTheme, settings.showKeyLegends, settings.showsKeyboardMarquee(), settings.flipHorizontal);
    }

    // 2. Plush Doll Body + Welded Attachments + Arms + Face + Lightstick
    GraphicsState bodySt = g.Save();
    if (std::fabs(fallAngleRad) > 0.001f || std::fabs(fallShiftX) > 0.1f || std::fabs(fallShiftY) > 0.1f) {
        g.TranslateTransform(seatX + fallShiftX, seatY + fallShiftY);
        g.RotateTransform(fallAngleRad * RadToDeg);
        g.TranslateTransform(-seatX, -seatY);
    }

    auto drawSeatedArms = [&](bool outlineOnly) {
        if (lieS > 0.76f || dizzy >= 0.48f) return;
        if (outlineOnly && dizzy > 0.40f) return;
        BodyShoulders bs = bodyShouldersFor(seatX, seatY, head, physics, id);
        Pt lP = physics.leftPaw.point(), rP = physics.rightPaw.point();
        bool lAct = physics.leftPawTyping || physics.leftPawOnMouse || holdingGamepad ||
                    std::hypot(lP.x - CatPhysics::LeftPawRest.x, lP.y - CatPhysics::LeftPawRest.y) > 5.0f;
        bool rAct = physics.rightPawTyping || holdingGamepad ||
                    std::hypot(rP.x - CatPhysics::RightPawRest.x, rP.y - CatPhysics::RightPawRest.y) > 5.0f;
        float idleBotY = maxF(maxF(bs.ls.y, bs.rs.y) + 12.0f, seatY + 1.0f + lieS * 6.0f);
        PtF lTip = holdingGamepad ? PtF{ seatX - 41.0f, 236.0f } : (lAct ? PtF{ lP.x, lP.y } : PtF{ seatX - bs.idleX, idleBotY });
        PtF rTip = holdingGamepad ? PtF{ seatX + 41.0f, 236.0f } : (rAct ? PtF{ rP.x, rP.y } : PtF{ seatX + bs.idleX, idleBotY });
        PtF lMid = { (bs.ls.x + lTip.x) * 0.5f - bs.flare, (bs.ls.y + lTip.y) * 0.5f - (lAct ? 7.0f : 0.0f) };
        PtF rMid = { (bs.rs.x + rTip.x) * 0.5f + bs.flare, (bs.rs.y + rTip.y) * 0.5f - (rAct ? 7.0f : 0.0f) };
        paintPlushArm(g, bs.ls, lMid, lTip, bs.w0, bs.w1, pal, outlineOnly, rimCol, rimW);
        paintPlushArm(g, bs.rs, rMid, rTip, bs.w0, bs.w1, pal, outlineOnly, rimCol, rimW);
    };

    // Pass 1: Unified sticker outline
    if (drawRim) {
        paintBubuLeaves(g, head, physics, pal, true, rimCol, rimW, yawRad, pitchRad);
        paintBodySilhouette(g, seatX, seatY, head, physics, pal, true, rimCol);
        if (coverP < 0.02f) drawSeatedArms(true);
    }
    // Pass 2: Coral-fleece fills
    paintBubuLeaves(g, head, physics, pal, false, rimCol, rimW, yawRad, pitchRad);
    paintBodySilhouette(g, seatX, seatY, head, physics, pal, false, rimCol);
    if (coverP < 0.02f) {
        drawSeatedArms(false);
        if (holdingGamepad) {
            drawGamepad(g, seatX, physics, drawRim);
            drawGamepadBadges(g, seatX, physics, settings.flipHorizontal, kuro_ux::keyBadgeScaleFactor(settings.keyBadgeScalePct));
        }
    }
    paintLiveFace(g, head, physics, pal, yawRad, pitchRad, 0.0f);
    if (coverP >= 0.02f) {
        float s = coverP * coverP * (3.0f - 2.0f * coverP);
        BodyShoulders bs = bodyShouldersFor(seatX, seatY, head, physics, id);
        PtF lRest = { seatX - bs.idleX, seatY + 1.0f }, rRest = { seatX + bs.idleX, seatY + 1.0f };
        PtF lg, rg; coverEyeGoals(id, lg, rg);
        PtF lEye = { head.x + lg.x, head.y + lg.y }, rEye = { head.x + rg.x, head.y + rg.y };
        PtF lTip = { lRest.x + (lEye.x - lRest.x) * s, lRest.y + (lEye.y - lRest.y) * s };
        PtF rTip = { rRest.x + (rEye.x - rRest.x) * s, rRest.y + (rEye.y - rRest.y) * s };
        PtF lMid = { (bs.ls.x + lTip.x) * 0.5f - 10.0f * s, (bs.ls.y + lTip.y) * 0.5f + 3.0f };
        PtF rMid = { (bs.rs.x + rTip.x) * 0.5f + 10.0f * s, (bs.rs.y + rTip.y) * 0.5f + 3.0f };
        float cw0 = (id == "golden-shrimp") ? 10.2f : 16.5f, cw1 = (id == "golden-shrimp") ? 9.6f : 16.5f;
        paintPlushArm(g, bs.ls, lMid, lTip, cw0, cw1, pal, false, rimCol, rimW);
        paintPlushArm(g, bs.rs, rMid, rTip, cw0, cw1, pal, false, rimCol, rimW);
    }
    drawLiveLightstick(head);
    paintSleepZzz(g, head, physics);
    g.Restore(bodySt);

    // World-space orbiting dizzy halo stars + bright golden pet sparkles
    if (dizzy > 0.12f) {
        float relX = head.x - seatX, relY = head.y - seatY;
        float wHeadX = seatX + fallShiftX + relX * std::cos(fallAngleRad) - relY * std::sin(fallAngleRad);
        float wHeadY = seatY + fallShiftY + relX * std::sin(fallAngleRad) + relY * std::cos(fallAngleRad);
        paintDizzyHaloStars(g, wHeadX, wHeadY, physics, dizzy, dizzyFall);
    }
    paintPetSparkles(g, physics);
}
