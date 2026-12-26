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

struct LivePalette {
    const char* id;
    uint32_t top, mid, bottom;
    uint32_t cheek;
    uint32_t leaf[3];
    uint32_t stem[3];
    uint32_t armTop, armMid, armBottom;
    uint32_t stick;
};

inline LivePalette paletteFor(const std::string& id) {
    if (id == "bubu-blue") {
        return { "bubu-blue", 0x5A8BFF, 0x3562DE, 0x1E3EA8, 0x628CF8,
                 { 0x3A4F8A, 0x243462, 0x131D3D }, { 0x3A4F8A, 0x243462, 0x131D3D },
                 0x5686FC, 0x325CD4, 0x1B3898, 0x38BDF8 };
    }
    if (id == "acoustic-guitar") {
        return { "acoustic-guitar", 0xFFC846, 0xF5A41C, 0xC67208, 0xFF9444,
                 { 0x7B4E31, 0x5A351F, 0x3B2011 }, { 0x7B4E31, 0x5A351F, 0x3B2011 },
                 0xF8BA38, 0xE89618, 0xB86808, 0x1EB8FF };
    }
    if (id == "bass-bro") {
        return { "bass-bro", 0xEC2B56, 0xC8143B, 0x8E0A26, 0xFF6488,
                 { 0x2E2E36, 0x1C1C22, 0x0E0E12 }, { 0x2E2E36, 0x1C1C22, 0x0E0E12 },
                 0xEA2852, 0xC21238, 0x8A0824, 0x1EB8FF };
    }
    if (id == "golden-shrimp") {
        return { "golden-shrimp", 0xFFE66B, 0xFCC424, 0xDC8A08, 0xFF9444,
                 { 0xFF6648, 0xF23C2C, 0xBD1D18 }, { 0xFF6648, 0xF23C2C, 0xBD1D18 },
                 0xFFE25C, 0xF8BE22, 0xD28208, 0x1EB8FF };
    }
    if (id == "green-apple") {
        return { "green-apple", 0x99F03A, 0x70D21E, 0x459A0A, 0xF5A623,
                 { 0x26A856, 0x198240, 0x0E5728 }, { 0x8E6947, 0x725236, 0x4E3520 },
                 0x94EB38, 0x6CCF1C, 0x42960A, 0x1EB8FF };
    }
    if (id == "banana-bro") {
        return { "banana-bro", 0xFFF060, 0xFFDA22, 0xDDA206, 0xFF9F42,
                 { 0x8A715A, 0x6E5641, 0x4F3C2C }, { 0x8A715A, 0x6E5641, 0x4F3C2C },
                 0xFFE84C, 0xFAD01E, 0xD49A06, 0x1EB8FF };
    }
    if (id == "watermelon-bro") {
        return { "watermelon-bro", 0xFF5A68, 0xEA3044, 0xB8182C, 0xFF8296,
                 { 0xA4E8B6, 0x68CE8A, 0x3BA662 }, { 0x38A852, 0x238238, 0x145B24 },
                 0x9EE4B2, 0x66CB86, 0x389E5E, 0x1EB8FF };
    }
    return { "bubu-orange", 0xFF9E3C, 0xF97416, 0xCC4B08, 0xFF6B4A,
             { 0x95EC38, 0x56C21A, 0x2F850C }, { 0x95EC38, 0x56C21A, 0x2F850C },
             0xFF9436, 0xF56F16, 0xBE4506, 0x1EB8FF };
}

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

inline Gdiplus::Bitmap* fleeceTileBitmap() {
    static Gdiplus::Bitmap* tile = nullptr;
    if (tile) return tile;
    constexpr int sz = 48;
    tile = new Gdiplus::Bitmap(sz, sz, PixelFormat32bppARGB);
    Gdiplus::Graphics g(tile);
    g.SetSmoothingMode(Gdiplus::SmoothingModeHighQuality);
    g.Clear(Gdiplus::Color(0, 0, 0, 0));
    uint32_t seed = 0x53544159u;
    auto rnd = [&]() -> float {
        seed = seed * 1664525u + 1013904223u;
        return (float)((seed >> 8) & 0xFFFFFFu) / 16777216.0f;
    };
    // Subtle translucent wool micro-speckles (blends naturally over any fleece hue!)
    for (int i = 0; i < 420; ++i) {
        float x = rnd() * sz, y = rnd() * sz;
        float r = 0.45f + rnd() * 0.85f;
        bool bright = rnd() > 0.46f;
        BYTE v = bright ? 255 : 22;
        BYTE a = bright ? (BYTE)(14 + rnd() * 14) : (BYTE)(10 + rnd() * 12);
        Gdiplus::SolidBrush br(Gdiplus::Color(a, v, v, v));
        for (int ox = -sz; ox <= sz; ox += sz) {
            for (int oy = -sz; oy <= sz; oy += sz) {
                float px = x + ox, py = y + oy;
                if (px + r >= -1 && px - r <= sz + 1 && py + r >= -1 && py - r <= sz + 1) {
                    g.FillEllipse(&br, px - r, py - r, r * 2.0f, r * 2.0f);
                }
            }
        }
    }
    // Soft multi-directional coral-fleece wool fiber tufts
    for (int i = 0; i < 110; ++i) {
        float x0 = rnd() * sz, y0 = rnd() * sz;
        float ang = rnd() * 6.2831853f;
        float len = 2.4f + rnd() * 3.8f;
        float dx = std::cos(ang) * len, dy = std::sin(ang) * len;
        bool bright = rnd() > 0.48f;
        BYTE v = bright ? 255 : 28;
        BYTE a = bright ? 24 : 18;
        Gdiplus::Pen pen(Gdiplus::Color(a, v, v, v), 0.9f + rnd() * 0.5f);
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
    return tile;
}

inline void purge() {
    for (auto& kv : atlasCache()) delete kv.second;
    atlasCache().clear();
    boundsCache().clear();
}

// MARK: - 3D Projection & Path Helpers

struct PtF { float x, y; };

inline PtF projectHead3D(float x, float y, float z, float yawRad, float pitchRad) {
    float cy = std::cos(yawRad), sy = std::sin(yawRad);
    float x1 = x * cy + z * sy;
    float z1 = -x * sy + z * cy;
    float cp = std::cos(pitchRad), sp = std::sin(pitchRad);
    float y2 = y * cp - z1 * sp;
    float z2 = y * sp + z1 * cp;
    float k = 320.0f / maxF(180.0f, 320.0f - z2);
    return { x1 * k, y2 * k };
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

inline void buildSmoothClosed(Gdiplus::GraphicsPath& p, const std::vector<PtF>& pts) {
    size_t n = pts.size();
    if (n < 3) return;
    PtF prev = { (pts[n - 1].x + pts[0].x) * 0.5f, (pts[n - 1].y + pts[0].y) * 0.5f };
    p.StartFigure();
    for (size_t i = 0; i < n; ++i) {
        const PtF& next = pts[(i + 1) % n];
        PtF mid = { (pts[i].x + next.x) * 0.5f, (pts[i].y + next.y) * 0.5f };
        addQuad(p, prev, pts[i], mid);
        prev = mid;
    }
    p.CloseFigure();
}

// MARK: - 8 Approved Character Silhouettes (1:1 with macOS MojoRenderer.swift)

inline void buildBallPath(Gdiplus::GraphicsPath& p, float topY, float botY, float w, float lieS) {
    float h = botY - topY;
    float cy = topY + h * (0.50f + lieS * 0.04f);
    float hUp = cy - topY, hLo = botY - cy;
    float wUp = w * (0.99f - lieS * 0.03f), wLo = w;
    constexpr int n = 64;
    std::vector<PtF> pts; pts.reserve(n);
    for (int i = 0; i < n; ++i) {
        float th = (float)i / (float)n * 6.2831853f;
        float s = std::sin(th), c = std::cos(th);
        float rx = c >= 0 ? wUp : wLo, ry = c >= 0 ? hUp : hLo;
        float fuzz = 0.50f + 0.30f * std::sin(i * 2.7f + 0.4f) + 0.20f * std::cos(i * 5.3f);
        float bump = (i % 2 == 0) ? (0.16f + fuzz * 0.14f) : -(0.05f + fuzz * 0.04f);
        pts.push_back({ s * (rx + bump), cy - c * (ry + bump) });
    }
    buildSmoothClosed(p, pts);
}

inline void buildRealApplePath(Gdiplus::GraphicsPath& p, float topY, float botY, float w, float lieS) {
    float h = botY - topY;
    float dimpleY = topY + h * (0.034f - lieS * 0.012f);
    float cheekY = topY + h * (0.48f + lieS * 0.04f);
    p.StartFigure();
    addCubic(p, 0, dimpleY, w * 0.15f, dimpleY, w * 0.28f, topY, w * 0.44f, topY);
    addCubic(p, w * 0.44f, topY, w * 0.78f, topY, w * 1.02f, topY + h * 0.22f, w * 1.01f, cheekY);
    addCubic(p, w * 1.01f, cheekY, w * 1.00f, topY + h * 0.78f, w * 0.56f, botY + 1.0f, 0, botY);
    addCubic(p, 0, botY, -w * 0.56f, botY + 1.0f, -w * 1.00f, topY + h * 0.78f, -w * 1.01f, cheekY);
    addCubic(p, -w * 1.01f, cheekY, -w * 1.02f, topY + h * 0.22f, -w * 0.78f, topY, -w * 0.44f, topY);
    addCubic(p, -w * 0.44f, topY, -w * 0.28f, topY, -w * 0.15f, dimpleY, 0, dimpleY);
    p.CloseFigure();
}

inline void buildWatermelonPath(Gdiplus::GraphicsPath& p, float topY, float botY, float w, float lieS) {
    float h = botY - topY;
    float topMidY = topY + h * (0.04f + lieS * 0.05f);
    float cornerY = topMidY + h * 0.14f;
    float drop = botY - cornerY;
    p.StartFigure();
    addQuad(p, { -w * 0.90f, topMidY + 1.5f }, { 0, topMidY - 2.5f }, { w * 0.90f, topMidY + 1.5f });
    addCubic(p, w * 0.90f, topMidY + 1.5f, w * 0.99f, topMidY + 2.0f, w * 1.01f, cornerY - 4.0f, w, cornerY);
    addCubic(p, w, cornerY, w * 0.99f, cornerY + drop * 0.56f, w * 0.55f, botY, 0, botY);
    addCubic(p, 0, botY, -w * 0.55f, botY, -w * 0.99f, cornerY + drop * 0.56f, -w, cornerY);
    addCubic(p, -w, cornerY, -w * 1.01f, cornerY - 4.0f, -w * 0.99f, topMidY + 2.0f, -w * 0.90f, topMidY + 1.5f);
    p.CloseFigure();
}

inline void buildBananaPath(Gdiplus::GraphicsPath& p, float topY, float botY, float w, float lieS) {
    float h = botY - topY;
    PtF tipApex = { -w * 0.96f, topY + h * (0.54f + lieS * 0.07f) };
    PtF tipUpper = { -w * 0.78f, topY + h * (0.535f + lieS * 0.07f) };
    PtF innerMid = { w * 0.14f, topY + h * (0.48f + lieS * 0.06f) };
    PtF neckL = { w * 0.36f, topY + h * (0.08f + lieS * 0.08f) };
    PtF neckR = { w * 0.72f, topY + h * (0.08f + lieS * 0.08f) };
    PtF rightMid = { w * 0.74f, topY + h * (0.50f + lieS * 0.04f) };
    float slimBot = botY - h * 0.065f;
    PtF botMid = { -w * 0.04f, slimBot };
    PtF leftBelly = { -w * 0.74f, topY + h * (0.76f + lieS * 0.04f) };
    p.StartFigure();
    addCubic(p, tipApex.x, tipApex.y, -w * 0.92f, topY + h * (0.485f + lieS * 0.072f), -w * 0.85f, topY + h * (0.505f + lieS * 0.071f), tipUpper.x, tipUpper.y);
    addCubic(p, tipUpper.x, tipUpper.y, -w * 0.56f, topY + h * (0.625f + lieS * 0.062f), -w * 0.04f, topY + h * (0.60f + lieS * 0.06f), innerMid.x, innerMid.y);
    addCubic(p, innerMid.x, innerMid.y, w * 0.28f, topY + h * (0.37f + lieS * 0.06f), w * 0.36f, topY + h * (0.22f + lieS * 0.07f), neckL.x, neckL.y);
    addQuad(p, neckL, { w * 0.54f, topY + h * (0.05f + lieS * 0.08f) }, neckR);
    addCubic(p, neckR.x, neckR.y, w * 0.84f, topY + h * (0.24f + lieS * 0.06f), w * 0.84f, topY + h * (0.37f + lieS * 0.05f), rightMid.x, rightMid.y);
    addCubic(p, rightMid.x, rightMid.y, w * 0.62f, topY + h * 0.79f, w * 0.34f, slimBot + 1.0f, botMid.x, botMid.y);
    addCubic(p, botMid.x, botMid.y, -w * 0.36f, slimBot - 0.5f, -w * 0.58f, topY + h * (0.87f + lieS * 0.02f), leftBelly.x, leftBelly.y);
    addCubic(p, leftBelly.x, leftBelly.y, -w * 0.87f, topY + h * (0.68f + lieS * 0.05f), -w * 1.00f, topY + h * (0.60f + lieS * 0.065f), tipApex.x, tipApex.y);
    p.CloseFigure();
}

inline void buildAcousticGuitarPath(Gdiplus::GraphicsPath& p, float topY, float botY, float w, float lieS) {
    float h = botY - topY;
    float upperY = topY + h * (0.20f + lieS * 0.04f);
    float waistY = topY + h * 0.43f;
    float lowerY = topY + h * 0.74f;
    p.StartFigure();
    addCubic(p, 0, topY, w * 0.56f, topY, w * 0.84f, topY + h * 0.07f, w * 0.82f, upperY);
    addCubic(p, w * 0.82f, upperY, w * 0.80f, topY + h * 0.33f, w * 0.64f, topY + h * 0.38f, w * 0.66f, waistY);
    addCubic(p, w * 0.66f, waistY, w * 0.70f, topY + h * 0.50f, w * 1.02f, topY + h * 0.56f, w * 1.02f, lowerY);
    addCubic(p, w * 1.02f, lowerY, w * 1.01f, botY - h * 0.04f, w * 0.52f, botY + 1.0f, 0, botY);
    addCubic(p, 0, botY, -w * 0.52f, botY + 1.0f, -w * 1.01f, botY - h * 0.04f, -w * 1.02f, lowerY);
    addCubic(p, -w * 1.02f, lowerY, -w * 1.02f, topY + h * 0.56f, -w * 0.70f, topY + h * 0.50f, -w * 0.66f, waistY);
    addCubic(p, -w * 0.66f, waistY, -w * 0.64f, topY + h * 0.38f, -w * 0.80f, topY + h * 0.33f, -w * 0.82f, upperY);
    addCubic(p, -w * 0.82f, upperY, -w * 0.84f, topY + h * 0.07f, -w * 0.56f, topY, 0, topY);
    p.CloseFigure();
}

inline void buildBassBodyPath(Gdiplus::GraphicsPath& p, float topY, float botY, float w, float lieS) {
    float h = botY - topY;
    p.StartFigure();
    addCubic(p, -w * 0.42f, topY + h * (0.04f + lieS * 0.04f), -w * 0.24f, topY + h * (0.04f + lieS * 0.04f), -w * 0.20f, topY + h * 0.22f, -w * 0.14f, topY + h * 0.24f);
    addCubic(p, -w * 0.14f, topY + h * 0.24f, -w * 0.02f, topY + h * 0.26f, w * 0.16f, topY + h * 0.26f, w * 0.32f, topY + h * 0.24f);
    addCubic(p, w * 0.32f, topY + h * 0.24f, w * 0.48f, topY + h * 0.22f, w * 0.58f, topY + h * 0.12f, w * 0.76f, topY + h * (0.14f + lieS * 0.03f));
    addCubic(p, w * 0.76f, topY + h * (0.14f + lieS * 0.03f), w * 0.94f, topY + h * 0.16f, w * 0.96f, topY + h * 0.32f, w * 0.80f, topY + h * 0.42f);
    addCubic(p, w * 0.80f, topY + h * 0.42f, w * 0.70f, topY + h * 0.48f, w * 0.70f, topY + h * 0.54f, w * 0.80f, topY + h * 0.62f);
    addCubic(p, w * 0.80f, topY + h * 0.62f, w * 0.96f, topY + h * 0.74f, w * 0.86f, botY - h * 0.02f, w * 0.34f, botY);
    addCubic(p, w * 0.34f, botY, 0, botY + 1.0f, -w * 0.68f, botY + 2.0f, -w * 0.94f, topY + h * 0.84f);
    addCubic(p, -w * 0.94f, topY + h * 0.84f, -w * 1.12f, topY + h * 0.70f, -w * 1.00f, topY + h * 0.52f, -w * 0.78f, topY + h * 0.42f);
    addCubic(p, -w * 0.78f, topY + h * 0.42f, -w * 0.68f, topY + h * 0.34f, -w * 0.80f, topY + h * 0.22f, -w * 0.74f, topY + h * (0.12f + lieS * 0.04f));
    addCubic(p, -w * 0.74f, topY + h * (0.12f + lieS * 0.04f), -w * 0.68f, topY + h * (0.03f + lieS * 0.04f), -w * 0.56f, topY + h * (0.03f + lieS * 0.04f), -w * 0.42f, topY + h * (0.04f + lieS * 0.04f));
    p.CloseFigure();
}

inline void buildGoldenShrimpPath(Gdiplus::GraphicsPath& p, float topY, float botY, float w, float lieS) {
    float h = botY - topY;
    float eqY = topY + h * (0.52f + lieS * 0.03f), drop = botY - eqY;
    p.StartFigure();
    addCubic(p, -w * 0.42f, topY, -w * 0.06f, topY + h * 0.01f, w * 0.09f, topY + h * 0.14f, w * 0.05f, topY + h * 0.30f);
    addCubic(p, w * 0.05f, topY + h * 0.30f, w * 0.03f, topY + h * 0.42f, -w * 0.01f, topY + h * 0.49f, 0, topY + h * 0.56f);
    addCubic(p, 0, topY + h * 0.56f, w * 0.04f, topY + h * 0.67f, w * 0.25f, topY + h * 0.66f, w * 0.32f, topY + h * 0.54f);
    addCubic(p, w * 0.32f, topY + h * 0.54f, w * 0.38f, topY + h * 0.46f, w * 0.38f, topY + h * 0.37f, w * 0.36f, topY + h * 0.30f);
    addCubic(p, w * 0.36f, topY + h * 0.30f, w * 0.45f, topY + h * 0.26f, w * 0.55f, topY + h * 0.24f, w * 0.64f, topY + h * 0.24f);
    addCubic(p, w * 0.64f, topY + h * 0.24f, w * 0.77f, topY + h * 0.30f, w * 0.88f, eqY - drop * 0.32f, w * 0.88f, eqY);
    addCubic(p, w * 0.88f, eqY, w * 0.88f, eqY + drop * 0.58f, w * 0.46f, botY, -w * 0.04f, botY);
    addCubic(p, -w * 0.04f, botY, -w * 0.56f, botY, -w * 0.97f, eqY + drop * 0.56f, -w * 0.97f, topY + h * (0.49f + lieS * 0.03f));
    addCubic(p, -w * 0.97f, topY + h * (0.49f + lieS * 0.03f), -w * 0.97f, topY + h * 0.20f, -w * 0.76f, topY - h * 0.01f, -w * 0.42f, topY);
    p.CloseFigure();
}

inline void buildBodyPathById(Gdiplus::GraphicsPath& p, const std::string& id, float topY, float botY, float w, float lieS) {
    if (id == "green-apple") buildRealApplePath(p, topY, botY, w, lieS);
    else if (id == "watermelon-bro") buildWatermelonPath(p, topY, botY, w, lieS);
    else if (id == "banana-bro") buildBananaPath(p, topY, botY, w, lieS);
    else if (id == "acoustic-guitar") buildAcousticGuitarPath(p, topY, botY, w, lieS);
    else if (id == "bass-bro") buildBassBodyPath(p, topY, botY, w, lieS);
    else if (id == "golden-shrimp") buildGoldenShrimpPath(p, topY, botY, w, lieS);
    else buildBallPath(p, topY, botY, w, lieS);
}

inline void buildLeaf3Wave(Gdiplus::GraphicsPath& p, float len, float hw, int variant) {
    float l1 = (variant == 0 ? 0.50f : (variant == 2 ? 0.64f : 0.58f)) * hw;
    float l2 = (variant == 0 ? 0.92f : (variant == 2 ? 1.08f : 1.00f)) * hw;
    float l3 = (variant == 0 ? 0.80f : (variant == 2 ? 0.98f : 0.88f)) * hw;
    float r1 = (variant == 0 ? 0.58f : (variant == 2 ? 0.52f : 0.56f)) * hw;
    float r2 = (variant == 0 ? 1.04f : (variant == 2 ? 0.94f : 0.98f)) * hw;
    float r3 = (variant == 0 ? 0.92f : (variant == 2 ? 0.84f : 0.88f)) * hw;
    float crown = (variant == 0 ? 0.58f : (variant == 2 ? 0.72f : 0.64f)) * hw;
    float tipTilt = (variant == 0 ? -0.10f : (variant == 2 ? 0.14f : 0.05f)) * hw;
    float stemHalf = maxF(3.0f, hw * 0.25f);
    p.StartFigure();
    addCubic(p, -stemHalf, 2.0f, -l1 * 0.78f, -len * 0.14f, -l2 * 0.94f, -len * 0.28f, -l2 * 0.92f, -len * 0.44f);
    addCubic(p, -l2 * 0.92f, -len * 0.44f, -l2 * 1.12f, -len * 0.58f, -l3 * 1.10f, -len * 0.76f, -l3 * 0.86f, -len * 0.88f);
    addCubic(p, -l3 * 0.86f, -len * 0.88f, -crown * 0.92f, -len * 1.02f, -crown * 0.34f + tipTilt, -len * 1.03f, tipTilt, -len);
    addCubic(p, tipTilt, -len, crown * 0.38f + tipTilt, -len * 1.03f, crown * 0.95f, -len * 1.01f, r3 * 0.88f, -len * 0.87f);
    addCubic(p, r3 * 0.88f, -len * 0.87f, r3 * 1.12f, -len * 0.75f, r2 * 1.10f, -len * 0.57f, r2 * 0.92f, -len * 0.43f);
    addCubic(p, r2 * 0.92f, -len * 0.43f, r2 * 0.94f, -len * 0.27f, r1 * 0.82f, -len * 0.13f, stemHalf, 2.0f);
    p.CloseFigure();
}

inline void buildOvalLeaf(Gdiplus::GraphicsPath& p, float len, float hw) {
    float stemHalf = maxF(3.2f, hw * 0.22f);
    p.StartFigure();
    addCubic(p, -stemHalf, 2.0f, -hw * 0.86f, -len * 0.14f, -hw * 1.08f, -len * 0.48f, -hw * 0.78f, -len * 0.78f);
    addCubic(p, -hw * 0.78f, -len * 0.78f, -hw * 0.50f, -len * 0.98f, -hw * 0.20f, -len * 1.02f, 0, -len);
    addCubic(p, 0, -len, hw * 0.20f, -len * 1.02f, hw * 0.50f, -len * 0.98f, hw * 0.78f, -len * 0.78f);
    addCubic(p, hw * 0.78f, -len * 0.78f, hw * 1.08f, -len * 0.48f, hw * 0.86f, -len * 0.14f, stemHalf, 2.0f);
    p.CloseFigure();
}

// MARK: - Coral-Fleece Shading Primitives (3D velvet cushion + wool grain)

inline void fillPlushGrain(Gdiplus::Graphics& g, const Gdiplus::RectF& bb, float offX, float offY, float sx, float sy) {
    Gdiplus::Bitmap* tile = fleeceTileBitmap();
    if (!tile) return;
    Gdiplus::TextureBrush tb(tile, Gdiplus::WrapModeTile);
    Gdiplus::Matrix m;
    float cx = bb.X + bb.Width * 0.5f + offX;
    float cy = bb.Y + bb.Height * 0.5f + offY;
    m.Translate(cx, cy);
    m.Scale(maxF(0.55f, sx), maxF(0.55f, sy));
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
        SolidBrush sh(Color(42, 0, 0, 0));
        g.FillPath(&sh, &path);
        g.Restore(ss);
    }

    GraphicsState st = g.Save();
    g.SetClip(&path, CombineModeIntersect);

    // Base fleece fill
    SolidBrush baseBr(rgbHex(cBot));
    g.FillRectangle(&baseBr, bb.X - 4.0f, bb.Y - 4.0f, bb.Width + 8.0f, bb.Height + 8.0f);

    // Soft spherical cotton-stuffed radial gradient (off-center sunlit dome)
    float cx = bb.X + bb.Width * 0.5f, cy = bb.Y + bb.Height * 0.5f;
    float r = maxF(bb.Width, bb.Height) * 0.72f;
    GraphicsPath sphere;
    sphere.AddEllipse(cx - r, cy - r, r * 2.0f, r * 2.0f);
    PathGradientBrush pgb(&sphere);
    pgb.SetCenterPoint(PointF(cx - bb.Width * 0.14f + surfX * 0.35f, cy - bb.Height * 0.18f + surfY * 0.25f));
    Color cols[3] = { rgbHex(cBot), rgbHex(cMid), rgbHex(cTop) };
    REAL pos[3] = { 0.0f, 0.42f, 1.0f };
    pgb.SetInterpolationColors(cols, pos, 3);
    g.FillPath(&pgb, &sphere);

    // Subtle sunlit upper puff highlight
    float pr = bb.Width * 0.44f;
    GraphicsPath puff;
    float px = cx - bb.Width * 0.10f + surfX * 0.22f;
    float py = cy - bb.Height * 0.18f + surfY * 0.16f;
    puff.AddEllipse(px - pr, py - pr * 0.85f, pr * 2.0f, pr * 1.7f);
    PathGradientBrush puffBr(&puff);
    puffBr.SetCenterPoint(PointF(px, py));
    puffBr.SetCenterColor(Color(44, 255, 255, 255));
    Color pEdge(0, 255, 255, 255);
    int cnt = 1;
    puffBr.SetSurroundColors(&pEdge, &cnt);
    g.FillPath(&puffBr, &puff);

    // 3D-locked wool fleece nap
    fillPlushGrain(g, bb, surfX, surfY, surfSX, surfSY);
    g.Restore(st);

    // Soft feathered rim
    Pen rimPen(rgbHex(cEdge, 0.38f), 1.4f);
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
    fillPlushGrain(g, bb, 0.0f, 0.0f, 0.85f, 0.85f);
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
    SolidBrush wall(rgbHex(leafCols[2]));
    g.FillRectangle(&wall, bb);
    // Raised inner cotton cushion core
    {
        GraphicsState cs = g.Save();
        g.TranslateTransform(-1.6f, -1.8f);
        g.ScaleTransform(0.86f, 0.90f);
        SolidBrush core(rgbHex(leafCols[1]));
        g.FillPath(&core, &path);
        g.Restore(cs);
    }
    // Sunlit cotton cushion dome
    {
        float rx = hw * 1.05f, ry = len * 0.46f;
        float cx = -hw * 0.22f, cy = -len * 0.60f;
        GraphicsPath dome; dome.AddEllipse(cx - rx, cy - ry, rx * 2.0f, ry * 2.0f);
        PathGradientBrush db(&dome);
        db.SetCenterPoint(PointF(cx, cy));
        Color dCols[3] = { rgbHex(leafCols[2], 0.0f), rgbHex(leafCols[1], 0.95f), rgbHex(leafCols[0], 1.0f) };
        REAL dPos[3] = { 0.0f, 0.42f, 1.0f };
        db.SetInterpolationColors(dCols, dPos, 3);
        g.FillPath(&db, &dome);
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
    fillPlushGrain(g, bb, 0.0f, 0.0f, 0.85f, 0.85f);
    g.Restore(st);
    Pen edge(rgbHex(leafCols[2], 0.42f), 1.35f);
    edge.SetLineJoin(LineJoinRound);
    g.DrawPath(&edge, &path);
}

// MARK: - Character-Specific Body Metrics, Interior Details & Welded Attachments

struct BodyMetrics { float baseW, baseH, topDrop; };

inline BodyMetrics bodyMetricsFor(const std::string& id) {
    if (id == "green-apple")     return { 55.5f,  92.0f, 46.0f };
    if (id == "watermelon-bro")  return { 67.5f,  90.0f, 43.0f };
    if (id == "banana-bro")      return { 69.5f, 120.0f, 60.0f };
    if (id == "acoustic-guitar") return { 49.0f,  98.0f, 48.0f };
    if (id == "bass-bro")        return { 50.0f,  96.0f, 47.0f };
    if (id == "golden-shrimp")   return { 58.5f,  95.0f, 47.0f };
    return { 51.0f, 95.0f, 48.0f };
}

inline void paintWatermelonInterior(Gdiplus::Graphics& g, float topY, float botY, float w, float lieS,
                                   const LivePalette& pal, float sx, float sy, float sSX, float sSY) {
    using namespace Gdiplus;
    float h = botY - topY;
    GraphicsPath outer; buildWatermelonPath(outer, topY, botY, w, lieS);
    GraphicsState st = g.Save();
    g.SetClip(&outer, CombineModeIntersect);
    fillVelvetPath(g, outer, 0x38A852, 0x238238, 0x145B24, 0x238238, sx, sy, sSX, sSY, false);
    GraphicsPath mint; buildWatermelonPath(mint, topY - 2.0f, botY - 2.8f, w - 2.6f, lieS);
    fillVelvetPath(g, mint, pal.leaf[0], pal.leaf[1], pal.leaf[2], pal.leaf[1], sx, sy, sSX, sSY, false);
    float fIn = maxF(11.0f, w * 0.195f);
    GraphicsPath flesh; buildWatermelonPath(flesh, topY - 4.0f, botY - fIn, w - fIn * 0.94f, lieS);
    fillVelvetPath(g, flesh, pal.top, pal.mid, pal.bottom, pal.mid, sx, sy, sSX, sSY, false);
    // 2 asymmetric big bright white nervous sweat teardrops
    g.SetClip(&flesh, CombineModeIntersect);
    const float drops[2][4] = { { -w * 0.60f, topY + h * 0.30f, -3.4f, 0.96f }, { w * 0.60f, topY + h * 0.21f, 2.3f, 1.06f } };
    for (int i = 0; i < 2; ++i) {
        GraphicsState ds = g.Save();
        g.TranslateTransform(drops[i][0] + sx * 0.60f, drops[i][1] + sy * 0.50f);
        g.RotateTransform(drops[i][2]);
        g.ScaleTransform(drops[i][3], drops[i][3]);
        GraphicsPath td;
        td.StartFigure();
        addCubic(td, 0, -8.5f, 2.2f, -4.0f, 4.8f, 0.5f, 4.4f, 4.5f);
        addCubic(td, 4.4f, 4.5f, 4.0f, 7.4f, 2.2f, 8.2f, 0, 8.2f);
        addCubic(td, 0, 8.2f, -2.2f, 8.2f, -4.0f, 7.4f, -4.4f, 4.5f);
        addCubic(td, -4.4f, 4.5f, -4.8f, 0.5f, -2.2f, -4.0f, 0, -8.5f);
        td.CloseFigure();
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
    GraphicsPath outer; buildAcousticGuitarPath(outer, topY, botY, w, lieS);
    GraphicsState st = g.Save();
    g.SetClip(&outer, CombineModeIntersect);
    fillVelvetPath(g, outer, pal.leaf[0], pal.leaf[1], pal.leaf[2], pal.leaf[2], sx, sy, sSX, sSY, false);
    GraphicsPath inner; buildAcousticGuitarPath(inner, topY + 3.8f, botY - 4.2f, w - 4.2f, lieS);
    fillVelvetPath(g, inner, pal.top, pal.mid, pal.bottom, pal.mid, sx, sy, sSX, sSY, false);
    g.SetClip(&inner, CombineModeIntersect);
    float shX = sx * 0.45f, shY = topY + h * 0.25f + sy * 0.35f;
    // 3 tortoiseshell pickguard splashes
    SolidBrush pgBr(Color(235, 66, 34, 16));
    auto drawRotOval = [&](float cx, float cy, float rx, float ry, float deg) {
        GraphicsState rs = g.Save();
        g.TranslateTransform(cx, cy); g.RotateTransform(deg);
        g.FillEllipse(&pgBr, -rx, -ry, rx * 2.0f, ry * 2.0f);
        g.Restore(rs);
    };
    drawRotOval(shX + 20.5f, shY + 3.0f, 5.2f, 10.5f, -12.6f);
    drawRotOval(shX + 14.5f, shY + 14.0f, 3.8f, 5.2f, 20.0f);
    drawRotOval(shX + 22.0f, shY + 18.0f, 2.8f, 6.0f, -5.7f);
    // Soundhole + rosette + fretboard end + 4 white strings
    SolidBrush holeBr(Color(255, 86, 49, 26));
    Pen holeRim(Color(255, 51, 26, 12), 2.2f);
    Pen rosPen(Color(166, 232, 196, 144), 1.0f);
    g.FillEllipse(&holeBr, shX - 15.2f, shY - 15.2f, 30.4f, 30.4f);
    g.DrawEllipse(&holeRim, shX - 15.2f, shY - 15.2f, 30.4f, 30.4f);
    g.DrawEllipse(&rosPen, shX - 13.0f, shY - 13.0f, 26.0f, 26.0f);
    SolidBrush fbBr(Color(255, 106, 63, 36));
    g.FillRectangle(&fbBr, shX - 9.2f, topY - 4.0f, 18.4f, (shY - topY) + 5.0f);
    Pen strPen(Color(230, 255, 255, 255), 1.25f);
    for (int s = 0; s < 4; ++s) {
        float u = ((float)s - 1.5f) / 1.5f;
        g.DrawLine(&strPen, shX + u * 6.2f, topY - 4.0f, shX + u * 5.8f, shY + 14.5f);
    }
    // Smiling curved embroidered acoustic bridge + dark saddle + 3 white bridge pins
    float brY = botY - h * 0.165f + sy * 0.36f;
    GraphicsPath br;
    br.StartFigure();
    addQuad(br, { shX - 21.5f, brY - 5.0f }, { shX, brY - 2.0f }, { shX + 21.5f, brY - 5.0f });
    addQuad(br, { shX + 21.5f, brY - 5.0f }, { shX + 22.0f, brY + 2.0f }, { shX + 15.5f, brY + 4.5f });
    addQuad(br, { shX + 15.5f, brY + 4.5f }, { shX, brY + 12.5f }, { shX - 15.5f, brY + 4.5f });
    addQuad(br, { shX - 15.5f, brY + 4.5f }, { shX - 22.0f, brY + 2.0f }, { shX - 21.5f, brY - 5.0f });
    br.CloseFigure();
    SolidBrush brFill(Color(255, 139, 89, 57));
    Pen brStroke(Color(255, 75, 42, 21), 1.8f);
    g.FillPath(&brFill, &br);
    g.DrawPath(&brStroke, &br);
    GraphicsPath sad; addRoundedRect(sad, shX - 10.5f, brY + 0.5f, 21.0f, 3.6f, 1.6f);
    SolidBrush sadBr(Color(255, 59, 32, 16));
    g.FillPath(&sadBr, &sad);
    Pen pinPen(Color(255, 255, 255, 255), 1.8f);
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
        GraphicsPath lr;
        addCubic(lr, -w * 0.74f + ox, topY + h * (0.68f + lieS * 0.04f) + oy,
                     -w * 0.48f + ox, botY - h * 0.145f + oy,
                     -w * 0.04f + ox, botY - h * 0.115f + oy,
                     w * 0.28f + ox, topY + h * 0.78f + oy);
        drawRidge(lr);
        GraphicsPath ur;
        addCubic(ur, w * 0.56f + ox, topY + h * 0.16f + oy,
                     w * 0.68f + ox, topY + h * 0.28f + oy,
                     w * 0.70f + ox, topY + h * 0.39f + oy,
                     w * 0.64f + ox, topY + h * 0.48f + oy);
        drawRidge(ur);

        // Seamlessly integrated cocoa-taupe plush tail tip clipped inside banana body!
        PtF sTop = { -w * 0.75f, topY + h * (0.46f + lieS * 0.07f) };
        PtF sMid = { -w * 0.79f, topY + h * (0.59f + lieS * 0.06f) };
        PtF sBot = { -w * 0.87f, topY + h * (0.74f + lieS * 0.05f) };
        GraphicsPath cap;
        cap.StartFigure();
        addQuad(cap, sTop, sMid, sBot);
        cap.AddLine(sBot.x, sBot.y, -w * 1.15f, topY + h * 0.82f);
        cap.AddLine(-w * 1.15f, topY + h * 0.82f, -w * 1.15f, topY + h * 0.38f);
        cap.CloseFigure();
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
            fillPlushGrain(g, tr, sx, sy, 0.85f, 0.85f);
            g.Restore(cs);
        }
        GraphicsPath seam;
        addQuad(seam, sTop, sMid, sBot);
        Pen seamPen(Color(108, 74, 54, 38), 1.5f);
        seamPen.SetLineCap(LineCapRound, LineCapRound, DashCapRound);
        g.DrawPath(&seamPen, &seam);
        return;
    }

    if (id == "bass-bro") {
        GraphicsPath pg;
        pg.StartFigure();
        addCubic(pg, -w * 0.34f + ox, topY + h * 0.24f + oy, 4 + ox, topY + h * 0.30f + oy, w * 0.56f + ox, topY + h * 0.18f + oy, w * 0.74f + ox, topY + h * 0.25f + oy);
        addCubic(pg, w * 0.74f + ox, topY + h * 0.25f + oy, w * 0.86f + ox, topY + h * 0.32f + oy, w * 0.62f + ox, topY + h * 0.42f + oy, w * 0.62f + ox, topY + h * 0.52f + oy);
        addCubic(pg, w * 0.62f + ox, topY + h * 0.52f + oy, w * 0.64f + ox, topY + h * 0.59f + oy, w * 0.84f + ox, topY + h * 0.65f + oy, w * 0.74f + ox, topY + h * 0.72f + oy);
        addCubic(pg, w * 0.74f + ox, topY + h * 0.72f + oy, w * 0.64f + ox, topY + h * 0.80f + oy, w * 0.48f + ox, topY + h * 0.75f + oy, w * 0.36f + ox, topY + h * 0.69f + oy);
        addCubic(pg, w * 0.36f + ox, topY + h * 0.69f + oy, w * 0.10f + ox, topY + h * 0.64f + oy, -w * 0.28f + ox, topY + h * 0.67f + oy, -w * 0.52f + ox, topY + h * 0.66f + oy);
        addCubic(pg, -w * 0.52f + ox, topY + h * 0.66f + oy, -w * 0.72f + ox, topY + h * 0.64f + oy, -w * 0.72f + ox, topY + h * 0.54f + oy, -w * 0.64f + ox, topY + h * 0.45f + oy);
        addCubic(pg, -w * 0.64f + ox, topY + h * 0.45f + oy, -w * 0.58f + ox, topY + h * 0.34f + oy, -w * 0.52f + ox, topY + h * 0.22f + oy, -w * 0.34f + ox, topY + h * 0.24f + oy);
        pg.CloseFigure();
        fillVelvetPath(g, pg, 0xE21644, 0xC20E36, 0x980828, 0x980828, sx, sy, 1.0f, 1.0f, false);
        Pen shP(Color(158, 116, 4, 28), 3.0f); shP.SetLineJoin(LineJoinRound); g.DrawPath(&shP, &pg);
        Pen hiP(Color(230, 238, 60, 104), 1.6f); hiP.SetLineJoin(LineJoinRound); g.DrawPath(&hiP, &pg);
        float bx = sx * 0.52f - 1.0f, by = botY - h * 0.205f + oy;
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
        auto drawStripe = [&](float ax, float ay, float bx, float by, float tx, float ty) {
            GraphicsPath sp;
            sp.StartFigure();
            sp.AddLine(ax, ay, bx, by);
            addQuad(sp, { bx, by }, { (bx + tx) * 0.5f + (ty - by) * 0.06f, (by + ty) * 0.5f - (tx - bx) * 0.06f }, { tx, ty });
            addQuad(sp, { tx, ty }, { (ax + tx) * 0.5f - (ty - ay) * 0.06f, (ay + ty) * 0.5f + (tx - ax) * 0.06f }, { ax, ay });
            sp.CloseFigure();
            fillVelvetPath(g, sp, 0xFD8D20, 0xF27210, 0xCC5004, 0xCC5004, sx, sy, 1.0f, 1.0f, false);
        };
        drawStripe(-w * 1.06f + ox, topY + h * 0.59f + oy, -w * 0.90f + ox, topY + h * 0.80f + oy, -w * 0.32f + ox, topY + h * 0.65f + oy);
        drawStripe(-w * 0.62f + ox, botY + 6.0f + oy, -w * 0.24f + ox, botY + 6.0f + oy, -w * 0.08f + ox, topY + h * 0.71f + oy);
        drawStripe(-w * 0.02f + ox, botY + 6.0f + oy, w * 0.34f + ox, botY + 6.0f + oy, w * 0.14f + ox, topY + h * 0.68f + oy);
        drawStripe(w * 0.62f + ox, topY + h * 0.96f + oy, w * 0.96f + ox, topY + h * 0.70f + oy, w * 0.30f + ox, topY + h * 0.63f + oy);
        drawStripe(w * 1.06f + ox, topY + h * 0.57f + oy, w * 1.02f + ox, topY + h * 0.38f + oy, w * 0.32f + ox, topY + h * 0.46f + oy);
        // Fluffy pale-butter-cream wavy hair cap
        GraphicsPath cap;
        cap.StartFigure();
        cap.AddLine(-w * 1.10f + ox, topY - 10.0f, w * 0.22f + ox, topY - 10.0f);
        cap.AddLine(w * 0.22f + ox, topY - 10.0f, w * 0.16f + ox, topY + h * 0.55f + oy);
        addCubic(cap, w * 0.16f + ox, topY + h * 0.55f + oy, -w * 0.04f + ox, topY + h * 0.50f + oy, -w * 0.12f + ox, topY + h * 0.34f + oy, -w * 0.28f + ox, topY + h * 0.34f + oy);
        addCubic(cap, -w * 0.28f + ox, topY + h * 0.34f + oy, -w * 0.44f + ox, topY + h * 0.34f + oy, -w * 0.50f + ox, topY + h * 0.20f + oy, -w * 0.64f + ox, topY + h * 0.21f + oy);
        addCubic(cap, -w * 0.64f + ox, topY + h * 0.21f + oy, -w * 0.80f + ox, topY + h * 0.22f + oy, -w * 0.94f + ox, topY + h * 0.31f + oy, -w * 1.08f + ox, topY + h * 0.35f + oy);
        cap.CloseFigure();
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
        GraphicsPath stalk;
        stalk.StartFigure();
        addCubic(stalk, -12.0f * bS, 5.5f, -13.4f * bS, -2.0f * bS, -17.4f * bS, -10.5f * bS, -15.4f * bS, -16.8f * bS);
        addCubic(stalk, -15.4f * bS, -16.8f * bS, -9.8f * bS, -23.0f * bS, 9.5f * bS, -24.0f * bS, 15.2f * bS, -17.8f * bS);
        addCubic(stalk, 15.2f * bS, -17.8f * bS, 17.6f * bS, -11.2f * bS, 14.0f * bS, -2.0f * bS, 12.2f * bS, 5.5f);
        addQuad(stalk, { 12.2f * bS, 5.5f }, { 0.0f, 7.4f }, { -12.0f * bS, 5.5f });
        stalk.CloseFigure();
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
        float neckH = 32.0f * gSc, hsY = -neckH;
        GraphicsPath neck;
        neck.StartFigure();
        addCubic(neck, -13.5f, 18.0f, -11.8f, 2.0f, -10.5f, hsY + 12.0f, -11.0f, hsY + 2.0f);
        neck.AddLine(-11.0f, hsY + 2.0f, 11.0f, hsY + 2.0f);
        addCubic(neck, 11.0f, hsY + 2.0f, 10.5f, hsY + 12.0f, 11.8f, 2.0f, 13.5f, 18.0f);
        neck.CloseFigure();
        GraphicsPath head; addRoundedRect(head, -15.5f * gSc, hsY - 33.0f * gSc, 31.0f * gSc, 35.0f * gSc, 7.5f * gSc);
        GraphicsState st = g.Save();
        g.TranslateTransform(sOx * 0.30f, topY + h * (0.08f + lieS * 0.04f));
        g.RotateTransform(rot);
        if (outlineOnly) { strokeRim(neck); strokeRim(head); }
        else {
            fillVelvetPath(g, neck, pal.leaf[0], pal.leaf[1], pal.leaf[2], pal.leaf[2], 0, 0, 1, 1, false);
            {
                GraphicsState ns = g.Save();
                g.SetClip(&neck, CombineModeIntersect);
                Pen sp(Color(225, 255, 255, 255), 1.25f);
                const float frets[2] = { 0.32f, 0.68f };
                for (float f : frets) { float fy = 4.0f - f * (neckH + 2.0f); g.DrawLine(&sp, -10.0f, fy, 10.0f, fy); }
                for (int gs = 0; gs < 4; ++gs) { float sx2 = (gs - 1.5f) * 4.2f; g.DrawLine(&sp, sx2, 16.0f, sx2 * 0.92f, hsY); }
                g.Restore(ns);
            }
            fillVelvetPath(g, head, 0x7B4E31, 0x5A351F, 0x3B2011, 0x3B2011, 0, 0, 1, 1, true);
            SolidBrush pegOut(Color(255, 226, 232, 240)), pegIn(Color(255, 90, 96, 108));
            for (int row = 0; row < 3; ++row) {
                float py = hsY - (6.8f + row * 8.6f) * gSc;
                for (int col = -1; col <= 1; col += 2) {
                    float px = col * (6.2f + row * 0.35f);
                    g.FillEllipse(&pegOut, px - 3.2f, py - 3.2f, 6.4f, 6.4f);
                    g.FillEllipse(&pegIn, px - 2.0f, py - 2.0f, 4.0f, 4.0f);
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
        GraphicsPath neck;
        neck.StartFigure();
        neck.AddLine(-11.5f * bSc, 12.0f * bSc, -9.0f * bSc, hsY);
        neck.AddLine(-9.0f * bSc, hsY, 9.0f * bSc, hsY);
        neck.AddLine(9.0f * bSc, hsY, 11.5f * bSc, 12.0f * bSc);
        neck.CloseFigure();
        GraphicsPath head;
        head.StartFigure();
        addCubic(head, -9.5f * bSc, hsY + 2.5f * bSc, -14.8f * bSc, hsY - 4.0f * bSc, -15.6f * bSc, hsY - 12.0f * bSc, -13.5f * bSc, hsY - 19.0f * bSc);
        addCubic(head, -13.5f * bSc, hsY - 19.0f * bSc, -11.0f * bSc, hsY - 29.0f * bSc, -5.0f * bSc, hsY - 35.5f * bSc, 3.5f * bSc, hsY - 34.5f * bSc);
        addCubic(head, 3.5f * bSc, hsY - 34.5f * bSc, 12.0f * bSc, hsY - 33.5f * bSc, 16.5f * bSc, hsY - 27.0f * bSc, 14.5f * bSc, hsY - 20.5f * bSc);
        addCubic(head, 14.5f * bSc, hsY - 20.5f * bSc, 12.0f * bSc, hsY - 15.0f * bSc, 14.8f * bSc, hsY - 10.5f * bSc, 12.5f * bSc, hsY - 6.0f * bSc);
        addCubic(head, 12.5f * bSc, hsY - 6.0f * bSc, 10.5f * bSc, hsY - 2.0f * bSc, 9.8f * bSc, hsY + 0.5f * bSc, 9.5f * bSc, hsY + 2.5f * bSc);
        head.CloseFigure();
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
        GraphicsPath heart;
        heart.StartFigure();
        addCubic(heart, 0, 12 * sSc, -14 * sSc, 7 * sSc, -27.5f * sSc, 1 * sSc, -24.5f * sSc, -10 * sSc);
        addCubic(heart, -24.5f * sSc, -10 * sSc, -22.5f * sSc, -21 * sSc, -17.5f * sSc, -27.5f * sSc, -11 * sSc, -26.5f * sSc);
        addCubic(heart, -11 * sSc, -26.5f * sSc, -4.5f * sSc, -25.5f * sSc, -2 * sSc, -20.5f * sSc, 0, -17 * sSc);
        addCubic(heart, 0, -17 * sSc, 2.5f * sSc, -21.5f * sSc, 7.5f * sSc, -28.5f * sSc, 14.5f * sSc, -28 * sSc);
        addCubic(heart, 14.5f * sSc, -28 * sSc, 22.5f * sSc, -27.5f * sSc, 27.5f * sSc, -19.5f * sSc, 24.5f * sSc, -9.5f * sSc);
        addCubic(heart, 24.5f * sSc, -9.5f * sSc, 21.5f * sSc, 2 * sSc, 11 * sSc, 8.5f * sSc, 0, 12 * sSc);
        heart.CloseFigure();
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
        GraphicsPath stem;
        stem.StartFigure();
        addCubic(stem, -6.2f * aSc, 8.0f, -6.5f * aSc, -5.0f * aSc, -7.6f * aSc, -16.0f * aSc, -6.4f * aSc, -25.0f * aSc);
        addCubic(stem, -6.4f * aSc, -25.0f * aSc, -3.6f * aSc, -29.8f * aSc, 3.6f * aSc, -29.2f * aSc, 6.0f * aSc, -24.2f * aSc);
        addCubic(stem, 6.0f * aSc, -24.2f * aSc, 5.4f * aSc, -14.0f * aSc, 5.5f * aSc, -4.0f * aSc, 5.8f * aSc, 8.0f);
        stem.CloseFigure();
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
    PtF lBase = projectHead3D(-2.6f, crownY + 2.0f, -2.2f, yawRad, pitchRad);
    PtF mBase = projectHead3D(-0.4f, crownY + 1.5f, -0.6f, yawRad, pitchRad);
    PtF rBase = projectHead3D( 2.8f, crownY + 2.0f,  0.8f, yawRad, pitchRad);
    float lSway = std::sin(t * 2.75f) * 0.088f + std::sin(t * 5.2f + 0.4f) * 0.022f;
    float rSway = -std::sin(t * 2.45f + 1.05f) * 0.095f - std::sin(t * 4.8f) * 0.022f;
    float mSway = std::sin(t * 2.20f + 0.55f) * 0.058f;
    struct LeafDef { PtF base; float rot, len, hw; int v; };
    LeafDef leaves[3] = {
        { lBase, -(0.54f + foldOut * 0.52f + bLag) + twitch * 4.5f + lSway - musicBounce, 47.5f * bSc * (1.0f - foldOut * 0.07f), 11.6f * bSc, 0 },
        { mBase, -0.04f + twitch * 2.2f + yawRad * 0.28f + mSway + musicBounce * 0.65f,   58.4f * bSc * (1.0f - foldOut * 0.10f), 14.3f * bSc, 1 },
        { rBase, +(0.45f + foldOut * 0.52f + bLag) - twitch * 4.0f + rSway + musicBounce, 51.8f * bSc * (1.0f - foldOut * 0.07f), 18.0f * bSc, 2 }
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
    float lieS = lie * lie * (3.0f - 2.0f * lie);
    float dizzy = clampF(physics.dizzyIntensity.value, 0.0f, 1.0f);
    float anger = clampF(physics.angerIntensity.value, 0.0f, 1.0f);
    float pet = maxF(physics.petHeadIntensity, physics.petBodyIntensity);
    float music = clampF(physics.musicIntensity, 0.0f, 1.0f);
    float yawn = clampF(physics.yawnAmount, 0.0f, 1.0f);
    float closure = clampF(physics.effectiveEyeClosure(), 0.0f, 1.0f);
    bool asleep = (physics.sleepiness > 0.65f || lie > 0.72f) && scruffStartle < 0.1f && dizzy < 0.2f;
    bool happy = pet > 0.25f && dizzy < 0.2f && anger < 0.25f && scruffStartle < 0.1f;
    bool fierce = anger > 0.30f && dizzy < 0.2f && scruffStartle < 0.1f;
    bool starry = music > 0.45f && std::sin(physics.musicPhase * 0.45f) > 0.35f && !asleep && !fierce && dizzy < 0.2f && scruffStartle < 0.1f;
    bool isBlue = (id == "bubu-blue"), isGuitar = (id == "acoustic-guitar"), isBass = (id == "bass-bro");
    bool isShrimp = (id == "golden-shrimp"), isApple = (id == "green-apple"), isBanana = (id == "banana-bro");
    bool isWatermelon = (id == "watermelon-bro");

    float fOffX = 0.0f, fOffY = -10.5f + lieS * 4.5f, fScale = 1.0f;
    if (isGuitar) { fOffY = 12.0f + lieS * 2.5f; fScale = 0.90f; }
    else if (isBass) { fOffX = 2.0f; fOffY = 0.5f + lieS * 2.5f; fScale = 0.90f; }
    else if (isShrimp) { fOffX = -25.0f; fOffY = -2.5f + lieS * 3.0f; fScale = 0.78f; }
    else if (isApple) { fOffY = -2.0f + lieS * 3.5f; fScale = 0.92f; }
    else if (isBanana) { fOffX = 21.0f; fOffY = 12.0f + lieS * 4.0f; fScale = 0.84f; }
    else if (isWatermelon) { fOffY = -7.5f + lieS * 4.0f; fScale = 0.96f; }

    PtF fp = projectHead3D(fOffX, fOffY, 34.0f, yawRad * 0.78f, pitchRad * 0.78f);
    GraphicsState st = g.Save();
    g.TranslateTransform(head.x + fp.x, head.y + fp.y);
    g.RotateTransform(physics.headTilt.value * 57.2957795f * 0.45f + ((isShrimp || isBanana) ? 4.0f : 0.0f));
    g.ScaleTransform(fScale * maxF(0.40f, std::cos(yawRad)), fScale * maxF(0.58f, std::cos(pitchRad)));

    const Color INK(255, 24, 20, 18);
    float eyeX = isGuitar ? 11.8f : (isBass ? 12.5f : (isShrimp ? 10.6f : (isBanana ? 11.4f : (isWatermelon ? 12.5f : 12.6f))));
    float eyeY = -4.0f;
    float mouthY = isGuitar ? 14.5f : (isBass ? 13.5f : (isBanana ? 12.5f : (isWatermelon ? 14.0f : 12.5f)));

    // Soft plush cheeks (Green Apple has distinctive warm-mustard oval cheeks; Bubu has coral blush)
    if (isApple || id == "bubu-orange" || isBlue) {
        float crx = isApple ? 7.8f : 7.0f, cry = isApple ? 4.8f : 4.2f;
        float cx = isApple ? 24.5f : 23.5f, cy = isApple ? 9.5f : 8.5f;
        SolidBrush cb(rgbHex(pal.cheek, isApple ? 0.82f : (happy ? 0.58f : 0.34f)));
        g.FillEllipse(&cb, -cx - crx, cy - cry, crx * 2, cry * 2);
        g.FillEllipse(&cb,  cx - crx, cy - cry, crx * 2, cry * 2);
    }

    // ---- EYES ----
    auto drawSingleEye = [&](int side) {
        float ex = side * eyeX, ey = eyeY;
        if (dizzy > 0.25f) {
            Pen sp(INK, 2.3f); sp.SetLineCap(LineCapRound, LineCapRound, DashCapRound);
            GraphicsPath spiral;
            float px0 = ex, py0 = ey;
            for (int k = 1; k <= 24; ++k) {
                float a = k * 0.46f + physics.dizzyPhase * (side < 0 ? 1.0f : -1.0f);
                float r = (float)k / 24.0f * 7.8f;
                float nx = ex + std::cos(a) * r, ny = ey + std::sin(a) * r;
                spiral.AddLine(px0, py0, nx, ny);
                px0 = nx; py0 = ny;
            }
            g.DrawPath(&sp, &spiral);
            return;
        }
        if (happy) {
            Pen hp(INK, 3.6f); hp.SetLineCap(LineCapRound, LineCapRound, DashCapRound);
            GraphicsPath arc;
            addQuad(arc, { ex - 7.8f, ey + 2.6f }, { ex, ey - 7.2f }, { ex + 7.8f, ey + 2.6f });
            g.DrawPath(&hp, &arc);
            return;
        }
        if (asleep || closure > 0.78f) {
            Pen sp(INK, 3.4f); sp.SetLineCap(LineCapRound, LineCapRound, DashCapRound);
            GraphicsPath arc;
            addQuad(arc, { ex - 7.4f, ey - 1.2f }, { ex, ey + 5.8f }, { ex + 7.4f, ey - 1.2f });
            g.DrawPath(&sp, &arc);
            return;
        }
        if (isBass && side > 0 && !starry && scruffStartle < 0.1f) {
            // Bass Bro signature double-arc rock wink on right eye!
            Pen wp(INK, 3.3f); wp.SetLineCap(LineCapRound, LineCapRound, DashCapRound);
            GraphicsPath a1; addQuad(a1, { ex - 8.5f, ey + 0.5f }, { ex + 0.5f, ey - 8.0f }, { ex + 8.5f, ey + 1.5f });
            GraphicsPath a2; addQuad(a2, { ex - 7.5f, ey + 5.0f }, { ex + 0.5f, ey - 2.5f }, { ex + 8.0f, ey + 6.0f });
            g.DrawPath(&wp, &a1); g.DrawPath(&wp, &a2);
            return;
        }

        float rx = isGuitar ? 9.8f : (isBass ? 10.2f : (isBanana ? 8.2f : (isWatermelon ? 8.8f : 9.0f)));
        float ry = (isGuitar ? 12.4f : (isBass ? 13.0f : (isBanana ? 9.8f : (isWatermelon ? 10.6f : 12.2f)))) * maxF(0.18f, 1.0f - closure * 0.88f);
        SolidBrush wbr(Color(255, 255, 255, 255));
        g.FillEllipse(&wbr, ex - rx, ey - ry, rx * 2, ry * 2);

        if (starry) {
            uint32_t irisHex = isGuitar ? 0x168A3E : (isBass ? 0x1E88F5 : 0x1EB8FF);
            SolidBrush ib(rgbHex(irisHex));
            g.FillEllipse(&ib, ex - rx * 0.78f, ey - ry * 0.78f, rx * 1.56f, ry * 1.56f);
            paintStar4(g, ex, ey, minF(rx, ry) * 0.72f, Color(255, 255, 232, 72), physics.time * 2.2f);
            return;
        }

        float gx = clampF(physics.eyeGaze.point().x, -1.0f, 1.0f) * 2.4f;
        float gy = clampF(physics.eyeGaze.point().y, -1.0f, 1.0f) * 1.8f;
        if (isGuitar) {
            SolidBrush gb(Color(255, 16, 134, 58));
            g.FillEllipse(&gb, ex - rx * 0.74f + gx * 0.5f, ey - ry * 0.76f + gy * 0.5f, rx * 1.48f, ry * 1.52f);
            SolidBrush hi(Color(160, 255, 255, 255));
            g.FillEllipse(&hi, ex - rx * 0.35f + gx * 0.3f, ey - ry * 0.45f + gy * 0.3f, 3.2f, 4.2f);
        } else if (isBass) {
            SolidBrush bb(Color(255, 24, 132, 236));
            g.FillEllipse(&bb, ex - rx * 0.74f + gx * 0.5f, ey - ry * 0.76f + gy * 0.5f, rx * 1.48f, ry * 1.52f);
            SolidBrush hi(Color(180, 255, 255, 255));
            g.FillEllipse(&hi, ex - rx * 0.32f + gx * 0.3f, ey - ry * 0.42f + gy * 0.3f, 3.2f, 4.0f);
        } else if (id == "bubu-orange" || isBlue) {
            SolidBrush sb(Color(255, 24, 136, 246));
            g.FillEllipse(&sb, ex - rx * 0.74f + gx * 0.6f, ey - ry * 0.76f + gy * 0.5f, rx * 1.48f, ry * 1.52f);
            SolidBrush hi(Color(235, 255, 255, 255));
            g.FillEllipse(&hi, ex - rx * 0.36f + gx * 0.4f, ey - ry * 0.48f + gy * 0.3f, 3.4f, 4.4f);
        } else {
            // Crisp plush black button pupils (Golden Shrimp, Green Apple, Banana Bro, Watermelon Bro)
            float prx = rx * 0.68f, pry = ry * 0.70f;
            SolidBrush pb(INK);
            g.FillEllipse(&pb, ex - prx + gx * 0.7f, ey - pry + gy * 0.6f, prx * 2, pry * 2);
            SolidBrush hi(Color(235, 255, 255, 255));
            g.FillEllipse(&hi, ex - prx * 0.42f + gx * 0.5f, ey - pry * 0.48f + gy * 0.4f, 2.8f, 3.0f);
        }

        // Watermelon Bro worried slanted pink eyelids!
        if (isWatermelon && scruffStartle < 0.1f && !fierce) {
            GraphicsPath eyeClip; eyeClip.AddEllipse(ex - rx, ey - ry, rx * 2, ry * 2);
            GraphicsState ws = g.Save();
            g.SetClip(&eyeClip, CombineModeIntersect);
            float lidDrop = ry * 0.18f;
            GraphicsPath lid;
            lid.StartFigure();
            lid.AddLine(ex - rx - 2, ey - ry - 2, ex + rx + 2, ey - ry - 2);
            if (side < 0) {
                lid.AddLine(ex + rx + 2, ey - ry - 2, ex + rx + 2, ey - lidDrop - 4.2f);
                lid.AddLine(ex + rx + 2, ey - lidDrop - 4.2f, ex - rx - 2, ey - lidDrop + 3.2f);
            } else {
                lid.AddLine(ex + rx + 2, ey - ry - 2, ex + rx + 2, ey - lidDrop + 3.2f);
                lid.AddLine(ex + rx + 2, ey - lidDrop + 3.2f, ex - rx - 2, ey - lidDrop - 4.2f);
            }
            lid.CloseFigure();
            SolidBrush lb(Color(255, 242, 128, 152));
            g.FillPath(&lb, &lid);
            Pen lp(Color(210, 158, 36, 58), 1.6f);
            if (side < 0) g.DrawLine(&lp, ex - rx - 1, ey - lidDrop + 3.2f, ex + rx + 1, ey - lidDrop - 4.2f);
            else g.DrawLine(&lp, ex - rx - 1, ey - lidDrop - 4.2f, ex + rx + 1, ey - lidDrop + 3.2f);
            g.Restore(ws);
        }

        // Blue Bubu stubborn brows OR fierce typing angry brows
        if ((isBlue && !asleep && scruffStartle < 0.1f) || fierce) {
            Pen bp(INK, fierce ? 3.8f : 3.4f);
            bp.SetLineCap(LineCapRound, LineCapRound, DashCapRound);
            float tilt = fierce ? 4.8f : 3.4f;
            float by = ey - ry - 2.5f;
            if (side < 0) g.DrawLine(&bp, ex - 8.0f, by - tilt * 0.5f, ex + 6.5f, by + tilt);
            else          g.DrawLine(&bp, ex - 6.5f, by + tilt, ex + 8.0f, by - tilt * 0.5f);
        }
    };

    drawSingleEye(-1);
    drawSingleEye( 1);

    // ---- MOUTH ----
    Pen mPen(INK, 3.6f);
    mPen.SetLineCap(LineCapRound, LineCapRound, DashCapRound);
    mPen.SetLineJoin(LineJoinRound);

    if (scruffStartle > 0.18f) {
        SolidBrush ob(INK);
        g.FillEllipse(&ob, -4.8f, mouthY - 3.5f, 9.6f, 11.4f);
        SolidBrush tb(Color(255, 232, 96, 108));
        g.FillEllipse(&tb, -2.8f, mouthY + 2.2f, 5.6f, 4.2f);
    } else if (fierce) {
        // STAYREAL signature gritted-teeth grin!
        GraphicsPath teeth;
        teeth.StartFigure();
        addQuad(teeth, { -10.5f, mouthY + 0.5f }, { 0.5f, mouthY - 2.0f }, { 11.2f, mouthY - 4.2f });
        addCubic(teeth, 11.2f, mouthY - 4.2f, 14.0f, mouthY - 3.5f, 14.4f, mouthY + 3.8f, 11.0f, mouthY + 5.2f);
        addQuad(teeth, { 11.0f, mouthY + 5.2f }, { 0.4f, mouthY + 7.2f }, { -10.4f, mouthY + 4.8f });
        addCubic(teeth, -10.4f, mouthY + 4.8f, -12.8f, mouthY + 4.0f, -12.8f, mouthY + 1.2f, -10.5f, mouthY + 0.5f);
        teeth.CloseFigure();
        SolidBrush wb(Color(255, 255, 255, 255));
        g.FillPath(&wb, &teeth);
        {
            GraphicsState ts = g.Save(); g.SetClip(&teeth, CombineModeIntersect);
            Pen mid(INK, 1.8f);
            GraphicsPath ml; addQuad(ml, { -12.0f, mouthY + 2.8f }, { 0.8f, mouthY + 1.8f }, { 13.5f, mouthY - 0.4f });
            g.DrawPath(&mid, &ml);
            g.Restore(ts);
        }
        Pen tp(INK, 3.0f); tp.SetLineJoin(LineJoinRound);
        g.DrawPath(&tp, &teeth);
    } else if (starry) {
        // Big happy concert singing open mouth
        GraphicsPath om;
        om.StartFigure();
        addQuad(om, { -11.0f, mouthY - 3.0f }, { 0, mouthY - 6.0f }, { 11.0f, mouthY - 3.0f });
        addCubic(om, 11.0f, mouthY - 3.0f, 12.0f, mouthY + 9.0f, 6.0f, mouthY + 13.5f, 0, mouthY + 13.5f);
        addCubic(om, 0, mouthY + 13.5f, -6.0f, mouthY + 13.5f, -12.0f, mouthY + 9.0f, -11.0f, mouthY - 3.0f);
        om.CloseFigure();
        SolidBrush ib(INK); g.FillPath(&ib, &om);
        {
            GraphicsState ms = g.Save(); g.SetClip(&om, CombineModeIntersect);
            SolidBrush tg(Color(255, 228, 125, 148));
            g.FillEllipse(&tg, -8.5f, mouthY + 3.0f, 17.0f, 12.0f);
            g.Restore(ms);
        }
        g.DrawPath(&mPen, &om);
    } else if (yawn > 0.08f && dizzy < 0.25f) {
        float rr = 4.0f + yawn * 5.8f, yy = mouthY + 1.0f;
        SolidBrush ob(INK); g.FillEllipse(&ob, -rr, yy - rr * 0.95f, rr * 2, rr * 1.9f);
        SolidBrush tb(Color(255, 232, 96, 107)); g.FillEllipse(&tb, -rr * 0.46f, yy + rr * 0.12f, rr * 0.92f, rr * 0.62f);
    } else if (dizzy > 0.25f) {
        GraphicsPath dm;
        addCubic(dm, -7.5f, mouthY, -4.0f, mouthY - 3.0f, 4.0f, mouthY + 3.5f, 7.5f, mouthY);
        g.DrawPath(&mPen, &dm);
    } else if (isWatermelon) {
        Pen zp(INK, 4.3f); zp.SetLineCap(LineCapRound, LineCapRound, DashCapRound); zp.SetLineJoin(LineJoinRound);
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
        Pen bp(INK, 3.9f); bp.SetLineCap(LineCapRound, LineCapRound, DashCapRound);
        GraphicsPath sm;
        addCubic(sm, -18.0f, bmy - 8.0f, -16.5f, bmy + 4.8f, -4.5f, bmy + 7.2f, 4.5f, bmy + 5.8f);
        addQuad(sm, { 4.5f, bmy + 5.8f }, { 12.0f, bmy + 3.2f }, { 18.5f, bmy - 4.0f });
        g.DrawPath(&bp, &sm);
        // Signature vertical turquoise snot bar!
        GraphicsState sn = g.Save();
        g.TranslateTransform(-1.4f, bmy - 5.5f); g.RotateTransform(2.8f);
        GraphicsPath snot; addRoundedRect(snot, -2.4f, 0.0f, 4.8f, 21.0f, 2.4f);
        SolidBrush sb(Color(255, 40, 196, 212));
        Pen sp(Color(224, 20, 138, 152), 1.1f);
        g.FillPath(&sb, &snot); g.DrawPath(&sp, &snot);
        SolidBrush hi(Color(140, 136, 236, 244));
        g.FillRectangle(&hi, -0.9f, 2.2f, 1.4f, 15.5f);
        g.Restore(sn);
    } else if (isGuitar) {
        float gmy = mouthY - 2.0f - (happy ? 1.2f : 0.0f);
        Pen gp(INK, 4.1f); gp.SetLineCap(LineCapRound, LineCapRound, DashCapRound);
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
        Pen ap(INK, 4.0f); ap.SetLineCap(LineCapRound, LineCapRound, DashCapRound);
        GraphicsPath vm;
        addQuad(vm, { -11.5f, amy - 1.0f }, { -5.2f, amy - 0.6f }, { 0.0f, amy + 4.4f });
        addQuad(vm, { 0.0f, amy + 4.4f },   { 5.2f, amy - 0.6f },  { 11.5f, amy - 1.0f });
        g.DrawPath(&ap, &vm);
    } else if (isShrimp) {
        float shmy = mouthY - 3.6f - (happy ? 1.2f : 0.0f);
        Pen sp(INK, 3.9f); sp.SetLineCap(LineCapRound, LineCapRound, DashCapRound);
        GraphicsPath um; addQuad(um, { -5.8f, shmy - 1.2f }, { 0.0f, shmy + 7.2f }, { 5.8f, shmy - 1.2f });
        g.DrawPath(&sp, &um);
    } else {
        // Bubu classic ω smile
        float bmy = mouthY - 1.5f - (happy ? 1.4f : 0.0f);
        Pen bp(INK, 3.7f); bp.SetLineCap(LineCapRound, LineCapRound, DashCapRound); bp.SetLineJoin(LineJoinRound);
        GraphicsPath om;
        addQuad(om, { -10.8f, bmy - 0.5f }, { -5.6f, bmy + 6.4f }, { 0.0f, bmy + 0.6f });
        addQuad(om, { 0.0f, bmy + 0.6f },   { 5.6f, bmy + 6.4f },  { 10.8f, bmy - 0.5f });
        g.DrawPath(&bp, &om);
    }
    g.Restore(st);
}

// MARK: - Articulated Plush Arms, Exact Body-Space Shoulders & Cover Eyes

inline void paintPlushArm(Gdiplus::Graphics& g, PtF p0, PtF p1, PtF p2, float w0, float w1,
                         const LivePalette& pal, bool outlineOnly, Gdiplus::Color rimCol, float outlineW) {
    using namespace Gdiplus;
    constexpr int steps = 12;
    PointF poly[(steps + 1) * 2];
    for (int i = 0; i <= steps; ++i) {
        float u = (float)i / (float)steps, v = 1.0f - u;
        float x = v * v * p0.x + 2 * v * u * p1.x + u * u * p2.x;
        float y = v * v * p0.y + 2 * v * u * p1.y + u * u * p2.y;
        float tx = 2 * v * (p1.x - p0.x) + 2 * u * (p2.x - p1.x);
        float ty = 2 * v * (p1.y - p0.y) + 2 * u * (p2.y - p1.y);
        float tl = maxF(1.0f, std::hypot(tx, ty));
        float nx = -ty / tl, ny = tx / tl;
        float hw = (w0 + (w1 - w0) * u) * 0.5f;
        poly[i] = PointF(x + nx * hw, y + ny * hw);
        poly[(steps + 1) * 2 - 1 - i] = PointF(x - nx * hw, y - ny * hw);
    }
    GraphicsPath armPath; armPath.AddPolygon(poly, (steps + 1) * 2);
    float pr = w1 * 0.62f;
    if (outlineOnly) {
        Pen rp(rimCol, outlineW); rp.SetLineJoin(LineJoinRound);
        g.DrawPath(&rp, &armPath);
        g.DrawEllipse(&rp, p2.x - pr, p2.y - pr, pr * 2, pr * 2);
        return;
    }
    // Arm plush fill
    RectF bb; armPath.GetBounds(&bb);
    {
        GraphicsState sh = g.Save();
        g.TranslateTransform(0.0f, 1.8f);
        SolidBrush sb(Color(38, 0, 0, 0)); g.FillPath(&sb, &armPath);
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
        fillPlushGrain(g, bb, 0, 0, 1.0f, 1.0f);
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
    PathGradientBrush pb(&paw);
    pb.SetCenterPoint(PointF(p2.x - pr * 0.28f, p2.y - pr * 0.34f));
    Color pc[3] = { rgbHex(pal.armBottom), rgbHex(pal.armMid), rgbHex(pal.armTop) };
    REAL ppos[3] = { 0.0f, 0.45f, 1.0f };
    pb.SetInterpolationColors(pc, ppos, 3);
    g.FillPath(&pb, &paw);
    Pen prRim(rgbHex(pal.armBottom, 0.42f), 1.0f);
    g.DrawEllipse(&prRim, p2.x - pr + 0.5f, p2.y - pr + 0.5f, pr * 2 - 1.0f, pr * 2 - 1.0f);
}

struct BodyShoulders { PtF ls, rs; float idleX, w0, w1, flare; };

inline BodyShoulders bodyShouldersFor(float seatX, float seatY, PtF head, const CatPhysics& physics, const std::string& id) {
    float lieS = smoothstepF(0.0f, 1.0f, clampF(physics.lieIntensity.value, 0.0f, 1.0f));
    float squash = physics.bodySquash.value;
    float sy = squash * (1.0f - lieS * kurorig::LieSquash);
    float sx = (1.0f + (1.0f - squash) * kurorig::SquashWiden) * (1.0f + lieS * 0.08f);
    float breath = std::sin(physics.time * 2.1f) * 1.6f * (1.0f - lieS);
    BodyMetrics m = bodyMetricsFor(id);
    float w = m.baseW * (1.0f + lieS * 0.09f) / maxF(0.5f, sx);
    float ballH = m.baseH - lieS * 22.0f;
    float topY = ((head.y - seatY) - (m.topDrop - lieS * 10.5f) + breath * 0.5f) / maxF(0.3f, sy);
    float botY = topY + ballH / maxF(0.3f, sy), h = botY - topY;
    float lfX = -0.62f, lfY = 0.68f, rfX = 0.62f, rfY = 0.68f, idleX = 28.0f, w0 = 17.5f, w1 = 14.2f, flare = 6.0f;
    if (id == "banana-bro")       { lfX = -0.44f; lfY = 0.74f; rfX = 0.42f; rfY = 0.72f; idleX = 31.0f; }
    else if (id == "bass-bro")    { lfX = -0.74f; lfY = 0.72f; rfX = 0.74f; rfY = 0.72f; idleX = 36.5f; }
    else if (id == "watermelon-bro") { lfX = -0.60f; lfY = 0.68f; rfX = 0.60f; rfY = 0.68f; idleX = 36.0f; }
    else if (id == "acoustic-guitar") { lfX = -0.66f; lfY = 0.72f; rfX = 0.66f; rfY = 0.72f; idleX = 29.0f; }
    else if (id == "green-apple") { lfX = -0.60f; lfY = 0.69f; rfX = 0.60f; rfY = 0.69f; idleX = 28.5f; }
    else if (id == "golden-shrimp") { lfX = -0.48f; lfY = 0.82f; rfX = 0.48f; rfY = 0.82f; idleX = 26.5f; w0 = 10.2f; w1 = 8.2f; flare = 11.0f; }
    float c = std::cos(physics.bodyTilt.value), s = std::sin(physics.bodyTilt.value);
    auto toW = [&](float lx, float ly) -> PtF {
        float px = lx * sx, py = ly * sy;
        return { seatX + px * c - py * s, seatY + px * s + py * c };
    };
    return { toW(w * lfX, topY + h * lfY), toW(w * rfX, topY + h * rfY), idleX, w0, w1, flare };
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
    float w = m.baseW * (1.0f + lieS * 0.09f) / maxF(0.5f, sx);
    float ballH = m.baseH - lieS * 22.0f;
    float topY = ((head.y - seatY) - (m.topDrop - lieS * 10.5f) + breath * 0.5f) / maxF(0.3f, sy);
    float botY = topY + ballH / maxF(0.3f, sy);
    float yawRad = physics.headYaw.value * kurorig::YawPerUnit;
    float pitchRad = physics.headPitch.value * kurorig::PitchPerUnit;
    PtF sp = projectHead3D(0, 0, 32.0f, yawRad * 0.72f, pitchRad * 0.78f);
    float sOx = sp.x / maxF(0.5f, sx), sOy = sp.y / maxF(0.5f, sy);
    float sSX = maxF(0.70f, std::cos(yawRad * 0.65f)), sSY = maxF(0.78f, std::cos(pitchRad * 0.55f));
    float rimW = 6.2f / maxF(0.6f, minF(sx, sy));
    bool attachBefore = (id == "acoustic-guitar" || id == "green-apple");
    bool attachAfter = (id == "banana-bro" || id == "bass-bro" || id == "golden-shrimp");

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
    float topY = -43.5f, botY = 58.0f, w = 46.5f;
    if (id == "watermelon-bro")      { topY = -41.0f; botY = 53.0f; w = 64.5f; }
    else if (id == "banana-bro")     { topY = -54.0f; botY = 62.0f; w = 66.5f; }
    else if (id == "acoustic-guitar"){ topY = -48.0f; botY = 52.0f; w = 48.0f; }
    else if (id == "bass-bro")       { topY = -40.0f; botY = 58.0f; w = 49.0f; }
    else if (id == "golden-shrimp")  { topY = -44.0f; botY = 50.0f; w = 56.0f; }
    else if (id == "green-apple")    { topY = -44.0f; botY = 52.0f; w = 54.5f; }
    float rimW = 6.2f;
    bool attachBefore = (id == "acoustic-guitar" || id == "green-apple");
    bool attachAfter = (id == "banana-bro" || id == "bass-bro" || id == "golden-shrimp");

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
    if (id == "acoustic-guitar")    { lOut = { -10.5f,  7.5f }; rOut = { 10.5f,  7.5f }; }
    else if (id == "bass-bro")      { lOut = {  -9.5f, -3.5f }; rOut = { 12.5f, -3.5f }; }
    else if (id == "golden-shrimp") { lOut = { -35.0f, -4.0f }; rOut = { -17.0f, -4.0f }; }
    else if (id == "banana-bro")    { lOut = {  11.5f,  6.5f }; rOut = { 30.5f,  6.5f }; }
    else if (id == "watermelon-bro"){ lOut = { -12.5f,-11.5f }; rOut = { 12.5f,-11.5f }; }
    else if (id == "green-apple")   { lOut = { -11.5f, -4.5f }; rOut = { 11.5f, -4.5f }; }
    else                            { lOut = { -13.5f,-13.5f }; rOut = { 13.5f,-13.5f }; }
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
        float shW = (id == "watermelon-bro") ? 40.0f : (id == "bass-bro" ? 37.0f : (isSh ? 28.0f : 31.5f));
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
