// Headless Windows GDI+ visual verification harness for KuroMojo.
// Renders all 8 approved STAYREAL MOJO FAMILY dolls using the EXACT production
// CatRenderer::draw() / drawMojoScene() path into a 4x2 grid PNG (`win-all-8.png`)
// so CI can inspect real Windows GDI+ pixels side-by-side against macOS.
#define NOMINMAX
#include <windows.h>
#include <gdiplus.h>
#include <cstdio>
#include <cstring>
#include "../../windows/src/CatRenderer.hpp"
#include "../../windows/src/MojoRenderer.hpp"

#pragma comment(lib, "gdiplus.lib")

static bool getPngEncoderClsid(CLSID* outClsid) {
    UINT num = 0, size = 0;
    Gdiplus::GetImageEncodersSize(&num, &size);
    if (size == 0) return false;
    auto* buf = static_cast<Gdiplus::ImageCodecInfo*>(std::malloc(size));
    if (!buf) return false;
    Gdiplus::GetImageEncoders(num, size, buf);
    bool ok = false;
    for (UINT i = 0; i < num; ++i) {
        if (std::wcscmp(buf[i].MimeType, L"image/png") == 0) {
            *outClsid = buf[i].Clsid;
            ok = true;
            break;
        }
    }
    std::free(buf);
    return ok;
}

int main() {
    Gdiplus::GdiplusStartupInput si;
    ULONG_PTR token = 0;
    Gdiplus::GdiplusStartup(&token, &si, nullptr);

    constexpr int cols = 4, rows = 3;
    constexpr int cellW = 360, cellH = 320;
    constexpr float scale = 1.5f;
    const int outW = (int)(cols * cellW * scale);
    const int outH = (int)(rows * cellH * scale);

    Gdiplus::Bitmap out(outW, outH, PixelFormat32bppPARGB);
    Gdiplus::Graphics g(&out);
    g.SetSmoothingMode(Gdiplus::SmoothingModeHighQuality);
    g.SetCompositingQuality(Gdiplus::CompositingQualityHighQuality);
    g.Clear(Gdiplus::Color(255, 24, 26, 36));

    CatSettings settings;
    settings.whiteOutline = true;
    settings.showKeyLegends = true;
    settings.keyboardMarquee = false;
    KeyboardSkinSpec kbSkin = KeyboardSkinSpec::builtInTheme(0);

    // Rows 0-1: all 8 approved dolls in idle
    for (size_t i = 0; i < SkinSpec::kApprovedMojoCount; ++i) {
        const auto& c = SkinSpec::kApprovedMojoRoster[i];
        SkinSpec skin = SkinSpec::builtInMojo(c.id);
        CatPhysics physics;
        physics.time = 1.2f;

        int col = (int)(i % cols);
        int row = (int)(i / cols);
        Gdiplus::GraphicsState st = g.Save();
        g.TranslateTransform(col * cellW * scale, row * cellH * scale);
        g.ScaleTransform(scale, scale);
        CatRenderer::draw(g, physics, settings, skin, kbSkin);
        g.Restore(st);
    }

    // Row 2: pose & gaze verification on Orange Bubu (Look Up / Look Down / Typing Reach / Pet Happy)
    for (int col = 0; col < 4; ++col) {
        SkinSpec skin = SkinSpec::builtInMojo("bubu-orange");
        CatPhysics physics;
        physics.time = 1.2f;
        if (col == 0) { // Looking UP (cursor above pet -> negative pitch & negative gaze.y)
            physics.headPitch.value = -0.85f;
            physics.eyeGaze.x.value = 0.0f;
            physics.eyeGaze.y.value = -0.85f;
        } else if (col == 1) { // Looking DOWN (cursor below pet -> positive pitch & positive gaze.y)
            physics.headPitch.value = 0.85f;
            physics.eyeGaze.x.value = 0.0f;
            physics.eyeGaze.y.value = 0.85f;
        } else if (col == 2) { // Typing with both paws reaching keys
            physics.leftPaw.x.value = 232.0f; physics.leftPaw.y.value = 258.0f; physics.leftPawTyping = true;
            physics.rightPaw.x.value = 256.0f; physics.rightPaw.y.value = 266.0f; physics.rightPawTyping = true;
        } else { // Pet happy ^ ^
            physics.petHeadIntensity = 1.0f;
        }
        Gdiplus::GraphicsState st = g.Save();
        g.TranslateTransform(col * cellW * scale, 2 * cellH * scale);
        g.ScaleTransform(scale, scale);
        CatRenderer::draw(g, physics, settings, skin, kbSkin);
        g.Restore(st);
    }

    CLSID pngClsid;
    if (!getPngEncoderClsid(&pngClsid)) {
        std::fprintf(stderr, "PNG encoder not found\n");
        return 1;
    }
    if (out.Save(L"win-all-8.png", &pngClsid, nullptr) != Gdiplus::Ok) {
        std::fprintf(stderr, "Failed to save win-all-8.png\n");
        return 1;
    }
    std::printf("Saved win-all-8.png (%dx%d)\n", outW, outH);
    Gdiplus::GdiplusShutdown(token);
    return 0;
}
