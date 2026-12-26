// Cross-platform C++17 checks for the MOJO FAMILY plush dolls (shared/MojoAtlas.hpp + SkinSpec::builtInMojo).
// Run from the repo root:
//   c++ -std=c++17 -O2 -I shared tests/mojo/mojo_cpp_test.cpp -o /tmp/mojo_cpp_test && /tmp/mojo_cpp_test
#include <cstdio>
#include <cstdint>
#include <cstring>
#include <string>
#include <vector>
#include "MojoAtlas.hpp"
#include "SkinSpec.hpp"
#include "KeyboardSkinSpec.hpp"

static int failures = 0;
#define CHECK(cond, msg) do { if (!(cond)) { std::printf("FAIL: %s\n", msg); ++failures; } } while (0)

static bool pngSize(const uint8_t* d, size_t n, uint32_t& w, uint32_t& h) {
    static const uint8_t magic[8] = {0x89, 'P', 'N', 'G', 0x0D, 0x0A, 0x1A, 0x0A};
    if (n < 33 || std::memcmp(d, magic, 8) != 0 || std::memcmp(d + 12, "IHDR", 4) != 0) return false;
    auto be32 = [](const uint8_t* p) { return ((uint32_t)p[0] << 24) | ((uint32_t)p[1] << 16) | ((uint32_t)p[2] << 8) | p[3]; };
    w = be32(d + 16); h = be32(d + 20);
    return true;
}

static const char* kSkinFiles[] = {
    "banana-bro", "bass-bro", "bubu-blue", "bubu-orange", "cherry-twins", "green-apple",
    "little-chili", "pure-bunny", "red-apple", "shy-strawberry", "sweet-peach", "watermelon-bro",
};

int main() {
    CHECK(mojo_atlas::kCharacterCount == 12, "12 characters");
    CHECK(mojo_atlas::kSpriteCount == 19, "19 sprite slots");

    // 1. Every embedded atlas is a real 1024x384 PNG with a non-empty byte stream.
    std::printf("character            png bytes   size        topAcc permille\n");
    for (int i = 0; i < mojo_atlas::kCharacterCount; ++i) {
        const mojo_atlas::CharacterInfo& c = mojo_atlas::kCharacters[i];
        uint32_t w = 0, h = 0;
        bool ok = c.pngData && c.pngSize > 64 && pngSize(c.pngData, c.pngSize, w, h);
        CHECK(ok, c.id);
        CHECK(w == (uint32_t)mojo_atlas::kAtlasWidth && h == (uint32_t)mojo_atlas::kAtlasHeight, "atlas is 1024x384");
        CHECK(c.name_zh && *c.name_zh && c.name_en && *c.name_en, "bilingual names");
        CHECK(c.top_acc_scale_permille >= 500 && c.top_acc_scale_permille <= 2000, "topAcc scale in a sane range");
        std::printf("%-20s %8zu   %ux%u   %d\n", c.id, c.pngSize, w, h, c.top_acc_scale_permille);
        // every slot rect must sit inside the atlas
        for (int s = 0; s < mojo_atlas::kSpriteCount; ++s) {
            const mojo_atlas::Rect& r = mojo_atlas::kRects[s];
            CHECK(r.x >= 0 && r.y >= 0 && r.w > 0 && r.h > 0 && r.x + r.w <= mojo_atlas::kAtlasWidth && r.y + r.h <= mojo_atlas::kAtlasHeight,
                  "slot rect inside atlas");
        }
    }

    // 2. Id lookup: exact match, unknown id falls back to bubu-orange, never null.
    CHECK(std::strcmp(mojo_atlas::findCharacter("bass-bro").id, "bass-bro") == 0, "findCharacter exact");
    CHECK(std::strcmp(mojo_atlas::findCharacter("unknown").id, "bubu-orange") == 0, "findCharacter(unknown) -> bubu-orange");
    CHECK(std::strcmp(mojo_atlas::findCharacter("").id, "bubu-orange") == 0, "findCharacter(empty) -> bubu-orange");
    CHECK(&mojo_atlas::findCharacter("unknown") == &mojo_atlas::kCharacters[0], "fallback is kCharacters[0]");

    // 3. 12 built-in SkinSpecs.
    for (int i = 0; i < mojo_atlas::kCharacterCount; ++i) {
        SkinSpec s = SkinSpec::builtInMojo(mojo_atlas::kCharacters[i].id);
        CHECK(s.id == std::string("mojo:") + mojo_atlas::kCharacters[i].id, "builtInMojo id");
        CHECK(s.renderStyle == SkinRenderStyle::Mojo, "builtInMojo renderStyle");
        CHECK(s.builtIn && s.mojoId == mojo_atlas::kCharacters[i].id, "builtInMojo flags");
        CHECK(s.supportsGamepad(), "MOJO plush supports native gamepad mode");
        CHECK(s.mojoAtlasPng.empty(), "built-in uses the embedded atlas (no custom PNG)");
        CHECK(s.mojoLightstickColor.set && s.palette.body.set && s.palette.outline.set, "built-in palette");
    }
    // 3b. All 8 approved launch roster dolls resolve cleanly.
    CHECK(SkinSpec::kApprovedMojoCount == 8, "8 approved launch MOJO dolls");
    for (size_t i = 0; i < SkinSpec::kApprovedMojoCount; ++i) {
        SkinSpec s = SkinSpec::builtInMojo(SkinSpec::kApprovedMojoRoster[i].id);
        CHECK(s.id == std::string("mojo:") + SkinSpec::kApprovedMojoRoster[i].id, "approved roster id");
        CHECK(s.renderStyle == SkinRenderStyle::Mojo && s.supportsGamepad(), "approved roster style + gamepad");
    }
    CHECK(SkinSpec::builtInMojo("nope").id == "mojo:bubu-orange", "builtInMojo(unknown) normalises to bubu-orange");

    // 4. All 12 shipped skins/mojo/*.kurocat parse and bind to the matching character.
    for (const char* f : kSkinFiles) {
        std::string path = std::string("skins/mojo/") + f + ".kurocat";
        SkinSpec s; std::string err;
        bool ok = SkinSpec::loadFile(path, s, err);
        CHECK(ok, path.c_str());
        if (!ok) { std::printf("      %s: %s\n", path.c_str(), err.c_str()); continue; }
        CHECK(s.renderStyle == SkinRenderStyle::Mojo, "shipped skin is renderStyle mojo");
        CHECK(s.mojoId == f, "shipped skin binds its own character");
        CHECK(&mojo_atlas::findCharacter(s.mojoId) != &mojo_atlas::kCharacters[0] || std::strcmp(f, "bubu-orange") == 0, "mojoId is a known id");
    }

    // 5. The Mayday keyboard skin parses.
    {
        KeyboardSkinSpec kb; std::string err;
        bool ok = KeyboardSkinSpec::loadFile("skins/mojo/mayday-blue-sea.kurokb", kb, err);
        CHECK(ok, "mayday-blue-sea.kurokb parses");
        if (!ok) std::printf("      %s\n", err.c_str());
        else {
            CHECK(kb.id != "builtin:0", "mayday-blue-sea is a custom deck (not the retro grey default)");
            CHECK(kb.deck.set && kb.key.set && kb.base.set && kb.accent.set, "mayday-blue-sea palette is complete");
        }
    }

    // 6. Parser: `mojo:` prefixed fields in a .kurocat round-trip; unknown mojoId falls back to bubu-orange.
    {
        SkinSpec s; std::string err;
        CHECK(SkinSpec::parse(R"({"formatVersion":2,"id":"mojo-test","name":"T","palette":{"body":"#E92326"},"renderStyle":"mojo","mojoId":"little-chili"})", s, err), "parse minimal mojo skin");
        CHECK(s.renderStyle == SkinRenderStyle::Mojo && s.mojoId == "little-chili", "mojoId parsed");
        CHECK(SkinSpec::parse(R"({"formatVersion":2,"id":"mojo-test","name":"T","palette":{"body":"#E92326"},"renderStyle":"mojo"})", s, err) && s.mojoId == "bubu-orange", "missing mojoId -> bubu-orange");
    }

    if (failures == 0) std::printf("mojo_cpp_test: OK\n");
    return failures == 0 ? 0 : 1;
}
