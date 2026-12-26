// MARK: - MOJO FAMILY 1:1 Live 2.5D Coral-Fleece Plush Renderer (renderStyle "mojo") — Linux / Cairo
//
// Full parity port of macOS `Sources/MojoRenderer.swift` & Homepage `homepage/pet/mojo-live-renderer.js`:
//   - All 8 approved STAYREAL MOJO FAMILY plush dolls rendered live at 60fps in 2.5D via Cairo:
//       1. bubu-orange      (橙色卜卜)
//       2. bubu-blue        (蓝色倔强卜)
//       3. acoustic-guitar  (木吉他弟)
//       4. bass-bro         (律动人心·贝斯弟)
//       5. golden-shrimp    (窝心暖暖·金多虾)
//       6. green-apple      (野蛮甜·青苹果)
//       7. banana-bro       (四处流香·香蕉哥)
//       8. watermelon-bro   (紧张西西·西瓜哥)
//   - Procedural 48x48 coral-fleece wool nap tile locked to 3D head yaw/pitch
//   - Native KuroCat 3D mechanical keyboard / mouse / tablet / back-view gamepad
//   - Exact body-space welded attachments & shoulders (0px drift across yaw/pitch/sleep/scruff lift)
//   - 12+ live expressions + approved straight Mayday concert lightstick from embedded MojoAtlas.hpp
#pragma once

#include "CatRenderer.hpp"

#include <algorithm>
#include <array>
#include <cmath>
#include <cstdint>
#include <cstring>
#include <string>
#include <unordered_map>
#include <vector>

struct MojoBounds {
    double x = 0, y = 0, w = 0, h = 0;
};

namespace mojo_cairo {

struct PtD { double x, y; };

inline double clampD(double v, double lo, double hi) { return v < lo ? lo : (v > hi ? hi : v); }
inline double smoothstepD(double e0, double e1, double x) {
    double t = clampD((x - e0) / std::max(1e-6, e1 - e0), 0.0, 1.0);
    return t * t * (3.0 - 2.0 * t);
}

inline void setHex(cairo_t* cr, uint32_t hex, double a = 1.0) {
    cairo_set_source_rgba(cr, ((hex >> 16) & 0xFF) / 255.0, ((hex >> 8) & 0xFF) / 255.0, (hex & 0xFF) / 255.0, a);
}
inline void addStopHex(cairo_pattern_t* pat, double off, uint32_t hex, double a = 1.0) {
    cairo_pattern_add_color_stop_rgba(pat, off, ((hex >> 16) & 0xFF) / 255.0, ((hex >> 8) & 0xFF) / 255.0, (hex & 0xFF) / 255.0, a);
}

struct LivePalette {
    const char* id;
    uint32_t top, mid, bottom;
    uint32_t cheek;
    double cheekAlpha;
    uint32_t iris[2];
    uint32_t leaf[3];
    uint32_t stem[3];
    uint32_t armTop, armMid, armBottom;
    uint32_t stick;
};

// Verbatim palette hex values from macOS `Sources/MojoRenderer.swift` `livePalette`
inline LivePalette paletteFor(const std::string& id) {
    if (id == "bubu-blue") {
        return { "bubu-blue", 0x3E5ED4, 0x2442B5, 0x142A82, 0x6D86F0, 0.40,
                 { 0x26A4FF, 0x0966CC },
                 { 0x203160, 0x121E42, 0x0A1129 }, { 0x203160, 0x121E42, 0x0A1129 },
                 0x3E5ED4, 0x2442B5, 0x142A82, 0x38BDF8 };
    }
    if (id == "acoustic-guitar") {
        return { "acoustic-guitar", 0xFFD23A, 0xF49E0E, 0xC66E04, 0xFF8C52, 0.36,
                 { 0x16A64E, 0x066B2E },
                 { 0x8E5D3E, 0x663E25, 0x3F2313 }, { 0x784B30, 0x52301B, 0x361C0E },
                 0xFFD23A, 0xF49E0E, 0xC66E04, 0x1EB8FF };
    }
    if (id == "bass-bro") {
        return { "bass-bro", 0xCE1032, 0xA40824, 0x6E0416, 0xFF6B86, 0.38,
                 { 0x168BF6, 0x095BC4 },
                 { 0x28262C, 0x17161A, 0x0B0A0E }, { 0x28262C, 0x17161A, 0x0B0A0E },
                 0xCE1032, 0xA40824, 0x6E0416, 0x1EB8FF };
    }
    if (id == "golden-shrimp") {
        return { "golden-shrimp", 0xFFE03E, 0xFFC416, 0xE29606, 0xFF8832, 0.42,
                 { 0x1E1C1E, 0x0B0A0C },
                 { 0xFA4C3A, 0xDE2618, 0xA4120A }, { 0xFA4C3A, 0xDE2618, 0xA4120A },
                 0xFFE03E, 0xFFC416, 0xE29606, 0x1EB8FF };
    }
    if (id == "green-apple") {
        return { "green-apple", 0x8EE82E, 0x66C416, 0x3D9008, 0xEE9E12, 0.96,
                 { 0x1E1C1E, 0x0B0A0C },
                 { 0x34965A, 0x1F7442, 0x114B28 }, { 0x845638, 0x5E3820, 0x3C2010 },
                 0x8EE82E, 0x66C416, 0x3D9008, 0x1EB8FF };
    }
    if (id == "banana-bro") {
        return { "banana-bro", 0xFFE648, 0xF8C81C, 0xD89A08, 0xFF9666, 0.38,
                 { 0x1E1C1E, 0x0B0A0C },
                 { 0x7C634A, 0x5C4734, 0x3D2E20 }, { 0x7C634A, 0x5C4734, 0x3D2E20 },
                 0xFFE648, 0xF8C81C, 0xD89A08, 0x1EB8FF };
    }
    if (id == "watermelon-bro") {
        return { "watermelon-bro", 0xFA383C, 0xDE1E24, 0xAE0D16, 0xFF8C94, 0.30,
                 { 0x1E1C1E, 0x0B0A0C },
                 { 0x88E8A6, 0x5FD484, 0x36A45A }, { 0x38A852, 0x238238, 0x145B24 },
                 0x88E8A6, 0x5FD484, 0x36A45A, 0x1EB8FF };
    }
    return { "bubu-orange", 0xFF8822, 0xE86209, 0xBA4203, 0xFF6B78, 0.56,
             { 0x1D8DF2, 0x0857B8 },
             { 0x88DA28, 0x4EA912, 0x2B6F08 }, { 0x88DA28, 0x4EA912, 0x2B6F08 },
             0xFF8822, 0xE86209, 0xBA4203, 0x1EB8FF };
}

inline PtD projectHead3D(double x, double y, double z, double yawRad, double pitchRad) {
    kurorig::Vec2 q = kurorig::projectHead3D((float)x, (float)y, (float)z, (float)yawRad, (float)pitchRad);
    return { (double)q.x, (double)q.y };
}

inline void quadTo(cairo_t* cr, double x0, double y0, double qx, double qy, double x1, double y1) {
    cairo_curve_to(cr, x0 + (2.0 / 3.0) * (qx - x0), y0 + (2.0 / 3.0) * (qy - y0),
                   x1 + (2.0 / 3.0) * (qx - x1), y1 + (2.0 / 3.0) * (qy - y1), x1, y1);
}

inline void roundedRect(cairo_t* cr, double x, double y, double w, double h, double r) {
    double rr = std::min(r, std::min(w * 0.5, h * 0.5));
    cairo_new_path(cr);
    cairo_move_to(cr, x + rr, y);
    cairo_line_to(cr, x + w - rr, y);
    quadTo(cr, x + w - rr, y, x + w, y, x + w, y + rr);
    cairo_line_to(cr, x + w, y + h - rr);
    quadTo(cr, x + w, y + h - rr, x + w, y + h, x + w - rr, y + h);
    cairo_line_to(cr, x + rr, y + h);
    quadTo(cr, x + rr, y + h, x, y + h, x, y + h - rr);
    cairo_line_to(cr, x, y + rr);
    quadTo(cr, x, y + rr, x, y, x + rr, y);
    cairo_close_path(cr);
}

inline void traceSmoothClosed(cairo_t* cr, const std::vector<PtD>& pts) {
    size_t n = pts.size();
    if (n < 3) return;
    PtD prev = { (pts[n - 1].x + pts[0].x) * 0.5, (pts[n - 1].y + pts[0].y) * 0.5 };
    cairo_new_path(cr);
    cairo_move_to(cr, prev.x, prev.y);
    for (size_t i = 0; i < n; ++i) {
        const PtD& next = pts[(i + 1) % n];
        PtD mid = { (pts[i].x + next.x) * 0.5, (pts[i].y + next.y) * 0.5 };
        quadTo(cr, prev.x, prev.y, pts[i].x, pts[i].y, mid.x, mid.y);
        prev = mid;
    }
    cairo_close_path(cr);
}

// Exact 160x160 coral-fleece wool tile matching macOS `livePlushFleeceTile`, composited via native Cairo SOFT_LIGHT 0.78!
inline cairo_surface_t* fleeceTile() {
    static cairo_surface_t* tile = nullptr;
    if (tile) return tile;
    constexpr int sz = 160;
    tile = cairo_image_surface_create(CAIRO_FORMAT_ARGB32, sz, sz);
    cairo_t* c = cairo_create(tile);
    cairo_set_antialias(c, CAIRO_ANTIALIAS_BEST);
    cairo_set_source_rgba(c, 0.50, 0.50, 0.50, 1.0);
    cairo_paint(c);
    uint64_t seed = 0x57A98E1BB0B02026ULL;
    auto rnd = [&]() -> double {
        seed = seed * 6364136223846793005ULL + 1442695040888963407ULL;
        return (double)((seed >> 33) & 0x7FFFFFFFULL) / (double)0x7FFFFFFFULL;
    };
    for (int i = 0; i < 1100; ++i) {
        double x = rnd() * sz, y = rnd() * sz, r = 1.4 + rnd() * 1.4;
        bool bright = rnd() > 0.48;
        double v = bright ? (0.68 + rnd() * 0.16) : (0.28 + rnd() * 0.14);
        cairo_set_source_rgba(c, v, v, v, 0.30);
        for (int ox = -sz; ox <= sz; ox += sz) {
            for (int oy = -sz; oy <= sz; oy += sz) {
                double px = x + ox, py = y + oy;
                if (px + r >= 0 && px - r <= sz && py + r >= 0 && py - r <= sz) {
                    cairo_arc(c, px, py, r, 0, 6.28318530717958);
                    cairo_fill(c);
                }
            }
        }
    }
    cairo_set_line_cap(c, CAIRO_LINE_CAP_ROUND);
    for (int i = 0; i < 2600; ++i) {
        double x0 = rnd() * sz, y0 = rnd() * sz, len = 1.5 + rnd() * 1.6, ang = rnd() * 6.28318530717958;
        double dx = std::cos(ang) * len, dy = std::sin(ang) * len;
        bool bright = rnd() > 0.45;
        double v = bright ? (0.86 + rnd() * 0.14) : (0.14 + rnd() * 0.16);
        cairo_set_source_rgba(c, v, v, v, bright ? 0.42 : 0.32);
        cairo_set_line_width(c, 0.85 + rnd() * 0.55);
        for (int ox = -sz; ox <= sz; ox += sz) {
            for (int oy = -sz; oy <= sz; oy += sz) {
                double sx = x0 + ox, sy = y0 + oy;
                if (std::max(sx, sx + dx) >= -3 && std::min(sx, sx + dx) <= sz + 3 &&
                    std::max(sy, sy + dy) >= -3 && std::min(sy, sy + dy) <= sz + 3) {
                    cairo_move_to(c, sx, sy);
                    cairo_line_to(c, sx + dx, sy + dy);
                    cairo_stroke(c);
                }
            }
        }
    }
    cairo_destroy(c);
    return tile;
}

inline void paintFleeceGrain(cairo_t* cr, double cx, double cy, double sx, double sy) {
    cairo_surface_t* tile = fleeceTile();
    if (!tile) return;
    cairo_save(cr);
    cairo_translate(cr, cx, cy);
    constexpr double kTileScale = 46.0 / 160.0;
    cairo_scale(cr, std::max(0.55, sx) * kTileScale, std::max(0.55, sy) * kTileScale);
    cairo_set_operator(cr, CAIRO_OPERATOR_SOFT_LIGHT);
    cairo_pattern_t* pat = cairo_pattern_create_for_surface(tile);
    cairo_pattern_set_extend(pat, CAIRO_EXTEND_REPEAT);
    cairo_set_source(cr, pat);
    cairo_paint_with_alpha(cr, 0.78);
    cairo_pattern_destroy(pat);
    cairo_restore(cr);
}

// MARK: - 8 Approved Character Silhouettes (1:1 with macOS MojoRenderer.swift)

inline void traceBallPath(cairo_t* cr, double topY, double botY, double w, double lieS) {
    double h = botY - topY, cy = topY + h * (0.50 + lieS * 0.04);
    double hUp = cy - topY, hLo = botY - cy, wUp = w * (0.99 - lieS * 0.03), wLo = w;
    constexpr int n = 64;
    std::vector<PtD> pts; pts.reserve(n);
    for (int i = 0; i < n; ++i) {
        double th = (double)i / n * 6.28318530717958, s = std::sin(th), c = std::cos(th);
        double rx = c >= 0 ? wUp : wLo, ry = c >= 0 ? hUp : hLo;
        double fuzz = 0.50 + 0.30 * std::sin(i * 2.7 + 0.4) + 0.20 * std::cos(i * 5.3);
        double bump = (i % 2 == 0) ? (0.16 + fuzz * 0.14) : -(0.05 + fuzz * 0.04);
        pts.push_back({ s * (rx + bump), cy - c * (ry + bump) });
    }
    traceSmoothClosed(cr, pts);
}

inline void traceRealApplePath(cairo_t* cr, double topY, double botY, double w, double lieS) {
    double h = botY - topY, dimpleY = topY + h * (0.034 - lieS * 0.012), cheekY = topY + h * (0.48 + lieS * 0.04);
    cairo_new_path(cr);
    cairo_move_to(cr, 0, dimpleY);
    cairo_curve_to(cr, w * 0.15, dimpleY, w * 0.28, topY, w * 0.44, topY);
    cairo_curve_to(cr, w * 0.78, topY, w * 1.02, topY + h * 0.22, w * 1.01, cheekY);
    cairo_curve_to(cr, w * 1.00, topY + h * 0.78, w * 0.56, botY + 1, 0, botY);
    cairo_curve_to(cr, -w * 0.56, botY + 1, -w * 1.00, topY + h * 0.78, -w * 1.01, cheekY);
    cairo_curve_to(cr, -w * 1.02, topY + h * 0.22, -w * 0.78, topY, -w * 0.44, topY);
    cairo_curve_to(cr, -w * 0.28, topY, -w * 0.15, dimpleY, 0, dimpleY);
    cairo_close_path(cr);
}

inline void traceWatermelonPath(cairo_t* cr, double topY, double botY, double w, double lieS) {
    double h = botY - topY, topMidY = topY + h * (0.04 + lieS * 0.05), cornerY = topMidY + h * 0.14, drop = botY - cornerY;
    cairo_new_path(cr);
    cairo_move_to(cr, -w * 0.90, topMidY + 1.5);
    quadTo(cr, -w * 0.90, topMidY + 1.5, 0, topMidY - 2.5, w * 0.90, topMidY + 1.5);
    cairo_curve_to(cr, w * 0.99, topMidY + 2, w * 1.01, cornerY - 4, w, cornerY);
    cairo_curve_to(cr, w * 0.99, cornerY + drop * 0.56, w * 0.55, botY, 0, botY);
    cairo_curve_to(cr, -w * 0.55, botY, -w * 0.99, cornerY + drop * 0.56, -w, cornerY);
    cairo_curve_to(cr, -w * 1.01, cornerY - 4, -w * 0.99, topMidY + 2, -w * 0.90, topMidY + 1.5);
    cairo_close_path(cr);
}

inline void traceBananaPath(cairo_t* cr, double topY, double botY, double w, double lieS) {
    double h = botY - topY;
    double tax = -w * 0.96, tay = topY + h * (0.54 + lieS * 0.07);
    double tusx = -w * 0.78, tusy = topY + h * (0.535 + lieS * 0.07);
    double nlx = w * 0.36, nly = topY + h * (0.08 + lieS * 0.08);
    double nrx = w * 0.72, nry = topY + h * (0.08 + lieS * 0.08);
    double slimBot = botY - h * 0.065;
    double lbx = -w * 0.74, lby = topY + h * (0.76 + lieS * 0.04);
    cairo_new_path(cr);
    cairo_move_to(cr, tax, tay);
    cairo_curve_to(cr, -w * 0.92, topY + h * (0.485 + lieS * 0.072), -w * 0.85, topY + h * (0.505 + lieS * 0.071), tusx, tusy);
    cairo_curve_to(cr, -w * 0.56, topY + h * (0.625 + lieS * 0.062), -w * 0.04, topY + h * (0.60 + lieS * 0.06), w * 0.14, topY + h * (0.48 + lieS * 0.06));
    cairo_curve_to(cr, w * 0.28, topY + h * (0.37 + lieS * 0.06), w * 0.36, topY + h * (0.22 + lieS * 0.07), nlx, nly);
    quadTo(cr, nlx, nly, w * 0.54, topY + h * (0.05 + lieS * 0.08), nrx, nry);
    cairo_curve_to(cr, w * 0.84, topY + h * (0.24 + lieS * 0.06), w * 0.84, topY + h * (0.37 + lieS * 0.05), w * 0.74, topY + h * (0.50 + lieS * 0.04));
    cairo_curve_to(cr, w * 0.62, topY + h * 0.79, w * 0.34, slimBot + 1, -w * 0.04, slimBot);
    cairo_curve_to(cr, -w * 0.36, slimBot - 0.5, -w * 0.58, topY + h * (0.87 + lieS * 0.02), lbx, lby);
    cairo_curve_to(cr, -w * 0.87, topY + h * (0.68 + lieS * 0.05), -w * 1.00, topY + h * (0.60 + lieS * 0.065), tax, tay);
    cairo_close_path(cr);
}

inline void traceAcousticGuitarPath(cairo_t* cr, double topY, double botY, double w, double lieS) {
    double h = botY - topY, upperY = topY + h * (0.20 + lieS * 0.04), waistY = topY + h * 0.43, lowerY = topY + h * 0.74;
    cairo_new_path(cr);
    cairo_move_to(cr, 0, topY);
    cairo_curve_to(cr, w * 0.56, topY, w * 0.84, topY + h * 0.07, w * 0.82, upperY);
    cairo_curve_to(cr, w * 0.80, topY + h * 0.33, w * 0.64, topY + h * 0.38, w * 0.66, waistY);
    cairo_curve_to(cr, w * 0.70, topY + h * 0.50, w * 1.02, topY + h * 0.56, w * 1.02, lowerY);
    cairo_curve_to(cr, w * 1.01, botY - h * 0.04, w * 0.52, botY + 1, 0, botY);
    cairo_curve_to(cr, -w * 0.52, botY + 1, -w * 1.01, botY - h * 0.04, -w * 1.02, lowerY);
    cairo_curve_to(cr, -w * 1.02, topY + h * 0.56, -w * 0.70, topY + h * 0.50, -w * 0.66, waistY);
    cairo_curve_to(cr, -w * 0.64, topY + h * 0.38, -w * 0.80, topY + h * 0.33, -w * 0.82, upperY);
    cairo_curve_to(cr, -w * 0.84, topY + h * 0.07, -w * 0.56, topY, 0, topY);
    cairo_close_path(cr);
}

inline void traceBassBodyPath(cairo_t* cr, double topY, double botY, double w, double lieS) {
    double h = botY - topY;
    cairo_new_path(cr);
    cairo_move_to(cr, -w * 0.42, topY + h * (0.04 + lieS * 0.04));
    cairo_curve_to(cr, -w * 0.24, topY + h * (0.04 + lieS * 0.04), -w * 0.20, topY + h * 0.22, -w * 0.14, topY + h * 0.24);
    cairo_curve_to(cr, -w * 0.02, topY + h * 0.26, w * 0.16, topY + h * 0.26, w * 0.32, topY + h * 0.24);
    cairo_curve_to(cr, w * 0.48, topY + h * 0.22, w * 0.58, topY + h * 0.12, w * 0.76, topY + h * (0.14 + lieS * 0.03));
    cairo_curve_to(cr, w * 0.94, topY + h * 0.16, w * 0.96, topY + h * 0.32, w * 0.80, topY + h * 0.42);
    cairo_curve_to(cr, w * 0.70, topY + h * 0.48, w * 0.70, topY + h * 0.54, w * 0.80, topY + h * 0.62);
    cairo_curve_to(cr, w * 0.96, topY + h * 0.74, w * 0.86, botY - h * 0.02, w * 0.34, botY);
    cairo_curve_to(cr, 0, botY + 1, -w * 0.68, botY + 2, -w * 0.94, topY + h * 0.84);
    cairo_curve_to(cr, -w * 1.12, topY + h * 0.70, -w * 1.00, topY + h * 0.52, -w * 0.78, topY + h * 0.42);
    cairo_curve_to(cr, -w * 0.68, topY + h * 0.34, -w * 0.80, topY + h * 0.22, -w * 0.74, topY + h * (0.12 + lieS * 0.04));
    cairo_curve_to(cr, -w * 0.68, topY + h * (0.03 + lieS * 0.04), -w * 0.56, topY + h * (0.03 + lieS * 0.04), -w * 0.42, topY + h * (0.04 + lieS * 0.04));
    cairo_close_path(cr);
}

inline void traceGoldenShrimpPath(cairo_t* cr, double topY, double botY, double w, double lieS) {
    double h = botY - topY, eqY = topY + h * (0.52 + lieS * 0.03), drop = botY - eqY;
    cairo_new_path(cr);
    cairo_move_to(cr, -w * 0.42, topY);
    cairo_curve_to(cr, -w * 0.06, topY + h * 0.01, w * 0.09, topY + h * 0.14, w * 0.05, topY + h * 0.30);
    cairo_curve_to(cr, w * 0.03, topY + h * 0.42, -w * 0.01, topY + h * 0.49, 0, topY + h * 0.56);
    cairo_curve_to(cr, w * 0.04, topY + h * 0.67, w * 0.25, topY + h * 0.66, w * 0.32, topY + h * 0.54);
    cairo_curve_to(cr, w * 0.38, topY + h * 0.46, w * 0.38, topY + h * 0.37, w * 0.36, topY + h * 0.30);
    cairo_curve_to(cr, w * 0.45, topY + h * 0.26, w * 0.55, topY + h * 0.24, w * 0.64, topY + h * 0.24);
    cairo_curve_to(cr, w * 0.77, topY + h * 0.30, w * 0.88, eqY - drop * 0.32, w * 0.88, eqY);
    cairo_curve_to(cr, w * 0.88, eqY + drop * 0.58, w * 0.46, botY, -w * 0.04, botY);
    cairo_curve_to(cr, -w * 0.56, botY, -w * 0.97, eqY + drop * 0.56, -w * 0.97, topY + h * (0.49 + lieS * 0.03));
    cairo_curve_to(cr, -w * 0.97, topY + h * 0.20, -w * 0.76, topY - h * 0.01, -w * 0.42, topY);
    cairo_close_path(cr);
}

inline void traceBodyById(cairo_t* cr, const std::string& id, double topY, double botY, double w, double lieS) {
    if (id == "green-apple") traceRealApplePath(cr, topY, botY, w, lieS);
    else if (id == "watermelon-bro") traceWatermelonPath(cr, topY, botY, w, lieS);
    else if (id == "banana-bro") traceBananaPath(cr, topY, botY, w, lieS);
    else if (id == "acoustic-guitar") traceAcousticGuitarPath(cr, topY, botY, w, lieS);
    else if (id == "bass-bro") traceBassBodyPath(cr, topY, botY, w, lieS);
    else if (id == "golden-shrimp") traceGoldenShrimpPath(cr, topY, botY, w, lieS);
    else traceBallPath(cr, topY, botY, w, lieS);
}

inline void traceLeaf3Wave(cairo_t* cr, double len, double hw, int variant) {
    double l1 = (variant == 0 ? 0.50 : (variant == 2 ? 0.64 : 0.58)) * hw;
    double l2 = (variant == 0 ? 0.92 : (variant == 2 ? 1.08 : 1.00)) * hw;
    double l3 = (variant == 0 ? 0.80 : (variant == 2 ? 0.98 : 0.88)) * hw;
    double r1 = (variant == 0 ? 0.58 : (variant == 2 ? 0.52 : 0.56)) * hw;
    double r2 = (variant == 0 ? 1.04 : (variant == 2 ? 0.94 : 0.98)) * hw;
    double r3 = (variant == 0 ? 0.92 : (variant == 2 ? 0.84 : 0.88)) * hw;
    double crown = (variant == 0 ? 0.58 : (variant == 2 ? 0.72 : 0.64)) * hw;
    double tipTilt = (variant == 0 ? -0.10 : (variant == 2 ? 0.14 : 0.05)) * hw;
    double stemHalf = std::max(3.0, hw * 0.25);
    cairo_new_path(cr);
    cairo_move_to(cr, -stemHalf, 2.0);
    cairo_curve_to(cr, -l1 * 0.78, -len * 0.14, -l2 * 0.94, -len * 0.28, -l2 * 0.92, -len * 0.44);
    cairo_curve_to(cr, -l2 * 1.12, -len * 0.58, -l3 * 1.10, -len * 0.76, -l3 * 0.86, -len * 0.88);
    cairo_curve_to(cr, -crown * 0.92, -len * 1.02, -crown * 0.34 + tipTilt, -len * 1.03, tipTilt, -len);
    cairo_curve_to(cr, crown * 0.38 + tipTilt, -len * 1.03, crown * 0.95, -len * 1.01, r3 * 0.88, -len * 0.87);
    cairo_curve_to(cr, r3 * 1.12, -len * 0.75, r2 * 1.10, -len * 0.57, r2 * 0.92, -len * 0.43);
    cairo_curve_to(cr, r2 * 0.94, -len * 0.27, r1 * 0.82, -len * 0.13, stemHalf, 2.0);
    cairo_close_path(cr);
}

inline void traceOvalLeaf(cairo_t* cr, double len, double hw) {
    double stemHalf = std::max(3.2, hw * 0.22);
    cairo_new_path(cr);
    cairo_move_to(cr, -stemHalf, 2.0);
    cairo_curve_to(cr, -hw * 0.86, -len * 0.14, -hw * 1.08, -len * 0.48, -hw * 0.78, -len * 0.78);
    cairo_curve_to(cr, -hw * 0.50, -len * 0.98, -hw * 0.20, -len * 1.02, 0, -len);
    cairo_curve_to(cr, hw * 0.20, -len * 1.02, hw * 0.50, -len * 0.98, hw * 0.78, -len * 0.78);
    cairo_curve_to(cr, hw * 1.08, -len * 0.48, hw * 0.86, -len * 0.14, stemHalf, 2.0);
    cairo_close_path(cr);
}

// MARK: - Velvet Cushion Shading & Wool Nap Grain

template <typename TraceFn>
inline void fillVelvet(cairo_t* cr, TraceFn traceFn, double bx, double by, double bw, double bh,
                       uint32_t cTop, uint32_t cMid, uint32_t cBot, uint32_t cEdge,
                       double surfX, double surfY, double surfSX, double surfSY, bool withShadow = false) {
    if (withShadow) {
        cairo_save(cr);
        cairo_translate(cr, 0.0, 2.8);
        traceFn();
        cairo_set_source_rgba(cr, 0, 0, 0, 0.16);
        cairo_fill(cr);
        cairo_restore(cr);
    }
    double cx = bx + bw * 0.5, cy = by + bh * 0.5, rad = std::max(bw, bh) * 0.74;
    cairo_save(cr);
    traceFn();
    cairo_clip(cr);
    setHex(cr, cBot);
    cairo_paint(cr);
    double lx = cx - bw * 0.14 + surfX * 0.35, ly = cy - bh * 0.18 + surfY * 0.25;
    cairo_pattern_t* rg = cairo_pattern_create_radial(lx, ly, 0.0, cx, cy, rad);
    addStopHex(rg, 0.0, cTop);
    addStopHex(rg, 0.56, cMid);
    addStopHex(rg, 1.0, cBot);
    cairo_set_source(cr, rg);
    cairo_paint(cr);
    cairo_pattern_destroy(rg);

    double px = cx - bw * 0.10 + surfX * 0.22, py = cy - bh * 0.18 + surfY * 0.16;
    cairo_pattern_t* pf = cairo_pattern_create_radial(px, py, 0.0, px, py, bw * 0.44);
    cairo_pattern_add_color_stop_rgba(pf, 0.0, 1, 1, 1, 0.17);
    cairo_pattern_add_color_stop_rgba(pf, 0.55, 1, 1, 1, 0.05);
    cairo_pattern_add_color_stop_rgba(pf, 1.0, 1, 1, 1, 0.0);
    cairo_set_source(cr, pf);
    cairo_paint(cr);
    cairo_pattern_destroy(pf);

    paintFleeceGrain(cr, cx + surfX, cy + surfY, surfSX, surfSY);
    cairo_restore(cr);

    cairo_save(cr);
    traceFn();
    setHex(cr, cEdge, 0.38);
    cairo_set_line_width(cr, 1.4);
    cairo_set_line_join(cr, CAIRO_LINE_JOIN_ROUND);
    cairo_stroke(cr);
    cairo_restore(cr);
}

template <typename TraceFn>
inline void drawPlushStem(cairo_t* cr, TraceFn traceFn, double bx, double by, double bw, double bh, const uint32_t cols[3]) {
    cairo_save(cr);
    traceFn();
    cairo_clip(cr);
    cairo_pattern_t* lg = cairo_pattern_create_linear(bx, by, bx + bw, by + bh);
    addStopHex(lg, 0.0, cols[0]);
    addStopHex(lg, 0.55, cols[1]);
    addStopHex(lg, 1.0, cols[2]);
    cairo_set_source(cr, lg);
    cairo_paint(cr);
    cairo_pattern_destroy(lg);
    paintFleeceGrain(cr, bx + bw * 0.5, by + bh * 0.5, 0.85, 0.85);
    cairo_restore(cr);
    cairo_save(cr);
    traceFn();
    setHex(cr, cols[2], 0.45);
    cairo_set_line_width(cr, 1.15);
    cairo_stroke(cr);
    cairo_restore(cr);
}

template <typename TraceFn>
inline void drawThickLeaf(cairo_t* cr, TraceFn traceFn, double len, double hw,
                          const uint32_t cols[3], bool drawCrease, bool dropShadow, int variant) {
    if (dropShadow) {
        cairo_save(cr);
        cairo_translate(cr, -1.5, 2.0);
        traceFn();
        setHex(cr, cols[2], 0.36);
        cairo_fill(cr);
        cairo_restore(cr);
    }
    cairo_save(cr);
    traceFn();
    cairo_clip(cr);
    setHex(cr, cols[2]);
    cairo_paint(cr);
    cairo_save(cr);
    cairo_translate(cr, -1.6, -1.8);
    cairo_scale(cr, 0.86, 0.90);
    traceFn();
    setHex(cr, cols[1]);
    cairo_fill(cr);
    cairo_restore(cr);

    cairo_pattern_t* dg = cairo_pattern_create_radial(-hw * 0.22, -len * 0.60, 0.0, -hw * 0.22, -len * 0.60, std::max(hw, len * 0.48));
    addStopHex(dg, 0.0, cols[0], 1.0);
    addStopHex(dg, 0.58, cols[1], 0.92);
    addStopHex(dg, 1.0, cols[2], 0.0);
    cairo_set_source(cr, dg);
    cairo_paint(cr);
    cairo_pattern_destroy(dg);

    if (drawCrease) {
        double bendOff = (variant == 0 ? -0.06 : (variant == 2 ? 0.08 : 0.05)) * hw;
        cairo_set_line_cap(cr, CAIRO_LINE_CAP_ROUND);
        cairo_new_path(cr);
        cairo_move_to(cr, hw * 0.04, -len * 0.08);
        quadTo(cr, hw * 0.04, -len * 0.08, hw * 0.14 + bendOff, -len * 0.44, hw * 0.08 + bendOff, -len * 0.76);
        setHex(cr, cols[2], 0.62); cairo_set_line_width(cr, 2.6); cairo_stroke_preserve(cr);
        setHex(cr, cols[2], 0.82); cairo_set_line_width(cr, 1.25); cairo_stroke(cr);
    }
    traceFn();
    setHex(cr, cols[2], 0.36); cairo_set_line_width(cr, 2.4); cairo_stroke(cr);
    paintFleeceGrain(cr, 0, -len * 0.5, 0.85, 0.85);
    cairo_restore(cr);

    cairo_save(cr);
    traceFn();
    setHex(cr, cols[2], 0.42); cairo_set_line_width(cr, 1.35); cairo_stroke(cr);
    cairo_restore(cr);
}

// MARK: - Character Details, Body Attachments, Bubu Leaves

struct BodyMetrics { double baseW, baseH, topDrop; };

inline BodyMetrics bodyMetricsFor(const std::string& id) {
    if (id == "green-apple")     return { 55.5,  92.0, 46.0 };
    if (id == "watermelon-bro")  return { 67.5,  90.0, 43.0 };
    if (id == "banana-bro")      return { 69.5, 120.0, 60.0 };
    if (id == "acoustic-guitar") return { 49.0,  98.0, 48.0 };
    if (id == "bass-bro")        return { 50.0,  96.0, 47.0 };
    if (id == "golden-shrimp")   return { 58.5,  95.0, 47.0 };
    return { 51.0, 95.0, 48.0 };
}

inline void drawWatermelonInterior(cairo_t* cr, double topY, double botY, double w, double lieS,
                                   const LivePalette& pal, double sx, double sy, double sSX, double sSY) {
    double h = botY - topY;
    auto trOuter = [&]() { traceWatermelonPath(cr, topY, botY, w, lieS); };
    cairo_save(cr);
    trOuter(); cairo_clip(cr);
    fillVelvet(cr, trOuter, -w, topY, w * 2, h, 0x38A852, 0x238238, 0x145B24, 0x238238, sx, sy, sSX, sSY);
    auto trMint = [&]() { traceWatermelonPath(cr, topY - 2, botY - 2.8, w - 2.6, lieS); };
    fillVelvet(cr, trMint, -w, topY, w * 2, h, pal.leaf[0], pal.leaf[1], pal.leaf[2], pal.leaf[1], sx, sy, sSX, sSY);
    double fIn = std::max(11.0, w * 0.195);
    auto trFlesh = [&]() { traceWatermelonPath(cr, topY - 4, botY - fIn, w - fIn * 0.94, lieS); };
    fillVelvet(cr, trFlesh, -w, topY, w * 2, h, pal.top, pal.mid, pal.bottom, pal.mid, sx, sy, sSX, sSY);
    trFlesh(); cairo_clip(cr);
    const double drops[2][4] = { { -w * 0.60, topY + h * 0.30, -0.06, 0.96 }, { w * 0.60, topY + h * 0.21, 0.04, 1.06 } };
    for (int i = 0; i < 2; ++i) {
        cairo_save(cr);
        cairo_translate(cr, drops[i][0] + sx * 0.60, drops[i][1] + sy * 0.50);
        cairo_rotate(cr, drops[i][2]); cairo_scale(cr, drops[i][3], drops[i][3]);
        cairo_new_path(cr);
        cairo_move_to(cr, 0, -8.5);
        cairo_curve_to(cr, 2.2, -4, 4.8, 0.5, 4.4, 4.5);
        cairo_curve_to(cr, 4, 7.4, 2.2, 8.2, 0, 8.2);
        cairo_curve_to(cr, -2.2, 8.2, -4, 7.4, -4.4, 4.5);
        cairo_curve_to(cr, -4.8, 0.5, -2.2, -4, 0, -8.5);
        cairo_close_path(cr);
        setHex(cr, 0xF8FAFC); cairo_fill_preserve(cr);
        setHex(cr, 0xD2DAE4, 0.85); cairo_set_line_width(cr, 1.1); cairo_stroke(cr);
        cairo_restore(cr);
    }
    cairo_restore(cr);
    trOuter(); setHex(cr, pal.leaf[1], 0.42); cairo_set_line_width(cr, 1.4); cairo_stroke(cr);
}

inline void drawAcousticGuitarInterior(cairo_t* cr, double topY, double botY, double w, double lieS,
                                       const LivePalette& pal, double sx, double sy, double sSX, double sSY) {
    double h = botY - topY;
    auto trOuter = [&]() { traceAcousticGuitarPath(cr, topY, botY, w, lieS); };
    cairo_save(cr);
    trOuter(); cairo_clip(cr);
    fillVelvet(cr, trOuter, -w * 1.05, topY, w * 2.1, h, pal.leaf[0], pal.leaf[1], pal.leaf[2], pal.leaf[2], sx, sy, sSX, sSY);
    auto trTop = [&]() { traceAcousticGuitarPath(cr, topY + 3.8, botY - 4.2, w - 4.2, lieS); };
    fillVelvet(cr, trTop, -w * 1.05, topY, w * 2.1, h, pal.top, pal.mid, pal.bottom, pal.mid, sx, sy, sSX, sSY);
    trTop(); cairo_clip(cr);
    double shX = sx * 0.45, shY = topY + h * 0.25 + sy * 0.35;
    auto rotOval = [&](double cx, double cy, double rx, double ry, double rad) {
        cairo_save(cr);
        cairo_translate(cr, cx, cy); cairo_rotate(cr, rad); cairo_scale(cr, rx, ry);
        cairo_arc(cr, 0, 0, 1.0, 0, 6.28318530717958);
        setHex(cr, 0x422210, 0.92); cairo_fill(cr);
        cairo_restore(cr);
    };
    rotOval(shX + 20.5, shY + 3, 5.2, 10.5, -0.22);
    rotOval(shX + 14.5, shY + 14, 3.8, 5.2, 0.35);
    rotOval(shX + 22.0, shY + 18, 2.8, 6.0, -0.10);
    cairo_arc(cr, shX, shY, 15.2, 0, 6.28318530717958);
    setHex(cr, 0x56311A); cairo_fill_preserve(cr);
    setHex(cr, 0x331A0C); cairo_set_line_width(cr, 2.2); cairo_stroke(cr);
    cairo_arc(cr, shX, shY, 13.0, 0, 6.28318530717958);
    setHex(cr, 0xE8C490, 0.65); cairo_set_line_width(cr, 1.0); cairo_stroke(cr);
    setHex(cr, 0x6A3F24); cairo_rectangle(cr, shX - 9.2, topY - 4, 18.4, (shY - topY) + 5); cairo_fill(cr);
    setHex(cr, 0xFFFFFF, 0.90); cairo_set_line_width(cr, 1.25);
    for (int s = 0; s < 4; ++s) {
        double u = (s - 1.5) / 1.5;
        cairo_move_to(cr, shX + u * 6.2, topY - 4);
        cairo_line_to(cr, shX + u * 5.8, shY + 14.5);
        cairo_stroke(cr);
    }
    double brY = botY - h * 0.165 + sy * 0.36;
    cairo_new_path(cr);
    cairo_move_to(cr, shX - 21.5, brY - 5);
    quadTo(cr, shX - 21.5, brY - 5, shX, brY - 2, shX + 21.5, brY - 5);
    quadTo(cr, shX + 21.5, brY - 5, shX + 22, brY + 2, shX + 15.5, brY + 4.5);
    quadTo(cr, shX + 15.5, brY + 4.5, shX, brY + 12.5, shX - 15.5, brY + 4.5);
    quadTo(cr, shX - 15.5, brY + 4.5, shX - 22, brY + 2, shX - 21.5, brY - 5);
    cairo_close_path(cr);
    setHex(cr, 0x8B5939); cairo_fill_preserve(cr);
    setHex(cr, 0x4B2A15); cairo_set_line_width(cr, 1.8); cairo_stroke(cr);
    roundedRect(cr, shX - 10.5, brY + 0.5, 21, 3.6, 1.6);
    setHex(cr, 0x3B2010); cairo_fill(cr);
    setHex(cr, 0xFFFFFF); cairo_set_line_width(cr, 1.8); cairo_set_line_cap(cr, CAIRO_LINE_CAP_ROUND);
    for (int p = -1; p <= 1; ++p) {
        cairo_move_to(cr, shX + p * 5.6, brY - 4); cairo_line_to(cr, shX + p * 5.6, brY + 0.2); cairo_stroke(cr);
    }
    cairo_restore(cr);
}

inline void drawCharacterBodyDetails(cairo_t* cr, const std::string& id, double topY, double botY, double w, double lieS,
                                     const LivePalette& pal, double sx, double sy) {
    double h = botY - topY, ox = sx * 0.45, oy = sy * 0.36;
    if (id == "green-apple") {
        double dimpleY = topY + h * 0.034;
        cairo_set_line_cap(cr, CAIRO_LINE_CAP_ROUND);
        setHex(cr, 0x2E7404, 0.22); cairo_set_line_width(cr, 1.4);
        cairo_move_to(cr, ox, dimpleY); cairo_line_to(cr, ox, topY + h * 0.34); cairo_stroke(cr);
        setHex(cr, 0xC6F878, 0.22); cairo_set_line_width(cr, 1.0);
        cairo_move_to(cr, ox + 1.4, dimpleY + 1); cairo_line_to(cr, ox + 1.4, topY + h * 0.32); cairo_stroke(cr);
        return;
    }
    if (id == "banana-bro") {
        cairo_set_line_cap(cr, CAIRO_LINE_CAP_ROUND);
        auto drawRidge = [&](auto fn) {
            cairo_save(cr); cairo_translate(cr, 0.4, 1.0);
            fn(); setHex(cr, 0xA84A04, 0.38); cairo_set_line_width(cr, 3.1); cairo_stroke(cr);
            cairo_restore(cr);
            fn(); setHex(cr, 0xEA7812, 0.96); cairo_set_line_width(cr, 2.2); cairo_stroke(cr);
        };
        drawRidge([&]() {
            cairo_new_path(cr);
            cairo_move_to(cr, -w * 0.74 + ox, topY + h * (0.68 + lieS * 0.04) + oy);
            cairo_curve_to(cr, -w * 0.48 + ox, botY - h * 0.145 + oy, -w * 0.04 + ox, botY - h * 0.115 + oy, w * 0.28 + ox, topY + h * 0.78 + oy);
        });
        drawRidge([&]() {
            cairo_new_path(cr);
            cairo_move_to(cr, w * 0.56 + ox, topY + h * 0.16 + oy);
            cairo_curve_to(cr, w * 0.68 + ox, topY + h * 0.28 + oy, w * 0.70 + ox, topY + h * 0.39 + oy, w * 0.64 + ox, topY + h * 0.48 + oy);
        });
        double stx = -w * 0.75, sty = topY + h * (0.46 + lieS * 0.07);
        double smx = -w * 0.79, smy = topY + h * (0.59 + lieS * 0.06);
        double sbx = -w * 0.87, sby = topY + h * (0.74 + lieS * 0.05);
        cairo_save(cr);
        cairo_new_path(cr);
        cairo_move_to(cr, stx, sty);
        quadTo(cr, stx, sty, smx, smy, sbx, sby);
        cairo_line_to(cr, -w * 1.15, topY + h * 0.82);
        cairo_line_to(cr, -w * 1.15, topY + h * 0.38);
        cairo_close_path(cr);
        cairo_clip(cr);
        double tx0 = -w * 1.04, ty0 = topY + h * (0.46 + lieS * 0.06), tw = w * 0.30, th = h * 0.28;
        cairo_pattern_t* tg = cairo_pattern_create_linear(tx0 + tw * 0.20, ty0, tx0 + tw, ty0 + th);
        addStopHex(tg, 0.0, pal.stem[0]); addStopHex(tg, 0.52, pal.stem[1]); addStopHex(tg, 1.0, pal.stem[2]);
        cairo_set_source(cr, tg); cairo_paint(cr); cairo_pattern_destroy(tg);
        paintFleeceGrain(cr, tx0 + tw * 0.5 + sx, ty0 + th * 0.5 + sy, 0.85, 0.85);
        cairo_restore(cr);
        cairo_new_path(cr); cairo_move_to(cr, stx, sty); quadTo(cr, stx, sty, smx, smy, sbx, sby);
        setHex(cr, 0x4A3626, 0.42); cairo_set_line_width(cr, 1.5); cairo_stroke(cr);
        return;
    }
    if (id == "bass-bro") {
        auto trPg = [&]() {
            cairo_new_path(cr);
            cairo_move_to(cr, -w * 0.34 + ox, topY + h * 0.24 + oy);
            cairo_curve_to(cr, 4 + ox, topY + h * 0.30 + oy, w * 0.56 + ox, topY + h * 0.18 + oy, w * 0.74 + ox, topY + h * 0.25 + oy);
            cairo_curve_to(cr, w * 0.86 + ox, topY + h * 0.32 + oy, w * 0.62 + ox, topY + h * 0.42 + oy, w * 0.62 + ox, topY + h * 0.52 + oy);
            cairo_curve_to(cr, w * 0.64 + ox, topY + h * 0.59 + oy, w * 0.84 + ox, topY + h * 0.65 + oy, w * 0.74 + ox, topY + h * 0.72 + oy);
            cairo_curve_to(cr, w * 0.64 + ox, topY + h * 0.80 + oy, w * 0.48 + ox, topY + h * 0.75 + oy, w * 0.36 + ox, topY + h * 0.69 + oy);
            cairo_curve_to(cr, w * 0.10 + ox, topY + h * 0.64 + oy, -w * 0.28 + ox, topY + h * 0.67 + oy, -w * 0.52 + ox, topY + h * 0.66 + oy);
            cairo_curve_to(cr, -w * 0.72 + ox, topY + h * 0.64 + oy, -w * 0.72 + ox, topY + h * 0.54 + oy, -w * 0.64 + ox, topY + h * 0.45 + oy);
            cairo_curve_to(cr, -w * 0.58 + ox, topY + h * 0.34 + oy, -w * 0.52 + ox, topY + h * 0.22 + oy, -w * 0.34 + ox, topY + h * 0.24 + oy);
            cairo_close_path(cr);
        };
        fillVelvet(cr, trPg, -w, topY, w * 2, h, 0xE21644, 0xC20E36, 0x980828, 0x980828, sx, sy, 1, 1);
        cairo_set_line_join(cr, CAIRO_LINE_JOIN_ROUND);
        trPg(); setHex(cr, 0x74041C, 0.62); cairo_set_line_width(cr, 3.0); cairo_stroke(cr);
        trPg(); setHex(cr, 0xEE3C68, 0.90); cairo_set_line_width(cr, 1.6); cairo_stroke(cr);
        double bx = sx * 0.52 - 1.0, by = botY - h * 0.205 + oy;
        cairo_save(cr);
        roundedRect(cr, bx - 17.5, by - 5.5, 35, 11.2, 4.8);
        setHex(cr, 0x161418); cairo_fill_preserve(cr); cairo_clip(cr);
        setHex(cr, 0xFFFFFF, 0.95); cairo_set_line_width(cr, 2.4);
        for (int k = -1; k <= 1; ++k) { cairo_move_to(cr, bx + k * 7.8, by - 6.2); cairo_line_to(cr, bx + k * 7.8, by + 6.2); cairo_stroke(cr); }
        cairo_restore(cr);
        roundedRect(cr, bx - 14.5, by + 8.6, 29, 3.4, 1.7);
        setHex(cr, 0xC6CCD6); cairo_fill_preserve(cr);
        setHex(cr, 0x4C4A52, 0.75); cairo_set_line_width(cr, 0.85); cairo_stroke(cr);
        return;
    }
    if (id == "golden-shrimp") {
        auto drawStripe = [&](double ax, double ay, double bx, double by, double tx, double ty) {
            auto trS = [&]() {
                cairo_new_path(cr);
                cairo_move_to(cr, ax, ay); cairo_line_to(cr, bx, by);
                quadTo(cr, bx, by, (bx + tx) * 0.5 + (ty - by) * 0.06, (by + ty) * 0.5 - (tx - bx) * 0.06, tx, ty);
                quadTo(cr, tx, ty, (ax + tx) * 0.5 - (ty - ay) * 0.06, (ay + ty) * 0.5 + (tx - ax) * 0.06, ax, ay);
                cairo_close_path(cr);
            };
            fillVelvet(cr, trS, -w, topY, w * 2, h, 0xFD8D20, 0xF27210, 0xCC5004, 0xCC5004, sx, sy, 1, 1);
        };
        drawStripe(-w * 1.06 + ox, topY + h * 0.59 + oy, -w * 0.90 + ox, topY + h * 0.80 + oy, -w * 0.32 + ox, topY + h * 0.65 + oy);
        drawStripe(-w * 0.62 + ox, botY + 6 + oy, -w * 0.24 + ox, botY + 6 + oy, -w * 0.08 + ox, topY + h * 0.71 + oy);
        drawStripe(-w * 0.02 + ox, botY + 6 + oy, w * 0.34 + ox, botY + 6 + oy, w * 0.14 + ox, topY + h * 0.68 + oy);
        drawStripe(w * 0.62 + ox, topY + h * 0.96 + oy, w * 0.96 + ox, topY + h * 0.70 + oy, w * 0.30 + ox, topY + h * 0.63 + oy);
        drawStripe(w * 1.06 + ox, topY + h * 0.57 + oy, w * 1.02 + ox, topY + h * 0.38 + oy, w * 0.32 + ox, topY + h * 0.46 + oy);
        auto trCap = [&]() {
            cairo_new_path(cr);
            cairo_move_to(cr, -w * 1.10 + ox, topY - 10); cairo_line_to(cr, w * 0.22 + ox, topY - 10); cairo_line_to(cr, w * 0.16 + ox, topY + h * 0.55 + oy);
            cairo_curve_to(cr, -w * 0.04 + ox, topY + h * 0.50 + oy, -w * 0.12 + ox, topY + h * 0.34 + oy, -w * 0.28 + ox, topY + h * 0.34 + oy);
            cairo_curve_to(cr, -w * 0.44 + ox, topY + h * 0.34 + oy, -w * 0.50 + ox, topY + h * 0.20 + oy, -w * 0.64 + ox, topY + h * 0.21 + oy);
            cairo_curve_to(cr, -w * 0.80 + ox, topY + h * 0.22 + oy, -w * 0.94 + ox, topY + h * 0.31 + oy, -w * 1.08 + ox, topY + h * 0.35 + oy);
            cairo_close_path(cr);
        };
        fillVelvet(cr, trCap, -w, topY, w * 1.4, h * 0.65, 0xFFF3AC, 0xFBE486, 0xE6C35A, 0xE6C35A, sx, sy, 1, 1);
    }
}

inline void drawBodyAttachments(cairo_t* cr, const std::string& id, double topY, double botY, double w, double lieS,
                                const CatPhysics& physics, const LivePalette& pal, double sOx,
                                bool outlineOnly, const RGBA& rimCol, double outlineW, bool isScruff) {
    double h = botY - topY, t = physics.time;
    double musicBounce = std::sin(physics.musicPhase * 2.0) * 0.12 * clampD(physics.musicIntensity, 0, 1);
    double twitch = physics.earTwitch.value * 0.045;
    double foldOut = clampD(physics.earFold.value, 0, 1.2);
    double squashLag = (1.0 - physics.bodySquash.value) * 0.55;
    auto strokeRim = [&]() {
        cairo_set_source_rgba(cr, rimCol.r, rimCol.g, rimCol.b, rimCol.a);
        cairo_set_line_width(cr, outlineW);
        cairo_set_line_join(cr, CAIRO_LINE_JOIN_ROUND);
        cairo_stroke(cr);
    };

    if (id == "banana-bro") {
        double bS = (w / 69.5) * 1.15;
        double crownX = w * 0.54, crownY = topY + h * (0.095 + lieS * 0.08);
        double crownRot = -0.04 + std::sin(t * 2.2) * 0.025 + musicBounce * 0.25;
        auto trStalk = [&]() {
            cairo_new_path(cr);
            cairo_move_to(cr, -12.0 * bS, 5.5);
            cairo_curve_to(cr, -13.4 * bS, -2 * bS, -17.4 * bS, -10.5 * bS, -15.4 * bS, -16.8 * bS);
            cairo_curve_to(cr, -9.8 * bS, -23 * bS, 9.5 * bS, -24 * bS, 15.2 * bS, -17.8 * bS);
            cairo_curve_to(cr, 17.6 * bS, -11.2 * bS, 14.0 * bS, -2 * bS, 12.2 * bS, 5.5);
            quadTo(cr, 12.2 * bS, 5.5, 0, 7.4, -12.0 * bS, 5.5);
            cairo_close_path(cr);
        };
        cairo_save(cr); cairo_translate(cr, crownX, crownY); cairo_rotate(cr, crownRot);
        if (outlineOnly) { trStalk(); strokeRim(); }
        else drawPlushStem(cr, trStalk, -18 * bS, -24 * bS, 36 * bS, 32 * bS, pal.stem);
        cairo_restore(cr);
        return;
    }

    if (id == "acoustic-guitar") {
        double gSc = isScruff ? 0.88 : 1.0, rot = std::sin(t * 2.35) * 0.032 + twitch * 1.1 + musicBounce * 0.55;
        double neckH = 32 * gSc, hsY = -neckH;
        auto trNeck = [&]() {
            cairo_new_path(cr);
            cairo_move_to(cr, -13.5, 18); cairo_curve_to(cr, -11.8, 2, -10.5, hsY + 12, -11, hsY + 2);
            cairo_line_to(cr, 11, hsY + 2); cairo_curve_to(cr, 10.5, hsY + 12, 11.8, 2, 13.5, 18);
            cairo_close_path(cr);
        };
        auto trHead = [&]() { roundedRect(cr, -15.5 * gSc, hsY - 33 * gSc, 31 * gSc, 35 * gSc, 7.5 * gSc); };
        cairo_save(cr); cairo_translate(cr, sOx * 0.30, topY + h * (0.08 + lieS * 0.04)); cairo_rotate(cr, rot);
        if (outlineOnly) { trNeck(); strokeRim(); trHead(); strokeRim(); }
        else {
            fillVelvet(cr, trNeck, -14, hsY, 28, neckH + 18, pal.leaf[0], pal.leaf[1], pal.leaf[2], pal.leaf[2], 0, 0, 1, 1);
            cairo_save(cr); trNeck(); cairo_clip(cr);
            setHex(cr, 0xFFFFFF, 0.88); cairo_set_line_width(cr, 1.25);
            const double frets[2] = { 0.32, 0.68 };
            for (double f : frets) { double fy = 4 - f * (neckH + 2); cairo_move_to(cr, -10, fy); cairo_line_to(cr, 10, fy); cairo_stroke(cr); }
            for (int gs = 0; gs < 4; ++gs) { double sx2 = (gs - 1.5) * 4.2; cairo_move_to(cr, sx2, 16); cairo_line_to(cr, sx2 * 0.92, hsY); cairo_stroke(cr); }
            cairo_restore(cr);
            fillVelvet(cr, trHead, -16 * gSc, hsY - 34 * gSc, 32 * gSc, 36 * gSc, 0x7B4E31, 0x5A351F, 0x3B2011, 0x3B2011, 0, 0, 1, 1, true);
            for (int row = 0; row < 3; ++row) {
                double py = hsY - (6.8 + row * 8.6) * gSc;
                for (int col = -1; col <= 1; col += 2) {
                    double px = col * (6.2 + row * 0.35);
                    setHex(cr, 0xE2E8F0); cairo_arc(cr, px, py, 3.2, 0, 6.2831853); cairo_fill(cr);
                    setHex(cr, 0x5A606C); cairo_arc(cr, px, py, 2.0, 0, 6.2831853); cairo_fill(cr);
                }
            }
        }
        cairo_restore(cr);
        return;
    }

    if (id == "bass-bro") {
        double bSc = isScruff ? 0.86 : 1.0, rot = 0.13 + std::sin(t * 2.4) * 0.035 + twitch * 1.2 + musicBounce * 0.65;
        double neckH = 35 * bSc, hsY = -neckH;
        auto trNeck = [&]() {
            cairo_new_path(cr);
            cairo_move_to(cr, -11.5 * bSc, 12 * bSc); cairo_line_to(cr, -9 * bSc, hsY);
            cairo_line_to(cr, 9 * bSc, hsY); cairo_line_to(cr, 11.5 * bSc, 12 * bSc);
            cairo_close_path(cr);
        };
        auto trHead = [&]() {
            cairo_new_path(cr);
            cairo_move_to(cr, -9.5 * bSc, hsY + 2.5 * bSc);
            cairo_curve_to(cr, -14.8 * bSc, hsY - 4 * bSc, -15.6 * bSc, hsY - 12 * bSc, -13.5 * bSc, hsY - 19 * bSc);
            cairo_curve_to(cr, -11 * bSc, hsY - 29 * bSc, -5 * bSc, hsY - 35.5 * bSc, 3.5 * bSc, hsY - 34.5 * bSc);
            cairo_curve_to(cr, 12 * bSc, hsY - 33.5 * bSc, 16.5 * bSc, hsY - 27 * bSc, 14.5 * bSc, hsY - 20.5 * bSc);
            cairo_curve_to(cr, 12 * bSc, hsY - 15 * bSc, 14.8 * bSc, hsY - 10.5 * bSc, 12.5 * bSc, hsY - 6 * bSc);
            cairo_curve_to(cr, 10.5 * bSc, hsY - 2 * bSc, 9.8 * bSc, hsY + 0.5 * bSc, 9.5 * bSc, hsY + 2.5 * bSc);
            cairo_close_path(cr);
        };
        cairo_save(cr); cairo_translate(cr, w * 0.08 + sOx * 0.25, topY + h * (0.20 + lieS * 0.04)); cairo_rotate(cr, rot);
        if (outlineOnly) { trNeck(); strokeRim(); trHead(); strokeRim(); }
        else {
            fillVelvet(cr, trNeck, -12 * bSc, hsY, 24 * bSc, neckH + 12 * bSc, pal.leaf[0], pal.leaf[1], pal.leaf[2], pal.leaf[2], 0, 0, 1, 1);
            cairo_save(cr); trNeck(); cairo_clip(cr);
            setHex(cr, 0xFFFFFF, 0.92); cairo_set_line_width(cr, 1.55);
            const double frets[3] = { 0.18, 0.48, 0.78 };
            for (double f : frets) { double fy = 9 * bSc - f * (neckH + 8 * bSc); cairo_move_to(cr, -13, fy); cairo_line_to(cr, 13, fy); cairo_stroke(cr); }
            for (int k = -1; k <= 1; ++k) { cairo_move_to(cr, k * 5.8 * bSc, 12.5 * bSc); cairo_line_to(cr, k * 4.7 * bSc, hsY - 1); cairo_stroke(cr); }
            cairo_restore(cr);
            fillVelvet(cr, trHead, -16 * bSc, hsY - 36 * bSc, 33 * bSc, 39 * bSc, pal.top, pal.mid, pal.bottom, pal.bottom, 0, 0, 1, 1, true);
            for (int p = 0; p < 3; ++p) {
                double py2 = hsY - (8.8 + p * 9.0) * bSc, px2 = (-3.6 + p * 2.2) * bSc;
                setHex(cr, 0x464B54); cairo_arc(cr, px2, py2, 3.6 * bSc, 0, 6.2831853); cairo_fill(cr);
                setHex(cr, 0xE2E6EE); cairo_arc(cr, px2, py2, 2.6 * bSc, 0, 6.2831853); cairo_fill(cr);
                setHex(cr, 0xA6AEBA); cairo_arc(cr, px2, py2, 1.2 * bSc, 0, 6.2831853); cairo_fill(cr);
            }
        }
        cairo_restore(cr);
        return;
    }

    if (id == "golden-shrimp") {
        double sSc = (isScruff ? 0.94 : 1.06) * (w / 58.5);
        double tipX = w * 0.50, tipY = topY + h * 0.27;
        double finRot = -1.78 + 1.5707963 + std::sin(t * 2.55) * 0.065 + twitch * 1.8 + musicBounce * 0.85;
        auto trHeart = [&]() {
            cairo_new_path(cr);
            cairo_move_to(cr, 0, 12 * sSc);
            cairo_curve_to(cr, -14 * sSc, 7 * sSc, -27.5 * sSc, 1 * sSc, -24.5 * sSc, -10 * sSc);
            cairo_curve_to(cr, -22.5 * sSc, -21 * sSc, -17.5 * sSc, -27.5 * sSc, -11 * sSc, -26.5 * sSc);
            cairo_curve_to(cr, -4.5 * sSc, -25.5 * sSc, -2 * sSc, -20.5 * sSc, 0, -17 * sSc);
            cairo_curve_to(cr, 2.5 * sSc, -21.5 * sSc, 7.5 * sSc, -28.5 * sSc, 14.5 * sSc, -28 * sSc);
            cairo_curve_to(cr, 22.5 * sSc, -27.5 * sSc, 27.5 * sSc, -19.5 * sSc, 24.5 * sSc, -9.5 * sSc);
            cairo_curve_to(cr, 21.5 * sSc, 2 * sSc, 11 * sSc, 8.5 * sSc, 0, 12 * sSc);
            cairo_close_path(cr);
        };
        cairo_save(cr); cairo_translate(cr, tipX, tipY); cairo_rotate(cr, finRot);
        if (outlineOnly) { trHeart(); strokeRim(); }
        else {
            fillVelvet(cr, trHeart, -26 * sSc, -29 * sSc, 52 * sSc, 42 * sSc, pal.leaf[0], pal.leaf[1], pal.leaf[2], pal.leaf[2], 0, 0, 1, 1, true);
            const double pills[3][4] = { { -9.5 * sSc, -7 * sSc, -0.46, 10.5 * sSc }, { 0.5 * sSc, -9.5 * sSc, -0.14, 9.2 * sSc }, { 10 * sSc, -10.5 * sSc, 0.24, 11.2 * sSc } };
            setHex(cr, 0x8E0C0C, 0.90);
            for (int i = 0; i < 3; ++i) {
                cairo_save(cr); cairo_translate(cr, pills[i][0], pills[i][1]); cairo_rotate(cr, pills[i][2]);
                roundedRect(cr, -2 * sSc, -pills[i][3] * 0.5, 4 * sSc, pills[i][3], 2 * sSc); cairo_fill(cr);
                cairo_restore(cr);
            }
        }
        cairo_restore(cr);
        return;
    }

    if (id == "green-apple") {
        double aSc = isScruff ? 0.90 : 1.0, stX = sOx * 0.45 - 1.0, stY = topY + h * 0.065;
        double sway = std::sin(t * 2.55) * 0.075 + std::sin(t * 4.9 + 0.5) * 0.018;
        double stemRot = -0.09 + twitch * 1.1 + sway * 0.35 + musicBounce * 0.30;
        double leafRot = 1.44 + foldOut * 0.22 + squashLag * 0.35 - twitch * 2.8 + sway + musicBounce;
        double lLen = 65 * aSc, lHW = 25.2 * aSc;
        auto trStem = [&]() {
            cairo_new_path(cr);
            cairo_move_to(cr, -6.2 * aSc, 8);
            cairo_curve_to(cr, -6.5 * aSc, -5 * aSc, -7.6 * aSc, -16 * aSc, -6.4 * aSc, -25 * aSc);
            cairo_curve_to(cr, -3.6 * aSc, -29.8 * aSc, 3.6 * aSc, -29.2 * aSc, 6.0 * aSc, -24.2 * aSc);
            cairo_curve_to(cr, 5.4 * aSc, -14 * aSc, 5.5 * aSc, -4 * aSc, 5.8 * aSc, 8);
            cairo_close_path(cr);
        };
        cairo_save(cr); cairo_translate(cr, stX, stY); cairo_rotate(cr, stemRot);
        if (outlineOnly) { trStem(); strokeRim(); } else drawPlushStem(cr, trStem, -8 * aSc, -30 * aSc, 16 * aSc, 38 * aSc, pal.stem);
        cairo_restore(cr);
        cairo_save(cr); cairo_translate(cr, stX + 5.5, stY - 4.0); cairo_rotate(cr, leafRot);
        auto trLeaf = [&]() { traceOvalLeaf(cr, lLen, lHW); };
        if (outlineOnly) { trLeaf(); strokeRim(); }
        else {
            drawThickLeaf(cr, trLeaf, lLen, lHW, pal.leaf, false, true, 1);
            cairo_save(cr); trLeaf(); cairo_clip(cr); cairo_set_line_cap(cr, CAIRO_LINE_CAP_ROUND);
            auto drawVeins = [&](uint32_t hex, double a, double lw, double dy) {
                setHex(cr, hex, a); cairo_set_line_width(cr, lw);
                cairo_move_to(cr, 0, -lLen * 0.16 + dy); cairo_line_to(cr, 0, -lLen * 0.78 + dy);
                cairo_move_to(cr, -1.8, -lLen * 0.34 + dy); cairo_line_to(cr, -lHW * 0.56, -lLen * 0.50 + dy);
                cairo_move_to(cr,  1.8, -lLen * 0.34 + dy); cairo_line_to(cr,  lHW * 0.56, -lLen * 0.50 + dy);
                cairo_move_to(cr, -1.6, -lLen * 0.54 + dy); cairo_line_to(cr, -lHW * 0.48, -lLen * 0.69 + dy);
                cairo_move_to(cr,  1.6, -lLen * 0.54 + dy); cairo_line_to(cr,  lHW * 0.48, -lLen * 0.69 + dy);
                cairo_stroke(cr);
            };
            drawVeins(0x52B87A, 0.32, 3.4, 1.0);
            drawVeins(0x0D4020, 0.88, 2.1, 0.0);
            cairo_restore(cr);
        }
        cairo_restore(cr);
    }
}

inline void drawBubuLeaves(cairo_t* cr, PtD center, const CatPhysics& physics, const LivePalette& pal,
                           bool outlineOnly, const RGBA& rimCol, double outlineW, double yawRad, double pitchRad) {
    if (std::strcmp(pal.id, "bubu-orange") != 0 && std::strcmp(pal.id, "bubu-blue") != 0) return;
    double lieS = smoothstepD(0, 1, clampD(physics.lieIntensity.value, 0, 1));
    double scruff = clampD(physics.scruffDrag.value, 0, 1);
    double foldOut = clampD(physics.earFold.value, 0, 1.2);
    double twitch = physics.earTwitch.value * 0.045;
    double musicBounce = std::sin(physics.musicPhase * 2.0) * 0.14 * clampD(physics.musicIntensity, 0, 1);
    double bLag = (1.0 - physics.bodySquash.value) * 0.65, t = physics.time;
    double crownY = (-47.5 + scruff * 4.5) + lieS * 11.5, bSc = 1.0 - scruff * 0.22;
    PtD lBase = projectHead3D(-2.6, crownY + 2.0, -2.2, yawRad, pitchRad);
    PtD mBase = projectHead3D(-0.4, crownY + 1.5, -0.6, yawRad, pitchRad);
    PtD rBase = projectHead3D( 2.8, crownY + 2.0,  0.8, yawRad, pitchRad);
    double lSway = std::sin(t * 2.75) * 0.088 + std::sin(t * 5.2 + 0.4) * 0.022;
    double rSway = -std::sin(t * 2.45 + 1.05) * 0.095 - std::sin(t * 4.8) * 0.022;
    double mSway = std::sin(t * 2.20 + 0.55) * 0.058;
    struct LeafDef { PtD base; double rot, len, hw; int v; };
    LeafDef leaves[3] = {
        { lBase, -(0.54 + foldOut * 0.52 + bLag) + twitch * 4.5 + lSway - musicBounce, 47.5 * bSc * (1 - foldOut * 0.07), 11.6 * bSc, 0 },
        { mBase, -0.04 + twitch * 2.2 + yawRad * 0.28 + mSway + musicBounce * 0.65,    58.4 * bSc * (1 - foldOut * 0.10), 14.3 * bSc, 1 },
        { rBase, +(0.45 + foldOut * 0.52 + bLag) - twitch * 4.0 + rSway + musicBounce, 51.8 * bSc * (1 - foldOut * 0.07), 18.0 * bSc, 2 }
    };
    if (!outlineOnly) {
        PtD sBase = projectHead3D(0, crownY + 2.8, -1.6, yawRad, pitchRad);
        roundedRect(cr, center.x + sBase.x - 5.3, center.y + sBase.y - 9.0, 10.6, 10.9, 3.2);
        setHex(cr, pal.leaf[1]); cairo_fill(cr);
    }
    for (int idx = 0; idx < 3; ++idx) {
        int i = (yawRad < -0.25) ? (2 - idx) : idx;
        const LeafDef& l = leaves[i];
        cairo_save(cr);
        cairo_translate(cr, center.x + l.base.x, center.y + l.base.y);
        cairo_rotate(cr, l.rot);
        auto trL = [&]() { traceLeaf3Wave(cr, l.len, l.hw, l.v); };
        if (outlineOnly) {
            trL(); cairo_set_source_rgba(cr, rimCol.r, rimCol.g, rimCol.b, rimCol.a);
            cairo_set_line_width(cr, outlineW); cairo_set_line_join(cr, CAIRO_LINE_JOIN_ROUND); cairo_stroke(cr);
        } else drawThickLeaf(cr, trL, l.len, l.hw, pal.leaf, true, i > 0, l.v);
        cairo_restore(cr);
    }
}

inline void drawStar4(cairo_t* cr, double cx, double cy, double size, uint32_t hex, double alpha, double rot = 0.0) {
    cairo_save(cr);
    cairo_translate(cr, cx, cy); cairo_rotate(cr, rot);
    cairo_new_path(cr);
    for (int k = 0; k < 8; ++k) {
        double a = k * 0.7853981634, r = (k % 2 == 0) ? size : size * 0.38;
        if (k == 0) cairo_move_to(cr, std::cos(a) * r, std::sin(a) * r);
        else cairo_line_to(cr, std::cos(a) * r, std::sin(a) * r);
    }
    cairo_close_path(cr);
    setHex(cr, hex, alpha); cairo_fill(cr);
    cairo_restore(cr);
}

inline void fillEllipse(cairo_t* cr, double cx, double cy, double rx, double ry) {
    cairo_save(cr);
    cairo_translate(cr, cx, cy); cairo_scale(cr, rx, ry);
    cairo_new_path(cr); cairo_arc(cr, 0, 0, 1.0, 0, 6.28318530717958);
    cairo_fill(cr);
    cairo_restore(cr);
}

inline void drawLiveFace(cairo_t* cr, PtD head, const CatPhysics& physics, const LivePalette& pal,
                         double yawRad, double pitchRad, double scruffStartle) {
    std::string id = pal.id;
    double lie = clampD(physics.lieIntensity.value, 0, 1);
    double dizzy = clampD(std::max((double)physics.dizzyIntensity.value, (double)physics.scruffDizzyIntensity.value), 0, 1);
    double anger = clampD(physics.angerIntensity.value, 0, 1);
    double pet = std::max((double)physics.petHeadIntensity, (double)physics.petBodyIntensity);
    double music = clampD(physics.musicIntensity, 0, 1);
    double yawn = clampD(physics.yawnAmount, 0, 1);
    double open = 1.0 - clampD(physics.effectiveEyeClosure(), 0, 1);
    bool password = physics.passwordFieldFocused;
    bool sleeping = (physics.sleepiness >= 0.85 || lie > 0.76) && scruffStartle < 0.1 && dizzy < 0.25;
    bool happy = (pet > 0.25) && !password && dizzy < 0.28 && anger < 0.25 && scruffStartle < 0.1;
    bool fierce = (anger > 0.25) && dizzy < 0.28 && !password && !sleeping && !happy && yawn < 0.05 && scruffStartle < 0.25;
    double musicCycle = std::fmod(std::fabs(physics.musicPhase), 146.5);
    bool musicChorus = (music > 0.55) && (musicCycle >= 0.8 && musicCycle <= 19.5);
    bool starry = (physics.huntIntensity.value > 0.78 || musicChorus) && !fierce && dizzy < 0.28 && !password && !sleeping && !happy && yawn < 0.05 && scruffStartle < 0.25;
    bool isBlue = (id == "bubu-blue"), isGuitar = (id == "acoustic-guitar"), isBass = (id == "bass-bro");
    bool isShrimp = (id == "golden-shrimp"), isApple = (id == "green-apple"), isBanana = (id == "banana-bro");
    bool isWatermelon = (id == "watermelon-bro");

    double fOffX = isBanana ? 21.0 : (isBass ? 1.5 : (isShrimp ? -26.0 : 0.0));
    double fOffY = -5.5, fScale = 1.0;
    if (isWatermelon) { fOffY = -7.5; fScale = 1.02; }
    else if (isBanana) { fOffY = 8.0; fScale = 0.86; }
    else if (isGuitar) { fOffY = 10.2; fScale = 0.87; }
    else if (isBass) { fOffY = -1.2; fScale = 0.90; }
    else if (isShrimp) { fOffY = -1.5; fScale = 0.83; }
    else if (isApple) { fOffY = -1.5; fScale = 0.98; }

    PtD fp = projectHead3D(fOffX, fOffY, 24.0, yawRad * 0.72, pitchRad * 0.78);
    cairo_save(cr);
    cairo_translate(cr, head.x + fp.x, head.y + fp.y);
    cairo_rotate(cr, physics.headTilt.value * 0.45 + ((isShrimp || isBanana) ? 0.07 : 0.0));
    cairo_scale(cr, fScale * std::max(0.35, std::cos(yawRad)), fScale * std::max(0.55, std::cos(pitchRad)));

    constexpr uint32_t INK = 0x1E1A18;
    double mouthY = 16.5;

    if (isApple) {
        for (int side = -1; side <= 1; side += 2) {
            double cx = side * 29.0, cy = 10.3;
            setHex(cr, 0xEE9E12, 0.96); fillEllipse(cr, cx, cy, 5.6, 5.8);
            setHex(cr, 0xFFD04A, 0.48); fillEllipse(cr, cx - 0.6, cy - 0.8, 3.4, 3.4);
            setHex(cr, 0xBD7206, 0.72); cairo_set_line_width(cr, 1.0);
            cairo_save(cr); cairo_translate(cr, cx, cy); cairo_scale(cr, 5.6, 5.8);
            cairo_new_path(cr); cairo_arc(cr, 0, 0, 1.0, 0, 6.2831853); cairo_restore(cr); cairo_stroke(cr);
        }
    } else if (!isWatermelon && !isBanana && !isBass && !isGuitar) {
        double bw = password ? 6.5 : 5.0, bh = password ? 3.6 : 2.8;
        setHex(cr, pal.cheek, password ? 0.90 : pal.cheekAlpha);
        fillEllipse(cr, -22.5, 9.8, bw, bh); fillEllipse(cr, 22.5, 9.8, bw, bh);
        if (happy || starry) {
            setHex(cr, 0xFFFFFF, 0.35);
            fillEllipse(cr, -22.5, 9.8, 4.0, 2.3); fillEllipse(cr, 22.5, 9.8, 4.0, 2.3);
        }
    }

    cairo_set_line_cap(cr, CAIRO_LINE_CAP_ROUND);
    cairo_set_line_join(cr, CAIRO_LINE_JOIN_ROUND);

    double gazeX = clampD(physics.eyeGaze.point().x, -1, 1) * 2.4;
    double gazeY = clampD(physics.eyeGaze.point().y, -1, 1) * 3.2;
    double hunt = clampD(std::max((double)physics.huntIntensity.value, scruffStartle * 0.94), 0, 1);
    double grow = hunt * 0.20 + scruffStartle * 0.12;
    double eyeSep = isWatermelon ? 13.0 : (isBass ? 12.4 : (isShrimp ? 12.2 : 11.2));
    double whiteRX = (isWatermelon ? 10.6 : (isApple ? 10.5 : (isGuitar ? 9.8 : (isBass ? 10.2 : (isShrimp ? 9.6 : (isBanana ? 9.0 : 8.8)))))) + grow * 2.0;
    double whiteRY = (isWatermelon ? 13.4 : (isApple ? 14.5 : (isGuitar ? 13.0 : (isBass ? 14.4 : (isShrimp ? 12.8 : (isBanana ? 10.2 : 13.8)))))) + grow * 2.0;
    double irisRX  = (isWatermelon ? 6.0 : (isApple ? 7.2 : (isGuitar ? 7.4 : (isBass ? 7.2 : (isShrimp ? 6.8 : (isBanana ? 5.6 : 5.2)))))) + grow * 2.2;
    double irisRY  = (isWatermelon ? 7.6 : (isApple ? 10.5 : (isGuitar ? 10.4 : (isBass ? 11.2 : (isShrimp ? 9.8 : (isBanana ? 6.4 : 8.8)))))) + grow * 2.8;
    bool calmWinkRight = isBass && !starry && !fierce && scruffStartle < 0.25 && dizzy < 0.28 && !happy && !sleeping && !password && open > 0.25;

    auto drawEye = [&](int side) {
        double ex = side * eyeSep, ey = -3.0;
        if (dizzy > 0.28 && !password) {
            setHex(cr, 0xFFFFFF); fillEllipse(cr, ex, ey, 9.4, 9.4);
            setHex(cr, INK, 0.35); cairo_set_line_width(cr, 0.7);
            cairo_new_path(cr); cairo_arc(cr, ex, ey, 9.4, 0, 6.2831853); cairo_stroke(cr);
            setHex(cr, INK); cairo_set_line_width(cr, 2.0);
            cairo_new_path(cr);
            double dir = (side < 0) ? 1.0 : -1.0;
            for (int k = 0; k <= 30; ++k) {
                double u = (double)k / 30.0, a = u * 12.5663706 + physics.dizzyPhase * dir, r = 1.0 + u * 6.6;
                if (k == 0) cairo_move_to(cr, ex + std::cos(a) * r, ey + std::sin(a) * r);
                else cairo_line_to(cr, ex + std::cos(a) * r, ey + std::sin(a) * r);
            }
            cairo_stroke(cr); return;
        }
        if (happy) {
            setHex(cr, INK); cairo_set_line_width(cr, 3.4);
            cairo_new_path(cr); cairo_move_to(cr, ex - 7.5, ey + 3.0);
            quadTo(cr, ex - 7.5, ey + 3.0, ex, ey - 6.5, ex + 7.5, ey + 3.0);
            cairo_stroke(cr); return;
        }
        if (open <= 0.25 || password || sleeping) {
            setHex(cr, INK); cairo_set_line_width(cr, 3.0);
            cairo_new_path(cr); cairo_move_to(cr, ex - 7.0, -4.0);
            quadTo(cr, ex - 7.0, -4.0, ex, 3.5, ex + 7.0, -4.0);
            cairo_stroke(cr); return;
        }
        if (calmWinkRight && side > 0) {
            setHex(cr, INK); cairo_set_line_width(cr, 3.4);
            double wx = ex + 0.5, wy = -1.5;
            cairo_new_path(cr); cairo_move_to(cr, wx - 8.6, wy + 1.6); quadTo(cr, wx - 8.6, wy + 1.6, wx + 1.8, wy - 5.4, wx + 9.6, wy + 6.2); cairo_stroke(cr);
            cairo_new_path(cr); cairo_move_to(cr, wx - 8.2, wy - 3.4); quadTo(cr, wx - 8.2, wy - 3.4, wx + 1.4, wy - 10.8, wx + 9.0, wy - 0.4); cairo_stroke(cr);
            return;
        }

        // White sclera + subtle shadow
        cairo_set_source_rgba(cr, 0, 0, 0, 0.18); fillEllipse(cr, ex, ey + 0.9, whiteRX, whiteRY);
        setHex(cr, 0xFFFFFF); fillEllipse(cr, ex, ey, whiteRX, whiteRY);

        cairo_save(cr);
        cairo_save(cr); cairo_translate(cr, ex, ey); cairo_scale(cr, whiteRX, whiteRY);
        cairo_new_path(cr); cairo_arc(cr, 0, 0, 1.0, 0, 6.28318530717958); cairo_restore(cr); cairo_clip(cr);

        double icx = ex + gazeX, icy = ey + gazeY - (isWatermelon && !starry ? 1.2 : 0.0);
        uint32_t iTop = starry ? 0x1D8DF2 : pal.iris[0];
        uint32_t iBot = starry ? 0x0857B8 : pal.iris[1];
        {
            cairo_save(cr);
            cairo_save(cr); cairo_translate(cr, icx, icy); cairo_scale(cr, irisRX, irisRY);
            cairo_new_path(cr); cairo_arc(cr, 0, 0, 1.0, 0, 6.28318530717958); cairo_restore(cr); cairo_clip(cr);
            cairo_pattern_t* ig = cairo_pattern_create_linear(icx, icy - irisRY, icx, icy + irisRY);
            addStopHex(ig, 0.0, iTop); addStopHex(ig, 1.0, iBot);
            cairo_set_source(cr, ig); cairo_paint(cr); cairo_pattern_destroy(ig);
            cairo_restore(cr);
            setHex(cr, iBot, 0.55); cairo_set_line_width(cr, 0.6);
            cairo_save(cr); cairo_translate(cr, icx, icy); cairo_scale(cr, irisRX, irisRY);
            cairo_new_path(cr); cairo_arc(cr, 0, 0, 1.0, 0, 6.2831853); cairo_restore(cr); cairo_stroke(cr);
        }
        if (starry) {
            double pulse = 1.0 + std::sin(physics.time * 6.5 + (side < 0 ? 0.0 : 0.6)) * 0.08;
            double srx = irisRX * pulse, sry = irisRY * 0.92 * pulse;
            cairo_new_path(cr);
            for (int k = 0; k < 8; ++k) {
                double a = k * 0.7853981634 - 1.5707963268, mul = (k % 2 == 0) ? 1.0 : 0.40;
                double px = icx + std::cos(a) * srx * mul, py = icy + std::sin(a) * sry * mul;
                if (k == 0) cairo_move_to(cr, px, py); else cairo_line_to(cr, px, py);
            }
            cairo_close_path(cr);
            setHex(cr, 0xF5D61E); cairo_fill_preserve(cr);
            setHex(cr, 0xC89400, 0.85); cairo_set_line_width(cr, 0.85); cairo_stroke(cr);
        } else {
            double hs = 3.0 + grow * 1.2, hcx = icx - irisRX * 0.38, hcy = icy - irisRY * 0.42;
            cairo_pattern_t* hg = cairo_pattern_create_radial(hcx, hcy, 0, hcx, hcy, hs);
            addStopHex(hg, 0.0, 0xFFFFFF, 1.0); addStopHex(hg, 1.0, 0xFFFFFF, 0.0);
            cairo_set_source(cr, hg); cairo_arc(cr, hcx, hcy, hs, 0, 6.2831853); cairo_fill(cr); cairo_pattern_destroy(hg);
        }
        if (isWatermelon && !starry && scruffStartle < 0.25 && anger < 0.20) {
            double lidY = (ey - whiteRY) + (whiteRY * 2.0) * (0.44 + (1.0 - open) * 0.44);
            double slope = (side < 0) ? -2.8 : 2.8;
            cairo_new_path(cr);
            cairo_move_to(cr, ex - whiteRX - 2, ey - whiteRY - 2);
            cairo_line_to(cr, ex + whiteRX + 2, ey - whiteRY - 2);
            cairo_line_to(cr, ex + whiteRX + 2, lidY + slope);
            cairo_line_to(cr, ex - whiteRX - 2, lidY - slope);
            cairo_close_path(cr);
            setHex(cr, 0xF68599); cairo_fill(cr);
            setHex(cr, 0xD44862, 0.92); cairo_set_line_width(cr, 1.6);
            cairo_move_to(cr, ex - whiteRX - 1, lidY - slope); cairo_line_to(cr, ex + whiteRX + 1, lidY + slope); cairo_stroke(cr);
            setHex(cr, 0xFFD0D9, 0.65); cairo_set_line_width(cr, 1.2);
            cairo_move_to(cr, ex - whiteRX + 1.5, lidY - slope - 1.5); cairo_line_to(cr, ex + whiteRX - 1.5, lidY + slope - 1.5); cairo_stroke(cr);
        } else if (open < 0.98) {
            double lidH = (whiteRY * 2.0) * (1.0 - open);
            setHex(cr, pal.top); cairo_rectangle(cr, ex - whiteRX - 2, ey - whiteRY - 2, whiteRX * 2 + 4, lidH + 2); cairo_fill(cr);
            setHex(cr, INK); cairo_set_line_width(cr, 1.8);
            cairo_move_to(cr, ex - whiteRX - 1, ey - whiteRY + lidH); cairo_line_to(cr, ex + whiteRX + 1, ey - whiteRY + lidH); cairo_stroke(cr);
        }
        cairo_restore(cr);

        setHex(cr, (isWatermelon && !starry && scruffStartle < 0.25 && anger < 0.20) ? 0xDC556F : 0x000000,
               (isWatermelon && !starry && scruffStartle < 0.25 && anger < 0.20) ? 0.85 : 0.16);
        cairo_set_line_width(cr, (isWatermelon && !starry && scruffStartle < 0.25 && anger < 0.20) ? 1.2 : 0.7);
        cairo_save(cr); cairo_translate(cr, ex, ey); cairo_scale(cr, whiteRX, whiteRY);
        cairo_new_path(cr); cairo_arc(cr, 0, 0, 1.0, 0, 6.2831853); cairo_restore(cr); cairo_stroke(cr);
    };

    drawEye(-1);
    drawEye( 1);

    // ---- Brows ----
    bool hideStubborn = starry || happy || sleeping || yawn > 0.12 || scruffStartle > 0.25;
    bool showStubborn = isBlue && !hideStubborn;
    double angryBrows = anger > 0.15 ? std::min(1.0, (anger - 0.15) / 0.5) : 0.0;
    if (dizzy < 0.28 && !password && (showStubborn || angryBrows > 0.01)) {
        double a = showStubborn ? 1.0 : angryBrows, raise = (1.0 - a) * 3.0;
        for (int side = -1; side <= 1; side += 2) {
            double ex = side * eyeSep, sign = (double)side;
            double calmLift = (showStubborn && angryBrows <= 0.20) ? -2.2 : 0.0;
            double ox = ex + sign * 10.0, oy = -15.6 - angryBrows * 1.4 + raise + calmLift;
            double ix = ex - sign * 7.8, iy = -11.4 + angryBrows * 4.8 + raise * 1.2 + calmLift * 0.7;
            double cx = ex + sign * 1.2, cy = (oy + iy) * 0.5;
            if (angryBrows > 0.20) {
                cairo_new_path(cr); cairo_move_to(cr, ox, oy - 10); cairo_line_to(cr, ix, iy - 12);
                cairo_line_to(cr, ix, iy); quadTo(cr, ix, iy, cx, cy, ox, oy); cairo_close_path(cr);
                setHex(cr, pal.top, a); cairo_fill(cr);
            }
            setHex(cr, INK, a); cairo_set_line_width(cr, 3.3 + angryBrows * 0.9);
            cairo_new_path(cr); cairo_move_to(cr, ox, oy); quadTo(cr, ox, oy, cx, cy, ix, iy); cairo_stroke(cr);
        }
    }

    // ---- 💢 Anger mark ----
    double angerShow = std::max(anger - 0.15, 0.0) / 0.85;
    if (angerShow > 0.01) {
        double pulse = 0.75 + 0.25 * std::sin(physics.time * 11.0);
        cairo_save(cr); cairo_translate(cr, 31.0, -29.0); cairo_scale(cr, angerShow, angerShow);
        auto trM = [&]() {
            cairo_new_path(cr);
            for (int k = 0; k < 4; ++k) {
                double ang = k * 1.5707963 + 0.78539816, dx = std::cos(ang), dy = std::sin(ang), nx = -dy, ny = dx;
                cairo_move_to(cr, dx * 3, dy * 3);
                quadTo(cr, dx * 3, dy * 3, dx * 7 + nx * 2.4, dy * 7 + ny * 2.4, dx * 11, dy * 11);
            }
        };
        trM(); setHex(cr, 0xFFFFFF); cairo_set_line_width(cr, 5.4); cairo_stroke(cr);
        trM(); setHex(cr, 0xE81C2E, 0.55 + 0.45 * pulse); cairo_set_line_width(cr, 2.6); cairo_stroke(cr);
        cairo_restore(cr);
    }

    // ---- MOUTH ----
    if (scruffStartle > 0.25) {
        double r = 3.4 + scruffStartle * 1.6;
        setHex(cr, INK); fillEllipse(cr, 0, mouthY, r, r * 1.15);
        setHex(cr, 0xD9463F); fillEllipse(cr, 0, mouthY + r * 0.60, r * 0.5, r * 0.45);
    } else if (fierce) {
        cairo_save(cr); cairo_translate(cr, 1.5, mouthY + 1.5);
        auto trT = [&]() {
            cairo_new_path(cr); cairo_move_to(cr, -11.2, 0.4);
            quadTo(cr, -11.2, 0.4, -0.2, -2.0, 10.6, -4.8);
            cairo_curve_to(cr, 13.8, -4.2, 14.4, 3.8, 11.0, 5.4);
            quadTo(cr, 11.0, 5.4, 0.2, 7.4, -10.8, 4.8);
            cairo_curve_to(cr, -13.0, 4.0, -13.2, 1.2, -11.2, 0.4);
            cairo_close_path(cr);
        };
        trT(); setHex(cr, 0xFFFFFF); cairo_fill(cr);
        cairo_save(cr); trT(); cairo_clip(cr);
        setHex(cr, INK); cairo_set_line_width(cr, 1.8);
        cairo_new_path(cr); cairo_move_to(cr, -12.5, 2.6); quadTo(cr, -12.5, 2.6, 0.8, 1.8, 13.5, -0.4); cairo_stroke(cr);
        cairo_restore(cr);
        trT(); setHex(cr, INK); cairo_set_line_width(cr, 3.1); cairo_stroke(cr);
        cairo_restore(cr);
    } else if (starry) {
        double beatOpen = 1.0 + (music > 0.38 ? std::sin(physics.musicPhase * 2.0) * 0.07 : 0.0);
        cairo_save(cr); cairo_translate(cr, 0, mouthY + 4.8); cairo_scale(cr, 1.0, beatOpen);
        auto trO = [&]() {
            cairo_new_path(cr); cairo_move_to(cr, -13.2, -5.8);
            quadTo(cr, -13.2, -5.8, -1.0, -4.0, 11.2, -6.4);
            cairo_curve_to(cr, 17.8, 0.8, 16.8, 16.8, 1.6, 17.5);
            cairo_curve_to(cr, -10.8, 18.2, -12.2, 5.0, -13.2, -5.8);
            cairo_close_path(cr);
        };
        trO(); setHex(cr, INK); cairo_fill(cr);
        cairo_save(cr); trO(); cairo_clip(cr);
        cairo_new_path(cr); cairo_move_to(cr, -10.5, 19.0);
        cairo_curve_to(cr, -11.5, 4.5, -5.5, -0.5, -1.4, 3.6);
        cairo_curve_to(cr, 3.5, -3.2, 16.0, 0.0, 15.0, 17.0);
        cairo_close_path(cr);
        setHex(cr, 0xE47D94); cairo_fill_preserve(cr);
        setHex(cr, INK); cairo_set_line_width(cr, 1.5); cairo_stroke(cr);
        cairo_restore(cr);
        trO(); setHex(cr, INK); cairo_set_line_width(cr, 3.0); cairo_stroke(cr);
        cairo_new_path(cr); cairo_move_to(cr, -16.8, -9.2); quadTo(cr, -16.8, -9.2, -15.6, -6.2, -12.6, -5.6); cairo_stroke(cr);
        cairo_restore(cr);
    } else if (yawn > 0.03 && !password && dizzy < 0.28) {
        double rr = 4.0 + yawn * 6.0, yy = mouthY + 0.5 + yawn * 1.0;
        setHex(cr, INK); fillEllipse(cr, 0, yy, rr, rr * 0.95);
        setHex(cr, 0x7A1E2B); fillEllipse(cr, 0, yy, rr * 0.74, rr * 0.70);
        setHex(cr, 0xE8606B); fillEllipse(cr, 0, yy + rr * 0.41, rr * 0.45, rr * 0.31);
    } else if (dizzy > 0.28 && !password) {
        setHex(cr, INK); cairo_set_line_width(cr, 3.0);
        cairo_new_path(cr); cairo_move_to(cr, -7.5, mouthY);
        cairo_curve_to(cr, -4, mouthY - 3, 4, mouthY + 3.5, 7.5, mouthY); cairo_stroke(cr);
    } else if (isWatermelon) {
        double my = mouthY - 0.5;
        setHex(cr, INK); cairo_set_line_width(cr, 4.5);
        cairo_new_path(cr); cairo_move_to(cr, -22.5, my + 4.2);
        quadTo(cr, -22.5, my + 4.2, -18.5, my - 3.8, -14.8, my - 3.4);
        quadTo(cr, -14.8, my - 3.4, -11.0, my + 4.6, -7.2, my + 4.0);
        quadTo(cr, -7.2, my + 4.0, -3.6, my - 4.0, 0.0, my - 3.6);
        quadTo(cr, 0.0, my - 3.6, 3.6, my + 4.6, 7.2, my + 4.0);
        quadTo(cr, 7.2, my + 4.0, 11.0, my - 3.8, 14.8, my - 3.4);
        quadTo(cr, 14.8, my - 3.4, 18.5, my + 4.4, 22.5, my + 4.2);
        cairo_stroke(cr);
    } else if (isBanana) {
        double bmy = mouthY - 2.5;
        setHex(cr, INK); cairo_set_line_width(cr, 4.0);
        cairo_new_path(cr); cairo_move_to(cr, -18.0, bmy - 8.0);
        cairo_curve_to(cr, -16.5, bmy + 4.8, -4.5, bmy + 7.2, 4.5, bmy + 5.8);
        quadTo(cr, 4.5, bmy + 5.8, 12.0, bmy + 3.2, 18.5, bmy - 4.0);
        cairo_stroke(cr);
        cairo_save(cr); cairo_translate(cr, -1.4, bmy - 5.5); cairo_rotate(cr, 0.05);
        roundedRect(cr, -2.4, 0, 4.8, 21.0, 2.4);
        setHex(cr, 0x28C4D4); cairo_fill_preserve(cr);
        setHex(cr, 0x148A98, 0.88); cairo_set_line_width(cr, 1.1); cairo_stroke(cr);
        setHex(cr, 0x88ECF4, 0.55); cairo_rectangle(cr, -0.9, 2.2, 1.4, 15.5); cairo_fill(cr);
        cairo_restore(cr);
    } else if (isGuitar) {
        double gmy = mouthY - 2.0 - (happy ? 1.2 : 0.0);
        setHex(cr, INK); cairo_set_line_width(cr, 4.2);
        cairo_new_path(cr); cairo_move_to(cr, -14.8, gmy - 0.6);
        quadTo(cr, -14.8, gmy - 0.6, -11.2, gmy + 2.6, -6.2, gmy + 1.4);
        quadTo(cr, -6.2, gmy + 1.4, -2.8, gmy - 2.0, 0.0, gmy - 2.0);
        quadTo(cr, 0.0, gmy - 2.0, 2.8, gmy - 2.0, 6.2, gmy + 1.4);
        quadTo(cr, 6.2, gmy + 1.4, 11.2, gmy + 2.6, 14.8, gmy - 0.6);
        cairo_stroke(cr);
    } else if (isBass) {
        double smy = mouthY - 0.6;
        cairo_new_path(cr);
        cairo_move_to(cr, -2.2, smy - 0.8); cairo_line_to(cr, 13.5, smy - 5.2);
        quadTo(cr, 13.5, smy - 5.2, 15.2, smy + 0.8, 11.8, smy + 5.6);
        quadTo(cr, 11.8, smy + 5.6, 4.5, smy + 3.6, -2.2, smy - 0.8);
        cairo_close_path(cr);
        setHex(cr, 0xFFFFFF); cairo_fill_preserve(cr);
        setHex(cr, INK); cairo_set_line_width(cr, 3.3); cairo_stroke(cr);
        cairo_move_to(cr, -12.6, smy + 1.8); cairo_line_to(cr, -1.8, smy - 0.9);
        cairo_move_to(cr, -13.8, smy + 2.8); cairo_line_to(cr, -10.8, smy - 1.6);
        cairo_stroke(cr);
    } else if (isApple) {
        double amy = mouthY - 1.5 - (happy ? 1.4 : 0.0);
        setHex(cr, INK); cairo_set_line_width(cr, 4.1);
        cairo_new_path(cr); cairo_move_to(cr, -11.5, amy - 1.0);
        quadTo(cr, -11.5, amy - 1.0, -5.2, amy - 0.6, 0.0, amy + 4.4);
        quadTo(cr, 0.0, amy + 4.4, 5.2, amy - 0.6, 11.5, amy - 1.0);
        cairo_stroke(cr);
    } else if (isShrimp) {
        double shmy = mouthY - 3.6 - (happy ? 1.2 : 0.0);
        setHex(cr, INK); cairo_set_line_width(cr, 4.0);
        cairo_new_path(cr); cairo_move_to(cr, -5.8, shmy - 1.2);
        quadTo(cr, -5.8, shmy - 1.2, 0.0, shmy + 7.2, 5.8, shmy - 1.2);
        cairo_stroke(cr);
    } else {
        double lift = (happy ? 1.5 : 0.0) + (sleeping ? 0.5 : 0.0);
        double spread = (anger > 0.15) ? 0.80 : 1.0;
        setHex(cr, INK); cairo_set_line_width(cr, 4.2);
        cairo_new_path(cr); cairo_move_to(cr, -13.5 * spread, mouthY - 2.5 - lift);
        cairo_curve_to(cr, -12.0 * spread, mouthY + 6.0 - lift, -4.0 * spread, mouthY + 6.6 - lift, 0.0, mouthY + 2.6 - lift);
        cairo_curve_to(cr, 4.0 * spread, mouthY + 6.6 - lift, 12.0 * spread, mouthY + 6.0 - lift, 13.5 * spread, mouthY - 2.5 - lift);
        cairo_stroke(cr);
    }
    cairo_restore(cr);
}

// MARK: - Plush Arms, Exact Body-Space Shoulders, Sparkles, Dizzy & Sleep FX

inline void drawPlushArm(cairo_t* cr, PtD p0, PtD p1, PtD p2, double w0, double w1,
                         const LivePalette& pal, bool outlineOnly, const RGBA& rimCol, double outlineW) {
    constexpr int steps = 12;
    PtD left[steps + 1], right[steps + 1];
    for (int i = 0; i <= steps; ++i) {
        double u = (double)i / steps, v = 1.0 - u;
        double x = v * v * p0.x + 2 * v * u * p1.x + u * u * p2.x;
        double y = v * v * p0.y + 2 * v * u * p1.y + u * u * p2.y;
        double tx = 2 * v * (p1.x - p0.x) + 2 * u * (p2.x - p1.x);
        double ty = 2 * v * (p1.y - p0.y) + 2 * u * (p2.y - p1.y);
        double tl = std::max(1.0, std::hypot(tx, ty)), nx = -ty / tl, ny = tx / tl;
        double hw = (w0 + (w1 - w0) * u) * 0.5;
        left[i] = { x + nx * hw, y + ny * hw };
        right[i] = { x - nx * hw, y - ny * hw };
    }
    double stx = 2.0 * (p1.x - p0.x), sty = 2.0 * (p1.y - p0.y), stl = std::max(1.0, std::hypot(stx, sty));
    PtD shCtrl = { p0.x - (stx / stl) * w0 * 0.55, p0.y - (sty / stl) * w0 * 0.55 };
    auto trArm = [&]() {
        cairo_new_path(cr);
        cairo_move_to(cr, left[0].x, left[0].y);
        for (int k = 1; k <= steps; ++k) cairo_line_to(cr, left[k].x, left[k].y);
        for (int k = steps; k >= 0; --k) cairo_line_to(cr, right[k].x, right[k].y);
        quadTo(cr, right[0].x, right[0].y, shCtrl.x, shCtrl.y, left[0].x, left[0].y);
        cairo_close_path(cr);
    };
    double pr = w1 * 0.62;
    if (outlineOnly) {
        cairo_set_source_rgba(cr, rimCol.r, rimCol.g, rimCol.b, rimCol.a);
        cairo_set_line_width(cr, outlineW); cairo_set_line_join(cr, CAIRO_LINE_JOIN_ROUND);
        trArm(); cairo_stroke(cr);
        cairo_new_path(cr); cairo_arc(cr, p2.x, p2.y, pr, 0, 6.28318530717958); cairo_stroke(cr);
        return;
    }
    cairo_save(cr); cairo_translate(cr, 0, 2.0);
    trArm(); cairo_set_source_rgba(cr, 0, 0, 0, 0.10); cairo_fill(cr);
    cairo_restore(cr);

    double minX = std::min({ p0.x, p1.x, p2.x }) - w0, maxX = std::max({ p0.x, p1.x, p2.x }) + w0;
    double minY = std::min({ p0.y, p1.y, p2.y }) - w0, maxY = std::max({ p0.y, p1.y, p2.y }) + w0;
    cairo_save(cr); trArm(); cairo_clip(cr);
    cairo_pattern_t* ag = cairo_pattern_create_linear(minX, minY, maxX, maxY);
    addStopHex(ag, 0.0, pal.armTop); addStopHex(ag, 0.58, pal.armMid); addStopHex(ag, 1.0, pal.armBottom);
    cairo_set_source(cr, ag); cairo_paint(cr); cairo_pattern_destroy(ag);
    paintFleeceGrain(cr, p0.x, p0.y, 1.0, 1.0);
    setHex(cr, pal.armBottom, 0.34); cairo_set_line_width(cr, 1.5); cairo_set_line_cap(cr, CAIRO_LINE_CAP_ROUND);
    int i0 = (int)(steps * 0.40);
    cairo_new_path(cr); cairo_move_to(cr, left[i0].x, left[i0].y);
    for (int k = i0 + 1; k <= steps; ++k) cairo_line_to(cr, left[k].x, left[k].y);
    cairo_stroke(cr);
    cairo_restore(cr);

    if (std::strcmp(pal.id, "golden-shrimp") == 0) {
        double crR = pr * 1.06;
        cairo_save(cr);
        cairo_new_path(cr); cairo_arc(cr, p2.x, p2.y, crR, 0, 6.28318530717958); cairo_clip(cr);
        cairo_pattern_t* cg = cairo_pattern_create_radial(p2.x - crR * 0.24, p2.y - crR * 0.28, 0, p2.x, p2.y, crR * 1.15);
        addStopHex(cg, 0.0, 0xFF8A38); addStopHex(cg, 0.58, 0xF66424); addStopHex(cg, 1.0, 0xD83A14);
        cairo_set_source(cr, cg); cairo_paint(cr); cairo_pattern_destroy(cg);
        cairo_restore(cr);
        setHex(cr, 0xD83A14, 0.58); cairo_set_line_width(cr, 1.0);
        cairo_new_path(cr); cairo_arc(cr, p2.x, p2.y, crR - 0.4, 0, 6.28318530717958); cairo_stroke(cr);
        setHex(cr, 0x9E1E0A, 0.70); cairo_set_line_width(cr, 1.15); cairo_set_line_cap(cr, CAIRO_LINE_CAP_ROUND);
        cairo_move_to(cr, p2.x, p2.y + crR * 0.28); cairo_line_to(cr, p2.x, p2.y + crR * 0.85); cairo_stroke(cr);
        return;
    }

    cairo_save(cr);
    cairo_new_path(cr); cairo_arc(cr, p2.x, p2.y, pr, 0, 6.28318530717958); cairo_clip(cr);
    cairo_pattern_t* pg = cairo_pattern_create_radial(p2.x - pr * 0.28, p2.y - pr * 0.34, 0, p2.x, p2.y, pr * 1.15);
    addStopHex(pg, 0.0, pal.armTop); addStopHex(pg, 0.65, pal.armMid); addStopHex(pg, 1.0, pal.armBottom);
    cairo_set_source(cr, pg); cairo_paint(cr); cairo_pattern_destroy(pg);
    paintFleeceGrain(cr, p2.x, p2.y, 1.0, 1.0);
    cairo_restore(cr);
    setHex(cr, pal.armBottom, 0.42); cairo_set_line_width(cr, 1.0);
    cairo_new_path(cr); cairo_arc(cr, p2.x, p2.y, pr - 0.5, 0, 6.28318530717958); cairo_stroke(cr);
}

struct BodyShoulders { PtD ls, rs; double idleX, w0, w1, flare; };

inline BodyShoulders bodyShouldersFor(double seatX, double seatY, PtD head, const CatPhysics& physics, const std::string& id) {
    double lieS = smoothstepD(0, 1, clampD(physics.lieIntensity.value, 0, 1));
    double squash = physics.bodySquash.value;
    double sy = squash * (1.0 - lieS * kurorig::LieSquash);
    double sx = (1.0 + (1.0 - squash) * kurorig::SquashWiden) * (1.0 + lieS * 0.08);
    double breath = std::sin(physics.time * 2.1) * 1.6 * (1.0 - lieS);
    BodyMetrics m = bodyMetricsFor(id);
    double w = m.baseW * (1.0 + lieS * 0.09) / std::max(0.5, sx);
    double ballH = m.baseH - lieS * 22.0;
    double topY = ((head.y - seatY) - (m.topDrop - lieS * 10.5) + breath * 0.5) / std::max(0.3, sy);
    double botY = topY + ballH / std::max(0.3, sy), h = botY - topY;
    double lfX = -0.62, lfY = 0.68, rfX = 0.62, rfY = 0.68, idleX = 28.0, w0 = 17.5, w1 = 14.2, flare = 6.0;
    if (id == "banana-bro")       { lfX = -0.44; lfY = 0.74; rfX = 0.42; rfY = 0.72; idleX = 31.0; }
    else if (id == "bass-bro")    { lfX = -0.74; lfY = 0.72; rfX = 0.74; rfY = 0.72; idleX = 36.5; }
    else if (id == "watermelon-bro") { lfX = -0.60; lfY = 0.68; rfX = 0.60; rfY = 0.68; idleX = 36.0; }
    else if (id == "acoustic-guitar") { lfX = -0.66; lfY = 0.72; rfX = 0.66; rfY = 0.72; idleX = 29.0; }
    else if (id == "green-apple") { lfX = -0.60; lfY = 0.69; rfX = 0.60; rfY = 0.69; idleX = 28.5; }
    else if (id == "golden-shrimp") { lfX = -0.48; lfY = 0.82; rfX = 0.48; rfY = 0.82; idleX = 26.5; w0 = 10.2; w1 = 8.2; flare = 11.0; }
    double c = std::cos(physics.bodyTilt.value), s = std::sin(physics.bodyTilt.value);
    auto toW = [&](double lx, double ly) -> PtD {
        double px = lx * sx, py = ly * sy;
        return { seatX + px * c - py * s, seatY + px * s + py * c };
    };
    return { toW(w * lfX, topY + h * lfY), toW(w * rfX, topY + h * rfY), idleX, w0, w1, flare };
}

inline void drawBodySilhouette(cairo_t* cr, double seatX, double seatY, PtD head, const CatPhysics& physics,
                               const LivePalette& pal, bool outlineOnly, const RGBA& rimCol) {
    std::string id = pal.id;
    double lieS = smoothstepD(0, 1, clampD(physics.lieIntensity.value, 0, 1));
    double squash = physics.bodySquash.value;
    double sy = squash * (1.0 - lieS * kurorig::LieSquash);
    double sx = (1.0 + (1.0 - squash) * kurorig::SquashWiden) * (1.0 + lieS * 0.08);
    double breath = std::sin(physics.time * 2.1) * 1.6 * (1.0 - lieS);
    BodyMetrics m = bodyMetricsFor(id);
    double w = m.baseW * (1.0 + lieS * 0.09) / std::max(0.5, sx);
    double ballH = m.baseH - lieS * 22.0;
    double topY = ((head.y - seatY) - (m.topDrop - lieS * 10.5) + breath * 0.5) / std::max(0.3, sy);
    double botY = topY + ballH / std::max(0.3, sy);
    double yawRad = physics.headYaw.value * kurorig::YawPerUnit;
    double pitchRad = physics.headPitch.value * kurorig::PitchPerUnit;
    PtD sp = projectHead3D(0, 0, 32.0, yawRad * 0.72, pitchRad * 0.78);
    double sOx = sp.x / std::max(0.5, sx), sOy = sp.y / std::max(0.5, sy);
    double sSX = std::max(0.70, std::cos(yawRad * 0.65)), sSY = std::max(0.78, std::cos(pitchRad * 0.55));
    double rimW = 6.2 / std::max(0.6, std::min(sx, sy));
    bool attachBefore = (id == "acoustic-guitar" || id == "green-apple");
    bool attachAfter = (id == "banana-bro" || id == "bass-bro" || id == "golden-shrimp");

    cairo_save(cr);
    cairo_translate(cr, seatX, seatY);
    cairo_rotate(cr, physics.bodyTilt.value);
    cairo_scale(cr, sx, sy);
    auto trB = [&]() { traceBodyById(cr, id, topY, botY, w, lieS); };
    if (outlineOnly) {
        if (attachBefore || attachAfter) drawBodyAttachments(cr, id, topY, botY, w, lieS, physics, pal, sOx, true, rimCol, rimW, false);
        trB(); cairo_set_source_rgba(cr, rimCol.r, rimCol.g, rimCol.b, rimCol.a);
        cairo_set_line_width(cr, rimW); cairo_set_line_join(cr, CAIRO_LINE_JOIN_ROUND); cairo_stroke(cr);
    } else {
        if (attachBefore) drawBodyAttachments(cr, id, topY, botY, w, lieS, physics, pal, sOx, false, rimCol, rimW, false);
        if (id == "watermelon-bro") drawWatermelonInterior(cr, topY, botY, w, lieS, pal, sOx, sOy, sSX, sSY);
        else if (id == "acoustic-guitar") drawAcousticGuitarInterior(cr, topY, botY, w, lieS, pal, sOx, sOy, sSX, sSY);
        else {
            fillVelvet(cr, trB, -w * 1.05, topY, w * 2.1, botY - topY, pal.top, pal.mid, pal.bottom, pal.mid, sOx, sOy, sSX, sSY);
            cairo_save(cr); trB(); cairo_clip(cr);
            drawCharacterBodyDetails(cr, id, topY, botY, w, lieS, pal, sOx, sOy);
            cairo_restore(cr);
        }
        if (attachAfter) drawBodyAttachments(cr, id, topY, botY, w, lieS, physics, pal, sOx, false, rimCol, rimW, false);
    }
    cairo_restore(cr);
}

inline void drawScruffBody(cairo_t* cr, PtD head, const CatPhysics& physics, const LivePalette& pal,
                           bool outlineOnly, const RGBA& rimCol) {
    std::string id = pal.id;
    double topY = -43.5, botY = 58.0, w = 46.5;
    if (id == "watermelon-bro")       { topY = -41.0; botY = 53.0; w = 64.5; }
    else if (id == "banana-bro")      { topY = -54.0; botY = 62.0; w = 66.5; }
    else if (id == "acoustic-guitar") { topY = -48.0; botY = 52.0; w = 48.0; }
    else if (id == "bass-bro")        { topY = -40.0; botY = 58.0; w = 49.0; }
    else if (id == "golden-shrimp")   { topY = -44.0; botY = 50.0; w = 56.0; }
    else if (id == "green-apple")     { topY = -44.0; botY = 52.0; w = 54.5; }
    double rimW = 6.2;
    bool attachBefore = (id == "acoustic-guitar" || id == "green-apple");
    bool attachAfter = (id == "banana-bro" || id == "bass-bro" || id == "golden-shrimp");

    cairo_save(cr);
    cairo_translate(cr, head.x, head.y);
    cairo_rotate(cr, physics.headTilt.value * 0.35);
    auto trB = [&]() { traceBodyById(cr, id, topY, botY, w, 0.0); };
    if (outlineOnly) {
        if (attachBefore || attachAfter) drawBodyAttachments(cr, id, topY, botY, w, 0.0, physics, pal, 0.0, true, rimCol, rimW, true);
        trB(); cairo_set_source_rgba(cr, rimCol.r, rimCol.g, rimCol.b, rimCol.a);
        cairo_set_line_width(cr, rimW); cairo_set_line_join(cr, CAIRO_LINE_JOIN_ROUND); cairo_stroke(cr);
    } else {
        if (attachBefore) drawBodyAttachments(cr, id, topY, botY, w, 0.0, physics, pal, 0.0, false, rimCol, rimW, true);
        if (id == "watermelon-bro") drawWatermelonInterior(cr, topY, botY, w, 0.0, pal, 0, 0, 1, 1);
        else if (id == "acoustic-guitar") drawAcousticGuitarInterior(cr, topY, botY, w, 0.0, pal, 0, 0, 1, 1);
        else {
            fillVelvet(cr, trB, -w * 1.05, topY, w * 2.1, botY - topY, pal.top, pal.mid, pal.bottom, pal.mid, 0, 0, 1, 1);
            cairo_save(cr); trB(); cairo_clip(cr);
            drawCharacterBodyDetails(cr, id, topY, botY, w, 0.0, pal, 0, 0);
            cairo_restore(cr);
        }
        if (attachAfter) drawBodyAttachments(cr, id, topY, botY, w, 0.0, physics, pal, 0.0, false, rimCol, rimW, true);
    }
    cairo_restore(cr);
}

inline void drawPetSparkles(cairo_t* cr, const CatPhysics& physics) {
    for (const auto& sp : physics.sparkles) {
        if (sp.isSleepZ) continue;
        double life = clampD(sp.age / std::max(0.01f, sp.lifetime), 0, 1);
        double a = std::sin(life * 3.14159265358979);
        if (a <= 0.02) continue;
        double r = 5.6 * (1.15 + 0.35 * a);
        cairo_save(cr);
        cairo_translate(cr, sp.position.x, sp.position.y);
        cairo_rotate(cr, (life - 0.5) * 0.8);
        cairo_pattern_t* hg = cairo_pattern_create_radial(0, 0, 0, 0, 0, r * 1.7);
        addStopHex(hg, 0.0, 0xFFD62E, 0.45 * a); addStopHex(hg, 1.0, 0xFFD62E, 0.0);
        cairo_set_source(cr, hg); cairo_arc(cr, 0, 0, r * 1.7, 0, 6.2831853); cairo_fill(cr); cairo_pattern_destroy(hg);
        drawStar4(cr, 0, 0, r + 2.0, 0xFFFFFF, a);
        drawStar4(cr, 0, 0, r + 0.7, 0xD97706, a);
        drawStar4(cr, 0, 0, r - 0.4, 0xFFD62E, a);
        cairo_restore(cr);
    }
}

inline void drawDizzyHaloStars(cairo_t* cr, double wx, double wy, const CatPhysics& physics, double dizzy, double dizzyFall) {
    if (dizzy < 0.12) return;
    double da = std::min(1.0, (dizzy - 0.10) / 0.22), lift = 42.0 + dizzyFall * 10.0;
    cairo_save(cr);
    cairo_translate(cr, wx, wy - lift);
    const double dashes[2] = { 4.0, 4.0 };
    cairo_set_dash(cr, dashes, 2, 0.0);
    setHex(cr, 0xFFD62E, 0.42 * da); cairo_set_line_width(cr, 1.6);
    cairo_save(cr); cairo_scale(cr, 27.0, 8.0); cairo_arc(cr, 0, 0, 1.0, 0, 6.2831853); cairo_restore(cr); cairo_stroke(cr);
    cairo_set_dash(cr, nullptr, 0, 0.0);
    for (int i = 0; i < 3; ++i) {
        double a = physics.dizzyPhase * 0.85 + i * 2.0943951;
        double sx = std::cos(a) * 27.0, sy = std::sin(a) * 8.0;
        double depth = 0.78 + 0.28 * ((std::sin(a) + 1.0) * 0.5), sz = 6.2 * depth, al = da * (0.7 + 0.3 * depth);
        drawStar4(cr, sx, sy, sz + 1.8, 0xFFFFFF, al, a * 1.2);
        drawStar4(cr, sx, sy, sz,       0xFFD426, al, a * 1.2);
    }
    cairo_restore(cr);
}

inline void drawSleepZzz(cairo_t* cr, PtD head, const CatPhysics& physics) {
    double s = std::max((double)physics.sleepiness, (double)physics.lieIntensity.value);
    if (s < 0.65 || physics.scruffDrag.value > 0.1) return;
    double alpha = clampD((s - 0.65) / 0.30, 0, 1);
    cairo_select_font_face(cr, "sans-serif", CAIRO_FONT_SLANT_NORMAL, CAIRO_FONT_WEIGHT_BOLD);
    for (int i = 0; i < 3; ++i) {
        double phase = std::fmod(physics.time * 0.45 + i * 0.33, 1.0);
        double a = alpha * std::sin(phase * 3.14159265358979);
        if (a <= 0.04) continue;
        double x = head.x + 38.0 + phase * 20.0 + std::sin(phase * 6.0) * 4.0;
        double y = head.y - 22.0 - phase * 42.0;
        cairo_set_font_size(cr, 10.0 + phase * 6.0);
        setHex(cr, 0xFFFFFF, 0.88 * a); cairo_move_to(cr, x + 1, y + 1); cairo_show_text(cr, "Z");
        setHex(cr, 0x3882F6, 0.92 * a); cairo_move_to(cr, x, y); cairo_show_text(cr, "Z");
    }
}

inline void coverEyeGoals(const std::string& id, PtD& lOut, PtD& rOut) {
    if (id == "acoustic-guitar")     { lOut = { -10.5,  7.5 }; rOut = { 10.5,  7.5 }; }
    else if (id == "bass-bro")       { lOut = {  -9.5, -3.5 }; rOut = { 12.5, -3.5 }; }
    else if (id == "golden-shrimp")  { lOut = { -35.0, -4.0 }; rOut = { -17.0, -4.0 }; }
    else if (id == "banana-bro")     { lOut = {  11.5,  6.5 }; rOut = { 30.5,  6.5 }; }
    else if (id == "watermelon-bro") { lOut = { -12.5,-11.5 }; rOut = { 12.5,-11.5 }; }
    else if (id == "green-apple")    { lOut = { -11.5, -4.5 }; rOut = { 11.5, -4.5 }; }
    else                             { lOut = { -13.5,-13.5 }; rOut = { 13.5,-13.5 }; }
}

}  // namespace mojo_cairo

class MojoRenderer {
public:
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

    static cairo_surface_t* atlasFor(const SkinSpec& skin) {
        const std::string key = cacheKeyFor(skin);
        auto it = g_cache().find(key);
        if (it != g_cache().end()) return it->second;
        const uint8_t* png = nullptr;
        size_t len = 0;
        if (!skin.mojoAtlasPng.empty()) {
            png = skin.mojoAtlasPng.data(); len = skin.mojoAtlasPng.size();
        } else {
            const mojo_atlas::CharacterInfo& c = mojo_atlas::findCharacter(skin.mojoId);
            png = c.pngData; len = c.pngSize;
        }
        cairo_surface_t* surf = decodePngBytes(png, len);
        g_cache()[key] = surf;
        if (surf) computeBounds(surf, g_bounds()[key]);
        return surf;
    }

    // Legacy compat table (kept for scripts/check-mojo.sh cross-port contract).
    static void mojoTopAccNudges(const char* id, double& dx, double& dy) {
        dx = 0.0; dy = 0.0;
        if (!std::strcmp(id, "banana-bro")) { dx = 60.0; dy = 20.0; }
        else if (!std::strcmp(id, "bass-bro")) { dx = 0.0; dy = 22.0; }
    }

    static void drawMojoScene(cairo_t* cr, const CatPhysics& physics, const SkinSpec& skin,
                              const KeyboardSkinSpec& kbSkin, const CatSettings& settings) {
        using namespace mojo_cairo;
        const LivePalette pal = paletteFor(skin.mojoId);
        const std::string id = pal.id;
        const RGBA rimCol = CatRenderer::outlineColorRGBA();
        const bool drawRim = settings.whiteOutline;
        const double rimW = 6.2;

        double t = physics.time;
        double scruff = clampD(physics.scruffDrag.value, 0, 1);
        double lie = clampD(physics.lieIntensity.value, 0, 1), lieS = lie * lie * (3.0 - 2.0 * lie);
        double dizzy = clampD(physics.dizzyIntensity.value, 0, 1);
        double dizzyFallRaw = clampD((dizzy - 0.38) / 0.58, 0, 1);
        double dizzyFall = dizzyFallRaw * dizzyFallRaw * (3.0 - 2.0 * dizzyFallRaw);
        double preWobble = clampD((dizzy - 0.08) / 0.30, 0, 1) * (1.0 - dizzyFall);
        double fallAngle = -dizzyFall * 1.44 + std::sin(t * 9.5) * 0.16 * preWobble;
        double fallShiftX = dizzyFall * 46.0, fallShiftY = dizzyFall * 16.0;
        double anger = clampD(physics.angerIntensity.value, 0, 1);
        double angerShakeX = (anger > 0.12 && dizzy < 0.2) ? std::sin(t * 46.0) * 2.4 * anger : 0.0;

        double covTarget = (physics.passwordFieldFocused && scruff < 0.1 && dizzy < 0.2) ? 1.0 : 0.0;
        double& covVal = g_coverSmooth();
        double& covT = g_coverLastT();
        if (covT >= 0.0 && t > covT && t - covT < 0.5) covVal += (covTarget - covVal) * std::min(1.0, (t - covT) * 10.0);
        else covVal = covTarget;
        covT = t;
        double coverP = clampD(covVal, 0, 1);

        auto drawLiveLightstick = [&](PtD center) {
            double m = clampD(physics.musicIntensity, 0, 1), pop = m * m * (3.0 - 2.0 * m);
            if (pop < 0.01) return;
            SkinSpec stickSkin = SkinSpec::builtInMojo("bubu-orange");
            cairo_surface_t* atlas = atlasFor(stickSkin);
            if (!atlas) return;
            const mojo_atlas::Rect& sr = mojo_atlas::kRects[mojo_atlas::lightstick];
            double phase = physics.musicPhase, beat = 0.5 + 0.5 * std::sin(phase * 2.0);
            double handX = center.x + 68.0, handY = center.y + 46.0;
            double sway = 0.24 + std::sin(phase * 1.15) * 0.32 * pop;
            double targetH = 94.0, k = targetH / std::max(1.0, (double)sr.h);
            double stickH = (double)sr.h * k, stickW = (double)sr.w * k, breathe = 1.0 + m * 0.18 * beat;
            RGBA glowCol = { 0x1E / 255.0, 0xB8 / 255.0, 1.0, 1.0 };

            cairo_save(cr);
            cairo_translate(cr, handX, handY);
            cairo_rotate(cr, sway);
            drawSoftGlow(cr, 0, -stickH * 0.69, std::max(30.0, stickW * 2.1) * breathe, glowCol, pop * (0.58 + 0.32 * beat));
            drawSprite(cr, atlas, mojo_atlas::lightstickGlow, 0, 0, 0.5, 1.0, k, 0.0, pop * (0.72 + 0.22 * beat));
            drawSprite(cr, atlas, mojo_atlas::lightstick, 0, 0, 0.5, 1.0, k, 0.0, pop);
            drawStar4(cr, 0, -stickH * 0.88, 5.5 * breathe, 0xFFFFFF, pop * 0.45 * beat, t * 1.6);
            for (int i = 0; i < 4; ++i) {
                double a = phase * 0.9 + i * 1.5707963;
                double rise = std::fmod(t * 22.0 + i * 12.0, 42.0);
                double nx = std::sin(a) * 18.0 + (i % 2 == 0 ? 10.0 : -10.0);
                double ny = -stickH * 0.82 - rise;
                double fade = std::sin((rise / 42.0) * 3.14159265358979);
                if (i % 2 == 0) drawNote(cr, nx, ny, 9.5, glowCol, pop * 0.95 * fade, std::sin(a) * 0.3);
                else drawStar4(cr, nx, ny, 4.2, 0xFFFFFF, pop * 0.88 * fade, a);
            }
            cairo_restore(cr);
        };

        // ---- Scruff-Lifted Pose ----
        if (scruff > 0.04) {
            double deskAlpha = 1.0 - smoothstepD(0.0, 0.55, scruff);
            if (deskAlpha > 0.02) {
                cairo_save(cr);
                cairo_push_group(cr);
                cairo_translate(cr, 0, scruff * 26.0);
                if (physics.isTabletActive) CatRenderer::drawTablet(cr, physics, settings.keyboardTheme, settings.eyeTheme);
                else CatRenderer::drawMouse(cr, physics, kbSkin);
                CatRenderer::drawKeyboard(cr, physics, kbSkin, settings.eyeTheme, settings.showKeyLegends, settings.showsKeyboardMarquee(), settings.flipHorizontal);
                cairo_pop_group_to_source(cr);
                cairo_paint_with_alpha(cr, deskAlpha);
                cairo_restore(cr);
            }
            double swing = clampD(physics.scruffSwing.value, -0.55, 0.55);
            double tallDrop = (id == "acoustic-guitar" || id == "bass-bro") ? 18.0 : 0.0;
            PtD head = { CatPhysics::SeatAnchor.x + physics.bodyShiftX.value, 122.0 - scruff * 10.0 + tallDrop };
            double yawRad = physics.headYaw.value * kurorig::YawPerUnit * 0.5;
            double pitchRad = physics.headPitch.value * kurorig::PitchPerUnit * 0.5;
            bool isSh = (id == "golden-shrimp");
            double scW0 = isSh ? 9.6 : 15.0, scW1 = isSh ? 8.0 : 12.5;
            double shW = (id == "watermelon-bro") ? 40.0 : (id == "bass-bro" ? 37.0 : (isSh ? 28.0 : 31.5));
            double sway = std::sin(t * 4.5) * 6.0 + swing * 18.0;
            PtD ls = { head.x - shW, head.y + 18.0 }, rs = { head.x + shW, head.y + 18.0 };
            PtD lt = { head.x - (shW + 5.0) + sway, head.y + 62.0 }, rt = { head.x + (shW + 5.0) + sway, head.y + 62.0 };
            PtD lm = { (ls.x + lt.x) * 0.5 - 3.0, (ls.y + lt.y) * 0.5 }, rm = { (rs.x + rt.x) * 0.5 + 3.0, (rs.y + rt.y) * 0.5 };

            cairo_save(cr);
            cairo_translate(cr, head.x, head.y - 42.0); cairo_rotate(cr, swing * 0.32); cairo_translate(cr, -head.x, -(head.y - 42.0));
            if (drawRim) {
                drawBubuLeaves(cr, head, physics, pal, true, rimCol, rimW, yawRad, pitchRad);
                drawScruffBody(cr, head, physics, pal, true, rimCol);
                drawPlushArm(cr, ls, lm, lt, scW0, scW1, pal, true, rimCol, rimW);
                drawPlushArm(cr, rs, rm, rt, scW0, scW1, pal, true, rimCol, rimW);
            }
            drawBubuLeaves(cr, head, physics, pal, false, rimCol, rimW, yawRad, pitchRad);
            drawScruffBody(cr, head, physics, pal, false, rimCol);
            drawPlushArm(cr, ls, lm, lt, scW0, scW1, pal, false, rimCol, rimW);
            drawPlushArm(cr, rs, rm, rt, scW0, scW1, pal, false, rimCol, rimW);
            drawLiveFace(cr, head, physics, pal, yawRad, pitchRad, scruff);
            drawLiveLightstick(head);
            cairo_restore(cr);
            drawPetSparkles(cr, physics);
            return;
        }

        // ---- Seated / Typing / Gamepad / Sleep / Dizzy Scene ----
        double breath = std::sin(t * 2.1) * 1.6;
        double seatX = CatPhysics::SeatAnchor.x + physics.bodyShiftX.value + angerShakeX;
        double seatY = CatPhysics::SeatAnchor.y + lieS * 10.0;
        PtD head = {
            seatX + physics.bodyTilt.value * 32.0 + physics.headYaw.value * kurorig::HeadShiftPerYaw - lieS * 3.0,
            178.0 + physics.headOffsetY.value + physics.headPitch.value * 4.8 + breath * 1.1 + lieS * 28.0
        };
        double yawRad = physics.headYaw.value * kurorig::YawPerUnit;
        double pitchRad = physics.headPitch.value * kurorig::PitchPerUnit;
        const bool holdingGamepad = skin.supportsGamepad() && physics.holdsGamepad();

        if (!holdingGamepad) {
            if (physics.isTabletActive) {
                CatRenderer::drawTablet(cr, physics, settings.keyboardTheme, settings.eyeTheme);
                if (!physics.leftPawOnMouse || dizzy > 0.35 || lie > 0.45) {
                    CatRenderer::drawParkedStylus(cr, settings.keyboardTheme, settings.eyeTheme);
                }
            } else {
                CatRenderer::drawMouse(cr, physics, kbSkin);
            }
            CatRenderer::drawKeyboard(cr, physics, kbSkin, settings.eyeTheme, settings.showKeyLegends, settings.showsKeyboardMarquee(), settings.flipHorizontal);
        }

        cairo_save(cr);
        if (std::fabs(fallAngle) > 0.001 || std::fabs(fallShiftX) > 0.1 || std::fabs(fallShiftY) > 0.1) {
            cairo_translate(cr, seatX + fallShiftX, seatY + fallShiftY);
            cairo_rotate(cr, fallAngle);
            cairo_translate(cr, -seatX, -seatY);
        }

        auto drawSeatedArms = [&](bool outlineOnly) {
            if (lieS > 0.76 || dizzy >= 0.48) return;
            if (outlineOnly && dizzy > 0.40) return;
            BodyShoulders bs = bodyShouldersFor(seatX, seatY, head, physics, id);
            Pt lP = physics.leftPaw.point(), rP = physics.rightPaw.point();
            bool lAct = physics.leftPawTyping || physics.leftPawOnMouse || holdingGamepad ||
                        std::hypot(lP.x - CatPhysics::LeftPawRest.x, lP.y - CatPhysics::LeftPawRest.y) > 5.0f;
            bool rAct = physics.rightPawTyping || holdingGamepad ||
                        std::hypot(rP.x - CatPhysics::RightPawRest.x, rP.y - CatPhysics::RightPawRest.y) > 5.0f;
            double idleBotY = std::max(std::max(bs.ls.y, bs.rs.y) + 12.0, seatY + 1.0 + lieS * 6.0);
            PtD lTip = holdingGamepad ? PtD{ seatX - 41.0, 236.0 } : (lAct ? PtD{ lP.x, lP.y } : PtD{ seatX - bs.idleX, idleBotY });
            PtD rTip = holdingGamepad ? PtD{ seatX + 41.0, 236.0 } : (rAct ? PtD{ rP.x, rP.y } : PtD{ seatX + bs.idleX, idleBotY });
            PtD lMid = { (bs.ls.x + lTip.x) * 0.5 - bs.flare, (bs.ls.y + lTip.y) * 0.5 - (lAct ? 7.0 : 0.0) };
            PtD rMid = { (bs.rs.x + rTip.x) * 0.5 + bs.flare, (bs.rs.y + rTip.y) * 0.5 - (rAct ? 7.0 : 0.0) };
            drawPlushArm(cr, bs.ls, lMid, lTip, bs.w0, bs.w1, pal, outlineOnly, rimCol, rimW);
            drawPlushArm(cr, bs.rs, rMid, rTip, bs.w0, bs.w1, pal, outlineOnly, rimCol, rimW);
        };

        if (drawRim) {
            drawBubuLeaves(cr, head, physics, pal, true, rimCol, rimW, yawRad, pitchRad);
            drawBodySilhouette(cr, seatX, seatY, head, physics, pal, true, rimCol);
            if (coverP < 0.02) drawSeatedArms(true);
        }
        drawBubuLeaves(cr, head, physics, pal, false, rimCol, rimW, yawRad, pitchRad);
        drawBodySilhouette(cr, seatX, seatY, head, physics, pal, false, rimCol);
        if (coverP < 0.02) {
            drawSeatedArms(false);
            if (holdingGamepad) {
                CatRenderer::drawGamepad(cr, (float)seatX, physics, drawRim);
                CatRenderer::drawGamepadBadges(cr, (float)seatX, physics, settings.flipHorizontal, kuro_ux::keyBadgeScaleFactor(settings.keyBadgeScalePct));
            }
        }
        drawLiveFace(cr, head, physics, pal, yawRad, pitchRad, 0.0);
        if (coverP >= 0.02) {
            double s = coverP * coverP * (3.0 - 2.0 * coverP);
            BodyShoulders bs = bodyShouldersFor(seatX, seatY, head, physics, id);
            PtD lRest = { seatX - bs.idleX, seatY + 1.0 }, rRest = { seatX + bs.idleX, seatY + 1.0 };
            PtD lg, rg; coverEyeGoals(id, lg, rg);
            PtD lEye = { head.x + lg.x, head.y + lg.y }, rEye = { head.x + rg.x, head.y + rg.y };
            PtD lTip = { lRest.x + (lEye.x - lRest.x) * s, lRest.y + (lEye.y - lRest.y) * s };
            PtD rTip = { rRest.x + (rEye.x - rRest.x) * s, rRest.y + (rEye.y - rRest.y) * s };
            PtD lMid = { (bs.ls.x + lTip.x) * 0.5 - 10.0 * s, (bs.ls.y + lTip.y) * 0.5 + 3.0 };
            PtD rMid = { (bs.rs.x + rTip.x) * 0.5 + 10.0 * s, (bs.rs.y + rTip.y) * 0.5 + 3.0 };
            double cw0 = (id == "golden-shrimp") ? 10.2 : 16.5, cw1 = (id == "golden-shrimp") ? 9.6 : 16.5;
            drawPlushArm(cr, bs.ls, lMid, lTip, cw0, cw1, pal, false, rimCol, rimW);
            drawPlushArm(cr, bs.rs, rMid, rTip, cw0, cw1, pal, false, rimCol, rimW);
        }
        drawLiveLightstick(head);
        drawSleepZzz(cr, head, physics);
        cairo_restore(cr);

        if (dizzy > 0.12) {
            double relX = head.x - seatX, relY = head.y - seatY;
            double wHeadX = seatX + fallShiftX + relX * std::cos(fallAngle) - relY * std::sin(fallAngle);
            double wHeadY = seatY + fallShiftY + relX * std::sin(fallAngle) + relY * std::cos(fallAngle);
            drawDizzyHaloStars(cr, wHeadX, wHeadY, physics, dizzy, dizzyFall);
        }
        drawPetSparkles(cr, physics);
    }

private:
    static std::unordered_map<std::string, cairo_surface_t*>& g_cache() {
        static std::unordered_map<std::string, cairo_surface_t*> m; return m;
    }
    static std::unordered_map<std::string, std::array<MojoBounds, mojo_atlas::kSpriteCount>>& g_bounds() {
        static std::unordered_map<std::string, std::array<MojoBounds, mojo_atlas::kSpriteCount>> m; return m;
    }
    static double& g_coverSmooth() { static double v = 0.0; return v; }
    static double& g_coverLastT() { static double v = -1.0; return v; }

    struct PngCursor { const uint8_t* data; size_t size; size_t offset; };
    static cairo_status_t readPngMem(void* closure, unsigned char* out, unsigned int length) {
        auto* c = static_cast<PngCursor*>(closure);
        if (c->offset + length > c->size) return CAIRO_STATUS_READ_ERROR;
        std::memcpy(out, c->data + c->offset, length);
        c->offset += length;
        return CAIRO_STATUS_SUCCESS;
    }
    static cairo_surface_t* decodePngBytes(const uint8_t* data, size_t size) {
        if (!data || size < 8) return nullptr;
        PngCursor cur{ data, size, 0 };
        cairo_surface_t* s = cairo_image_surface_create_from_png_stream(readPngMem, &cur);
        if (!s || cairo_surface_status(s) != CAIRO_STATUS_SUCCESS) {
            if (s) cairo_surface_destroy(s);
            return nullptr;
        }
        return s;
    }
    static void computeBounds(cairo_surface_t* surf, std::array<MojoBounds, mojo_atlas::kSpriteCount>& out) {
        cairo_surface_flush(surf);
        const int w = cairo_image_surface_get_width(surf), h = cairo_image_surface_get_height(surf);
        const int stride = cairo_image_surface_get_stride(surf);
        const uint8_t* data = cairo_image_surface_get_data(surf);
        for (int s = 0; s < mojo_atlas::kSpriteCount; ++s) {
            const mojo_atlas::Rect& r = mojo_atlas::kRects[s];
            int minX = r.w, minY = r.h, maxX = -1, maxY = -1;
            if (data && r.x + r.w <= w && r.y + r.h <= h) {
                for (int y = 0; y < r.h; ++y) {
                    const uint32_t* row = reinterpret_cast<const uint32_t*>(data + (r.y + y) * stride) + r.x;
                    for (int x = 0; x < r.w; ++x) {
                        if ((row[x] >> 24) > 24) {
                            if (x < minX) minX = x;
                            if (x > maxX) maxX = x;
                            if (y < minY) minY = y;
                            if (y > maxY) maxY = y;
                        }
                    }
                }
            }
            out[s] = (maxX >= 0) ? MojoBounds{ (double)minX, (double)minY, (double)(maxX - minX + 1), (double)(maxY - minY + 1) }
                                 : MojoBounds{ 0, 0, (double)r.w, (double)r.h };
        }
    }
    static void drawSprite(cairo_t* cr, cairo_surface_t* atlas, mojo_atlas::SpriteId id,
                           double px, double py, double ax, double ay, double sc, double rot, double alpha) {
        if (!atlas || alpha <= 0.001) return;
        const mojo_atlas::Rect& r = mojo_atlas::kRects[id];
        double dw = r.w * sc, dh = r.h * sc;
        cairo_save(cr);
        cairo_translate(cr, px, py);
        if (rot != 0.0) cairo_rotate(cr, rot);
        cairo_translate(cr, -dw * ax, -dh * ay);
        cairo_scale(cr, sc, sc);
        cairo_set_source_surface(cr, atlas, -r.x, -r.y);
        cairo_rectangle(cr, 0, 0, r.w, r.h);
        cairo_clip(cr);
        cairo_paint_with_alpha(cr, alpha);
        cairo_restore(cr);
    }
    static void drawSoftGlow(cairo_t* cr, double cx, double cy, double radius, const RGBA& col, double alpha) {
        double r = std::max(1.0, radius);
        cairo_pattern_t* g = cairo_pattern_create_radial(cx, cy, 0.0, cx, cy, r);
        cairo_pattern_add_color_stop_rgba(g, 0.0, col.r, col.g, col.b, 0.58 * alpha);
        cairo_pattern_add_color_stop_rgba(g, 1.0, col.r, col.g, col.b, 0.0);
        cairo_set_source(cr, g);
        cairo_arc(cr, cx, cy, r, 0, 6.28318530717958);
        cairo_fill(cr);
        cairo_pattern_destroy(g);
    }
    static void drawNote(cairo_t* cr, double x, double y, double size, const RGBA& col, double alpha, double rot) {
        cairo_save(cr);
        cairo_translate(cr, x, y); cairo_rotate(cr, rot);
        cairo_set_source_rgba(cr, col.r, col.g, col.b, alpha);
        cairo_save(cr); cairo_translate(cr, -size * 0.11, size * 0.34); cairo_scale(cr, size * 0.31, size * 0.22);
        cairo_arc(cr, 0, 0, 1.0, 0, 6.28318530717958); cairo_fill(cr); cairo_restore(cr);
        cairo_set_line_width(cr, std::max(1.5, size * 0.16)); cairo_set_line_cap(cr, CAIRO_LINE_CAP_ROUND);
        cairo_move_to(cr, size * 0.16, size * 0.34); cairo_line_to(cr, size * 0.16, -size * 0.62);
        mojo_cairo::quadTo(cr, size * 0.16, -size * 0.62, size * 0.56, -size * 0.46, size * 0.52, -size * 0.10);
        cairo_stroke(cr);
        cairo_restore(cr);
    }
};

inline void drawMojoScene(cairo_t* cr, const CatPhysics& physics, const SkinSpec& skin,
                          const KeyboardSkinSpec& kbSkin, const CatSettings& settings) {
    MojoRenderer::drawMojoScene(cr, physics, skin, kbSkin, settings);
}

inline void purgeMojoAtlasCache() {
    MojoRenderer::purgeMojoAtlasCache();
}
