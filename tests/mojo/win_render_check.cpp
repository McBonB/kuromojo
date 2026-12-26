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

    constexpr int cols = 4, rows = 2;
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

    for (size_t i = 0; i < SkinSpec::kApprovedMojoCount; ++i) {
        const auto& c = SkinSpec::kApprovedMojoRoster[i];
        SkinSpec skin = SkinSpec::builtInMojo(c.id);
        CatPhysics physics;
        physics.time = 1.2f;
        physics.leftPaw.value = CatPhysics::LeftPawRest;
        physics.rightPaw.value = CatPhysics::RightPawRest;

        int col = (int)(i % cols);
        int row = (int)(i / cols);
        Gdiplus::GraphicsState st = g.Save();
        g.TranslateTransform(col * cellW * scale, row * cellH * scale);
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
