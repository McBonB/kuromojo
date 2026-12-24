"""MOJO Q 版绘图原语。

所有绘制都在 2x 超采样画布（2048×768）上进行，坐标以 1x 逻辑像素传入，
内部统一乘 SS。线宽默认 12px（2x），对应成品约 6px 的温暖粗描边。
"""
from __future__ import annotations

import math

from PIL import Image, ImageChops, ImageDraw, ImageFilter

SS = 2
INK = (38, 32, 29, 255)  # #26201D
INK_W = 12  # 2x 线宽


def _s(v):
    return v * SS


def _pt(p):
    return (p[0] * SS, p[1] * SS)


def rect_pts(rect):
    x, y, w, h = rect
    return [(x * SS, y * SS, (x + w) * SS, (y + h) * SS)]


# ---------------------------------------------------------------- 曲线

def cubic_bezier_poly(pts, steps=24):
    """pts: 4 个控制点 -> 折线。"""
    (p0, p1, p2, p3) = pts
    out = []
    for i in range(steps + 1):
        t = i / steps
        u = 1 - t
        x = u ** 3 * p0[0] + 3 * u * u * t * p1[0] + 3 * u * t * t * p2[0] + t ** 3 * p3[0]
        y = u ** 3 * p0[1] + 3 * u * u * t * p1[1] + 3 * u * t * t * p2[1] + t ** 3 * p3[1]
        out.append((x, y))
    return out


def catmull_rom_closed(pts, steps=14):
    """闭合 Catmull-Rom 样条 -> 平滑闭合折线（Q 版饱满轮廓）。"""
    n = len(pts)
    if n < 3:
        return list(pts)
    out = []
    for i in range(n):
        p0 = pts[(i - 1) % n]
        p1 = pts[i]
        p2 = pts[(i + 1) % n]
        p3 = pts[(i + 2) % n]
        for k in range(steps):
            t = k / steps
            t2 = t * t
            t3 = t2 * t
            x = 0.5 * ((2 * p1[0]) + (-p0[0] + p2[0]) * t +
                       (2 * p0[0] - 5 * p1[0] + 4 * p2[0] - p3[0]) * t2 +
                       (-p0[0] + 3 * p1[0] - 3 * p2[0] + p3[0]) * t3)
            y = 0.5 * ((2 * p1[1]) + (-p0[1] + p2[1]) * t +
                       (2 * p0[1] - 5 * p1[1] + 4 * p2[1] - p3[1]) * t2 +
                       (-p0[1] + 3 * p1[1] - 3 * p2[1] + p3[1]) * t3)
            out.append((x, y))
    return out


def ellipse_pts(cx, cy, rx, ry, steps=48, squash=1.0):
    """椭圆点列；squash<1 压扁顶部做出 Q 版上圆下宽。"""
    out = []
    for i in range(steps):
        a = 2 * math.pi * i / steps
        x = cx + rx * math.cos(a)
        y = cy + ry * math.sin(a)
        if y < cy:
            y = cy + (y - cy) * squash
        out.append((x, y))
    return out


def scale_pts(pts, cx, cy, k):
    return [(cx + (x - cx) * k, cy + (y - cy) * k) for x, y in pts]


def shift_pts(pts, dx, dy):
    return [(x + dx, y + dy) for x, y in pts]


def rotate_pts(pts, cx, cy, deg):
    a = math.radians(deg)
    c, s = math.cos(a), math.sin(a)
    return [(cx + (x - cx) * c - (y - cy) * s, cy + (x - cx) * s + (y - cy) * c) for x, y in pts]


def _poly(pts):
    return [_pt(p) for p in pts]


# ---------------------------------------------------------------- 填充块

def fill_poly(draw, pts, fill):
    draw.polygon(_poly(pts), fill=fill)


def outline(draw, pts, w=INK_W, color=INK):
    draw.line(_poly(pts) + [_poly(pts)[0]], fill=color, width=w, joint="curve")


def _clamp(rgb):
    return tuple(max(0, min(255, int(c))) for c in rgb)


def lighten(rgb, k):
    return _clamp([c + (255 - c) * k for c in rgb]) if len(rgb) == 3 else rgb


def darken(rgb, k):
    return _clamp([c * (1 - k) for c in rgb]) if len(rgb) == 3 else rgb


def with_alpha(rgb, a):
    return (rgb[0], rgb[1], rgb[2], a)


def draw_shaded_blob(canvas, poly, fill_rgb, shade_rgb, hi_rgb, ink_w=INK_W):
    """圆润粗黑描边 + 底部柔和阴影弧 + 左上高光的有机色块。

    poly 为 1x 逻辑坐标的闭合点列。
    """
    layer = Image.new("RGBA", canvas.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    p2 = _poly(poly)
    d.polygon(p2, fill=with_alpha(fill_rgb, 255))
    canvas.alpha_composite(layer)

    # 阴影 / 高光在裁剪蒙版内绘制
    mask = Image.new("L", canvas.size, 0)
    ImageDraw.Draw(mask).polygon(p2, fill=255)
    inner = Image.new("RGBA", canvas.size, (0, 0, 0, 0))
    di = ImageDraw.Draw(inner)

    xs = [q[0] for q in p2]
    ys = [q[1] for q in p2]
    x0, x1, y0, y1 = min(xs), max(xs), min(ys), max(ys)
    w, h = x1 - x0, y1 - y0

    # 底部阴影弧：大椭圆只露出上半部分
    sh = Image.new("RGBA", canvas.size, (0, 0, 0, 0))
    ImageDraw.Draw(sh).ellipse([x0 - w * 0.2, y1 - h * 0.42, x1 + w * 0.2, y1 + h * 0.5],
                               fill=with_alpha(shade_rgb, 255))
    sh = sh.filter(ImageFilter.GaussianBlur(SS * 6))
    di.bitmap((0, 0), sh.split()[3], fill=with_alpha(shade_rgb, 255))

    # 左上高光：两枚圆润豆形
    hi = Image.new("RGBA", canvas.size, (0, 0, 0, 0))
    dh = ImageDraw.Draw(hi)
    hx, hy = x0 + w * 0.30, y0 + h * 0.22
    dh.ellipse([hx - w * 0.16, hy - h * 0.10, hx + w * 0.16, hy + h * 0.10],
               fill=with_alpha(hi_rgb, 255))
    sx, sy = x0 + w * 0.50, y0 + h * 0.14
    dh.ellipse([sx - w * 0.06, sy - h * 0.04, sx + w * 0.06, sy + h * 0.04],
               fill=with_alpha(hi_rgb, 255))
    hi = hi.filter(ImageFilter.GaussianBlur(SS * 1.5))
    di.bitmap((0, 0), hi.split()[3], fill=with_alpha(hi_rgb, 255))

    inner.putalpha(ImageChops.multiply(inner.getchannel("A"), mask))
    canvas.alpha_composite(inner)

    outline(ImageDraw.Draw(canvas), poly, ink_w)
    return canvas


def clip_draw(img, poly, fn):
    """在 poly 裁剪区域内绘制，fn(draw, layer)。poly 为 1x 坐标。"""
    layer = Image.new("RGBA", img.size, (0, 0, 0, 0))
    fn(ImageDraw.Draw(layer), layer)
    mask = Image.new("L", img.size, 0)
    ImageDraw.Draw(mask).polygon(_poly(poly), fill=255)
    layer.putalpha(ImageChops.multiply(layer.getchannel("A"), mask))
    img.alpha_composite(layer)
    return img


def draw_slot(img, rect, fn):
    """严格槽位裁剪：fn(layer) 在与图集同尺寸的独立透明图层上以绝对坐标绘制，
    随后仅裁剪 rect（1x）区域贴回图集，任何越界像素都被丢弃，杜绝串槽。"""
    x, y, w, h = rect
    layer = Image.new("RGBA", img.size, (0, 0, 0, 0))
    fn(layer)
    box = (x * SS, y * SS, (x + w) * SS, (y + h) * SS)
    img.alpha_composite(layer.crop(box), (x * SS, y * SS))
    return img


def point_in_poly(pt, poly):
    x, y = pt
    inside = False
    n = len(poly)
    j = n - 1
    for i in range(n):
        xi, yi = poly[i]
        xj, yj = poly[j]
        if (yi > y) != (yj > y) and x < (xj - xi) * (y - yi) / ((yj - yi) or 1e-9) + xi:
            inside = not inside
        j = i
    return inside


def soft_glow(canvas, cx, cy, r, rgb, strength=170):
    """柔光光晕（荧光棒用）。"""
    layer = Image.new("RGBA", canvas.size, (0, 0, 0, 0))
    ImageDraw.Draw(layer).ellipse([_s(cx - r), _s(cy - r), _s(cx + r), _s(cy + r)],
                                  fill=with_alpha(rgb, strength))
    layer = layer.filter(ImageFilter.GaussianBlur(_s(r * 0.35)))
    canvas.alpha_composite(layer)


# ---------------------------------------------------------------- 手

def draw_plush_paw(img, rect, fill_rgb, shade_rgb, pad_rgb=None, flip=False):
    """在 rect 内绘制一只圆胖毛绒短手（可选肉垫）。"""
    x, y, w, h = rect
    cx, cy = x + w / 2, y + h / 2
    pts = ellipse_pts(cx, cy, w * 0.42, h * 0.40)
    # 让手掌一侧略平
    pts = [(px, py) for px, py in pts]
    draw_shaded_blob(img, pts, fill_rgb, shade_rgb, lighten(fill_rgb, 0.55), ink_w=10)
    d = ImageDraw.Draw(img)
    # 指缝两条短线
    sgn = -1 if flip else 1
    for k in (-1, 1):
        ax = cx + sgn * w * 0.22
        ay = cy + k * h * 0.13
        bx = cx + sgn * w * 0.34
        by = cy + k * h * 0.20
        d.line([_pt((ax, ay)), _pt((bx, by))], fill=INK, width=5)
    if pad_rgb:
        px = cx - sgn * w * 0.05
        d.ellipse([_s(px - w * 0.17), _s(cy - h * 0.06), _s(px + w * 0.17), _s(cy + h * 0.22)],
                  fill=with_alpha(pad_rgb, 255))
        for k in (-1, 0, 1):
            tx = px + k * w * 0.13
            ty = cy - h * 0.16 + abs(k) * h * 0.03
            d.ellipse([_s(tx - w * 0.055), _s(ty - h * 0.05), _s(tx + w * 0.055), _s(ty + h * 0.05)],
                      fill=with_alpha(pad_rgb, 255))
    return img


# ---------------------------------------------------------------- 脸与特效

def _eye_bean(d, cx, cy, rx, ry):
    d.ellipse([_s(cx - rx), _s(cy - ry), _s(cx + rx), _s(cy + ry)], fill=INK)
    d.ellipse([_s(cx - rx * 0.45), _s(cy - ry * 0.55), _s(cx + rx * 0.05), _s(cy - ry * 0.05)],
              fill=(255, 255, 255, 235))
    d.ellipse([_s(cx + rx * 0.15), _s(cy + ry * 0.25), _s(cx + rx * 0.45), _s(cy + ry * 0.55)],
              fill=(255, 255, 255, 120))


def draw_common_face_and_fx(img, spec):
    """按 spec（含 'rects'、'lightstick_rgb'）绘制眼睛/嘴/腮红/泡泡/青筋/荧光棒。

    img 为 2x 画布；spec['rects'] 为 1x 槽位 dict。
    """
    R = spec["rects"]
    d = ImageDraw.Draw(img)
    lw = 8

    def box(r, pad=2):
        x, y, w, h = r
        return (x + pad, y + pad, x + w - pad, y + h - pad)

    # eyeL / eyeR：高光豆豆眼
    for key in ("eyeL", "eyeR"):
        x, y, w, h = R[key]
        _eye_bean(d, x + w / 2, y + h / 2, w * 0.30, h * 0.34)

    # eyeClosed：温柔弯弯的闭眼 ⌒
    x, y, w, h = R["eyeClosed"]
    pts = cubic_bezier_poly([(x + 6, y + h * 0.55), (x + w * 0.3, y + h * 0.1),
                             (x + w * 0.7, y + h * 0.1), (x + w - 6, y + h * 0.55)])
    d.line(_poly(pts), fill=INK, width=lw, joint="curve")
    for p in (pts[0], pts[-1]):
        d.ellipse([_s(p[0] - 3), _s(p[1] - 3), _s(p[0] + 3), _s(p[1] + 3)], fill=INK)

    # eyeHappy：开心笑眼 ^ ^
    x, y, w, h = R["eyeHappy"]
    pts = cubic_bezier_poly([(x + 6, y + h * 0.75), (x + w * 0.3, y + h * 0.05),
                             (x + w * 0.7, y + h * 0.05), (x + w - 6, y + h * 0.75)])
    d.line(_poly(pts), fill=INK, width=lw, joint="curve")
    for p in (pts[0], pts[-1]):
        d.ellipse([_s(p[0] - 3), _s(p[1] - 3), _s(p[0] + 3), _s(p[1] + 3)], fill=INK)

    # mouthIdle：猫猫嘴 ω
    x, y, w, h = R["mouthIdle"]
    cx, cy = x + w / 2, y + h * 0.35
    left = cubic_bezier_poly([(cx - 22, cy - 6), (cx - 16, cy + 14), (cx - 6, cy + 14), (cx, cy)])
    right = cubic_bezier_poly([(cx, cy), (cx + 6, cy + 14), (cx + 16, cy + 14), (cx + 22, cy - 6)])
    d.line(_poly(left + right), fill=INK, width=lw, joint="curve")

    # mouthHappy：开心张嘴（含舌头）
    x, y, w, h = R["mouthHappy"]
    cx, cy = x + w / 2, y + h * 0.4
    top = cubic_bezier_poly([(cx - 24, cy - 8), (cx - 10, cy + 2), (cx + 10, cy + 2), (cx + 24, cy - 8)])
    bot = cubic_bezier_poly([(cx + 24, cy - 8), (cx + 18, cy + 24), (cx - 18, cy + 24), (cx - 24, cy - 8)])
    poly = top + bot
    d.polygon(_poly(poly), fill=(120, 40, 48, 255))
    d.ellipse([_s(cx - 12), _s(cy + 8), _s(cx + 12), _s(cy + 26)], fill=(255, 140, 160, 255))
    d.line(_poly(poly) + [_poly(poly)[0]], fill=INK, width=lw, joint="curve")
    # 重新勾勒顶部让嘴上缘可见
    d.line(_poly(top), fill=INK, width=lw, joint="curve")

    # mouthAngry：气鼓鼓嘴 (∩ 形 + 鼓起腮)
    x, y, w, h = R["mouthAngry"]
    cx, cy = x + w / 2, y + h * 0.45
    pts = cubic_bezier_poly([(cx - 18, cy + 6), (cx - 10, cy - 12), (cx + 10, cy - 12), (cx + 18, cy + 6)])
    d.line(_poly(pts), fill=INK, width=lw, joint="curve")
    for s in (-1, 1):
        d.ellipse([_s(cx + s * 24 - 6), _s(cy - 2), _s(cx + s * 24 + 6), _s(cy + 10)],
                  fill=(255, 150, 160, 200))

    # blush：柔粉腮红（收紧在槽位内部，不出轮廓）
    x, y, w, h = R["blush"]
    layer = Image.new("RGBA", img.size, (0, 0, 0, 0))
    ImageDraw.Draw(layer).ellipse([_s(x + 8), _s(y + 7), _s(x + w - 8), _s(y + h - 7)],
                                  fill=(255, 150, 170, 215))
    layer = layer.filter(ImageFilter.GaussianBlur(_s(2.2)))
    img.alpha_composite(layer)

    # bubble：睡眠泡泡
    x, y, w, h = R["bubble"]
    cx, cy = x + w / 2, y + h / 2
    d.ellipse([_s(v) for v in box(R["bubble"], 3)], fill=(255, 255, 255, 110), outline=INK, width=5)
    d.arc([_s(cx - 12), _s(cy - 16), _s(cx + 4), _s(cy)], 200, 320, fill=(255, 255, 255, 230), width=4)

    # anger：快打青筋（四角十字闪）
    x, y, w, h = R["anger"]
    cx, cy = x + w / 2, y + h / 2
    pts = []
    for i in range(8):
        a = math.pi * i / 4
        r = (w * 0.46) if i % 2 == 0 else (w * 0.16)
        pts.append((cx + r * math.cos(a), cy + r * math.sin(a)))
    fill_poly(d, pts, (255, 92, 92, 255))
    outline(d, pts, 5, INK)

    # lightstick：五月天应援荧光棒（顶部柔和发光管 + 圆润握柄底座 + 电源按钮）
    x, y, w, h = R["lightstick"]
    cx = x + w / 2
    bottom = y + h - 4
    handle_h = h * 0.44
    handle = catmull_rom_closed([(cx - 17, bottom - handle_h), (cx + 17, bottom - handle_h),
                                 (cx + 19, bottom - 16), (cx, bottom), (cx - 19, bottom - 16)])
    draw_shaded_blob(img, handle, (78, 92, 120), (52, 62, 84), (255, 255, 255), ink_w=7)
    # 电源按钮
    d.ellipse([_s(cx - 7), _s(bottom - handle_h * 0.62), _s(cx + 7), _s(bottom - handle_h * 0.62 + 11)],
              fill=(255, 255, 255, 235), outline=INK, width=3 * SS)
    d.ellipse([_s(cx - 3.5), _s(bottom - handle_h * 0.62 + 3), _s(cx + 3.5), _s(bottom - handle_h * 0.62 + 9)],
              fill=with_alpha(spec["lightstick_rgb"], 255))
    # 握柄底座
    base = catmull_rom_closed([(cx - 20, bottom - 16), (cx + 20, bottom - 16), (cx + 20, bottom - 6), (cx, bottom + 2), (cx - 20, bottom - 6)])
    draw_shaded_blob(img, base, (60, 72, 96), (44, 52, 72), (255, 255, 255), ink_w=6)
    tube_bottom = bottom - handle_h + 6
    tube = catmull_rom_closed([(cx - 14, y + 34), (cx + 14, y + 34), (cx + 14, tube_bottom),
                               (cx, tube_bottom + 8), (cx - 14, tube_bottom), (cx - 14, y + 34)])
    draw_shaded_blob(img, tube, (240, 244, 250), (170, 180, 200), (255, 255, 255), ink_w=7)
    head = catmull_rom_closed(ellipse_pts(cx, y + 26, 17, 24))
    draw_shaded_blob(img, head, spec["lightstick_rgb"], darken(spec["lightstick_rgb"], 0.3),
                     lighten(spec["lightstick_rgb"], 0.6), ink_w=7)

    # lightstickGlow：按角色染色的柔光光晕
    gx, gy, gw, gh = R["lightstickGlow"]
    gcx, gcy = gx + gw / 2, gy + gh / 2
    soft_glow(img, gcx, gcy, gw * 0.34, spec["lightstick_rgb"], 150)
    soft_glow(img, gcx, gcy - gh * 0.30, gw * 0.15, lighten(spec["lightstick_rgb"], 0.5), 200)
    return img
