"""前 6 位 MOJO 核心玩偶（Orange Bubu / Blue Bubu / Pure Bunny / Banana Bro /
Shy Strawberry / Green Apple）。

每个角色用统一的"形体 + 装饰 + 配件 + 道具"四段式描述，再由 `_build_draw_fn`
组装成 19 个槽位的绘制函数。所有坐标以 1x 逻辑像素传入，内部 2x 超采样。
"""
from __future__ import annotations

import math

from PIL import Image, ImageDraw

from .primitives import (
    INK, SS, catmull_rom_closed, clip_draw, cubic_bezier_poly, darken, draw_common_face_and_fx,
    draw_plush_paw, draw_shaded_blob, draw_slot, ellipse_pts, lighten, outline, point_in_poly, rotate_pts,
    scale_pts, shift_pts, soft_glow, with_alpha,
)

# 槽位表（与 gen-mojo-atlases / MojoAtlas.hpp 严格一致）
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


def _c(rect):
    x, y, w, h = rect
    return x + w / 2, y + h / 2


# ------------------------------------------------------------------ 形体库

def _carrot(cx, cy, s, squash=1.0):
    pts = [(0, -1.0), (0.78, -0.62), (0.84, 0.15), (0.5, 0.8), (0, 1.02),
           (-0.5, 0.8), (-0.84, 0.15), (-0.78, -0.62)]
    pts = scale_pts(pts, 0, 0, s)
    pts = [(x, y * squash) for x, y in pts]
    return catmull_rom_closed(shift_pts(pts, cx, cy), 14)


def _round(cx, cy, s, squash=1.0, rx=1.0, ry=1.0):
    return shift_pts([(x, y * squash) for x, y in ellipse_pts(0, 0, s * rx, s * ry)], cx, cy)


def _strawberry_poly(cx, cy, s, squash=1.0):
    pts = [(0, -0.9), (0.72, -0.78), (0.98, -0.1), (0.7, 0.62), (0, 1.0),
           (-0.7, 0.62), (-0.98, -0.1), (-0.72, -0.78)]
    return catmull_rom_closed(shift_pts([(x, y * squash) for x, y in scale_pts(pts, 0, 0, s)], cx, cy), 12)


def _apple_poly(cx, cy, s, squash=1.0):
    pts = [(0, -0.82), (0.55, -0.98), (0.95, -0.5), (1.0, 0.2), (0.62, 0.86), (0, 0.98),
           (-0.62, 0.86), (-1.0, 0.2), (-0.95, -0.5), (-0.55, -0.98)]
    return catmull_rom_closed(shift_pts([(x, y * squash) for x, y in scale_pts(pts, 0, 0, s)], cx, cy), 12)


def _banana_poly(cx, cy, s, squash=1.0):
    """饱满立体的微弯大香蕉玩偶（胖公仔，非扁平弯月）。"""
    pts = [(0.02, -1.0), (0.42, -0.9), (0.66, -0.5), (0.74, 0.05), (0.62, 0.62),
           (0.36, 0.95), (-0.02, 1.02), (-0.42, 0.92), (-0.66, 0.55), (-0.76, 0.0),
           (-0.66, -0.55), (-0.4, -0.9)]
    # 顶部微微向右弯，底部略向左
    pts = [(x + 0.16 * (-y) ** 2, y) for x, y in pts]
    return catmull_rom_closed(shift_pts([(x * s, y * s * squash) for x, y in pts], cx, cy), 12)


def _bunny_body(cx, cy, s, squash=1.0):
    return _round(cx, cy + 0.12 * s, s * 0.92, squash, rx=1.0, ry=0.9)


# ------------------------------------------------------------------ 装饰库

def _carrot_texture(img, poly, cx, cy, s, line_rgb):
    def fn(d, layer):
        for k, yy in enumerate((-0.45, -0.15, 0.18, 0.48)):
            w = (0.62, 0.72, 0.6, 0.42)[k]
            pts = cubic_bezier_poly([(cx - s * w, cy + s * yy), (cx - s * w * 0.3, cy + s * yy + s * 0.06),
                                     (cx + s * w * 0.3, cy + s * yy + s * 0.06), (cx + s * w, cy + s * yy)])
            d.line([(x * SS, y * SS) for x, y in pts], fill=with_alpha(line_rgb, 255), width=4 * SS, joint="curve")
    clip_draw(img, poly, fn)


def _leaves3(img, cx, cy, s, leaf_rgb, leaf_dark):
    """三片圆胖萝卜叶（作为头顶配件，在 topAcc 中心绘制）。"""
    for ang, k in ((-38, 0.85), (0, 1.0), (38, 0.85)):
        leaf = shift_pts(ellipse_pts(0, -s * 0.5, s * 0.26, s * 0.5), 0, 0)
        leaf = rotate_pts(leaf, 0, 0, ang)
        leaf = scale_pts(leaf, 0, 0, k)
        leaf = shift_pts(leaf, cx, cy)
        draw_shaded_blob(img, catmull_rom_closed(leaf), leaf_rgb, leaf_dark, lighten(leaf_rgb, 0.5), ink_w=9)
    d = ImageDraw.Draw(img)
    d.line([(cx * SS, cy * SS), (cx * SS, (cy - s * 0.75) * SS)], fill=INK, width=3 * SS)


def _seed_grid(img, poly, cx, cy, s, seed_rgb, seed_dark):
    def fn(d, layer):
        for row, yy in enumerate((-0.55, -0.3, -0.05, 0.2, 0.45, 0.68)):
            for col in range(-3, 4):
                xx = col * 0.27 + (0.135 if row % 2 else 0)
                px, py = cx + s * xx * 0.95, cy + s * yy
                if not point_in_poly((px, py), poly):
                    continue
                if all((px - cx) ** 2 + (py - cy) ** 2 < (0.98 * s) ** 2 for _ in [0]):
                    pass
                d.ellipse([(px - 3.2) * SS, (py - 4.5) * SS, (px + 3.2) * SS, (py + 4.5) * SS],
                          fill=with_alpha(seed_rgb, 255), outline=with_alpha(seed_dark, 255), width=SS)
    clip_draw(img, poly, fn)


def _star_pts(cx, cy, r):
    pts = []
    for i in range(10):
        a = -math.pi / 2 + math.pi * i / 5
        rr = r if i % 2 == 0 else r * 0.45
        pts.append((cx + rr * math.cos(a), cy + rr * math.sin(a)))
    return pts


def _bunny_ears(img, cx, cy, s, fur_rgb, fur_dark, inner_rgb):
    for sgn in (-1, 1):
        ear = ellipse_pts(0, 0, s * 0.19, s * 0.40)
        ear = rotate_pts(ear, 0, 0, sgn * 14)
        ear = shift_pts(ear, cx + sgn * s * 0.40, cy - s * 0.72)
        draw_shaded_blob(img, catmull_rom_closed(ear), fur_rgb, fur_dark, (255, 255, 255), ink_w=10)
        inn = ellipse_pts(0, 0, s * 0.09, s * 0.28)
        inn = rotate_pts(inn, 0, 0, sgn * 14)
        inn = shift_pts(inn, cx + sgn * s * 0.40, cy - s * 0.70)
        ImageDraw.Draw(img).polygon([(x * SS, y * SS) for x, y in inn], fill=with_alpha(inner_rgb, 255))


def _short_arms(img, cx, cy, s, arm_rgb, arm_dark, raised=False):
    for sgn in (-1, 1):
        ax = cx + sgn * s * 0.86
        ay = cy + (s * 0.05 if raised else s * 0.42)
        arm = ellipse_pts(ax, ay, s * 0.2, s * 0.17)
        if raised:
            arm = rotate_pts(arm, ax, ay, sgn * -35)
        draw_shaded_blob(img, catmull_rom_closed(arm), arm_rgb, arm_dark, lighten(arm_rgb, 0.55), ink_w=9)


# ------------------------------------------------------------------ 角色定义

def _orange(cx, cy, s, squash, C, pose):
    poly = _carrot(cx, cy, s, squash)
    draw_shaded_blob(img_global[0], poly, C["body"], C["shade"], C["hi"])
    _carrot_texture(img_global[0], poly, cx, cy, s, C["line"])
    _short_arms(img_global[0], cx, cy, s, C["body"], C["shade"], raised=pose == "lift")
    return poly


def _blue(cx, cy, s, squash, C, pose):
    poly = _carrot(cx, cy, s, squash)
    draw_shaded_blob(img_global[0], poly, C["body"], C["shade"], C["hi"])
    _carrot_texture(img_global[0], poly, cx, cy, s, C["line"])
    # 金色小星贴在身体左下
    img = img_global[0]
    st = _star_pts(cx - s * 0.35, cy + s * 0.42, s * 0.16)
    ImageDraw.Draw(img).polygon([(x * SS, y * SS) for x, y in st], fill=with_alpha(C["star"], 255),
                                outline=INK, width=2 * SS)
    _short_arms(img, cx, cy, s, C["body"], C["shade"], raised=pose == "lift")
    return poly


def _bunny(cx, cy, s, squash, C, pose):
    img = img_global[0]
    _bunny_ears(img, cx, cy, s, C["body"], C["shade"], C["belly"])
    poly = _bunny_body(cx, cy, s, squash)
    draw_shaded_blob(img, poly, C["body"], C["shade"], C["hi"])
    belly = shift_pts(ellipse_pts(0, 0, s * 0.46, s * 0.38 * squash), cx, cy + s * 0.42)
    ImageDraw.Draw(img).polygon([(x * SS, y * SS) for x, y in belly], fill=with_alpha(C["belly"], 255))
    _short_arms(img, cx, cy + s * 0.1, s, C["body"], C["shade"], raised=pose == "lift")
    return poly


def _banana(cx, cy, s, squash, C, pose):
    img = img_global[0]
    poly = _banana_poly(cx, cy + s * 0.02, s * 0.98, squash)
    draw_shaded_blob(img, poly, C["body"], C["shade"], C["hi"])
    # 香蕉棱线：两条柔和纵向弧线
    def fn(d, layer):
        for k in (-1, 1):
            pts = cubic_bezier_poly([(cx + k * s * 0.22 - s * 0.05, cy - s * 0.72), (cx + k * s * 0.36, cy - s * 0.2),
                                     (cx + k * s * 0.34, cy + s * 0.3), (cx + k * s * 0.2 - s * 0.05, cy + s * 0.78)], 20)
            d.line([(x * SS, y * SS) for x, y in pts], fill=with_alpha(C["line"], 255), width=3 * SS, joint="curve")
    clip_draw(img, poly, fn)
    _short_arms(img, cx, cy + s * 0.2, s * 0.98, C["body"], C["shade"], raised=pose == "lift")
    return poly


def _strawberry(cx, cy, s, squash, C, pose):
    img = img_global[0]
    poly = _strawberry_poly(cx, cy + s * 0.08, s, squash)
    draw_shaded_blob(img, poly, C["body"], C["shade"], C["hi"])
    _seed_grid(img, poly, cx, cy + s * 0.08, s, C["seed"], C["seed_dark"])
    # 锯齿草莓蒂
    calyx = []
    n = 12
    for i in range(n):
        a = math.pi + math.pi * i / (n - 1)
        r = s * (0.62 if i % 2 == 0 else 0.42)
        calyx.append((cx + r * math.cos(a) * 1.0, cy - s * 0.72 + r * 0.45 * math.sin(a)))
    calyx.append((cx + s * 0.62, cy - s * 0.5))
    calyx.append((cx - s * 0.62, cy - s * 0.5))
    draw_shaded_blob(img, catmull_rom_closed(calyx, 4), C["leaf"], darken(C["leaf"], 0.25),
                     lighten(C["leaf"], 0.45), ink_w=8)
    _short_arms(img, cx, cy + s * 0.1, s * 0.95, C["body"], C["shade"], raised=pose == "lift")
    return poly


def _apple(cx, cy, s, squash, C, pose):
    img = img_global[0]
    poly = _apple_poly(cx, cy, s, squash)
    draw_shaded_blob(img, poly, C["body"], C["shade"], C["hi"])
    # 棕果柄 + 嫩绿叶
    d = ImageDraw.Draw(img)
    stem = [(cx - s * 0.05, cy - s * 0.8), (cx + s * 0.02, cy - s * 1.12)]
    d.line([(x * SS, y * SS) for x, y in stem], fill=INK, width=7 * SS)
    leaf = ellipse_pts(cx + s * 0.22, cy - s * 0.98, s * 0.22, s * 0.1)
    leaf = rotate_pts(leaf, cx + s * 0.22, cy - s * 0.98, -25)
    draw_shaded_blob(img, catmull_rom_closed(leaf), C["leaf"], darken(C["leaf"], 0.25), lighten(C["leaf"], 0.5), ink_w=7)
    _short_arms(img, cx, cy + s * 0.05, s, C["body"], C["shade"], raised=pose == "lift")
    return poly


img_global = [None, None]  # [canvas, pose]


# ------------------------------------------------------------------ 配件 / 道具

def _acc_leaves(img, C):
    _leaves3(img, *_c(RECTS["topAcc"]), 54, C["leaf"], C["leaf_dark"])


def _acc_leaves_star(img, C):
    _acc_leaves(img, C)
    cx, cy = _c(RECTS["topAcc"])
    st = _star_pts(cx + 26, cy - 28, 12)
    ImageDraw.Draw(img).polygon([(x * SS, y * SS) for x, y in st], fill=with_alpha(C["star"], 255), outline=INK, width=2 * SS)


def _acc_bow(img, C):
    cx, cy = _c(RECTS["topAcc"])
    for sgn in (-1, 1):
        wing = [(cx, cy + 6), (cx + sgn * 44, cy - 22), (cx + sgn * 52, cy + 18), (cx + sgn * 20, cy + 26)]
        draw_shaded_blob(img, catmull_rom_closed(wing), C["acc"], darken(C["acc"], 0.2), lighten(C["acc"], 0.5), ink_w=8)
    knot = shift_pts(ellipse_pts(0, 0, 14, 13), cx, cy + 6)
    draw_shaded_blob(img, knot, lighten(C["acc"], 0.1), darken(C["acc"], 0.2), (255, 255, 255), ink_w=8)


def _acc_flower(img, C):
    cx, cy = _c(RECTS["topAcc"])
    for i in range(5):
        a = math.pi * 2 * i / 5 - math.pi / 2
        px, py = cx + 26 * math.cos(a), cy + 26 * math.sin(a)
        petal = catmull_rom_closed(ellipse_pts(px, py, 17, 15))
        draw_shaded_blob(img, petal, C["acc"], darken(C["acc"], 0.15), lighten(C["acc"], 0.5), ink_w=7)
    core = catmull_rom_closed(ellipse_pts(cx, cy, 12, 12))
    draw_shaded_blob(img, core, C["core"], darken(C["core"], 0.2), lighten(C["core"], 0.5), ink_w=7)


def _acc_leafcap(img, C):
    """香蕉哥头顶：棕蒂 + 两片翻卷黄果皮。"""
    cx, cy = _c(RECTS["topAcc"])
    base = cy + 40
    for sgn in (-1, 1):
        peel = ellipse_pts(cx + sgn * 26, base - 14, 27, 13)
        peel = rotate_pts(peel, cx + sgn * 26, base - 14, sgn * 34)
        draw_shaded_blob(img, catmull_rom_closed(peel), C["acc"], darken(C["acc"], 0.2), lighten(C["acc"], 0.55), ink_w=8)
        inner = ellipse_pts(cx + sgn * 22, base - 15, 14, 6)
        inner = rotate_pts(inner, cx + sgn * 22, base - 15, sgn * 34)
        ImageDraw.Draw(img).polygon([(x * SS, y * SS) for x, y in inner], fill=(255, 245, 225, 255))
    crown = catmull_rom_closed(ellipse_pts(cx, base - 8, 20, 13))
    draw_shaded_blob(img, crown, C["acc"], darken(C["acc"], 0.2), lighten(C["acc"], 0.55), ink_w=8)
    stem = ellipse_pts(cx + 1, base - 34, 8, 22)
    stem = rotate_pts(stem, cx + 1, base - 34, 14)
    draw_shaded_blob(img, stem, C["stem"], darken(C["stem"], 0.3), lighten(C["stem"], 0.3), ink_w=7)


def _prop_sunglasses(img):
    cx, cy = _c(RECTS["prop"])
    d = ImageDraw.Draw(img)
    for sgn in (-1, 1):
        lens = catmull_rom_closed(ellipse_pts(cx + sgn * 30, cy, 26, 20))
        d.polygon([(x * SS, y * SS) for x, y in lens], fill=(30, 34, 40, 255), outline=INK, width=4 * SS)
        gl = ellipse_pts(cx + sgn * 30 - 8, cy - 6, 8, 5)
        d.polygon([(x * SS, y * SS) for x, y in gl], fill=(255, 255, 255, 90))
    d.line([((cx - 6) * SS, cy * SS), ((cx + 6) * SS, cy * SS)], fill=INK, width=5 * SS)
    for sgn in (-1, 1):
        d.line([((cx + sgn * 56) * SS, (cy - 2) * SS), ((cx + sgn * 70) * SS, (cy - 12) * SS)], fill=INK, width=5 * SS)


def _prop_heart(img, rgb):
    cx, cy = _c(RECTS["prop"])
    heart = []
    for i in range(40):
        t = math.pi * 2 * i / 40
        x = 16 * math.sin(t) ** 3
        y = -(13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t))
        heart.append((cx + x * 2.6, cy + y * 2.6))
    draw_shaded_blob(img, catmull_rom_closed(heart, 2), rgb, darken(rgb, 0.25), (255, 255, 255), ink_w=8)


def _prop_star(img, rgb):
    cx, cy = _c(RECTS["prop"])
    st = _star_pts(cx, cy, 50)
    draw_shaded_blob(img, catmull_rom_closed(st, 2), rgb, darken(rgb, 0.25), lighten(rgb, 0.6), ink_w=8)


def _prop_carrot_charm(img, C):
    cx, cy = _c(RECTS["prop"])
    poly = _carrot(cx, cy + 10, 40, 1.1)
    draw_shaded_blob(img, poly, C["body"], C["shade"], C["hi"], ink_w=8)
    _leaves3(img, cx, cy - 36, 30, C["leaf"], C["leaf_dark"])


def _prop_note(img, rgb):
    cx, cy = _c(RECTS["prop"])
    d = ImageDraw.Draw(img)
    head = catmull_rom_closed(ellipse_pts(cx - 22, cy + 26, 22, 17))
    draw_shaded_blob(img, head, rgb, darken(rgb, 0.25), lighten(rgb, 0.5), ink_w=8)
    d.line([((cx - 2) * SS, (cy + 24) * SS), ((cx - 2) * SS, (cy - 46) * SS)], fill=INK, width=6 * SS)
    flag = cubic_bezier_poly([(cx - 2, cy - 46), (cx + 20, cy - 54), (cx + 34, cy - 40), (cx + 26, cy - 18)], 12)
    d.line([(x * SS, y * SS) for x, y in flag], fill=INK, width=6 * SS, joint="curve")


# ------------------------------------------------------------------ 组装

TOP_ANCHOR_Y = 98  # topAcc 槽内（1x）对齐行：此行贴到身体头顶
TOP_SCALE = 0.9


def _build_draw_fn(spec):
    shape = spec["_shape"]
    C = spec["_C"]
    acc = spec["_acc"]
    prop = spec["_prop"]

    def draw_fn(img):
        def shape_in(layer, key, pose, s, squash, dy):
            img_global[0] = layer
            x, y = _c(RECTS[key])
            shape(x, y + dy, s, squash, C, pose)

        # 每个槽位严格在独立图层绘制后裁剪贴入，杜绝越界串槽
        draw_slot(img, RECTS["body"], lambda layer: shape_in(layer, "body", "sit", 84, 1.0, 4))
        draw_slot(img, RECTS["sleepBody"], lambda layer: shape_in(layer, "sleepBody", "sleep", 80, 0.62, 10))
        draw_slot(img, RECTS["liftBody"], lambda layer: shape_in(layer, "liftBody", "lift", 80, 1.04, 6))

        def acc_slot(layer):
            tmp = Image.new("RGBA", layer.size, (0, 0, 0, 0))
            acc(tmp, C)
            x, y, w, h = RECTS["topAcc"]
            bb = tmp.crop((x * SS, y * SS, (x + w) * SS, (y + h) * SS)).getbbox()
            dy = int(round(TOP_ANCHOR_Y * SS - bb[3])) if bb else 0
            layer.alpha_composite(tmp, (0, dy))

        draw_slot(img, RECTS["topAcc"], acc_slot)
        draw_slot(img, RECTS["prop"], lambda layer: prop(layer))

        def paw(layer, flip):
            x = RECTS["pawR" if flip else "pawL"][0]
            draw_plush_paw(layer, (x + 18, 224, 84, 52), C["body"], C["shade"], pad_rgb=C.get("pad"), flip=flip)

        draw_slot(img, RECTS["pawL"], lambda layer: paw(layer, False))
        draw_slot(img, RECTS["pawR"], lambda layer: paw(layer, True))
        draw_common_face_and_fx(img, {"rects": RECTS, "lightstick_rgb": spec["lightstick_rgb"]})
    return draw_fn


def _mk(id_, name_zh, name_en, body, stick, top_off, face_off, shape, C, acc, prop):
    spec = {
        "id": id_, "name_zh": name_zh, "name_en": name_en,
        "body_rgb": body, "lightstick_rgb": stick,
        "top_acc_offset_y": top_off, "face_offset_y": face_off,
        "_shape": shape, "_C": C, "_acc": acc, "_prop": prop,
    }
    spec["draw_fn"] = _build_draw_fn(spec)
    return spec


ORANGE = (255, 138, 42)
BLUE = (86, 176, 250)
CREAM = (255, 248, 240)
PINK = (255, 181, 200)
YELLOW = (255, 210, 72)
RED = (255, 77, 109)
GREEN = (132, 226, 110)

CHARS_PART1 = [
    _mk("bubu-orange", "橙色卜卜", "Orange Bubu", ORANGE, (30, 144, 255), 0, 0, _orange, {
        "body": ORANGE, "shade": darken(ORANGE, 0.22), "hi": lighten(ORANGE, 0.6), "line": (214, 96, 20),
        "leaf": (92, 200, 96), "leaf_dark": (52, 140, 70), "star": (255, 214, 90),
    }, _acc_leaves, lambda img: _prop_carrot_charm(img, {
        "body": ORANGE, "shade": darken(ORANGE, 0.22), "hi": lighten(ORANGE, 0.6),
        "leaf": (92, 200, 96), "leaf_dark": (52, 140, 70)})),
    _mk("bubu-blue", "蓝色倔强卜", "Blue Stubborn Bubu", BLUE, (56, 189, 248), 0, 0, _blue, {
        "body": BLUE, "shade": darken(BLUE, 0.22), "hi": lighten(BLUE, 0.6), "line": (52, 130, 210),
        "leaf": (170, 232, 200), "leaf_dark": (96, 180, 150), "star": (255, 200, 60),
    }, _acc_leaves_star, lambda img: _prop_star(img, (255, 200, 60))),
    _mk("pure-bunny", "纯真兔", "Pure Bunny", CREAM, (255, 133, 179), 0, 0, _bunny, {
        "body": CREAM, "shade": (222, 210, 214), "hi": (255, 255, 255), "belly": PINK, "pad": PINK,
        "acc": PINK,
    }, _acc_bow, lambda img: _prop_heart(img, PINK)),
    _mk("banana-bro", "四处流香香蕉哥", "Banana Bro", YELLOW, (255, 212, 59), 0, 0, _banana, {
        "body": YELLOW, "shade": darken(YELLOW, 0.22), "hi": lighten(YELLOW, 0.6), "line": (222, 170, 30),
        "collar": (255, 245, 225), "stem": (120, 84, 50), "acc": YELLOW,
    }, _acc_leafcap, _prop_sunglasses),
    _mk("shy-strawberry", "羞羞答答小草莓", "Shy Strawberry", RED, (255, 77, 109), 0, 0, _strawberry, {
        "body": RED, "shade": darken(RED, 0.22), "hi": lighten(RED, 0.6), "seed": (255, 232, 150),
        "seed_dark": (200, 160, 60), "leaf": (86, 200, 110), "acc": (255, 255, 255), "core": YELLOW,
    }, _acc_flower, lambda img: _prop_note(img, (255, 200, 60))),
    _mk("green-apple", "野蛮甜青苹果", "Sweet Green Apple", GREEN, (74, 222, 128), 0, 0, _apple, {
        "body": GREEN, "shade": darken(GREEN, 0.22), "hi": lighten(GREEN, 0.6), "leaf": (86, 200, 110),
        "acc": (74, 222, 128), "core": YELLOW,
    }, _acc_flower, lambda img: _prop_star(img, (74, 222, 128))),
]
