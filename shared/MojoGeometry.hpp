// shared/MojoGeometry.hpp — Single Source of Truth for MOJO FAMILY plush geometry & palettes
// Shared by Windows (GDI+) and Linux (Cairo), copied verbatim from macOS `Sources/MojoRenderer.swift`.
// Any PathSink providing `moveTo(x,y)`, `lineTo(x,y)`, `quadTo(qx,qy,x,y)`, `cubicTo(c1x,c1y,c2x,c2y,x,y)`, `close()`
// gets bit-for-bit identical Bezier silhouettes, 3-wave scalloped Bubu leaves, and palettes on every platform.
#pragma once
#include <cmath>
#include <cstdint>
#include <string>
#include <vector>

namespace mojo_geo {

struct Pt2 { double x, y; };

struct Palette {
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

struct BodyMetrics { double baseW, baseH, topDrop; };

// Verbatim palette hex values from macOS `Sources/MojoRenderer.swift` `livePalette`
inline Palette paletteFor(const std::string& id) {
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

inline BodyMetrics bodyMetricsFor(const std::string& id) {
    if (id == "green-apple")     return { 55.5,  92.0, 46.0 };
    if (id == "watermelon-bro")  return { 67.5,  90.0, 43.0 };
    if (id == "banana-bro")      return { 69.5, 120.0, 60.0 };
    if (id == "acoustic-guitar") return { 49.0,  98.0, 48.0 };
    if (id == "bass-bro")        return { 50.0,  96.0, 47.0 };
    if (id == "golden-shrimp")   return { 58.5,  95.0, 47.0 };
    return { 51.0, 95.0, 48.0 };
}

// Verbatim macOS `Sources/MojoRenderer.swift` `liveLeafPath`:
// Authentic 3-wave scalloped radish leaf with 2 deep pinches per side + organic mid-rib bend + plump round dome!
template <typename Sink>
inline void traceLeaf3Wave(Sink& s, double len, double hw, int variant) {
    const double bend    = (variant == 0) ? -0.15 : (variant == 2 ?  0.13  :  0.02);
    const double rW1     = (variant == 0) ?  0.84 : (variant == 2 ?  1.02  :  0.90);
    const double rW2     = (variant == 0) ?  1.02 : (variant == 2 ?  1.15  :  1.10);
    const double rW3     = (variant == 0) ?  0.86 : (variant == 2 ?  0.96  :  0.88);
    const double lW1     = (variant == 0) ?  0.96 : (variant == 2 ?  0.88  :  0.94);
    const double lW2     = (variant == 0) ?  1.16 : (variant == 2 ?  1.06  :  1.12);
    const double lW3     = (variant == 0) ?  0.94 : (variant == 2 ?  0.88  :  0.90);
    const double rYShift = (variant == 0) ?  0.02 : (variant == 2 ? -0.02  : -0.01);
    const double lYShift = (variant == 0) ? -0.02 : (variant == 2 ?  0.025 :  0.03);
    const double topShift = (variant == 0) ? -hw * 0.14 : (variant == 2 ? hw * 0.12 : 0.0);

    auto pt = [&](double nx, double ny) -> Pt2 {
        double curveX = bend * std::sin(ny * 3.14159265358979 * 0.85) * hw;
        return { nx * hw + curveX, -ny * len };
    };
    auto cub = [&](Pt2 c1, Pt2 c2, Pt2 dst) { s.cubicTo(c1.x, c1.y, c2.x, c2.y, dst.x, dst.y); };

    // Narrow pinched plush stalk root
    s.moveTo(-hw * 0.19, 1.8);
    s.quadTo(0.0, 3.2, hw * 0.19, 1.8);

    // RIGHT EDGE going UP: stalk -> Wave 1 -> pinch 1 -> Wave 2 -> pinch 2 -> round semicircular Wave 3 dome
    cub(pt(0.28, 0.11),              pt(rW1, 0.18 + rYShift),        pt(rW1, 0.31 + rYShift));
    cub(pt(rW1, 0.40 + rYShift),     pt(rW1 * 0.77, 0.39 + rYShift), pt(rW1 * 0.77, 0.44 + rYShift));
    cub(pt(rW1 * 0.77, 0.49 + rYShift), pt(rW2, 0.48 + rYShift),     pt(rW2, 0.59 + rYShift));
    cub(pt(rW2, 0.67 + rYShift),     pt(rW2 * 0.75, 0.67 + rYShift), pt(rW2 * 0.75, 0.72 + rYShift));
    const double apexX = topShift + bend * hw * 0.45;
    cub(pt(rW2 * 0.75, 0.77 + rYShift), pt(rW3 * 0.90, 0.77),        pt(rW3 * 0.88, 0.83));
    cub(pt(rW3 * 0.88, 0.935),       { apexX + hw * rW3 * 0.46, -len }, { apexX, -len });

    // LEFT EDGE going DOWN: round semicircular Wave 3 dome -> pinch 2 -> Wave 2 -> pinch 1 -> Wave 1 -> stalk
    cub({ apexX - hw * lW3 * 0.46, -len }, pt(-lW3 * 0.88, 0.935 + lYShift * 0.3), pt(-lW3 * 0.88, 0.83 + lYShift * 0.4));
    cub(pt(-lW3 * 0.90, 0.77 + lYShift * 0.5), pt(-lW2 * 0.74, 0.76 + lYShift),    pt(-lW2 * 0.74, 0.71 + lYShift));
    cub(pt(-lW2 * 0.74, 0.66 + lYShift), pt(-lW2, 0.66 + lYShift),   pt(-lW2, 0.57 + lYShift));
    cub(pt(-lW2, 0.47 + lYShift),    pt(-lW1 * 0.76, 0.47 + lYShift), pt(-lW1 * 0.76, 0.42 + lYShift));
    cub(pt(-lW1 * 0.76, 0.37 + lYShift), pt(-lW1, 0.37 + lYShift),   pt(-lW1, 0.29 + lYShift));
    cub(pt(-lW1, 0.17 + lYShift),    pt(-0.28, 0.11),                { -hw * 0.19, 1.8 });
    s.close();
}

// Verbatim macOS `livePlushOvalLeafPath` (used for Green Apple forest-emerald leaf)
template <typename Sink>
inline void traceOvalLeaf(Sink& s, double len, double hw) {
    s.moveTo(0.0, 2.0);
    s.cubicTo( hw * 0.72, -len * 0.08,  hw * 1.08, -len * 0.28,  hw, -len * 0.52);
    s.cubicTo( hw * 0.96, -len * 0.80,  hw * 0.45, -len,         0.0, -len);
    s.cubicTo(-hw * 0.45, -len,        -hw * 0.96, -len * 0.80, -hw, -len * 0.52);
    s.cubicTo(-hw * 1.08, -len * 0.28, -hw * 0.72, -len * 0.08,  0.0, 2.0);
    s.close();
}

}  // namespace mojo_geo
