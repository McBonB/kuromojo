"""后 6 位 MOJO 核心玩偶（Miss Pear / Cherry Twins / Pumpkin Baby / Cozy Golden Shrimp /
Stubborn Bird / Slacker Bear）。

风格与 chars_part1 完全统一：暖黑粗描边 + 圆润饱满 Q 版赛璐璐高光阴影，
每个角色独立 body / topAcc / sleepBody / liftBody / pawL / pawR / prop。
所有坐标以 1x 逻辑像素传入，内部 2x 超采样。
"""
from __future__ import annotations

import math

from PIL import Image, ImageDraw, ImageFilter

from .chars_part1 import (
    _c, _mk, _prop_heart, _prop_note, _prop_star, _round, _short_arms, _star_pts, img_global,
)
from .primitives import (
    INK, SS, catmull_rom_closed, clip_draw, cubic_bezier_poly, darken, draw_shaded_blob, ellipse_pts,
    lighten, outline, rotate_pts, shift_pts, with_alpha,
)

PEAR = (206, 220, 104)
CHERRY = (214, 44, 94)
PUMPKIN = (250, 150, 50)
SHRIMP = (255, 150, 60)
BIRD = (96, 165, 250)
BEAR = (198, 152, 104)


def _pal(rgb, **extra):
    d = {"body": rgb, "shade": darken(rgb, 0.22), "hi": lighten(rgb, 0.6)}
    d.update(extra)
    return d


def _blob(img, poly, rgb, hi=None, w=10):
    draw_shaded_blob(img, poly, rgb, darken(rgb, 0.22), hi or lighten(rgb, 0.6), ink_w=w)


# ------------------------------------------------------------------ 形体

def _pear_poly(cx, cy, s, squash):
    pts = [(0, -1.0), (0.42, -0.92), (0.52, -0.5), (0.78, -0.05), (0.9, 0.45), (0.58, 0.92),
           (0, 1.0), (-0.58, 0.92), (-0.9, 0.45), (-0.78, -0.05), (-0.52, -0.5), (-0.42, -0.92)]
    return catmull_rom_closed(shift_pts([(x * s, y * s * squash) for x, y in pts], cx, cy), 12)


def _pear(cx, cy, s, squash, C, pose):
    img = img_global[0]
    poly = _pear_poly(cx, cy, s * 0.96, squash)
    draw_shaded_blob(img, poly, C["body"], C["shade"], C["hi"])

    def fn(d, layer):
        glow = Image.new("RGBA", layer.size, (0, 0, 0, 0))
        ImageDraw.Draw(glow).ellipse([_p(cx - s * 0.1, cy), _p(cx + s * 1.1, cy + s * 0.9 * squash)],
                                     fill=(255, 170, 150, 150))
        layer.alpha_composite(glow.filter(ImageFilter.GaussianBlur(SS * 10)))
    clip_draw(img, poly, fn)
    _short_arms(img, cx, cy + s * 0.2, s * 0.98, C["arm"], darken(C["arm"], 0.18), raised=pose == "lift")
    return poly


def _p(x, y):
    return (x * SS, y * SS)


def _cherry(cx, cy, s, squash, C, pose):
    img = img_global[0]
    big = _round(cx - s * 0.16, cy - s * 0.06, s * 0.78, squash)
    _blob(img, big, C["body"])
    small = _round(cx + s * 0.64, cy + s * 0.30 * squash, s * 0.46, squash)
    _blob(img, small, lighten(C["body"], 0.06))
    # 迷你副樱桃的可爱小笑脸
    sx, sy = cx + s * 0.64, cy + s * 0.28 * squash
    d = ImageDraw.Draw(img)
    for k in (-1, 1):
        d.ellipse([_p(sx + k * s * 0.12 - 3.5, sy - 6), _p(sx + k * s * 0.12 + 3.5, sy + 1)], fill=INK)
        d.ellipse([_p(sx + k * s * 0.12 - 2.5, sy - 5), _p(sx + k * s * 0.12 + 0.5, sy - 2)], fill=(255, 255, 255, 235))
    smile = cubic_bezier_poly([(sx - 6, sy + 3), (sx - 3, sy + 9), (sx + 3, sy + 9), (sx + 6, sy + 3)])
    d.line([_p(*q) for q in smile], fill=INK, width=4 * SS, joint="curve")
    _short_arms(img, cx - s * 0.05, cy + s * 0.2, s * 0.9, C["arm"], darken(C["arm"], 0.18), raised=pose == "lift")
    return big


def _pumpkin(cx, cy, s, squash, C, pose):
    img = img_global[0]
    poly = _round(cx, cy + s * 0.04, s * 0.98, squash, rx=1.04, ry=0.86)
    draw_shaded_blob(img, poly, C["body"], C["shade"], C["hi"])

    def fn(d, layer):
        for dx in (-0.46, 0.46):
            pts = cubic_bezier_poly([(cx + dx * s * 0.8, cy - s * 0.80 * squash),
                                     (cx + dx * s * 1.32, cy - s * 0.35 * squash),
                                     (cx + dx * s * 1.32, cy + s * 0.4 * squash),
                                     (cx + dx * s * 0.8, cy + s * 0.86 * squash)], 20)
            d.line([_p(*q) for q in pts], fill=with_alpha(C["line"], 255), width=int(3.5 * SS), joint="curve")
    clip_draw(img, poly, fn)
    _short_arms(img, cx, cy + s * 0.12, s * 1.0, C["arm"], darken(C["arm"], 0.18), raised=pose == "lift")
    return poly


def _shrimp(cx, cy, s, squash, C, pose):
    img = img_global[0]
    # 卷曲尾节
    tail = ellipse_pts(cx + s * 0.66, cy + s * 0.36 * squash, s * 0.34, s * 0.24 * squash)
    tail = rotate_pts(tail, cx + s * 0.66, cy + s * 0.36 * squash, 30)
    _blob(img, catmull_rom_closed(tail), darken(C["body"], 0.05))
    # 胖嘟嘟虾头身体
    poly = _round(cx - s * 0.10, cy - s * 0.08, s * 0.90, squash, rx=0.90, ry=0.92)
    draw_shaded_blob(img, poly, C["body"], C["shade"], C["hi"])
    # 尾扇（绯红）在尾节末端、身体外侧
    fan_c = (cx + s * 1.04, cy + s * 0.36 * squash)
    for ang in (-34, 0, 34):
        f = ellipse_pts(0, -s * 0.19, s * 0.10, s * 0.21)
        f = rotate_pts(f, 0, 0, 100 + ang)
        f = shift_pts(f, *fan_c)
        _blob(img, catmull_rom_closed(f), C["fan"], lighten(C["fan"], 0.5), w=8)

    def fn(d, layer):
        # 奶白弧形腹节纹
        for yy in (0.28, 0.50, 0.72):
            pts = cubic_bezier_poly([(cx - s * 0.72, cy + s * (yy - 0.14) * squash),
                                     (cx - s * 0.25, cy + s * (yy + 0.12) * squash),
                                     (cx + s * 0.25, cy + s * (yy + 0.12) * squash),
                                     (cx + s * 0.62, cy + s * (yy - 0.16) * squash)], 16)
            d.line([_p(*q) for q in pts], fill=with_alpha(C["belly"], 255), width=5 * SS, joint="curve")
        # 两颗黑豆眼之间的虾头小尖
        tip = [(cx - s * 0.1 + k * s * 0.1, cy - s * 0.98 * squash) for k in (-1, 1)]
        d.polygon([_p(cx - s * 0.1, cy - s * 1.0 * squash), _p(*tip[0]), _p(*tip[1])], fill=with_alpha(C["body"], 255))
    clip_draw(img, poly, fn)
    _short_arms(img, cx - s * 0.05, cy + s * 0.18, s * 0.92, C["arm"], darken(C["arm"], 0.18), raised=pose == "lift")
    return poly


def _bird(cx, cy, s, squash, C, pose):
    img = img_global[0]
    poly = _round(cx, cy + s * 0.04, s * 0.96, squash, rx=0.96, ry=0.90)
    draw_shaded_blob(img, poly, C["body"], C["shade"], C["hi"])

    def fn(d, layer):
        d.polygon([_p(x, y) for x, y in ellipse_pts(cx, cy + s * 0.48 * squash, s * 0.58, s * 0.36 * squash)],
                  fill=with_alpha(C["belly"], 255))
    clip_draw(img, poly, fn)
    # 小橙黄尖喙
    d = ImageDraw.Draw(img)
    beak = [(cx - s * 0.13, cy + s * 0.04 * squash), (cx + s * 0.13, cy + s * 0.04 * squash), (cx, cy + s * 0.20 * squash)]
    d.polygon([_p(*q) for q in beak], fill=with_alpha(C["beak"], 255), outline=INK, width=3 * SS)
    _short_arms(img, cx, cy + s * 0.16, s * 0.94, C["arm"], darken(C["arm"], 0.18), raised=pose == "lift")
    return poly


def _bear(cx, cy, s, squash, C, pose):
    img = img_global[0]
    poly = _round(cx, cy + s * 0.04, s * 0.96, squash, rx=0.98, ry=0.92)
    draw_shaded_blob(img, poly, C["body"], C["shade"], C["hi"])

    def fn(d, layer):
        d.polygon([_p(x, y) for x, y in ellipse_pts(cx, cy + s * 0.50 * squash, s * 0.52, s * 0.34 * squash)],
                  fill=with_alpha(C["belly"], 255))
    clip_draw(img, poly, fn)
    _short_arms(img, cx, cy + s * 0.16, s * 0.96, C["arm"], darken(C["arm"], 0.18), raised=pose == "lift")
    return poly


# ------------------------------------------------------------------ 头顶配件

def _stroke(img, pts, w, rgb):
    d = ImageDraw.Draw(img)
    P = [_p(*q) for q in pts]
    d.line(P, fill=INK, width=int((w + 4) * SS), joint="curve")
    d.line(P, fill=with_alpha(rgb, 255), width=int(w * SS), joint="curve")


def _bow(img, cx, cy, size, rgb):
    for sgn in (-1, 1):
        w, h = size, size * 0.62
        wing = [(cx, cy), (cx + sgn * w, cy - h * 0.78), (cx + sgn * w * 1.08, cy + h * 0.2), (cx + sgn * w * 0.42, cy + h * 0.52)]
        _blob(img, catmull_rom_closed(wing), rgb, lighten(rgb, 0.5), w=8)
    knot = shift_pts(ellipse_pts(0, 0, size * 0.27, size * 0.25), cx, cy)
    _blob(img, knot, lighten(rgb, 0.1), (255, 255, 255), w=8)


def _acc_pear_bow(img, C):
    cx, _ = _c(RECT_TOP)
    cx, _ = _c(RECT_TOP)
    _stroke(img, [(cx, 98), (cx + 2, 78), (cx + 1, 56)], 4, C["stem"])
    _bow(img, cx, 82, 34, C["acc"])


def _acc_cherry_stems(img, C):
    cx, _ = _c(RECT_TOP)
    _stroke(img, [(cx - 20, 98), (cx - 18, 74), (cx - 6, 56), (cx + 6, 44)], 5, C["stem"])
    _stroke(img, [(cx + 16, 98), (cx + 20, 76), (cx + 12, 56), (cx + 6, 44)], 5, C["stem"])
    leaf = ellipse_pts(cx + 24, 44, 24, 11)
    leaf = rotate_pts(leaf, cx + 24, 44, -28)
    _blob(img, catmull_rom_closed(leaf), C["leaf"], lighten(C["leaf"], 0.5), w=7)


def _acc_pumpkin_vine(img, C):
    cx, _ = _c(RECT_TOP)
    stem = catmull_rom_closed([(cx - 11, 98), (cx + 11, 98), (cx + 10, 66), (cx - 9, 66)])
    _blob(img, stem, C["stem"], lighten(C["stem"], 0.3), w=8)
    vine = [(cx + 4, 70), (cx + 26, 56), (cx + 44, 50)]
    for i in range(22):  # 螺旋卷曲
        a = -0.6 + i * 0.30
        vine.append((cx + 46 + 12 * math.cos(a) * (1 - i / 30), 38 + 12 * math.sin(a) * (1 - i / 30)))
    _stroke(img, vine, 4, C["leaf"])


def _acc_shrimp_antennae(img, C):
    cx, _ = _c(RECT_TOP)
    for sgn in (-1, 1):
        pts = cubic_bezier_poly([(cx + sgn * 6, 98), (cx + sgn * 8, 76), (cx + sgn * 22, 60), (cx + sgn * 40, 48)], 14)
        _stroke(img, pts, 3.5, C["acc"])
        ImageDraw.Draw(img).ellipse([_p(cx + sgn * 40 - 4, 44), _p(cx + sgn * 40 + 4, 52)], fill=INK)


def _acc_bird_feathers(img, C):
    cx, _ = _c(RECT_TOP)
    for ang, ln, k, dx in ((-40, 38, 0.85, -8), (-10, 50, 1.0, 2), (22, 40, 0.85, 12)):
        base = (cx + 4 + dx, 98)
        f = ellipse_pts(0, -ln * 0.5, ln * 0.30 * k, ln * 0.5)
        f = rotate_pts(f, 0, 0, ang)
        f = shift_pts(f, *base)
        _blob(img, catmull_rom_closed(f), C["body"], (255, 255, 255), w=8)


def _acc_bear_ears(img, C):
    cx, _ = _c(RECT_TOP)
    for sgn in (-1, 1):
        ear = ellipse_pts(cx + sgn * 30, 86, 23, 22)
        _blob(img, catmull_rom_closed(ear), C["body"], lighten(C["body"], 0.5), w=9)
        ImageDraw.Draw(img).polygon([_p(x, y) for x, y in ellipse_pts(cx + sgn * 30, 87, 12, 11)],
                                    fill=with_alpha(C["inner"], 255))
    # 迷你蓝咸鱼发卡（卡在右耳）
    fx, fy = cx + 50, 70
    fish = [(fx - 14, fy), (fx - 6, fy - 7), (fx + 6, fy - 7), (fx + 12, fy), (fx + 6, fy + 7), (fx - 6, fy + 7)]
    fish = rotate_pts(fish, fx, fy, -30)
    fish = catmull_rom_closed(fish, 6)
    tail = [(fx + 10, fy), (fx + 20, fy - 8), (fx + 20, fy + 8)]
    tail = rotate_pts(tail, fx, fy, -30)
    d = ImageDraw.Draw(img)
    d.polygon([_p(*q) for q in tail], fill=with_alpha(C["fish"], 255), outline=INK, width=3 * SS)
    _blob(img, fish, C["fish"], lighten(C["fish"], 0.5), w=7)
    d.ellipse([_p(fx - 9, fy - 3), _p(fx - 4, fy + 2)], fill=INK)


RECT_TOP = (226, 2, 180, 120)


# ------------------------------------------------------------------ 角色定义

CHARS_PART2 = [
    _mk("miss-pear", "鸭梨大小姐", "Miss Pear", PEAR, (250, 204, 21), 0, 0, _pear, _pal(
        PEAR, arm=(250, 236, 150), acc=(255, 128, 140), stem=(130, 92, 58)),
        _acc_pear_bow, lambda img: _prop_heart(img, (255, 160, 150))),
    _mk("cherry-twins", "红得发紫樱桃姐妹", "Cherry Twins", CHERRY, (225, 29, 72), 0, 0, _cherry, _pal(
        CHERRY, arm=(228, 56, 96), stem=(60, 180, 96), leaf=(86, 200, 110)),
        _acc_cherry_stems, lambda img: _prop_note(img, (255, 120, 150))),
    _mk("pumpkin-baby", "人见人爱南瓜贝贝", "Pumpkin Baby", PUMPKIN, (251, 146, 60), 0, 0, _pumpkin, _pal(
        PUMPKIN, arm=(255, 170, 70), line=(214, 108, 34), stem=(140, 96, 56), leaf=(96, 190, 90)),
        _acc_pumpkin_vine, lambda img: _prop_star(img, (255, 200, 60))),
    _mk("golden-shrimp", "窝心暖暖金多虾", "Cozy Golden Shrimp", SHRIMP, (255, 122, 69), 0, 0, _shrimp, _pal(
        SHRIMP, arm=(255, 170, 80), belly=(255, 245, 230), fan=(240, 80, 90), acc=(255, 110, 70)),
        _acc_shrimp_antennae, lambda img: _prop_heart(img, (255, 110, 90))),
    _mk("stubborn-bird", "逆风飞翔倔鸟仔", "Stubborn Bird", BIRD, (96, 165, 250), 0, 0, _bird, _pal(
        BIRD, arm=(120, 184, 255), belly=(255, 250, 236), beak=(255, 190, 60)),
        _acc_bird_feathers, lambda img: _prop_note(img, (96, 165, 250))),
    _mk("slacker-bear", "人生海海摸鱼熊", "Slacker Bear", BEAR, (167, 139, 250), 0, 0, _bear, _pal(
        BEAR, arm=(206, 160, 110), belly=(248, 232, 206), inner=(236, 204, 176), fish=(110, 180, 250)),
        _acc_bear_ears, lambda img: _prop_star(img, (167, 139, 250))),
]
