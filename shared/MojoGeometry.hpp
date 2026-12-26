// shared/MojoGeometry.hpp — Single Source of Truth for ALL 8 MOJO FAMILY plush geometries,
// silhouettes, interior embroidery paths, welded attachments, shoulders, metrics & palettes.
// Shared by Windows (GDI+) and Linux (Cairo), transcribed verbatim from macOS `Sources/MojoRenderer.swift`.
// Any PathSink providing `moveTo(x,y)`, `lineTo(x,y)`, `quadTo(qx,qy,x,y)`,
// `cubicTo(c1x,c1y,c2x,c2y,x,y)`, `close()` gets bit-for-bit identical Bezier shapes on every platform.
#pragma once
#include <algorithm>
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

struct ScruffMetrics { double topY, botY, w, shW; };

struct ShoulderSpec {
    double lFracX, lFracY, rFracX, rFracY;
    double idleBotX;
    double w0, w1, flare;
};

struct CoverEyeGoals { double lx, ly, rx, ry; };

struct FaceAnchor { double faceX, faceY, faceScale, eyeSep; };

// MARK: - Verbatim Palettes & Metrics (from macOS `Sources/MojoRenderer.swift`)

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

inline ScruffMetrics scruffMetricsFor(const std::string& id) {
    if (id == "watermelon-bro")  return { -41.0, 53.0, 64.5, 40.0 };
    if (id == "banana-bro")      return { -54.0, 62.0, 66.5, 31.5 };
    if (id == "acoustic-guitar") return { -48.0, 52.0, 48.0, 31.5 };
    if (id == "bass-bro")        return { -40.0, 58.0, 49.0, 37.0 };
    if (id == "golden-shrimp")   return { -44.0, 50.0, 56.0, 28.0 };
    if (id == "green-apple")     return { -44.0, 52.0, 54.5, 31.5 };
    return { -43.5, 58.0, 46.5, 31.5 };
}

inline ShoulderSpec shoulderSpecFor(const std::string& id) {
    if (id == "banana-bro")      return { -0.44, 0.74, 0.42, 0.72, 31.0, 17.5, 14.2,  6.0 };
    if (id == "bass-bro")        return { -0.74, 0.72, 0.74, 0.72, 36.5, 17.5, 14.2,  6.0 };
    if (id == "watermelon-bro")  return { -0.60, 0.68, 0.60, 0.68, 36.0, 17.5, 14.2,  6.0 };
    if (id == "acoustic-guitar") return { -0.66, 0.72, 0.66, 0.72, 29.0, 17.5, 14.2,  6.0 };
    if (id == "green-apple")     return { -0.60, 0.69, 0.60, 0.69, 28.5, 17.5, 14.2,  6.0 };
    if (id == "golden-shrimp")   return { -0.48, 0.82, 0.48, 0.82, 26.5, 10.2,  8.2, 11.0 };
    return                              { -0.62, 0.68, 0.62, 0.68, 28.0, 17.5, 14.2,  6.0 };
}

inline CoverEyeGoals coverEyeGoalsFor(const std::string& id) {
    if (id == "acoustic-guitar") return { -10.5,   7.5,  10.5,   7.5 };
    if (id == "bass-bro")        return {  -9.5,  -3.5,  12.5,  -3.5 };
    if (id == "golden-shrimp")   return { -35.0,  -4.0, -17.0,  -4.0 };
    if (id == "banana-bro")      return {  11.5,   6.5,  30.5,   6.5 };
    if (id == "watermelon-bro")  return { -12.5, -11.5,  12.5, -11.5 };
    if (id == "green-apple")     return { -11.5,  -4.5,  11.5,  -4.5 };
    return                              { -13.5, -13.5,  13.5, -13.5 };
}

inline FaceAnchor faceAnchorFor(const std::string& id) {
    if (id == "watermelon-bro")  return {   0.0, -7.5, 1.02, 13.0 };
    if (id == "banana-bro")      return {  21.0,  8.0, 0.86, 11.2 };
    if (id == "acoustic-guitar") return {   0.0, 10.2, 0.87, 11.2 };
    if (id == "bass-bro")        return {   1.5, -1.2, 0.90, 12.4 };
    if (id == "golden-shrimp")   return { -26.0, -1.5, 0.83, 12.2 };
    if (id == "green-apple")     return {   0.0, -1.5, 0.98, 11.2 };
    return                              {   0.0, -5.5, 1.00, 11.2 };
}

inline bool attachesBeforeFill(const std::string& id) {
    return id == "acoustic-guitar" || id == "green-apple";
}

inline bool attachesAfterFill(const std::string& id) {
    return id == "banana-bro" || id == "bass-bro" || id == "golden-shrimp";
}

// MARK: - Helper for Smooth Closed Quadratic Spline Contour

template <typename Sink>
inline void traceSmoothClosed(Sink& s, const std::vector<Pt2>& pts) {
    const size_t n = pts.size();
    if (n < 3) return;
    s.moveTo((pts[n - 1].x + pts[0].x) * 0.5, (pts[n - 1].y + pts[0].y) * 0.5);
    for (size_t i = 0; i < n; ++i) {
        const Pt2& next = pts[(i + 1) % n];
        s.quadTo(pts[i].x, pts[i].y, (pts[i].x + next.x) * 0.5, (pts[i].y + next.y) * 0.5);
    }
    s.close();
}

// MARK: - All 8 Approved Character Body Silhouettes (100% Verbatim macOS `Sources/MojoRenderer.swift`)

// 1. Orange Bubu & Blue Bubu: 96-sample micro-fuzz cotton-stuffed ball (`liveBallPath`)
template <typename Sink>
inline void traceBallPath(Sink& s, double topY, double botY, double w, double lieS) {
    const double h = botY - topY;
    const double cy = topY + h * (0.50 + lieS * 0.04);
    const double hUp = cy - topY, hLo = botY - cy;
    const double wUp = w * (0.99 - lieS * 0.03), wLo = w;
    constexpr int n = 96;
    std::vector<Pt2> pts;
    pts.reserve(n);
    for (int i = 0; i < n; ++i) {
        const double th = (double)i / (double)n * 6.283185307179586;
        const double sn = std::sin(th), cs = std::cos(th);
        const double rx = cs >= 0.0 ? wUp : wLo;
        const double ry = cs >= 0.0 ? hUp : hLo;
        const double px = sn * rx, py = cy - cs * ry;
        const double nx = sn / std::max(1.0, rx), ny = -cs / std::max(1.0, ry);
        const double nl = std::max(0.0001, std::hypot(nx, ny));
        const double fuzz = 0.50 + 0.30 * std::sin(i * 2.7 + 0.4) + 0.20 * std::cos(i * 5.3);
        const double bump = (i % 2 == 0) ? (0.16 + fuzz * 0.14) : -(0.05 + fuzz * 0.04);
        pts.push_back({ px + (nx / nl) * bump, py + (ny / nl) * bump });
    }
    traceSmoothClosed(s, pts);
}

// 2. Green Apple: soft cotton-stuffed plush cushion silhouette (`liveRealApplePath`)
template <typename Sink>
inline void traceRealApplePath(Sink& s, double topY, double botY, double w, double lieS) {
    const double h = botY - topY;
    const double dimpleY = topY + h * (0.034 - lieS * 0.012);
    const double cheekY = topY + h * (0.48 + lieS * 0.04);
    s.moveTo(0.0, dimpleY);
    s.cubicTo( w * 0.15, dimpleY,          w * 0.28, topY,             w * 0.44, topY);
    s.cubicTo( w * 0.78, topY,             w * 1.02, topY + h * 0.22,  w * 1.01, cheekY);
    s.cubicTo( w * 1.00, topY + h * 0.78,  w * 0.56, botY + 1.0,       0.0,      botY);
    s.cubicTo(-w * 0.56, botY + 1.0,      -w * 1.00, topY + h * 0.78, -w * 1.01, cheekY);
    s.cubicTo(-w * 1.02, topY + h * 0.22, -w * 0.78, topY,            -w * 0.44, topY);
    s.cubicTo(-w * 0.28, topY,            -w * 0.15, dimpleY,          0.0,      dimpleY);
    s.close();
}

// 3. Watermelon Bro: half-moon D-slice plush wedge (`liveWatermelonPath`)
template <typename Sink>
inline void traceWatermelonPath(Sink& s, double topY, double botY, double w, double lieS) {
    const double h = botY - topY;
    const double topMidY = topY + h * (0.04 + lieS * 0.05);
    const double cornerY = topMidY + h * 0.14;
    const double drop = botY - cornerY;
    s.moveTo(-w * 0.90, topMidY + 1.5);
    s.quadTo(0.0, topMidY - 2.5, w * 0.90, topMidY + 1.5);
    s.cubicTo( w * 0.99, topMidY + 2.0,         w * 1.01, cornerY - 4.0,          w,       cornerY);
    s.cubicTo( w * 0.99, cornerY + drop * 0.56, w * 0.55, botY,                   0.0,     botY);
    s.cubicTo(-w * 0.55, botY,                 -w * 0.99, cornerY + drop * 0.56, -w,       cornerY);
    s.cubicTo(-w * 1.01, cornerY - 4.0,        -w * 0.99, topMidY + 2.0,         -w * 0.90, topMidY + 1.5);
    s.close();
}

// 4. Banana Bro: organic tapered plush J-crescent (`liveBananaPath`)
template <typename Sink>
inline void traceBananaPath(Sink& s, double topY, double botY, double w, double lieS) {
    const double h = botY - topY;
    const Pt2 tipApex = { -w * 0.96, topY + h * (0.54 + lieS * 0.07) };
    const Pt2 tipUpper = { -w * 0.78, topY + h * (0.535 + lieS * 0.07) };
    const Pt2 neckL = { w * 0.36, topY + h * (0.08 + lieS * 0.08) };
    const Pt2 neckR = { w * 0.72, topY + h * (0.08 + lieS * 0.08) };
    const double slimBot = botY - h * 0.065;
    const Pt2 leftBelly = { -w * 0.74, topY + h * (0.76 + lieS * 0.04) };
    s.moveTo(tipApex.x, tipApex.y);
    s.cubicTo(-w * 0.92, topY + h * (0.485 + lieS * 0.072), -w * 0.85, topY + h * (0.505 + lieS * 0.071), tipUpper.x, tipUpper.y);
    s.cubicTo(-w * 0.56, topY + h * (0.625 + lieS * 0.062), -w * 0.04, topY + h * (0.60 + lieS * 0.06),   w * 0.14,   topY + h * (0.48 + lieS * 0.06));
    s.cubicTo( w * 0.28, topY + h * (0.37 + lieS * 0.06),    w * 0.36, topY + h * (0.22 + lieS * 0.07),   neckL.x,    neckL.y);
    s.quadTo(  w * 0.54, topY + h * (0.05 + lieS * 0.08),    neckR.x,  neckR.y);
    s.cubicTo( w * 0.84, topY + h * (0.24 + lieS * 0.06),    w * 0.84, topY + h * (0.37 + lieS * 0.05),   w * 0.74,   topY + h * (0.50 + lieS * 0.04));
    s.cubicTo( w * 0.62, topY + h * 0.79,                    w * 0.34, slimBot + 1.0,                    -w * 0.04,   slimBot);
    s.cubicTo(-w * 0.36, slimBot - 0.5,                     -w * 0.58, topY + h * (0.87 + lieS * 0.02),   leftBelly.x, leftBelly.y);
    s.cubicTo(-w * 0.87, topY + h * (0.68 + lieS * 0.05),   -w * 1.00, topY + h * (0.60 + lieS * 0.065),  tipApex.x,  tipApex.y);
    s.close();
}

// 5. Acoustic Guitar: exact STAYREAL figure-8 body with flat neck seat (`liveAcousticGuitarPath`)
template <typename Sink>
inline void traceAcousticGuitarPath(Sink& s, double topY, double botY, double w, double lieS) {
    const double h = botY - topY;
    const double neckY = topY + h * (0.04 + lieS * 0.05);
    const double upperY = topY + h * 0.24;
    const double waistY = topY + h * 0.44;
    const double lowerY = topY + h * 0.72;
    const double upperW = w * 0.82;
    const double waistW = w * 0.72;
    const double lowerW = w * 1.00;
    s.moveTo(-13.0, neckY);
    s.lineTo( 13.0, neckY);
    s.cubicTo( upperW * 0.62, neckY,            upperW,        neckY + h * 0.06,  upperW, upperY);
    s.cubicTo( upperW,        upperY + h * 0.10, waistW,       waistY - h * 0.08, waistW, waistY);
    s.cubicTo( waistW,        waistY + h * 0.09, lowerW,       lowerY - h * 0.16, lowerW, lowerY);
    s.cubicTo( lowerW,        botY - h * 0.05,   lowerW * 0.56, botY,             0.0,    botY);
    s.cubicTo(-lowerW * 0.56, botY,             -lowerW,       botY - h * 0.05,  -lowerW, lowerY);
    s.cubicTo(-lowerW,        lowerY - h * 0.16,-waistW,       waistY + h * 0.09,-waistW, waistY);
    s.cubicTo(-waistW,        waistY - h * 0.08,-upperW,       upperY + h * 0.10,-upperW, upperY);
    s.cubicTo(-upperW,        neckY + h * 0.06, -upperW * 0.62, neckY,           -13.0,   neckY);
    s.close();
}

// 6. Bass Bro: exact STAYREAL Fender P-Bass tall left horn + shorter right cutaway horn (`liveBassBodyPath`)
template <typename Sink>
inline void traceBassBodyPath(Sink& s, double topY, double botY, double w, double lieS) {
    const double h = botY - topY;
    const double neckY = topY + h * (0.21 + lieS * 0.05);
    const double waistY = topY + h * 0.48;
    const double boutY = topY + h * 0.74;
    s.moveTo(-7.5, neckY);
    s.lineTo(14.5, neckY + 2.0);
    s.cubicTo( 24.0,     neckY + 3.0,       w * 0.62, topY + h * 0.12,   w * 0.84, topY + h * 0.19);
    s.cubicTo( w * 1.04, topY + h * 0.27,   w * 0.84, topY + h * 0.39,   w * 0.74, waistY);
    s.cubicTo( w * 0.70, waistY + h * 0.10, w * 1.02, waistY + h * 0.14, w * 0.98, boutY);
    s.cubicTo( w * 0.96, botY - h * 0.03,   w * 0.46, botY + 1.0,        0.0,      botY);
    s.cubicTo(-w * 0.46, botY + 1.0,       -w * 1.00, botY - h * 0.03,  -w * 1.02, boutY);
    s.cubicTo(-w * 1.04, waistY + h * 0.14,-w * 0.78, waistY + h * 0.08,-w * 0.78, waistY);
    s.cubicTo(-w * 0.94, topY + h * 0.30,  -w * 0.96, topY + h * 0.04,  -w * 0.62, topY - h * 0.01);
    s.cubicTo(-w * 0.30, topY - h * 0.05,  -16.0,     neckY + 2.0,      -7.5,      neckY);
    s.close();
}

// 7. Golden Shrimp: exact STAYREAL curled C-shrimp with progressively slimmed tail neck (`liveGoldenShrimpPath`)
template <typename Sink>
inline void traceGoldenShrimpPath(Sink& s, double topY, double botY, double w, double lieS) {
    const double h = botY - topY;
    const double eqY = topY + h * (0.52 + lieS * 0.03);
    const double drop = botY - eqY;
    s.moveTo(-w * 0.42, topY);
    s.cubicTo(-w * 0.06, topY + h * 0.01,          w * 0.09, topY + h * 0.14,       w * 0.05, topY + h * 0.30);
    s.cubicTo( w * 0.03, topY + h * 0.42,         -w * 0.01, topY + h * 0.49,       0.0,      topY + h * 0.56);
    s.cubicTo( w * 0.04, topY + h * 0.67,          w * 0.25, topY + h * 0.66,       w * 0.32, topY + h * 0.54);
    s.cubicTo( w * 0.38, topY + h * 0.46,          w * 0.38, topY + h * 0.37,       w * 0.36, topY + h * 0.30);
    s.cubicTo( w * 0.45, topY + h * 0.26,          w * 0.55, topY + h * 0.24,       w * 0.64, topY + h * 0.24);
    s.cubicTo( w * 0.77, topY + h * 0.30,          w * 0.88, eqY - drop * 0.32,     w * 0.88, eqY);
    s.cubicTo( w * 0.88, eqY + drop * 0.58,        w * 0.46, botY,                 -w * 0.04, botY);
    s.cubicTo(-w * 0.56, botY,                    -w * 0.97, eqY + drop * 0.56,    -w * 0.97, topY + h * (0.49 + lieS * 0.03));
    s.cubicTo(-w * 0.97, topY + h * 0.20,         -w * 0.76, topY - h * 0.01,      -w * 0.42, topY);
    s.close();
}

template <typename Sink>
inline void traceBodyById(Sink& s, const std::string& id, double topY, double botY, double w, double lieS) {
    if (id == "green-apple")          traceRealApplePath(s, topY, botY, w, lieS);
    else if (id == "watermelon-bro")  traceWatermelonPath(s, topY, botY, w, lieS);
    else if (id == "banana-bro")      traceBananaPath(s, topY, botY, w, lieS);
    else if (id == "acoustic-guitar") traceAcousticGuitarPath(s, topY, botY, w, lieS);
    else if (id == "bass-bro")        traceBassBodyPath(s, topY, botY, w, lieS);
    else if (id == "golden-shrimp")   traceGoldenShrimpPath(s, topY, botY, w, lieS);
    else                              traceBallPath(s, topY, botY, w, lieS);
}

// MARK: - Leaves (Verbatim macOS 12-Cubic 3-Wave Radish Leaf & Oval Apple Leaf)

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

    s.moveTo(-hw * 0.19, 1.8);
    s.quadTo(0.0, 3.2, hw * 0.19, 1.8);
    cub(pt(0.28, 0.11),                 pt(rW1, 0.18 + rYShift),        pt(rW1, 0.31 + rYShift));
    cub(pt(rW1, 0.40 + rYShift),        pt(rW1 * 0.77, 0.39 + rYShift), pt(rW1 * 0.77, 0.44 + rYShift));
    cub(pt(rW1 * 0.77, 0.49 + rYShift), pt(rW2, 0.48 + rYShift),        pt(rW2, 0.59 + rYShift));
    cub(pt(rW2, 0.67 + rYShift),        pt(rW2 * 0.75, 0.67 + rYShift), pt(rW2 * 0.75, 0.72 + rYShift));
    const double apexX = topShift + bend * hw * 0.45;
    cub(pt(rW2 * 0.75, 0.77 + rYShift), pt(rW3 * 0.90, 0.77),           pt(rW3 * 0.88, 0.83));
    cub(pt(rW3 * 0.88, 0.935),          { apexX + hw * rW3 * 0.46, -len }, { apexX, -len });
    cub({ apexX - hw * lW3 * 0.46, -len }, pt(-lW3 * 0.88, 0.935 + lYShift * 0.3), pt(-lW3 * 0.88, 0.83 + lYShift * 0.4));
    cub(pt(-lW3 * 0.90, 0.77 + lYShift * 0.5), pt(-lW2 * 0.74, 0.76 + lYShift),    pt(-lW2 * 0.74, 0.71 + lYShift));
    cub(pt(-lW2 * 0.74, 0.66 + lYShift), pt(-lW2, 0.66 + lYShift),      pt(-lW2, 0.57 + lYShift));
    cub(pt(-lW2, 0.47 + lYShift),       pt(-lW1 * 0.76, 0.47 + lYShift), pt(-lW1 * 0.76, 0.42 + lYShift));
    cub(pt(-lW1 * 0.76, 0.37 + lYShift), pt(-lW1, 0.37 + lYShift),      pt(-lW1, 0.29 + lYShift));
    cub(pt(-lW1, 0.17 + lYShift),       pt(-0.28, 0.11),                { -hw * 0.19, 1.8 });
    s.close();
}

template <typename Sink>
inline void traceOvalLeaf(Sink& s, double len, double hw) {
    s.moveTo(0.0, 2.0);
    s.cubicTo( hw * 0.72, -len * 0.08,  hw * 1.08, -len * 0.28,  hw, -len * 0.52);
    s.cubicTo( hw * 0.96, -len * 0.80,  hw * 0.45, -len,         0.0, -len);
    s.cubicTo(-hw * 0.45, -len,        -hw * 0.96, -len * 0.80, -hw, -len * 0.52);
    s.cubicTo(-hw * 1.08, -len * 0.28, -hw * 0.72, -len * 0.08,  0.0, 2.0);
    s.close();
}

// MARK: - Character Interior Details & Welded Attachment Paths (Verbatim macOS)

template <typename Sink>
inline void traceWatermelonSweatDrop(Sink& s) {
    s.moveTo(0.0, -8.5);
    s.cubicTo( 2.2, -4.0,  4.8,  0.5,  4.4,  4.5);
    s.cubicTo( 4.0,  7.4,  2.2,  8.2,  0.0,  8.2);
    s.cubicTo(-2.2,  8.2, -4.0,  7.4, -4.4,  4.5);
    s.cubicTo(-4.8,  0.5, -2.2, -4.0,  0.0, -8.5);
    s.close();
}

// Acoustic Guitar: 3 organic curved tortoiseshell pickguard splashes (`drawLiveAcousticGuitarBody`)
template <typename Sink>
inline void traceAcousticGuitarPickguard1(Sink& s, double shCX, double shCY) {
    s.moveTo(shCX + 18.0, shCY - 11.5);
    s.cubicTo(shCX + 25.0, shCY - 8.5, shCX + 28.5, shCY - 2.5, shCX + 26.0, shCY + 1.5);
    s.cubicTo(shCX + 23.0, shCY + 5.2, shCX + 17.5, shCY + 4.5, shCX + 16.0, shCY + 2.0);
    s.cubicTo(shCX + 19.0, shCY - 2.5, shCX + 19.0, shCY - 7.5, shCX + 18.0, shCY - 11.5);
    s.close();
}

template <typename Sink>
inline void traceAcousticGuitarPickguard2(Sink& s, double shCX, double shCY) {
    s.moveTo(shCX + 15.8, shCY + 5.0);
    s.cubicTo(shCX + 18.6, shCY + 8.0, shCX + 16.8, shCY + 14.0, shCX + 12.6, shCY + 13.0);
    s.cubicTo(shCX + 10.2, shCY + 12.0, shCX + 12.4, shCY + 7.0, shCX + 15.8, shCY + 5.0);
    s.close();
}

template <typename Sink>
inline void traceAcousticGuitarPickguard3(Sink& s, double shCX, double shCY) {
    s.moveTo(shCX + 22.4, shCY + 5.5);
    s.cubicTo(shCX + 26.4, shCY + 9.0, shCX + 26.0, shCY + 16.0, shCX + 23.4, shCY + 17.5);
    s.cubicTo(shCX + 20.0, shCY + 18.2, shCX + 19.4, shCY + 10.0, shCX + 22.4, shCY + 5.5);
    s.close();
}

// Acoustic Guitar: embroidered smiling chocolate bridge (`drawLiveAcousticGuitarBody`)
template <typename Sink>
inline void traceAcousticGuitarBridge(Sink& s, double shCX, double brY) {
    s.moveTo(shCX - 22.0, brY - 4.2);
    s.quadTo(shCX, brY - 1.2, shCX + 22.0, brY - 4.2);
    s.cubicTo(shCX + 22.8, brY + 0.5, shCX + 21.0, brY + 3.8, shCX + 18.5, brY + 5.2);
    s.quadTo(shCX, brY + 11.6, shCX - 18.5, brY + 5.2);
    s.cubicTo(shCX - 21.0, brY + 3.8, shCX - 22.8, brY + 0.5, shCX - 22.0, brY - 4.2);
    s.close();
}

// Acoustic Guitar: welded fretboard neck & flared 4-cubic plush headstock (`drawLiveMojoBodyAttachments`)
template <typename Sink>
inline void traceAcousticGuitarNeck(Sink& s, double neckH) {
    const double hsY = -neckH;
    s.moveTo(-13.5, 18.0);
    s.cubicTo(-11.8, 2.0, -10.5, hsY + 12.0, -11.0, hsY + 2.0);
    s.lineTo( 11.0, hsY + 2.0);
    s.cubicTo( 10.5, hsY + 12.0, 11.8, 2.0,   13.5, 18.0);
    s.close();
}

template <typename Sink>
inline void traceAcousticGuitarHeadstock(Sink& s, double hsY, double hsH) {
    s.moveTo(-11.2, hsY + 3.0);
    s.cubicTo(-15.2, hsY - hsH * 0.14, -16.8, hsY - hsH * 0.45, -16.0, hsY - hsH * 0.72);
    s.cubicTo(-15.2, hsY - hsH * 0.96,  -8.2, hsY - hsH,          0.0, hsY - hsH);
    s.cubicTo(  8.2, hsY - hsH,         15.2, hsY - hsH * 0.96,  16.0, hsY - hsH * 0.72);
    s.cubicTo( 16.8, hsY - hsH * 0.45,  15.2, hsY - hsH * 0.14,  11.2, hsY + 3.0);
    s.close();
}

// Banana Bro: ridges, seamless tail tip clip/seam, welded crown stalk (`drawLiveBananaDetails` & attachments)
template <typename Sink>
inline void traceBananaLowerRidge(Sink& s, double topY, double botY, double w, double lieS, double ox, double oy) {
    const double h = botY - topY;
    s.moveTo(-w * 0.74 + ox, topY + h * (0.68 + lieS * 0.04) + oy);
    s.cubicTo(-w * 0.48 + ox, botY - h * 0.145 + oy, -w * 0.04 + ox, botY - h * 0.115 + oy, w * 0.28 + ox, topY + h * 0.78 + oy);
}

template <typename Sink>
inline void traceBananaUpperRidge(Sink& s, double topY, double botY, double w, double ox, double oy) {
    const double h = botY - topY;
    s.moveTo(w * 0.56 + ox, topY + h * 0.16 + oy);
    s.cubicTo(w * 0.68 + ox, topY + h * 0.28 + oy, w * 0.70 + ox, topY + h * 0.39 + oy, w * 0.64 + ox, topY + h * 0.48 + oy);
}

template <typename Sink>
inline void traceBananaTailCap(Sink& s, double topY, double botY, double w, double lieS) {
    const double h = botY - topY;
    s.moveTo(-w * 0.75, topY + h * (0.46 + lieS * 0.07));
    s.quadTo(-w * 0.79, topY + h * (0.59 + lieS * 0.06), -w * 0.87, topY + h * (0.74 + lieS * 0.05));
    s.lineTo(-w * 1.15, topY + h * 0.82);
    s.lineTo(-w * 1.15, topY + h * 0.38);
    s.close();
}

template <typename Sink>
inline void traceBananaTailSeam(Sink& s, double topY, double botY, double w, double lieS) {
    const double h = botY - topY;
    s.moveTo(-w * 0.75, topY + h * (0.46 + lieS * 0.07));
    s.quadTo(-w * 0.79, topY + h * (0.59 + lieS * 0.06), -w * 0.87, topY + h * (0.74 + lieS * 0.05));
}

template <typename Sink>
inline void traceBananaCrownStalk(Sink& s, double bS) {
    s.moveTo(-12.0 * bS, 5.5);
    s.cubicTo(-13.4 * bS,  -2.0 * bS, -17.4 * bS, -10.5 * bS, -15.4 * bS, -16.8 * bS);
    s.cubicTo( -9.8 * bS, -23.0 * bS,   9.5 * bS, -24.0 * bS,  15.2 * bS, -17.8 * bS);
    s.cubicTo( 17.6 * bS, -11.2 * bS,  14.0 * bS,  -2.0 * bS,  12.2 * bS,   5.5);
    s.quadTo(   0.0,        7.4,      -12.0 * bS,   5.5);
    s.close();
}

// Bass Bro: raised P-Bass pickguard, slanted black neck, Fender headstock (`drawLiveBassDetails` & attachments)
template <typename Sink>
inline void traceBassPickguard(Sink& s, double topY, double botY, double w, double ox, double oy) {
    const double h = botY - topY;
    s.moveTo(-w * 0.34 + ox, topY + h * 0.24 + oy);
    s.cubicTo( 4.0 + ox,      topY + h * 0.30 + oy,  w * 0.56 + ox, topY + h * 0.18 + oy,  w * 0.74 + ox, topY + h * 0.25 + oy);
    s.cubicTo( w * 0.86 + ox, topY + h * 0.32 + oy,  w * 0.62 + ox, topY + h * 0.42 + oy,  w * 0.62 + ox, topY + h * 0.52 + oy);
    s.cubicTo( w * 0.64 + ox, topY + h * 0.59 + oy,  w * 0.84 + ox, topY + h * 0.65 + oy,  w * 0.74 + ox, topY + h * 0.72 + oy);
    s.cubicTo( w * 0.64 + ox, topY + h * 0.80 + oy,  w * 0.48 + ox, topY + h * 0.75 + oy,  w * 0.36 + ox, topY + h * 0.69 + oy);
    s.cubicTo( w * 0.10 + ox, topY + h * 0.64 + oy, -w * 0.28 + ox, topY + h * 0.67 + oy, -w * 0.52 + ox, topY + h * 0.66 + oy);
    s.cubicTo(-w * 0.72 + ox, topY + h * 0.64 + oy, -w * 0.72 + ox, topY + h * 0.54 + oy, -w * 0.64 + ox, topY + h * 0.45 + oy);
    s.cubicTo(-w * 0.58 + ox, topY + h * 0.34 + oy, -w * 0.52 + ox, topY + h * 0.22 + oy, -w * 0.34 + ox, topY + h * 0.24 + oy);
    s.close();
}

template <typename Sink>
inline void traceBassNeck(Sink& s, double bS, double neckH) {
    s.moveTo(-11.5 * bS, 12.0 * bS);
    s.lineTo( -9.0 * bS, -neckH);
    s.lineTo(  9.0 * bS, -neckH);
    s.lineTo( 11.5 * bS, 12.0 * bS);
    s.close();
}

template <typename Sink>
inline void traceBassHeadstock(Sink& s, double bS, double hsY) {
    s.moveTo(-9.5 * bS, hsY + 2.5 * bS);
    s.cubicTo(-14.8 * bS, hsY -  4.0 * bS, -15.6 * bS, hsY - 12.0 * bS, -13.5 * bS, hsY - 19.0 * bS);
    s.cubicTo(-11.0 * bS, hsY - 29.0 * bS,  -5.0 * bS, hsY - 35.5 * bS,   3.5 * bS, hsY - 34.5 * bS);
    s.cubicTo( 12.0 * bS, hsY - 33.5 * bS,  16.5 * bS, hsY - 27.0 * bS,  14.5 * bS, hsY - 20.5 * bS);
    s.cubicTo( 12.0 * bS, hsY - 15.0 * bS,  14.8 * bS, hsY - 10.5 * bS,  12.5 * bS, hsY -  6.0 * bS);
    s.cubicTo( 10.5 * bS, hsY -  2.0 * bS,   9.8 * bS, hsY +  0.5 * bS,   9.5 * bS, hsY +  2.5 * bS);
    s.close();
}

// Golden Shrimp: tangerine stripe, wavy butter-cream hair cap, coral-red heart fin
template <typename Sink>
inline void traceGoldenShrimpStripe(Sink& s, double ax, double ay, double bx, double by, double tx, double ty) {
    s.moveTo(ax, ay);
    s.lineTo(bx, by);
    s.quadTo((bx + tx) * 0.5 + (ty - by) * 0.06, (by + ty) * 0.5 - (tx - bx) * 0.06, tx, ty);
    s.quadTo((ax + tx) * 0.5 - (ty - ay) * 0.06, (ay + ty) * 0.5 + (tx - ax) * 0.06, ax, ay);
    s.close();
}

template <typename Sink>
inline void traceGoldenShrimpHairCap(Sink& s, double topY, double botY, double w, double ox, double oy) {
    const double h = botY - topY;
    s.moveTo(-w * 1.10 + ox, topY - 10.0);
    s.lineTo( w * 0.22 + ox, topY - 10.0);
    s.lineTo( w * 0.16 + ox, topY + h * 0.55 + oy);
    s.cubicTo(-w * 0.04 + ox, topY + h * 0.50 + oy, -w * 0.12 + ox, topY + h * 0.34 + oy, -w * 0.28 + ox, topY + h * 0.34 + oy);
    s.cubicTo(-w * 0.44 + ox, topY + h * 0.34 + oy, -w * 0.50 + ox, topY + h * 0.20 + oy, -w * 0.64 + ox, topY + h * 0.21 + oy);
    s.cubicTo(-w * 0.80 + ox, topY + h * 0.22 + oy, -w * 0.94 + ox, topY + h * 0.31 + oy, -w * 1.08 + ox, topY + h * 0.35 + oy);
    s.close();
}

template <typename Sink>
inline void traceGoldenShrimpHeartFin(Sink& s, double sSc) {
    s.moveTo(0.0, 12.0 * sSc);
    s.cubicTo(-14.0 * sSc,   7.0 * sSc, -27.5 * sSc,   1.0 * sSc, -24.5 * sSc, -10.0 * sSc);
    s.cubicTo(-22.5 * sSc, -21.0 * sSc, -17.5 * sSc, -27.5 * sSc, -11.0 * sSc, -26.5 * sSc);
    s.cubicTo( -4.5 * sSc, -25.5 * sSc,  -2.0 * sSc, -20.5 * sSc,   0.0,       -17.0 * sSc);
    s.cubicTo(  2.5 * sSc, -21.5 * sSc,   7.5 * sSc, -28.5 * sSc,  14.5 * sSc, -28.0 * sSc);
    s.cubicTo( 22.5 * sSc, -27.5 * sSc,  27.5 * sSc, -19.5 * sSc,  24.5 * sSc,  -9.5 * sSc);
    s.cubicTo( 21.5 * sSc,   2.0 * sSc,  11.0 * sSc,   8.5 * sSc,   0.0,        12.0 * sSc);
    s.close();
}

// Green Apple: plump cocoa plush stem
template <typename Sink>
inline void traceGreenAppleStem(Sink& s, double aSc) {
    s.moveTo(-6.2 * aSc, 8.0);
    s.cubicTo(-6.5 * aSc,  -5.0 * aSc, -7.6 * aSc, -16.0 * aSc, -6.4 * aSc, -25.0 * aSc);
    s.cubicTo(-3.6 * aSc, -29.8 * aSc,  3.6 * aSc, -29.2 * aSc,  6.0 * aSc, -24.2 * aSc);
    s.cubicTo( 5.4 * aSc, -14.0 * aSc,  5.5 * aSc,  -4.0 * aSc,  5.8 * aSc,   8.0);
    s.close();
}

// Shared plush arm ribbon with rounded shoulder cap (exact macOS `CatRenderer.swift` L6140-6147)
template <typename Sink, int Steps = 12>
inline void tracePlushArm(Sink& s, Pt2 p0, Pt2 p1, Pt2 p2, double w0, double w1,
                          Pt2 (&rightE)[Steps + 1], Pt2 (&leftE)[Steps + 1]) {
    for (int i = 0; i <= Steps; ++i) {
        const double u = (double)i / (double)Steps, v = 1.0 - u;
        const double x = v * v * p0.x + 2.0 * v * u * p1.x + u * u * p2.x;
        const double y = v * v * p0.y + 2.0 * v * u * p1.y + u * u * p2.y;
        const double tx = 2.0 * v * (p1.x - p0.x) + 2.0 * u * (p2.x - p1.x);
        const double ty = 2.0 * v * (p1.y - p0.y) + 2.0 * u * (p2.y - p1.y);
        const double tl = std::max(1.0, std::hypot(tx, ty));
        const double nx = -ty / tl, ny = tx / tl;
        const double hw = (w0 + (w1 - w0) * u) * 0.5;
        rightE[i] = { x + nx * hw, y + ny * hw };
        leftE[i]  = { x - nx * hw, y - ny * hw };
    }
    const double stx = 2.0 * (p1.x - p0.x), sty = 2.0 * (p1.y - p0.y);
    const double stl = std::max(1.0, std::hypot(stx, sty));
    const Pt2 shCapCtrl = { p0.x - (stx / stl) * w0 * 0.55, p0.y - (sty / stl) * w0 * 0.55 };

    s.moveTo(rightE[0].x, rightE[0].y);
    for (int i = 1; i <= Steps; ++i) s.lineTo(rightE[i].x, rightE[i].y);
    for (int i = Steps; i >= 0; --i) s.lineTo(leftE[i].x, leftE[i].y);
    s.quadTo(shCapCtrl.x, shCapCtrl.y, rightE[0].x, rightE[0].y);
    s.close();
}

}  // namespace mojo_geo
