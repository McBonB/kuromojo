#!/usr/bin/env python3
"""生成 MOJO 玩偶图集、Swift/C++ 访问层、皮肤包与官网预览图。

  python3 scripts/gen-mojo-atlases.py           生成
  python3 scripts/gen-mojo-atlases.py --check   校验产物是否最新（CI）
"""
from __future__ import annotations

import argparse
import base64
import io
import json
import shutil
import os
import sys

from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)

from scripts.mojo_art.chars_part1 import CHARS_PART1, RECTS  # noqa: E402

from scripts.mojo_art.chars_part2 import CHARS_PART2  # noqa: E402
from scripts.mojo_art.chars_part1 import TOP_ANCHOR_Y  # noqa: E402

SPRITE_ORDER = list(RECTS.keys())
CHARS = CHARS_PART1 + CHARS_PART2
ATLAS_W, ATLAS_H, SS = 1024, 384, 2
AUTHOR = "KuroMojo Fan Project (Non-Commercial)"
MIN_APP = "1.10.0"

LEGACY_ATLAS_DIR = os.path.join(ROOT, "Resources", "mojo")  # 已废弃：PNG 字节内嵌，不再落盘
FONT_CANDIDATES = [
    "/System/Library/Fonts/Hiragino Sans GB.ttc",
    "/System/Library/Fonts/PingFang.ttc",
    "/System/Library/Fonts/STHeiti Medium.ttc",
    "/usr/share/fonts/opentype/noto/NotoSansCJK-Regular.ttc",
    "/usr/share/fonts/truetype/wqy/wqy-microhei.ttc",
    "C:/Windows/Fonts/msyh.ttc",
]
OUT_HPP = os.path.join(ROOT, "shared", "MojoAtlas.hpp")
OUT_SWIFT = os.path.join(ROOT, "Sources", "MojoAtlas.swift")
OUT_SKINS = os.path.join(ROOT, "skins", "mojo")
OUT_WEB = os.path.join(ROOT, "homepage", "assets", "mojo")


def hexc(rgb):
    return "#%02X%02X%02X" % tuple(rgb[:3])


# ------------------------------------------------------------------ 绘制

def render_atlas_2x(char):
    img = Image.new("RGBA", (ATLAS_W * SS, ATLAS_H * SS), (0, 0, 0, 0))
    char["draw_fn"](img)
    return img


def crop_1x(atlas, key):
    x, y, w, h = RECTS[key]
    return atlas.crop((x, y, x + w, y + h))


def compose_preview(atlas, char, size=320, bg=(11, 22, 44, 255), stick=True, happy=False):
    """组装单只玩偶成品图（1x 坐标）。

    对齐规则与运行时一致：
      - 身体按真实不透明包围盒缩放，topAcc 槽的 `TOP_ANCHOR_Y` 行贴到身体头顶 + top_acc_offset_y；
      - 腮红中心在身体轮廓内 (±0.33 体宽, 眼下 0.12 体高)；
      - 短手贴在身体左右下侧。
    """
    out = Image.new("RGBA", (size, size), bg)

    def scaled(sprite, k):
        if abs(k - 1.0) < 1e-6:
            return sprite
        return sprite.resize((max(1, int(round(sprite.width * k))), max(1, int(round(sprite.height * k)))), Image.LANCZOS)

    def put(sprite, x, y):
        out.alpha_composite(sprite, (int(round(x)), int(round(y))))

    body = crop_1x(atlas, "body")
    bb = body.getbbox() or (0, 0, body.width, body.height)
    bw, bh = bb[2] - bb[0], bb[3] - bb[1]
    k = 176.0 / max(bw, bh * 0.95)
    body_s = scaled(body, k)
    bcx = size / 2 - 12
    body_left = bcx - bw * k / 2
    body_bottom = size * 0.87
    body_top = body_bottom - bh * k
    body_right = body_left + bw * k

    # 荧光棒（光晕在下层）：底座与身体底部齐平
    if stick:
        st = scaled(crop_1x(atlas, "lightstick"), k * 0.92)
        gl = scaled(crop_1x(atlas, "lightstickGlow"), k * 0.92)
        sx = body_right + 6
        sy = body_bottom + 8 - st.height
        put(gl, sx - 12 + (st.width - gl.width) / 2, sy - 10)
        put(st, sx, sy)
    put(body_s, body_left - bb[0] * k, body_top - bb[1] * k)

    # 脸
    fy = body_top + bh * k * 0.40 + char.get("face_offset_y", 0) * k
    for key, sgn in (("eyeL", -1), ("eyeR", 1)):
        e = scaled(crop_1x(atlas, "eyeHappy" if happy else key), k)
        put(e, bcx + sgn * bw * k * 0.21 - e.width / 2, fy - e.height / 2)
    m = scaled(crop_1x(atlas, "mouthHappy" if happy else "mouthIdle"), k)
    put(m, bcx - m.width / 2, fy + bh * k * 0.13)
    blush = scaled(crop_1x(atlas, "blush"), k * 1.1)
    for sgn in (-1, 1):
        put(blush, bcx + sgn * bw * k * 0.33 - blush.width / 2, fy + bh * k * 0.10)

    # 头顶配件：槽内锚点行贴到头顶
    acc = scaled(crop_1x(atlas, "topAcc"), k)
    anchor = TOP_ANCHOR_Y * k
    put(acc, bcx - acc.width / 2, body_top + 3 + char.get("top_acc_offset_y", 0) * k - anchor)

    # 短手
    paw = scaled(crop_1x(atlas, "pawL"), k)
    pawr = scaled(crop_1x(atlas, "pawR"), k)
    put(paw, body_left - paw.width * 0.38, body_top + bh * k * 0.58)
    put(pawr, body_right - pawr.width * 0.62, body_top + bh * k * 0.58)
    return out


def _label_font(size):
    from PIL import ImageFont
    for f in FONT_CANDIDATES:
        if os.path.exists(f):
            try:
                return ImageFont.truetype(f, size)
            except OSError:
                continue
    return ImageFont.load_default()


def contact_sheet(previews, chars, cols=4, cell=320, band=64, bg=(11, 22, 44, 255)):
    """cols 列网格，每格上方为成品预览、下方为中英文名标签。"""
    rows = (len(previews) + cols - 1) // cols
    sheet = Image.new("RGBA", (cols * cell, max(1, rows) * (cell + band)), bg)
    from PIL import ImageDraw
    d = ImageDraw.Draw(sheet)
    f_zh = _label_font(22)
    f_en = _label_font(14)
    for i, p in enumerate(previews):
        ox, oy = (i % cols) * cell, (i // cols) * (cell + band)
        sheet.alpha_composite(p, (ox, oy))
        c = chars[i]
        for text, font, ty, fill in ((c["name_zh"], f_zh, cell + 10, (255, 248, 240, 255)),
                                     (c["name_en"], f_en, cell + 40, (160, 190, 230, 255))):
            tw = d.textlength(text, font=font)
            d.text((ox + (cell - tw) / 2, oy + ty), text, font=font, fill=fill)
        d.line([(ox + cell - 1, oy), (ox + cell - 1, oy + cell + band)], fill=(40, 70, 110, 255), width=2)
    return sheet


# ------------------------------------------------------------------ 代码生成

def _hex_bytes(data, per_line=24, indent="    "):
    L = []
    for i in range(0, len(data), per_line):
        L.append(indent + ",".join("0x%02x" % b for b in data[i:i + per_line]) + ",")
    return "\n".join(L)


def gen_hpp(pngs):
    L = []
    L.append("// GENERATED by scripts/gen-mojo-atlases.py — do not edit by hand.")
    L.append("#pragma once")
    L.append("#include <cstddef>")
    L.append("#include <cstdint>")
    L.append("#include <string>")
    L.append("")
    L.append("namespace mojo_atlas {")
    L.append("")
    L.append("struct Rect { int32_t x, y, w, h; };")
    L.append("")
    L.append("enum SpriteId : int {")
    for i, k in enumerate(SPRITE_ORDER):
        L.append(f"    {k} = {i},")
    L.append("};")
    L.append(f"constexpr int kSpriteCount = {len(SPRITE_ORDER)};")
    L.append("")
    L.append(f"constexpr Rect kRects[kSpriteCount] = {{")
    for k in SPRITE_ORDER:
        L.append("    {%d, %d, %d, %d},  // %s" % (*RECTS[k], k))
    L.append("};")
    L.append("")
    L.append(f"constexpr int kAtlasWidth = {ATLAS_W};")
    L.append(f"constexpr int kAtlasHeight = {ATLAS_H};")
    L.append(f"constexpr int kTopAnchorY = {TOP_ANCHOR_Y};  // topAcc 槽内对齐行：贴到身体头顶")
    L.append("")
    for i, c in enumerate(CHARS):
        L.append(f"// {c['id']}: {len(pngs[c['id']])} bytes PNG (1024x384 RGBA, FASTOCTREE 256)")
        L.append(f"static constexpr uint8_t kPngData_{i}[] = {{")
        L.append(_hex_bytes(pngs[c["id"]]))
        L.append("};")
        L.append("")
    L.append("struct CharacterInfo {")
    L.append("    const char* id;")
    L.append("    const char* name_zh;")
    L.append("    const char* name_en;")
    L.append("    uint8_t body_rgb[3];")
    L.append("    uint8_t lightstick_rgb[3];")
    L.append("    int32_t top_acc_offset_y;")
    L.append("    int32_t face_offset_y;")
    L.append("    const uint8_t* pngData;  // 内嵌 PNG 字节（无外部文件依赖）")
    L.append("    size_t pngSize;")
    L.append("};")
    L.append("")
    L.append(f"constexpr int kCharacterCount = {len(CHARS)};")
    L.append("")
    L.append(f"constexpr CharacterInfo kCharacters[kCharacterCount] = {{")
    for i, c in enumerate(CHARS):
        L.append('    {"%s", "%s", "%s", {%d, %d, %d}, {%d, %d, %d}, %d, %d, kPngData_%d, sizeof(kPngData_%d)},' % (
            c["id"], c["name_zh"], c["name_en"], *c["body_rgb"], *c["lightstick_rgb"],
            c["top_acc_offset_y"], c["face_offset_y"], i, i))
    L.append("};")
    L.append("")
    L.append("/// 按 id 查找角色；未知 id 回退到 kCharacters[0]（bubu-orange），绝不返回空。")
    L.append("inline const CharacterInfo& findCharacter(const std::string& id) {")
    L.append("    for (int i = 0; i < kCharacterCount; ++i)")
    L.append('        if (id == kCharacters[i].id) return kCharacters[i];')
    L.append("    return kCharacters[0];")
    L.append("}")
    L.append("")
    L.append("}  // namespace mojo_atlas")
    return "\n".join(L) + "\n"


def _b64_lines(data, width=150, indent="            "):
    b64 = base64.b64encode(data).decode("ascii")
    L = []
    for i in range(0, len(b64), width):
        L.append(f'{indent}"{b64[i:i + width]}",')
    return "\n".join(L)


def gen_swift(pngs):
    L = []
    L.append("// GENERATED by scripts/gen-mojo-atlases.py — do not edit by hand.")
    L.append("import Foundation")
    L.append("import CoreGraphics")
    L.append("import ImageIO")
    L.append("")
    L.append("public enum MojoSpriteId: String, CaseIterable {")
    for k in SPRITE_ORDER:
        L.append(f"    case {k}")
    L.append("}")
    L.append("")
    L.append("public struct MojoCharacterInfo: Sendable {")
    L.append("    public let id: String")
    L.append("    public let nameZh: String")
    L.append("    public let nameEn: String")
    L.append("    public let bodyRGB: (UInt8, UInt8, UInt8)")
    L.append("    public let lightstickRGB: (UInt8, UInt8, UInt8)")
    L.append("    public let topAccOffsetY: Int32")
    L.append("    public let faceOffsetY: Int32")
    L.append("    /// 内嵌 1024×384 RGBA 图集 PNG（Base64），零外部文件依赖。")
    L.append("    public let pngBase64: String")
    L.append("")
    L.append("    public var pngData: Data? { Data(base64Encoded: pngBase64) }")
    L.append("}")
    L.append("")
    L.append("public enum MojoAtlas {")
    L.append(f"    public static let spriteCount = {len(SPRITE_ORDER)}")
    L.append(f"    public static let atlasWidth = {ATLAS_W}")
    L.append(f"    public static let atlasHeight = {ATLAS_H}")
    L.append(f"    /// topAcc 槽内对齐行（1x）：贴到身体头顶 + topAccOffsetY。")
    L.append(f"    public static let topAnchorY = {TOP_ANCHOR_Y}")
    L.append("")
    L.append("    public static let rects: [MojoSpriteId: CGRect] = [")
    for k in SPRITE_ORDER:
        x, y, w, h = RECTS[k]
        L.append(f"        MojoSpriteId.{k}: CGRect(x: {x}, y: {y}, width: {w}, height: {h}),")
    L.append("    ]")
    L.append("")
    L.append("    /// 未知 id 的回退角色。")
    L.append('    public static let fallbackId = "bubu-orange"')
    L.append("")
    L.append(f"    public static let characters: [MojoCharacterInfo] = [")
    for c in CHARS:
        L.append('        MojoCharacterInfo(id: "%s", nameZh: "%s", nameEn: "%s", bodyRGB: (%d, %d, %d), '
                 'lightstickRGB: (%d, %d, %d), topAccOffsetY: %d, faceOffsetY: %d,' % (
                     c["id"], c["name_zh"], c["name_en"], *c["body_rgb"], *c["lightstick_rgb"],
                     c["top_acc_offset_y"], c["face_offset_y"]))
        L.append("                       pngBase64: [")
        L.append(_b64_lines(pngs[c["id"]]))
        L.append("                       ].joined()),")
    L.append("    ]")
    L.append("")
    L.append("    /// 按 id 精确查找。")
    L.append("    public static func character(for id: String) -> MojoCharacterInfo? {")
    L.append("        characters.first { $0.id == id }")
    L.append("    }")
    L.append("")
    L.append("    /// 按 id 查找，未知 id 回退到 fallbackId（bubu-orange），绝不返回 nil。")
    L.append("    public static func resolvedCharacter(for id: String) -> MojoCharacterInfo {")
    L.append("        character(for: id) ?? characters[0]")
    L.append("    }")
    L.append("")
    L.append("    /// 从已加载的整张图集中裁出某个槽位。")
    L.append("    public static func sprite(_ id: MojoSpriteId, from atlas: CGImage) -> CGImage? {")
    L.append("        return atlas.cropping(to: (rects[id] ?? .zero).integral)")
    L.append("    }")
    L.append("")
    L.append("    /// 裁出全部槽位。")
    L.append("    public static func sprites(from atlas: CGImage) -> [MojoSpriteId: CGImage] {")
    L.append("        var out: [MojoSpriteId: CGImage] = [:]")
    L.append("        for id in MojoSpriteId.allCases {")
    L.append("            if let s = sprite(id, from: atlas) { out[id] = s }")
    L.append("        }")
    L.append("        return out")
    L.append("    }")
    L.append("")
    L.append("    /// 纯内存解码指定 id 角色的内嵌 PNG 并裁出全部槽位（未知 id 回退 bubu-orange）。")
    L.append("    public static func sprites(for id: String) -> [MojoSpriteId: CGImage]? {")
    L.append("        let info = resolvedCharacter(for: id)")
    L.append("        return sprites(fromPngData: info.pngData ?? Data(), cacheKey: info.id)")
    L.append("    }")
    L.append("")
    L.append("    /// 纯内存 `CGImageSourceCreateWithData` 解码 PNG 并裁出全部槽位，按 cacheKey 缓存。")
    L.append("    public static func sprites(fromPngData data: Data, cacheKey: String) -> [MojoSpriteId: CGImage]? {")
    L.append("        if let hit = cache.object(forKey: cacheKey as NSString) as? [MojoSpriteId: CGImage] { return hit }")
    L.append("        guard !data.isEmpty,")
    L.append("              let src = CGImageSourceCreateWithData(data as CFData, nil),")
    L.append("              let img = CGImageSourceCreateImageAtIndex(src, 0, nil) else { return nil }")
    L.append("        let out = sprites(from: img)")
    L.append("        cache.setObject(out as NSDictionary, forKey: cacheKey as NSString)")
    L.append("        return out")
    L.append("    }")
    L.append("")
    L.append("    public static func purgeCache() {")
    L.append("        cache.removeAllObjects()")
    L.append("    }")
    L.append("")
    L.append("    private static let cache = NSCache<NSString, NSDictionary>()")
    L.append("}")
    L.append("")
    return "\n".join(L)


def gen_skin_json(c):
    return json.dumps({
        "formatVersion": 2,
        "minAppVersion": MIN_APP,
        "name": c["name_zh"],
        "author": AUTHOR,
        "renderStyle": "mojo",
        "mojoId": c["id"],
        "mojoLightstickColor": hexc(c["lightstick_rgb"]),
        "palette": {"body": hexc(c["body_rgb"]), "outline": "#26201D"},
    }, ensure_ascii=False, indent=2) + "\n"


KEYBOARD = {
    "formatVersion": 1,
    "name": "五月天蓝海应援键盘",
    "author": AUTHOR,
    "colors": {
        "base": "#0B162C", "deck": "#13294B", "key": "#EBF4FF", "keyBorder": "#7BB8FFBF",
        "accent": "#1E90FF", "mouseBody": "#EBF4FF", "mouseBorder": "#13294B", "wheel": "#38BDF8",
    },
}


# ------------------------------------------------------------------ IO

def write_text(path, text):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    old = None
    if os.path.exists(path):
        with open(path, encoding="utf-8") as f:
            old = f.read()
    if old != text:
        with open(path, "w", encoding="utf-8") as f:
            f.write(text)
        return True
    return False


def write_json(path, obj):
    return write_text(path, json.dumps(obj, ensure_ascii=False, indent=2) + "\n")


def quantized_png(img):
    """1024×384 RGBA 图集 -> FASTOCTREE 256 色无抖动 PNG（透明边缘干净，单张约 12–28 KB）。"""
    q = img.quantize(colors=256, method=Image.Quantize.FASTOCTREE, dither=Image.Dither.NONE)
    buf = io.BytesIO()
    q.save(buf, format="PNG", optimize=True)
    return buf.getvalue()


def render_all():
    """生成所有产物到内存 dict: path -> bytes。图集 PNG 不落盘，只内嵌进 .hpp/.swift。"""
    out = {}
    atlases = {}
    pngs = {}
    for c in CHARS:
        img2x = render_atlas_2x(c)
        atlases[c["id"]] = img2x.resize((ATLAS_W, ATLAS_H), Image.LANCZOS)
        pngs[c["id"]] = quantized_png(atlases[c["id"]])
    previews = []
    for c in CHARS:
        prev = compose_preview(atlases[c["id"]], c)
        previews.append(prev)
        out[os.path.join(OUT_WEB, f"{c['id']}.png")] = png_of(prev)
        out[os.path.join(OUT_SKINS, f"{c['id']}.kurocat")] = gen_skin_json(c).encode()
    out[os.path.join(OUT_WEB, "contact-sheet.png")] = png_of(contact_sheet(previews, CHARS))
    out[os.path.join(OUT_SKINS, "mayday-blue-sea.kurokb")] = (json.dumps(KEYBOARD, ensure_ascii=False, indent=2) + "\n").encode()
    out[OUT_HPP] = gen_hpp(pngs).encode()
    out[OUT_SWIFT] = gen_swift(pngs).encode()
    return out


def png_of(img):
    import io
    buf = io.BytesIO()
    img.save(buf, format="PNG", optimize=True)
    return buf.getvalue()


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--check", action="store_true")
    args = ap.parse_args()
    products = render_all()
    stale = []
    for path, data in products.items():
        if args.check:
            if not os.path.exists(path) or open(path, "rb").read() != data:
                stale.append(path)
        else:
            os.makedirs(os.path.dirname(path), exist_ok=True)
            with open(path, "wb") as f:
                f.write(data)
    if args.check and stale:
        print("STALE (run `python3 scripts/gen-mojo-atlases.py`):")
        for p in stale:
            print("  " + os.path.relpath(p, ROOT))
        sys.exit(1)
    if not args.check:
        if os.path.isdir(LEGACY_ATLAS_DIR):
            shutil.rmtree(LEGACY_ATLAS_DIR)
        print(f"generated {len(products)} files for {len(CHARS)} characters")
    else:
        print(f"OK: {len(products)} files up to date")


if __name__ == "__main__":
    main()
