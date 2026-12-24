#!/usr/bin/env python3
"""打包正版 STAYREAL MOJO FAMILY 2D 粗黑描边原画 → 19 槽位精灵图集 / 内嵌字节 / 皮肤包 / 官网预览图。

  python3 scripts/gen-mojo-atlases.py           生成
  python3 scripts/gen-mojo-atlases.py --check   校验产物是否最新（CI）

流程（效仿 KuroCat `BeagleAtlas` 的真实打包方式，不再程序化重绘）：
  1. `assets/mojo-sources/<id>-sheet.jpg`（2×2 分件：左上 body / 右上 topAcc / 左下 sleepBody / 右下 paws + liftBody）
     与 `assets/mojo-sources/mayday-lightstick.jpg` 做 **零白边抠图**：从四边对纯白 (>=232) 做外围泛洪去掉外部背景，
     描边内部的白色（眼白、兔毛、荧光棒白色手柄）全部保留；贴邻透明像素的 1–2px 浅灰过渡像素按亮度减 alpha 并向
     深描边色收边，确保深色背景上零白毛边。
  2. 四象限拆件 + 连通域分离，等比缩放进固定 1024×384 的 19 个槽位；左右短手强制严格镜像对称。
  3. FASTOCTREE 256 色量化 → Indexed-256 PNG + tRNS alpha，字节内嵌 `shared/MojoAtlas.hpp` 与 `Sources/MojoAtlas.swift`。
"""
from __future__ import annotations

import argparse
import base64
import io
import json
import math
import os
import shutil
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy import ndimage

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC_DIR = os.path.join(ROOT, "assets", "mojo-sources")
LEGACY_ATLAS_DIR = os.path.join(ROOT, "Resources", "mojo")  # 已废弃：PNG 字节内嵌，不再落盘

# 最终确认的 12 位正版 STAYREAL MOJO FAMILY 阵容（严格按此顺序）
# (id, 中文名, 英文名, 应援色, topAcc 源图覆盖)
CHARS = [
    ("bubu-orange", "橙色卜卜", "Orange Bubu", "#1E90FF", None),
    ("bubu-blue", "蓝色倔强卜", "Blue Stubborn Bubu", "#38BDF8", None),
    ("banana-bro", "四处流香香蕉哥", "Banana Bro", "#FFD43B", None),
    ("cherry-twins", "红得发紫樱桃姐妹", "Cherry Twins", "#E11D48", None),
    ("red-apple", "幸福刚好红苹果", "Red Apple", "#EF4444", None),
    ("sweet-peach", "桃你喜欢蜜桃桃", "Sweet Peach", "#F472B6", "red-apple"),  # 借用红苹果的精简单叶+小果柄
    ("watermelon-bro", "紧张西西西瓜哥", "Watermelon Bro", "#22C55E", None),
    ("shy-strawberry", "羞羞答答小草莓", "Shy Strawberry", "#FF4D6D", None),
    ("green-apple", "野蛮甜青苹果", "Sweet Green Apple", "#4ADE80", None),
    ("little-chili", "心甜手辣小辣椒", "Little Chili", "#F97316", None),
    ("pure-bunny", "纯真兔", "Pure Bunny", "#FF85B3", None),
    ("bass-bro", "律动人心贝斯弟", "Bass Bro", "#A855F7", None),
]
OBSOLETE_IDS = ["miss-pear", "pumpkin-baby", "golden-shrimp", "stubborn-bird", "slacker-bear"]

# 19 槽位（1x 坐标），与 MojoRenderer / 皮肤协议严格一致
RECTS = {
    "body": (2, 2, 220, 210),
    "topAcc": (226, 2, 180, 120),
    "sleepBody": (410, 2, 230, 170),
    "liftBody": (644, 2, 210, 210),
    "prop": (858, 2, 160, 160),
    "pawL": (2, 216, 120, 68),
    "pawR": (126, 216, 120, 68),
    "eyeL": (250, 216, 48, 48),
    "eyeR": (302, 216, 48, 48),
    "eyeClosed": (354, 216, 52, 36),
    "eyeHappy": (410, 216, 52, 36),
    "mouthIdle": (466, 216, 64, 42),
    "mouthHappy": (534, 216, 64, 46),
    "mouthAngry": (602, 216, 64, 46),
    "blush": (670, 216, 44, 28),
    "bubble": (718, 216, 54, 44),
    "anger": (776, 216, 56, 56),
    "lightstick": (836, 170, 88, 190),
    "lightstickGlow": (928, 170, 92, 190),
}
SPRITE_ORDER = list(RECTS.keys())
# 正版五官已画在 body / sleepBody / liftBody 上，这些槽位保持全透明，绝不重复叠画假五官
TRANSPARENT_SLOTS = ["eyeL", "eyeR", "eyeClosed", "eyeHappy", "mouthIdle", "mouthHappy", "mouthAngry", "blush", "prop"]

ATLAS_W, ATLAS_H = 1024, 384
TOP_ANCHOR_Y = 112  # topAcc 槽内对齐行：配件底部落在这一行，渲染时贴到主体最顶边并微微嵌入头顶
# topAcc 槽内预缩放（渲染倍率 top_acc_scale_permille 不变，故最终显示同比缩小）：绿叶顶端在 360×320 画布内
# 留出舒适上边距，趴睡 / 拎起态不顶天花板。按 bbox 底边中点缩放，槽内落座位置与未缩放时完全一致。
TOP_ACC_SCALE = {
    "bubu-orange": 0.90,
    "bubu-blue": 0.90,
    "shy-strawberry": 0.90,
}
INK = (30, 26, 24)  # 正版原画粗黑描边 #1E1A18
WHITE_T = 232
AUTHOR = "KuroMojo Fan Project (Non-Commercial)"
MIN_APP = "1.10.0"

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
    return "#%02X%02X%02X" % tuple(int(v) for v in rgb[:3])


def rgb_of(hexstr):
    h = hexstr.lstrip("#")
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


# ------------------------------------------------------------------ 抠图

def cutout(im: Image.Image) -> Image.Image:
    """RGB(白底) → RGBA：外围泛洪去白背景 + 过渡像素柔和去白边（向描边色收边）。"""
    a = np.asarray(im.convert("RGB")).astype(np.int16)
    white = (a[..., 0] >= WHITE_T) & (a[..., 1] >= WHITE_T) & (a[..., 2] >= WHITE_T)
    # 在腐蚀 1px 的白核上泛洪再膨胀回去：阻断 JPEG 把描边咬出的 1px 细喉道，防止泛洪漏进描边内的高光白条
    core = ndimage.binary_erosion(white, iterations=1)
    lbl, _ = ndimage.label(core)
    border = np.unique(np.concatenate([lbl[1, :], lbl[-2, :], lbl[:, 1], lbl[:, -2]]))
    border = border[border != 0]
    exterior = ndimage.binary_dilation(np.isin(lbl, border), iterations=1) & white
    # 被描边围住、却与外部背景相连通的小块封闭白（如叶柄分叉处）也视为背景；眼白/毛发等大块内部白色保留
    sizes = np.bincount(lbl.ravel())
    small = np.isin(lbl, np.nonzero(sizes < 400)[0])
    exterior |= small
    alpha = (~exterior).astype(np.float32)

    # 贴邻透明像素的 1–2px 过渡带：浅灰 = 白与描边的抗锯齿混合 → 按亮度减 alpha、颜色反混合
    band = ndimage.binary_dilation(exterior, iterations=2) & ~exterior
    lum = (0.299 * a[..., 0] + 0.587 * a[..., 1] + 0.114 * a[..., 2])
    ink_lum = 0.299 * INK[0] + 0.587 * INK[1] + 0.114 * INK[2]
    t = np.clip((WHITE_T + 6 - lum) / (WHITE_T + 6 - ink_lum), 0.0, 1.0).astype(np.float32)
    band_a = t
    rgb = a.astype(np.float32)
    ta = np.maximum(band_a, 1e-3)[..., None]
    unmixed = (rgb - (1.0 - ta) * 255.0) / ta
    unmixed = np.clip(unmixed, 0, 255)
    rgb = np.where(band[..., None], unmixed, rgb)
    alpha = np.where(band, np.maximum(band_a * 0.92, 0.0), alpha)
    # 颜色向描边色轻微收边，杜绝残余灰白
    edge_w = (1.0 - band_a)[..., None] * 0.35
    rgb = np.where(band[..., None], rgb * (1 - edge_w) + np.array(INK, np.float32) * edge_w, rgb)

    out = np.dstack([np.clip(rgb, 0, 255).astype(np.uint8), (alpha * 255 + 0.5).astype(np.uint8)])
    return Image.fromarray(out)


def trim(img: Image.Image, pad=0):
    bb = img.getbbox()
    if not bb:
        return img.crop((0, 0, 1, 1)), (0, 0, 1, 1)
    x0, y0, x1, y1 = bb
    x0, y0 = max(0, x0 - pad), max(0, y0 - pad)
    x1, y1 = min(img.width, x1 + pad), min(img.height, y1 + pad)
    return img.crop((x0, y0, x1, y1)), bb


def components(img: Image.Image):
    """按 alpha 连通域拆件，返回 [(area, RGBA crop)]，按面积降序。"""
    arr = np.asarray(img)
    lbl, n = ndimage.label(arr[..., 3] > 40)
    out = []
    for i, sl in enumerate(ndimage.find_objects(lbl), start=1):
        mask = lbl[sl] == i
        area = int(mask.sum())
        if area < 12:
            continue
        sub = arr[sl].copy()
        sub[~mask] = 0
        # 连通域的柔边：把紧贴该域的半透明像素并入
        grown = ndimage.binary_dilation(mask, iterations=3) & (arr[sl][..., 3] > 0)
        sub[grown] = arr[sl][grown]
        out.append((area, Image.fromarray(sub)))
    out.sort(key=lambda t: -t[0])
    return out


def clean_quad(img: Image.Image, wide: bool = False):
    """整个象限作为一个部件：剔除面积不足最大件 1% 的 JPEG 杂点。"""
    arr = np.asarray(img).copy()
    lbl, _ = ndimage.label(arr[..., 3] > 40)
    sizes = np.bincount(lbl.ravel())
    sizes[0] = 0
    keep = sizes >= sizes.max() * 0.01
    keep[0] = False
    m = ndimage.binary_dilation(np.isin(lbl, np.nonzero(keep)[0]), iterations=3) & (arr[..., 3] > 0)
    arr[~m] = 0
    return trim(Image.fromarray(arr))[0]


def fit(img: Image.Image, slot: str, pad: int = 2, align: str = "center"):
    """等比缩放进槽位，返回 (整槽 RGBA 图, 使用的缩放倍率)。"""
    x, y, w, h = RECTS[slot]
    img, _ = trim(img)
    k = min((w - 2 * pad) / img.width, (h - 2 * pad) / img.height)
    nw, nh = max(1, int(round(img.width * k))), max(1, int(round(img.height * k)))
    img = img.resize((nw, nh), Image.LANCZOS)
    tile = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    px = (w - nw) // 2
    py = (h - nh) // 2 if align == "center" else (h - nh if align == "bottom" else 0)
    tile.alpha_composite(img, (px, py))
    return tile, k


def scale_slot_tile(tile: Image.Image, s: float) -> Image.Image:
    """把整槽图中的不透明内容按 s 等比缩放，底边中点保持不动（不影响渲染器按 kTopAnchorY 的落座）。"""
    if abs(s - 1.0) < 1e-6:
        return tile
    bb = tile.getbbox()
    if not bb:
        return tile
    img = tile.crop(bb)
    nw, nh = max(1, int(round(img.width * s))), max(1, int(round(img.height * s)))
    img = img.resize((nw, nh), Image.LANCZOS)
    out = Image.new("RGBA", tile.size, (0, 0, 0, 0))
    cx, bottom = (bb[0] + bb[2]) / 2.0, bb[3]
    out.alpha_composite(img, (int(round(cx - nw / 2.0)), bottom - nh))
    return out


def paw_faces_left(paw: Image.Image) -> bool:
    """短手的“鼓包端”（圆手/thumb）在左半边则视为朝左。"""
    arr = np.asarray(paw)[..., 3] > 100
    ys, xs = np.nonzero(arr)
    if len(ys) == 0:
        return False
    y0, y1 = ys.min(), ys.max()
    top = arr[y0:y0 + max(1, int((y1 - y0) * 0.35))]
    ty, tx = np.nonzero(top)
    return tx.mean() < (xs.min() + xs.max()) / 2


def dominant_color(img: Image.Image) -> tuple:
    """主体代表色：忽略描边与近白/近灰，取量化后的众数。"""
    arr = np.asarray(img).astype(np.int32)
    m = arr[..., 3] > 200
    px = arr[m][:, :3]
    if len(px) == 0:
        return INK
    lum = px @ np.array([299, 587, 114]) // 1000
    sat = px.max(1) - px.min(1)
    px = px[(lum > 70) & (lum < 245) & (sat > 40)]
    if len(px) == 0:
        px = arr[m][:, :3]
        px = px[(px @ np.array([299, 587, 114]) // 1000) > 90]
        if len(px) == 0:
            return INK
    q = (px >> 4)
    keys = q[:, 0] * 256 + q[:, 1] * 16 + q[:, 2]
    vals, counts = np.unique(keys, return_counts=True)
    k = int(vals[counts.argmax()])
    sel = px[(q[:, 0] * 256 + q[:, 1] * 16 + q[:, 2]) == k]
    return tuple(int(v) for v in sel.mean(0).round())


# ------------------------------------------------------------------ 表情与特效槽

def draw_fx_tile(name: str) -> Image.Image:
    x, y, w, h = RECTS[name]
    ss = 4
    tile = Image.new("RGBA", (w * ss, h * ss), (0, 0, 0, 0))
    d = ImageDraw.Draw(tile)
    if name == "bubble":
        # 干净清晰的漫画睡眠泡泡：大泡 + 左下小泡
        d.ellipse([6 * ss, 2 * ss, 52 * ss, 40 * ss], fill=(255, 255, 255, 120), outline=INK + (255,), width=int(2.5 * ss))
        d.ellipse([2 * ss, 30 * ss, 14 * ss, 42 * ss], fill=(255, 255, 255, 150), outline=INK + (255,), width=2 * ss)
        d.arc([14 * ss, 8 * ss, 40 * ss, 30 * ss], 200, 300, fill=(255, 255, 255, 235), width=int(2.5 * ss))
    elif name == "anger":
        cx, cy = w / 2, h / 2
        pts = []
        for i in range(8):
            a = math.pi * i / 4 - math.pi / 2
            r = (w * 0.46) if i % 2 == 0 else (w * 0.15)
            pts.append(((cx + r * math.cos(a)) * ss, (cy + r * math.sin(a)) * ss))
        d.polygon(pts, fill=(255, 92, 92, 255), outline=INK + (255,), width=2 * ss)
        # 轻微内高光
        d.polygon([((cx - 4) * ss, (cy - 22) * ss), ((cx + 1) * ss, (cy - 6) * ss), ((cx - 6) * ss, (cy - 9) * ss)],
                  fill=(255, 200, 200, 255))
    return tile.resize((w, h), Image.LANCZOS)


def make_glow(stick: Image.Image, color: tuple) -> Image.Image:
    """按角色应援色生成的荧光管柔光光晕（与 lightstick 槽同底、水平居中对齐）。"""
    sx, sy, sw, sh = RECTS["lightstick"]
    gx, gy, gw, gh = RECTS["lightstickGlow"]
    ox, oy = (gw - sw) // 2, gh - sh
    arr = np.asarray(stick)[..., 3].astype(np.float32) / 255.0
    tube = np.zeros_like(arr)
    bb = stick.getbbox()
    if bb:
        tube_h = int((bb[3] - bb[1]) * 0.62)
        tube[bb[1]:bb[1] + tube_h, :] = arr[bb[1]:bb[1] + tube_h, :]
    m = Image.fromarray((tube * 255).astype(np.uint8))
    core = np.asarray(m.filter(ImageFilter.GaussianBlur(3))).astype(np.float32) / 255.0
    soft = np.asarray(m.filter(ImageFilter.GaussianBlur(11))).astype(np.float32) / 255.0
    a_full = np.zeros((gh, gw), np.float32)
    a_full[oy:oy + sh, ox:ox + sw] = np.clip(soft * 1.3, 0, 1) * 0.9 + core * 0.6
    # 外围柔和径向光晕（荧光管中段）
    yy, xx = np.mgrid[0:gh, 0:gw].astype(np.float32)
    cx, cy = gw / 2.0, oy + sh * 0.30
    r = np.sqrt(((xx - cx) / (gw * 0.55)) ** 2 + ((yy - cy) / (sh * 0.55)) ** 2)
    a_full = np.clip(a_full + np.clip(1 - r, 0, 1) ** 2 * 0.32, 0, 1)
    glow = np.zeros((gh, gw, 4), np.uint8)
    glow[..., :3] = np.array(color, np.uint8)
    glow[..., 3] = (a_full * 255 + 0.5).astype(np.uint8)
    return Image.fromarray(glow)


# ------------------------------------------------------------------ 单角色图集

def build_atlas(cid: str, acc_src: str | None):
    sheet = Image.open(os.path.join(SRC_DIR, f"{cid}-sheet.jpg"))
    cut = cutout(sheet)
    W, H = cut.size
    quads = {
        "tl": cut.crop((0, 0, W // 2, H // 2)),
        "tr": cut.crop((W // 2, 0, W, H // 2)),
        "bl": cut.crop((0, H // 2, W // 2, H)),
        "br": cut.crop((W // 2, H // 2, W, H)),
    }
    tiles = {}
    scales = {}
    tiles["body"], scales["body"] = fit(clean_quad(quads["tl"]), "body")
    tiles["sleepBody"], scales["sleepBody"] = fit(clean_quad(quads["bl"], wide=True), "sleepBody")

    # topAcc：sweet-peach 借用 red-apple 右上角的单叶 + 小果柄
    if acc_src:
        aq = cutout(Image.open(os.path.join(SRC_DIR, f"{acc_src}-sheet.jpg")))
        aW, aH = aq.size
        quads["tr"] = aq.crop((aW // 2, 0, aW, aH // 2))
    acc_img = clean_quad(quads["tr"])
    # 底部居中对齐到 kTopAnchorY，渲染时严丝合缝贴到主体最顶边
    acc_tile, scales["topAcc"] = fit(acc_img, "topAcc", align="bottom")
    acc_tile = scale_slot_tile(acc_tile, TOP_ACC_SCALE.get(cid, 1.0))
    ax, ay, aw, ah = RECTS["topAcc"]
    shifted = Image.new("RGBA", (aw, ah), (0, 0, 0, 0))
    abb = acc_tile.getbbox()
    shifted.alpha_composite(acc_tile, (0, TOP_ANCHOR_Y - (abb[3] - abb[1]) - (ah - abb[3])))
    tiles["topAcc"] = shifted
    # 保持原画中配件相对主体的比例（槽位高度有限，渲染器按此倍率放大）
    acc_ratio = scales["body"] / scales["topAcc"]
    top_acc_scale = int(round(min(1.6, max(0.8, acc_ratio)) * 1000))

    # 右下：最大件 = liftBody（被描边切开的多个连通域全部并入）；顶部扁圆爪件 = 短手
    qarr = np.asarray(quads["br"])
    qlbl, _ = ndimage.label(qarr[..., 3] > 40)
    sizes = np.bincount(qlbl.ravel())
    sizes[0] = 0
    main = int(sizes.argmax())
    sl = ndimage.find_objects(qlbl)[main - 1]
    main_h = sl[0].stop - sl[0].start
    paw_ids = []
    for i, s in enumerate(ndimage.find_objects(qlbl), start=1):
        if i == main or sizes[i] < 0.02 * sizes[main]:
            continue
        ch = s[0].stop - s[0].start
        cw = s[1].stop - s[1].start
        # 短手：水平扁圆爪件（宽 > 高 × 1.15，高度不足主体一半）
        if cw > ch * 1.15 and ch < 0.5 * main_h and s[0].start < sl[0].stop - ch:
            paw_ids.append(i)
    if not paw_ids:
        raise RuntimeError(f"{cid}: no paw component found in bottom-right quadrant")

    def comp_img(ids):
        m = np.isin(qlbl, ids)
        m = ndimage.binary_dilation(m, iterations=3) & (qarr[..., 3] > 0)
        sub = qarr.copy()
        sub[~m] = 0
        return Image.fromarray(sub)

    lift = comp_img([i for i in range(1, len(sizes)) if i not in paw_ids and sizes[i] >= 12])
    paws = [comp_img([i]) for i in paw_ids]
    # 形状最规整（填充率最高）的一只
    def regularity(p):
        b = p.getbbox()
        arr = np.asarray(p.crop(b))[..., 3] > 100
        return arr.sum() / max(1, (b[2] - b[0]) * (b[3] - b[1]))
    paw = sorted(paws, key=regularity)[-1]
    paw, _ = trim(paw)
    if paw_faces_left(paw):
        paw = paw.transpose(Image.FLIP_LEFT_RIGHT)  # 统一方向：pawL 的手端朝内（右）
    tiles["pawL"], scales["pawL"] = fit(paw, "pawL")
    # 强制严格对称镜像
    tiles["pawR"] = Image.new("RGBA", (RECTS["pawR"][2], RECTS["pawR"][3]), (0, 0, 0, 0))
    tiles["pawR"].alpha_composite(tiles["pawL"].transpose(Image.FLIP_LEFT_RIGHT), (0, 0))
    lift_tile, scales["liftBody"] = fit(lift, "liftBody")
    tiles["liftBody"] = lift_tile

    # 表情与特效槽
    for s in TRANSPARENT_SLOTS:
        x, y, w, h = RECTS[s]
        tiles[s] = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    tiles["bubble"] = draw_fx_tile("bubble")
    tiles["anger"] = draw_fx_tile("anger")

    atlas = Image.new("RGBA", (ATLAS_W, ATLAS_H), (0, 0, 0, 0))
    for k, t in tiles.items():
        x, y, w, h = RECTS[k]
        atlas.alpha_composite(t, (x, y))
    return atlas, top_acc_scale, dominant_color(tiles["body"])


_STICK = None


def lightstick_tile():
    global _STICK
    if _STICK is None:
        im = Image.open(os.path.join(SRC_DIR, "mayday-lightstick.jpg"))
        _STICK, _ = fit(trim(components(cutout(im))[0][1])[0], "lightstick", pad=2)
    return _STICK


def full_atlas(cid, acc_src, color):
    atlas, acc_scale, body_rgb = build_atlas(cid, acc_src)
    atlas.alpha_composite(lightstick_tile(), RECTS["lightstick"][:2])
    atlas.alpha_composite(make_glow(lightstick_tile(), color), RECTS["lightstickGlow"][:2])
    return atlas, acc_scale, body_rgb


# ------------------------------------------------------------------ 预览拼装

def compose_preview(atlas, acc_scale, size=320, bg=(11, 22, 44, 255)):
    """组装单只玩偶成品图：配件底部嵌入头顶、左右短手严格对称、荧光棒在右侧。"""
    out = Image.new("RGBA", (size, size), bg)

    def scaled(sprite, k):
        if abs(k - 1.0) < 1e-6:
            return sprite
        return sprite.resize((max(1, int(round(sprite.width * k))), max(1, int(round(sprite.height * k)))), Image.LANCZOS)

    def put(sprite, x, y):
        out.alpha_composite(sprite, (int(round(x)), int(round(y))))

    def crop(key):
        x, y, w, h = RECTS[key]
        return atlas.crop((x, y, x + w, y + h))

    body = crop("body")
    bb = body.getbbox()
    bw, bh = bb[2] - bb[0], bb[3] - bb[1]
    k = 176.0 / max(bw, bh * 0.95)
    bcx = size / 2 - 14
    body_left = bcx - bw * k / 2
    body_bottom = size * 0.86
    body_top = body_bottom - bh * k
    body_right = body_left + bw * k

    # 荧光棒（光晕在下层）
    st = scaled(crop("lightstick"), k * 0.92)
    gl = scaled(crop("lightstickGlow"), k * 0.92)
    sx = body_right + 4
    sy = body_bottom + 4 - st.height
    put(gl, sx + (st.width - gl.width) / 2, sy - (gl.height - st.height))
    put(st, sx, sy)

    # 头顶配件：底部嵌入头顶 8px（画在身体后层，衔接严丝合缝）
    ka = k * acc_scale / 1000.0
    acc = scaled(crop("topAcc"), ka)
    put(acc, bcx - acc.width / 2, body_top + 8 * k - TOP_ANCHOR_Y * ka)

    put(scaled(body, k), body_left - bb[0] * k, body_top - bb[1] * k)

    # 左右短手：主体下半部，严格镜像对称
    paw = scaled(crop("pawL"), k)
    pawr = scaled(crop("pawR"), k)
    pbb, rbb = paw.getbbox(), pawr.getbbox()
    py = body_top + bh * k * 0.60
    put(paw, body_left + (pbb[2] - pbb[0]) * 0.45 - pbb[2], py)
    put(pawr, body_right - (rbb[2] - rbb[0]) * 0.45 - rbb[0], py)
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


def contact_sheet(previews, cols=4, cell=320, band=64, bg=(11, 22, 44, 255)):
    from PIL import ImageDraw
    rows = (len(previews) + cols - 1) // cols
    sheet = Image.new("RGBA", (cols * cell, max(1, rows) * (cell + band)), bg)
    d = ImageDraw.Draw(sheet)
    f_zh, f_en = _label_font(22), _label_font(14)
    for i, p in enumerate(previews):
        ox, oy = (i % cols) * cell, (i // cols) * (cell + band)
        sheet.alpha_composite(p, (ox, oy))
        cid, zh, en, color, _ = CHARS[i]
        for text, font, ty, fill in ((zh, f_zh, cell + 10, (255, 248, 240, 255)), (en, f_en, cell + 40, (160, 190, 230, 255))):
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


def gen_hpp(pngs, acc_scales, body_rgbs):
    L = []
    L.append("// GENERATED by scripts/gen-mojo-atlases.py — do not edit by hand.")
    L.append("// 12 位正版 STAYREAL MOJO FAMILY 2D 粗黑描边原画 → 1024x384 Indexed-256 PNG + tRNS alpha（FASTOCTREE）。")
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
    L.append(f"constexpr int kTopAnchorY = {TOP_ANCHOR_Y};  // topAcc 槽内对齐行：贴到主体最顶边并微微嵌入头顶")
    L.append("")
    for i, c in enumerate(CHARS):
        L.append(f"// {c[0]}: {len(pngs[c[0]])} bytes PNG (1024x384 Indexed-256 + tRNS alpha, FASTOCTREE)")
        L.append(f"static constexpr uint8_t kPngData_{i}[] = {{")
        L.append(_hex_bytes(pngs[c[0]]))
        L.append("};")
        L.append("")
    L.append("struct CharacterInfo {")
    L.append("    const char* id;")
    L.append("    const char* name_zh;")
    L.append("    const char* name_en;")
    L.append("    uint8_t body_rgb[3];")
    L.append("    uint8_t lightstick_rgb[3];")
    L.append("    int32_t top_acc_scale_permille;  // topAcc 相对主体的绘制倍率（‰）：保持原画中配件与主体的比例")
    L.append("    const uint8_t* pngData;  // 内嵌 Indexed-256 PNG + tRNS 字节（无外部文件依赖）")
    L.append("    size_t pngSize;")
    L.append("};")
    L.append("")
    L.append(f"constexpr int kCharacterCount = {len(CHARS)};")
    L.append("")
    L.append(f"constexpr CharacterInfo kCharacters[kCharacterCount] = {{")
    for i, c in enumerate(CHARS):
        stick = rgb_of(c[3])
        L.append('    {"%s", "%s", "%s", {%d, %d, %d}, {%d, %d, %d}, %d, kPngData_%d, sizeof(kPngData_%d)},' % (
            c[0], c[1], c[2], *body_rgbs[c[0]], *stick, acc_scales[c[0]], i, i))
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


def gen_swift(pngs, acc_scales, body_rgbs):
    L = []
    L.append("// GENERATED by scripts/gen-mojo-atlases.py — do not edit by hand.")
    L.append("// 12 位正版 STAYREAL MOJO FAMILY 2D 粗黑描边原画 → 1024x384 Indexed-256 PNG + tRNS alpha（FASTOCTREE）。")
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
    L.append("    /// topAcc 相对主体的绘制倍率（‰）：保持原画中配件与主体的比例。")
    L.append("    public let topAccScalePermille: Int32")
    L.append("    /// 内嵌 1024×384 Indexed-256 PNG + tRNS alpha 图集（Base64），零外部文件依赖。")
    L.append("    public let pngBase64: String")
    L.append("")
    L.append("    public var pngData: Data? { Data(base64Encoded: pngBase64) }")
    L.append("    public var topAccScale: CGFloat { CGFloat(topAccScalePermille) / 1000 }")
    L.append("}")
    L.append("")
    L.append("public enum MojoAtlas {")
    L.append(f"    public static let spriteCount = {len(SPRITE_ORDER)}")
    L.append(f"    public static let atlasWidth = {ATLAS_W}")
    L.append(f"    public static let atlasHeight = {ATLAS_H}")
    L.append(f"    /// topAcc 槽内对齐行（1x）：贴到主体最顶边并微微嵌入头顶。")
    L.append(f"    public static let topAnchorY = {TOP_ANCHOR_Y}")
    L.append(f"    /// 正版五官已融在 body/sleepBody/liftBody 上，这些槽位保持透明、不叠画假五官。")
    L.append("    public static let unusedFaceSlots: [MojoSpriteId] = [" + ", ".join("." + k for k in TRANSPARENT_SLOTS) + "]")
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
        stick = rgb_of(c[3])
        L.append('        MojoCharacterInfo(id: "%s", nameZh: "%s", nameEn: "%s", bodyRGB: (%d, %d, %d), '
                 'lightstickRGB: (%d, %d, %d), topAccScalePermille: %d,' % (
                     c[0], c[1], c[2], *body_rgbs[c[0]], *stick, acc_scales[c[0]]))
        L.append("                       pngBase64: [")
        L.append(_b64_lines(pngs[c[0]]))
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
    L.append("    /// 纯内存解码指定 id 角色的内嵌 Indexed-256 PNG（tRNS alpha）并裁出全部槽位（未知 id 回退 bubu-orange）。")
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


def gen_skin_json(c, body_rgb):
    return json.dumps({
        "formatVersion": 2,
        "minAppVersion": MIN_APP,
        "name": c[1],
        "author": AUTHOR,
        "renderStyle": "mojo",
        "mojoId": c[0],
        "mojoLightstickColor": c[3],
        "palette": {"body": hexc(body_rgb), "outline": "#1E1A18"},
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


def png_of(img):
    buf = io.BytesIO()
    img.save(buf, format="PNG", optimize=True)
    return buf.getvalue()


def quantized_png(img):
    """1024×384 RGBA 图集 → FASTOCTREE 256 色无抖动 Indexed-256 PNG（tRNS alpha，透明边缘干净，单张约 25–40 KB）。"""
    q = img.quantize(colors=256, method=Image.Quantize.FASTOCTREE, dither=Image.Dither.NONE)
    buf = io.BytesIO()
    q.save(buf, format="PNG", optimize=True)
    return buf.getvalue()


def render_all():
    """生成所有产物到内存 dict: path -> bytes。图集 PNG 不落盘，只内嵌进 .hpp/.swift。"""
    out = {}
    atlases, pngs, acc_scales, body_rgbs = {}, {}, {}, {}
    for cid, _, _, color, acc_src in CHARS:
        atlas, acc_scale, body_rgb = full_atlas(cid, acc_src, rgb_of(color))
        atlases[cid] = atlas
        acc_scales[cid] = acc_scale
        body_rgbs[cid] = body_rgb
        pngs[cid] = quantized_png(atlas)
    previews = []
    for cid, _, _, _, _ in CHARS:
        prev = compose_preview(atlases[cid], acc_scales[cid])
        previews.append(prev)
        out[os.path.join(OUT_WEB, f"{cid}.png")] = png_of(prev)
        out[os.path.join(OUT_SKINS, f"{cid}.kurocat")] = gen_skin_json(
            [c for c in CHARS if c[0] == cid][0], body_rgbs[cid]).encode()
    out[os.path.join(OUT_WEB, "contact-sheet.png")] = png_of(contact_sheet(previews))
    out[os.path.join(OUT_SKINS, "mayday-blue-sea.kurokb")] = (json.dumps(KEYBOARD, ensure_ascii=False, indent=2) + "\n").encode()
    out[OUT_HPP] = gen_hpp(pngs, acc_scales, body_rgbs).encode()
    out[OUT_SWIFT] = gen_swift(pngs, acc_scales, body_rgbs).encode()
    return out, atlases


def cleanup():
    """清理旧名单残留与不再引用的程序化重绘模块。"""
    for oid in OBSOLETE_IDS:
        for d, ext in ((OUT_WEB, ".png"), (OUT_SKINS, ".kurocat")):
            p = os.path.join(d, oid + ext)
            if os.path.exists(p):
                os.remove(p)
    for name in ("chars_part1.py", "chars_part2.py", "primitives.py", "__init__.py"):
        p = os.path.join(ROOT, "scripts", "mojo_art", name)
        if os.path.exists(p):
            os.remove(p)
    d = os.path.join(ROOT, "scripts", "mojo_art")
    if os.path.isdir(d) and not os.listdir(d):
        os.rmdir(d)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--check", action="store_true")
    ap.add_argument("--dump", help="debug: write raw atlases to this directory")
    args = ap.parse_args()
    products, atlases = render_all()
    if args.dump:
        os.makedirs(args.dump, exist_ok=True)
        for cid, img in atlases.items():
            img.save(os.path.join(args.dump, cid + ".png"))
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
        cleanup()
        print(f"generated {len(products)} files for {len(CHARS)} characters "
              f"({sum(len(open(p, 'rb').read()) for p in [os.path.join(OUT_WEB, c[0] + '.png') for c in CHARS]) // 1024} KB previews)")
    else:
        print(f"OK: {len(products)} files up to date")


if __name__ == "__main__":
    main()
