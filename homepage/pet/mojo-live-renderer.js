/* KuroMojo Live 2.5D Coral-Fleece Plush Canvas Renderer (360x320 logical space)
 * Ports the approved desktop Swift 2.5D MOJO engine (all 12 STAYREAL MOJO FAMILY dolls)
 * to HTML5 Canvas 2D while reusing KuroRenderer's untouched 3D keyboard/mouse/rig constants.
 */
(function (global) {
  'use strict';

  var KR = global.KuroRenderer;
  if (!KR) return;

  var RIG = KR.RIG;
  var KEYCAPS = KR.KEYCAPS;
  var SEAT_ANCHOR = KR.SEAT_ANCHOR;
  var LEFT_PAW_REST = KR.LEFT_PAW_REST;
  var RIGHT_PAW_REST = KR.RIGHT_PAW_REST;
  var MOUSE_BASE = KR.MOUSE_BASE;
  var screenQuadPoint = KR.screenQuadPoint;

  var INK = '#1E1A18';
  var WHITE_OUTLINE_W = 2.6;

  function clamp(v, lo, hi) { return v < lo ? lo : (v > hi ? hi : v); }
  function smoothstep(e0, e1, x) {
    var t = clamp((x - e0) / Math.max(0.0001, e1 - e0), 0, 1);
    return t * t * (3 - 2 * t);
  }
  function hexRgba(hex, a) {
    var r = (hex >> 16) & 255, g = (hex >> 8) & 255, b = hex & 255;
    return 'rgba(' + r + ',' + g + ',' + b + ',' + (a === undefined ? 1 : a) + ')';
  }
  function hexRgb(hex) {
    return [(hex >> 16) & 255, (hex >> 8) & 255, hex & 255];
  }
  function blendHex(h1, h2, t, a) {
    var c1 = hexRgb(h1), c2 = hexRgb(h2), k = clamp(t, 0, 1);
    return 'rgba(' + Math.round(c1[0] + (c2[0] - c1[0]) * k) + ',' +
      Math.round(c1[1] + (c2[1] - c1[1]) * k) + ',' +
      Math.round(c1[2] + (c2[2] - c1[2]) * k) + ',' + (a === undefined ? 1 : a) + ')';
  }
  function projectHead3D(x, y, z, yawRad, pitchRad) {
    var cy = Math.cos(yawRad), sy = Math.sin(yawRad);
    var x1 = x * cy + z * sy;
    var z1 = -x * sy + z * cy;
    var cp = Math.cos(pitchRad), sp = Math.sin(pitchRad);
    var y2 = y * cp + z1 * sp;
    var z2 = -y * sp + z1 * cp;
    var p = 240 / (240 - z2 * 0.42);
    return { x: x1 * p, y: y2 * p, z: z2 };
  }

  // ---- All 12 STAYREAL MOJO FAMILY Palettes & Metadata ----
  var DOLL_PALETTES = {
    'bubu-orange': {
      no: '01', zh: '橙色卜卜', en: 'Orange Bubu',
      top: 0xFF8822, mid: 0xE86209, bottom: 0xBA4203,
      leaf: [0x88DA28, 0x4EA912, 0x2B6F08],
      blush: [0xFF6B78, 0.56], iris: [0x1D8DF2, 0x0857B8],
      stick: 0x1EB8FF, stubbornBrows: false
    },
    'bubu-blue': {
      no: '02', zh: '蓝色倔强卜', en: 'Blue Stubborn Bubu',
      top: 0x3E5ED4, mid: 0x2442B5, bottom: 0x142A82,
      leaf: [0x203160, 0x121E42, 0x0A1129],
      blush: [0x6D86F0, 0.40], iris: [0x26A4FF, 0x0966CC],
      stick: 0x38BDF8, stubbornBrows: true
    },
    'red-apple': {
      no: '03', zh: '幸福刚好红苹果', en: 'Red Apple',
      top: 0xF4363A, mid: 0xD61B20, bottom: 0x9E0D12,
      leaf: [0x5EC848, 0x329426, 0x1B6014],
      blush: [0xFFA0A8, 0.85], iris: [0x24201E, 0x12100F],
      stick: 0xFF5E7E
    },
    'green-apple': {
      no: '04', zh: '野蛮甜青苹果', en: 'Sweet Green Apple',
      top: 0x92E23C, mid: 0x65BE1A, bottom: 0x3D880B,
      leaf: [0x52C242, 0x2B8D22, 0x185A12],
      blush: [0xFF9F5A, 0.80], iris: [0x24201E, 0x12100F],
      stick: 0x4ADE80
    },
    'sweet-peach': {
      no: '05', zh: '桃你喜欢蜜桃桃', en: 'Sweet Peach',
      top: 0xFFD6DA, mid: 0xF9B2BC, bottom: 0xDF8492,
      leaf: [0xA8E24E, 0x76BE24, 0x4B860F],
      blush: [0xE86A74, 0.88], iris: [0x24201E, 0x12100F],
      stick: 0xF472B6
    },
    'shy-strawberry': {
      no: '06', zh: '羞羞答答小草莓', en: 'Shy Strawberry',
      top: 0xEA2448, mid: 0xC61234, bottom: 0x8D0722,
      leaf: [0x5EC846, 0x329424, 0x1C6413],
      blush: [0xFF92A8, 0.86], iris: [0x24201E, 0x12100F],
      stick: 0xFB7185
    },
    'watermelon-bro': {
      no: '07', zh: '紧张西西西瓜哥', en: 'Watermelon Bro',
      top: 0xF74E4E, mid: 0xDE2C30, bottom: 0xB31820,
      leaf: [0x62C24C, 0x3B982A, 0x226816],
      arm: [0x62C24C, 0x3B982A, 0x226816],
      blush: [0xFF8C94, 0.34], iris: [0x24201E, 0x12100F],
      stick: 0x22C55E
    },
    'banana-bro': {
      no: '08', zh: '四处流香香蕉哥', en: 'Banana Bro',
      top: 0xFFE43E, mid: 0xF5C414, bottom: 0xC68C06,
      leaf: [0x885630, 0x60381C, 0x3D210E],
      stem: [0x8A5832, 0x623A1D, 0x3F220F],
      blush: [0xFF8E66, 0.42], iris: [0x24201E, 0x12100F],
      stick: 0xFACC15
    },
    'cherry-twins': {
      no: '09', zh: '红得发紫樱桃姐妹', en: 'Cherry Twins',
      top: 0xD83A96, mid: 0xAC1E74, bottom: 0x761050,
      leaf: [0x62CA46, 0x369824, 0x1E6614],
      blush: [0xFF9AC8, 0.56], iris: [0x24201E, 0x12100F],
      stick: 0xD946EF
    },
    'little-chili': {
      no: '10', zh: '心甜手辣小辣椒', en: 'Little Chili',
      top: 0xF4222C, mid: 0xCC0E1A, bottom: 0x8E050E,
      leaf: [0x40BE52, 0x208C32, 0x105E1E],
      blush: [0xEE8298, 0.90], iris: [0x24201E, 0x12100F],
      stick: 0xEF4444
    },
    'bass-bro': {
      no: '11', zh: '律动人心贝斯弟', en: 'Bass Bro',
      top: 0xE82848, mid: 0xBA1432, bottom: 0x82081E,
      leaf: [0x38343A, 0x242026, 0x141216],
      blush: [0xFF7B94, 0.45], iris: [0x2496F7, 0x0A5EC8],
      stick: 0x3B82F6
    },
    'pure-bunny': {
      no: '12', zh: '纯真兔', en: 'Pure Bunny',
      top: 0xFFFFFF, mid: 0xEFF2F7, bottom: 0xCBD4E2,
      leaf: [0xFFFFFF, 0xEDF1F7, 0xC8D2E1],
      blush: [0xF682A6, 0.85], iris: [0x24201E, 0x12100F],
      stick: 0x0EA5E9
    }
  };

  function getPal(id) {
    var p = DOLL_PALETTES[id] || DOLL_PALETTES['bubu-orange'];
    return {
      id: DOLL_PALETTES[id] ? id : 'bubu-orange',
      top: p.top, mid: p.mid, bottom: p.bottom,
      leaf: p.leaf,
      armTop: p.arm ? p.arm[0] : p.top,
      armMid: p.arm ? p.arm[1] : p.mid,
      armBottom: p.arm ? p.arm[2] : p.bottom,
      stem: p.stem || [0x784628, 0x5A321A, 0x3D1F0E],
      blush: p.blush,
      iris: p.iris,
      stick: p.stick,
      stubbornBrows: !!p.stubbornBrows
    };
  }

  // ---- Cached Seamless 160x160 Coral-Fleece Plush Tile (baked ONCE, zero per-frame allocations) ----
  var fleeceTile = null;
  function getFleeceTile() {
    if (fleeceTile) return fleeceTile;
    var sz = 160;
    var off = document.createElement('canvas');
    off.width = sz;
    off.height = sz;
    var g = off.getContext('2d');
    g.fillStyle = '#808080';
    g.fillRect(0, 0, sz, sz);

    // Deterministic LCG
    var s = 1471203941;
    function rnd() {
      s = (Math.imul(s, 1664525) + 1013904223) >>> 0;
      return s / 4294967296;
    }

    // Layer 1: tight uniform wool-fluff micro-puffs
    for (var i = 0; i < 820; i++) {
      var x = rnd() * sz, y = rnd() * sz, r = 1.4 + rnd() * 1.4;
      var v = rnd() > 0.48 ? Math.round((0.68 + rnd() * 0.16) * 255) : Math.round((0.28 + rnd() * 0.14) * 255);
      g.fillStyle = 'rgba(' + v + ',' + v + ',' + v + ',0.30)';
      for (var ox = -sz; ox <= sz; ox += sz) {
        for (var oy = -sz; oy <= sz; oy += sz) {
          var px = x + ox, py = y + oy;
          if (px + r >= 0 && px - r <= sz && py + r >= 0 && py - r <= sz) {
            g.beginPath();
            g.arc(px, py, r, 0, Math.PI * 2);
            g.fill();
          }
        }
      }
    }

    // Layer 2: crisp micro-fiber woolly tufts
    g.lineCap = 'round';
    for (var j = 0; j < 1900; j++) {
      var x0 = rnd() * sz, y0 = rnd() * sz;
      var len = 1.5 + rnd() * 1.6, ang = rnd() * Math.PI * 2;
      var dx = Math.cos(ang) * len, dy = Math.sin(ang) * len;
      var bright = rnd() > 0.45;
      var v2 = bright ? Math.round((0.86 + rnd() * 0.14) * 255) : Math.round((0.14 + rnd() * 0.16) * 255);
      g.strokeStyle = 'rgba(' + v2 + ',' + v2 + ',' + v2 + ',' + (bright ? 0.40 : 0.30) + ')';
      g.lineWidth = 0.85 + rnd() * 0.55;
      for (var ox2 = -sz; ox2 <= sz; ox2 += sz) {
        for (var oy2 = -sz; oy2 <= sz; oy2 += sz) {
          var sx = x0 + ox2, sy = y0 + oy2;
          if (Math.max(sx, sx + dx) >= -3 && Math.min(sx, sx + dx) <= sz + 3 &&
              Math.max(sy, sy + dy) >= -3 && Math.min(sy, sy + dy) <= sz + 3) {
            g.beginPath();
            g.moveTo(sx, sy);
            g.lineTo(sx + dx, sy + dy);
            g.stroke();
          }
        }
      }
    }
    fleeceTile = off;
    return fleeceTile;
  }

  function drawPlushGrain(ctx, bb, offX, offY, scaleX, scaleY, alpha, mode) {
    var tile = getFleeceTile();
    ctx.save();
    var cx = bb.x + bb.w * 0.5 + (offX || 0);
    var cy = bb.y + bb.h * 0.5 + (offY || 0);
    var sx = Math.max(0.55, scaleX || 1);
    var sy = Math.max(0.55, scaleY || 1);
    ctx.translate(cx, cy);
    if (Math.abs(sx - 1) > 0.001 || Math.abs(sy - 1) > 0.001) ctx.scale(sx, sy);
    var tileSz = 48;
    var spanX = (bb.w / sx) * 0.65 + Math.abs(offX || 0) + tileSz;
    var spanY = (bb.h / sy) * 0.65 + Math.abs(offY || 0) + tileSz;
    var x0 = Math.floor(-spanX / tileSz) * tileSz;
    var y0 = Math.floor(-spanY / tileSz) * tileSz;
    ctx.globalCompositeOperation = mode || 'soft-light';
    ctx.globalAlpha = alpha === undefined ? 0.72 : alpha;
    for (var y = y0; y < spanY; y += tileSz) {
      for (var x = x0; x < spanX; x += tileSz) {
        ctx.drawImage(tile, x, y, tileSz, tileSz);
      }
    }
    ctx.restore();
  }

  // ---- Path Helpers ----
  function roundedRectPath(ctx, x, y, w, h, r) {
    var rr = Math.min(r, w * 0.5, h * 0.5);
    ctx.beginPath();
    ctx.moveTo(x + rr, y);
    ctx.lineTo(x + w - rr, y);
    ctx.quadraticCurveTo(x + w, y, x + w, y + rr);
    ctx.lineTo(x + w, y + h - rr);
    ctx.quadraticCurveTo(x + w, y + h, x + w - rr, y + h);
    ctx.lineTo(x + rr, y + h);
    ctx.quadraticCurveTo(x, y + h, x, y + h - rr);
    ctx.lineTo(x, y + rr);
    ctx.quadraticCurveTo(x, y, x + rr, y);
    ctx.closePath();
  }

  function roundedQuadPath(ctx, tl, tr, br, bl, r) {
    var pts = [tl, tr, br, bl];
    ctx.beginPath();
    for (var i = 0; i < 4; i++) {
      var prev = pts[(i + 3) % 4], curr = pts[i], next = pts[(i + 1) % 4];
      var d1 = Math.hypot(curr.x - prev.x, curr.y - prev.y) || 1;
      var d2 = Math.hypot(next.x - curr.x, next.y - curr.y) || 1;
      var rr = Math.min(r, d1 * 0.4, d2 * 0.4);
      var p1 = { x: curr.x + ((prev.x - curr.x) / d1) * rr, y: curr.y + ((prev.y - curr.y) / d1) * rr };
      var p2 = { x: curr.x + ((next.x - curr.x) / d2) * rr, y: curr.y + ((next.y - curr.y) / d2) * rr };
      if (i === 0) ctx.moveTo(p1.x, p1.y);
      else ctx.lineTo(p1.x, p1.y);
      ctx.quadraticCurveTo(curr.x, curr.y, p2.x, p2.y);
    }
    ctx.closePath();
  }

  function traceSmoothClosed(ctx, pts) {
    var n = pts.length;
    ctx.beginPath();
    ctx.moveTo((pts[n - 1].x + pts[0].x) * 0.5, (pts[n - 1].y + pts[0].y) * 0.5);
    for (var i = 0; i < n; i++) {
      var next = pts[(i + 1) % n];
      ctx.quadraticCurveTo(pts[i].x, pts[i].y, (pts[i].x + next.x) * 0.5, (pts[i].y + next.y) * 0.5);
    }
    ctx.closePath();
  }

  function traceBallPath(ctx, topY, botY, w, lieS) {
    var h = botY - topY;
    var cy = topY + h * (0.50 + lieS * 0.04);
    var hUp = cy - topY, hLo = botY - cy;
    var wUp = w * (0.99 - lieS * 0.03), wLo = w;
    var n = 64, pts = [];
    for (var i = 0; i < n; i++) {
      var th = (i / n) * Math.PI * 2;
      var s = Math.sin(th), c = Math.cos(th);
      var rx = c >= 0 ? wUp : wLo, ry = c >= 0 ? hUp : hLo;
      var fuzz = 0.50 + 0.30 * Math.sin(i * 2.7 + 0.4) + 0.20 * Math.cos(i * 5.3);
      var bump = (i % 2 === 0) ? (0.16 + fuzz * 0.14) : -(0.05 + fuzz * 0.04);
      pts.push({ x: s * (rx + bump), y: cy - c * (ry + bump) });
    }
    traceSmoothClosed(ctx, pts);
  }

  function traceApplePath(ctx, topY, botY, w, lieS, dimple) {
    var h = botY - topY;
    var cy = topY + h * (0.50 + lieS * 0.04);
    var hUp = cy - topY, hLo = botY - cy;
    var wUp = w * (1.02 - lieS * 0.02), wLo = w * 0.96;
    var n = 64, pts = [];
    for (var i = 0; i < n; i++) {
      var th = (i / n) * Math.PI * 2;
      var s = Math.sin(th), c = Math.cos(th);
      var rx = c >= 0 ? wUp : wLo, ry = c >= 0 ? hUp : hLo;
      var dip = c > 0.35 ? Math.pow((c - 0.35) / 0.65, 2.2) * dimple * (1 - lieS * 0.5) : 0;
      var botDip = c < -0.75 ? Math.pow((-c - 0.75) / 0.25, 2.0) * 1.4 : 0;
      var fuzz = 0.50 + 0.30 * Math.sin(i * 2.7 + 0.4) + 0.20 * Math.cos(i * 5.3);
      var bump = (i % 2 === 0) ? (0.16 + fuzz * 0.14) : -(0.05 + fuzz * 0.04);
      pts.push({ x: s * (rx + bump), y: cy - c * (ry + bump) + dip - botDip });
    }
    traceSmoothClosed(ctx, pts);
  }

  function traceStrawberryPath(ctx, topY, botY, w, lieS) {
    var h = botY - topY;
    var cy = topY + h * (0.44 + lieS * 0.06);
    var hUp = cy - topY, hLo = botY - cy;
    var n = 64, pts = [];
    for (var i = 0; i < n; i++) {
      var th = (i / n) * Math.PI * 2;
      var s = Math.sin(th), c = Math.cos(th);
      var taper = c >= 0 ? (1.03 - 0.06 * c * c) : (1.03 - 0.24 * Math.pow(-c, 1.35) * (1 - lieS * 0.45));
      var rx = w * taper, ry = c >= 0 ? hUp : hLo;
      var fuzz = 0.50 + 0.30 * Math.sin(i * 2.7 + 0.4) + 0.20 * Math.cos(i * 5.3);
      var bump = (i % 2 === 0) ? (0.16 + fuzz * 0.14) : -(0.05 + fuzz * 0.04);
      pts.push({ x: s * (rx + bump), y: cy - c * (ry + bump) });
    }
    traceSmoothClosed(ctx, pts);
  }

  function traceWatermelonPath(ctx, topY, botY, w, lieS) {
    var h = botY - topY;
    var topMidY = topY + h * (0.08 + lieS * 0.06);
    var cornerY = topMidY + h * 0.14;
    ctx.beginPath();
    ctx.moveTo(-w * 0.88, topMidY + 3);
    ctx.quadraticCurveTo(0, topMidY - 7, w * 0.88, topMidY + 3);
    ctx.bezierCurveTo(w * 0.99, topMidY + 4, w * 1.02, cornerY - 2, w, cornerY + 6);
    ctx.bezierCurveTo(w * 0.96, botY - h * 0.20, w * 0.56, botY, 0, botY);
    ctx.bezierCurveTo(-w * 0.56, botY, -w * 0.96, botY - h * 0.20, -w, cornerY + 6);
    ctx.bezierCurveTo(-w * 1.02, cornerY - 2, -w * 0.99, topMidY + 4, -w * 0.88, topMidY + 3);
    ctx.closePath();
  }

  function traceBananaPath(ctx, topY, botY, w, lieS) {
    var h = botY - topY;
    var dipY = topY + h * (0.36 + lieS * 0.08);
    var lx = -w * 1.00, ly = topY + h * (0.20 + lieS * 0.14);
    var rx = w * 0.72, ry = topY + h * (0.04 + lieS * 0.12);
    ctx.beginPath();
    ctx.moveTo(lx + 3, ly - 4);
    ctx.bezierCurveTo(-w * 0.42, dipY + 5, w * 0.34, dipY + 4, rx - 11, ry + 1);
    ctx.quadraticCurveTo(rx + 4, ry - 3, rx + 11, ry + 8);
    ctx.bezierCurveTo(w * 0.96, topY + h * 0.62, w * 0.62, botY + 1, 4, botY);
    ctx.bezierCurveTo(-w * 0.56, botY - 1, -w * 0.96, topY + h * 0.66, lx - 1.5, ly + 8.5);
    ctx.quadraticCurveTo(lx - 5, ly + 1, lx + 3, ly - 4);
    ctx.closePath();
  }

  function traceChiliPath(ctx, topY, botY, w, lieS) {
    var h = botY - topY;
    var cy = topY + h * (0.44 + lieS * 0.06);
    var hUp = cy - topY, hLo = botY - cy;
    var n = 64, pts = [];
    for (var i = 0; i < n; i++) {
      var th = (i / n) * Math.PI * 2;
      var s = Math.sin(th), c = Math.cos(th);
      var taper = c >= 0 ? (0.98 - 0.04 * c) : (0.98 - 0.26 * Math.pow(-c, 1.25) * (1 - lieS * 0.45));
      var curveX = c < 0 ? Math.pow(-c, 1.6) * 4.5 * (1 - lieS * 0.7) : 0;
      var rx = w * taper, ry = c >= 0 ? hUp : hLo;
      var fuzz = 0.50 + 0.30 * Math.sin(i * 2.7 + 0.4) + 0.20 * Math.cos(i * 5.3);
      var bump = (i % 2 === 0) ? (0.16 + fuzz * 0.14) : -(0.05 + fuzz * 0.04);
      pts.push({ x: s * (rx + bump) + curveX, y: cy - c * (ry + bump) });
    }
    traceSmoothClosed(ctx, pts);
  }

  function traceBassBodyPath(ctx, topY, botY, w, lieS) {
    var h = botY - topY;
    var neckY = topY + h * (0.20 + lieS * 0.06);
    var waistY = topY + h * 0.48;
    var boutY = topY + h * 0.74;
    ctx.beginPath();
    ctx.moveTo(-11, neckY);
    ctx.lineTo(11, neckY);
    ctx.bezierCurveTo(18, neckY, w * 0.48, topY + h * 0.04, w * 0.78, topY + h * 0.10);
    ctx.bezierCurveTo(w * 1.00, topY + h * 0.16, w * 0.86, topY + h * 0.36, w * 0.76, waistY);
    ctx.bezierCurveTo(w * 0.74, waistY + h * 0.10, w * 1.04, waistY + h * 0.14, w * 1.02, boutY);
    ctx.bezierCurveTo(w * 1.00, botY - h * 0.04, w * 0.50, botY, 0, botY);
    ctx.bezierCurveTo(-w * 0.50, botY, -w * 1.00, botY - h * 0.04, -w * 1.02, boutY);
    ctx.bezierCurveTo(-w * 1.04, waistY + h * 0.14, -w * 0.72, waistY + h * 0.10, -w * 0.74, waistY);
    ctx.bezierCurveTo(-w * 0.86, topY + h * 0.32, -w * 1.02, topY + h * 0.10, -w * 0.80, topY + h * 0.02);
    ctx.bezierCurveTo(-w * 0.52, topY - h * 0.03, -18, neckY, -11, neckY);
    ctx.closePath();
  }

  function traceLeaf3Wave(ctx, len, hw, variant) {
    var bend = (variant === 0) ? -0.15 : (variant === 2 ? 0.13 : 0.02);
    var rW1 = (variant === 0) ? 0.84 : (variant === 2 ? 1.02 : 0.90);
    var rW2 = (variant === 0) ? 1.02 : (variant === 2 ? 1.15 : 1.10);
    var rW3 = (variant === 0) ? 0.86 : (variant === 2 ? 0.96 : 0.88);
    var lW1 = (variant === 0) ? 0.96 : (variant === 2 ? 0.88 : 0.94);
    var lW2 = (variant === 0) ? 1.16 : (variant === 2 ? 1.06 : 1.12);
    var lW3 = (variant === 0) ? 0.94 : (variant === 2 ? 0.88 : 0.90);
    var rYS = (variant === 0) ? 0.02 : (variant === 2 ? -0.02 : -0.01);
    var lYS = (variant === 0) ? -0.02 : (variant === 2 ? 0.025 : 0.03);
    var topShift = (variant === 0) ? -hw * 0.14 : (variant === 2 ? hw * 0.12 : 0);
    function pt(nx, ny) {
      return { x: nx * hw + bend * Math.sin(ny * Math.PI * 0.85) * hw, y: -ny * len };
    }
    var p1, p2, p3;
    ctx.beginPath();
    ctx.moveTo(-hw * 0.19, 1.8);
    ctx.quadraticCurveTo(0, 3.2, hw * 0.19, 1.8);
    p1 = pt(0.28, 0.11); p2 = pt(rW1, 0.18 + rYS); p3 = pt(rW1, 0.31 + rYS);
    ctx.bezierCurveTo(p1.x, p1.y, p2.x, p2.y, p3.x, p3.y);
    p1 = pt(rW1, 0.40 + rYS); p2 = pt(rW1 * 0.77, 0.39 + rYS); p3 = pt(rW1 * 0.77, 0.44 + rYS);
    ctx.bezierCurveTo(p1.x, p1.y, p2.x, p2.y, p3.x, p3.y);
    p1 = pt(rW1 * 0.77, 0.49 + rYS); p2 = pt(rW2, 0.48 + rYS); p3 = pt(rW2, 0.59 + rYS);
    ctx.bezierCurveTo(p1.x, p1.y, p2.x, p2.y, p3.x, p3.y);
    p1 = pt(rW2, 0.67 + rYS); p2 = pt(rW2 * 0.75, 0.67 + rYS); p3 = pt(rW2 * 0.75, 0.72 + rYS);
    ctx.bezierCurveTo(p1.x, p1.y, p2.x, p2.y, p3.x, p3.y);
    var apexX = topShift + bend * hw * 0.45;
    p1 = pt(rW2 * 0.75, 0.77 + rYS); p2 = pt(rW3 * 0.90, 0.77); p3 = pt(rW3 * 0.88, 0.83);
    ctx.bezierCurveTo(p1.x, p1.y, p2.x, p2.y, p3.x, p3.y);
    p1 = pt(rW3 * 0.88, 0.935);
    ctx.bezierCurveTo(p1.x, p1.y, apexX + hw * rW3 * 0.46, -len, apexX, -len);
    p2 = pt(-lW3 * 0.88, 0.935 + lYS * 0.3); p3 = pt(-lW3 * 0.88, 0.83 + lYS * 0.4);
    ctx.bezierCurveTo(apexX - hw * lW3 * 0.46, -len, p2.x, p2.y, p3.x, p3.y);
    p1 = pt(-lW3 * 0.90, 0.77 + lYS * 0.5); p2 = pt(-lW2 * 0.74, 0.76 + lYS); p3 = pt(-lW2 * 0.74, 0.71 + lYS);
    ctx.bezierCurveTo(p1.x, p1.y, p2.x, p2.y, p3.x, p3.y);
    p1 = pt(-lW2 * 0.74, 0.66 + lYS); p2 = pt(-lW2, 0.66 + lYS); p3 = pt(-lW2, 0.57 + lYS);
    ctx.bezierCurveTo(p1.x, p1.y, p2.x, p2.y, p3.x, p3.y);
    p1 = pt(-lW2, 0.47 + lYS); p2 = pt(-lW1 * 0.76, 0.47 + lYS); p3 = pt(-lW1 * 0.76, 0.42 + lYS);
    ctx.bezierCurveTo(p1.x, p1.y, p2.x, p2.y, p3.x, p3.y);
    p1 = pt(-lW1 * 0.76, 0.37 + lYS); p2 = pt(-lW1, 0.37 + lYS); p3 = pt(-lW1, 0.29 + lYS);
    ctx.bezierCurveTo(p1.x, p1.y, p2.x, p2.y, p3.x, p3.y);
    p1 = pt(-lW1, 0.17 + lYS); p2 = pt(-0.28, 0.11);
    ctx.bezierCurveTo(p1.x, p1.y, p2.x, p2.y, -hw * 0.19, 1.8);
    ctx.closePath();
  }

  function traceOvalLeaf(ctx, len, hw) {
    ctx.beginPath();
    ctx.moveTo(0, 2);
    ctx.bezierCurveTo(hw * 0.72, -len * 0.08, hw * 1.08, -len * 0.28, hw, -len * 0.52);
    ctx.bezierCurveTo(hw * 0.96, -len * 0.80, hw * 0.45, -len, 0, -len);
    ctx.bezierCurveTo(-hw * 0.45, -len, -hw * 0.96, -len * 0.80, -hw, -len * 0.52);
    ctx.bezierCurveTo(-hw * 1.08, -len * 0.28, -hw * 0.72, -len * 0.08, 0, 2);
    ctx.closePath();
  }

  // ---- 3D Cotton-Stuffed Velvet Plush Shader ----
  function fillVelvet(ctx, traceFn, bb, palColors, surfX, surfY, surfSX, surfSY, shadow) {
    if (bb.w < 1 || bb.h < 1) return;
    if (shadow) {
      ctx.save();
      ctx.shadowColor = 'rgba(0,0,0,0.20)';
      ctx.shadowBlur = 5.5;
      ctx.shadowOffsetY = 2.6;
      traceFn();
      ctx.fillStyle = hexRgba(palColors.mid);
      ctx.fill();
      ctx.restore();
    }
    ctx.save();
    traceFn();
    ctx.clip();

    var cx = bb.x + bb.w * 0.5, cy = bb.y + bb.h * 0.5;
    var aspectY = bb.h / Math.max(1, bb.w);
    var puffX = cx - bb.w * 0.08 + (surfX || 0) * 0.28;
    var puffY = cy - bb.h * 0.14 + (surfY || 0) * 0.25;

    ctx.fillStyle = hexRgba(palColors.bottom);
    ctx.fillRect(bb.x - 2, bb.y - 2, bb.w + 4, bb.h + 4);

    // 3D spherical cotton dome
    ctx.save();
    ctx.translate(cx, cy);
    ctx.scale(1, aspectY);
    ctx.translate(-cx, -cy);
    var mPuffY = cy + (puffY - cy) / Math.max(0.35, aspectY);
    var g1 = ctx.createRadialGradient(puffX, mPuffY, 0, cx, cy, bb.w * 0.58);
    g1.addColorStop(0.0, hexRgba(palColors.top));
    g1.addColorStop(0.26, hexRgba(palColors.top));
    g1.addColorStop(0.68, hexRgba(palColors.mid));
    g1.addColorStop(1.0, hexRgba(palColors.bottom));
    ctx.fillStyle = g1;
    ctx.fillRect(bb.x - bb.w, bb.y - bb.h, bb.w * 3, bb.h * 3);
    ctx.restore();

    // Matte cotton puff lift
    ctx.save();
    ctx.translate(puffX, puffY);
    ctx.scale(1, 0.86);
    var g2 = ctx.createRadialGradient(0, 0, 0, 0, 0, bb.w * 0.44);
    g2.addColorStop(0, 'rgba(255,255,255,0.16)');
    g2.addColorStop(0.52, 'rgba(255,255,255,0.06)');
    g2.addColorStop(1, 'rgba(255,255,255,0)');
    ctx.fillStyle = g2;
    ctx.beginPath();
    ctx.arc(0, 0, bb.w * 0.46, 0, Math.PI * 2);
    ctx.fill();
    ctx.restore();

    // Soft bottom AO + velvet rim bounce
    ctx.save();
    ctx.translate(cx, cy);
    ctx.scale(1, aspectY);
    ctx.translate(-cx, -cy);
    var g3 = ctx.createRadialGradient(cx, cy - bb.w * 0.14, 0, cx, cy, bb.w * 0.56);
    g3.addColorStop(0.58, hexRgba(palColors.bottom, 0));
    g3.addColorStop(0.86, hexRgba(palColors.bottom, 0.34));
    g3.addColorStop(1.0, hexRgba(palColors.bottom, 0.46));
    ctx.fillStyle = g3;
    ctx.fillRect(bb.x - bb.w, bb.y - bb.h, bb.w * 3, bb.h * 3);

    var g4 = ctx.createRadialGradient(cx, cy, 0, cx, cy, bb.w * 0.54);
    g4.addColorStop(0.72, 'rgba(255,255,255,0)');
    g4.addColorStop(0.91, 'rgba(255,255,255,0.16)');
    g4.addColorStop(1.0, 'rgba(255,255,255,0.03)');
    ctx.fillStyle = g4;
    ctx.fillRect(bb.x - bb.w, bb.y - bb.h, bb.w * 3, bb.h * 3);
    ctx.restore();

    // 3D-locked wool fleece nap
    drawPlushGrain(ctx, bb, surfX || 0, surfY || 0, surfSX || 1, surfSY || 1, 0.78, 'soft-light');
    ctx.restore();

    // Soft feathered rim
    ctx.save();
    traceFn();
    ctx.strokeStyle = hexRgba(palColors.edge || palColors.mid, 0.38);
    ctx.lineWidth = 1.4;
    ctx.lineJoin = 'round';
    ctx.stroke();
    ctx.restore();
  }

  function drawPlushStem(ctx, traceFn, bb, stemCols) {
    ctx.save();
    traceFn();
    ctx.clip();
    var g = ctx.createLinearGradient(bb.x, bb.y, bb.x + bb.w, bb.y + bb.h);
    g.addColorStop(0, hexRgba(stemCols[0]));
    g.addColorStop(0.55, hexRgba(stemCols[1]));
    g.addColorStop(1, hexRgba(stemCols[2]));
    ctx.fillStyle = g;
    ctx.fillRect(bb.x - 2, bb.y - 2, bb.w + 4, bb.h + 4);
    drawPlushGrain(ctx, bb, 0, 0, 0.85, 0.85, 0.85, 'soft-light');
    ctx.restore();
    ctx.save();
    traceFn();
    ctx.strokeStyle = hexRgba(stemCols[2], 0.45);
    ctx.lineWidth = 1.1;
    ctx.stroke();
    ctx.restore();
  }

  function drawThickLeaf(ctx, traceFn, len, hw, leafCols, drawCrease, dropShadow, variant) {
    var bb = { x: -hw * 1.4, y: -len - 3, w: hw * 2.8, h: len + 8 };
    if (dropShadow) {
      ctx.save();
      ctx.shadowColor = hexRgba(leafCols[2], 0.46);
      ctx.shadowBlur = 4;
      ctx.shadowOffsetX = -1.6;
      ctx.shadowOffsetY = 2.0;
      traceFn();
      ctx.fillStyle = hexRgba(leafCols[2]);
      ctx.fill();
      ctx.restore();
    }
    ctx.save();
    traceFn();
    ctx.clip();
    // 3D sidewall base
    ctx.fillStyle = hexRgba(leafCols[2]);
    ctx.fillRect(bb.x, bb.y, bb.w, bb.h);
    // Raised inner cushion core
    ctx.save();
    ctx.translate(-1.7, -1.9);
    ctx.scale(0.85, 0.90);
    ctx.shadowColor = hexRgba(leafCols[1], 0.92);
    ctx.shadowBlur = 4.5;
    traceFn();
    ctx.fillStyle = hexRgba(leafCols[1]);
    ctx.fill();
    ctx.restore();
    // Sunlit cotton cushion dome
    ctx.save();
    ctx.translate(-hw * 0.24, -len * 0.60);
    ctx.scale(1, (len * 0.46) / Math.max(1, hw));
    var g = ctx.createRadialGradient(0, 0, 0, 0, 0, hw * 1.08);
    g.addColorStop(0.0, hexRgba(leafCols[0]));
    g.addColorStop(0.36, hexRgba(leafCols[0]));
    g.addColorStop(0.72, hexRgba(leafCols[1]));
    g.addColorStop(1.0, hexRgba(leafCols[2], 0));
    ctx.fillStyle = g;
    ctx.beginPath();
    ctx.arc(0, 0, hw * 1.12, 0, Math.PI * 2);
    ctx.fill();
    ctx.restore();

    if (drawCrease) {
      var bendOff = (variant === 0 ? -0.06 : (variant === 2 ? 0.08 : 0.05)) * hw;
      ctx.save();
      ctx.strokeStyle = hexRgba(leafCols[2], 0.72);
      ctx.lineWidth = 3.2;
      ctx.lineCap = 'round';
      ctx.shadowColor = hexRgba(leafCols[2], 0.85);
      ctx.shadowBlur = 3.5;
      ctx.beginPath();
      ctx.moveTo(hw * 0.04, -len * 0.08);
      ctx.quadraticCurveTo(hw * 0.14 + bendOff, -len * 0.44, hw * 0.08 + bendOff, -len * 0.76);
      ctx.stroke();
      ctx.shadowBlur = 0;
      ctx.lineWidth = 1.3;
      ctx.stroke();
      ctx.restore();
    }
    // Inner wrap thickness
    ctx.save();
    traceFn();
    ctx.strokeStyle = hexRgba(leafCols[2], 0.40);
    ctx.lineWidth = 2.6;
    ctx.lineJoin = 'round';
    ctx.stroke();
    ctx.restore();
    // 3D fleece nap
    drawPlushGrain(ctx, bb, 0, 0, 0.85, 0.85, 0.94, 'soft-light');
    drawPlushGrain(ctx, bb, 5, -4, 0.82, 0.82, 0.24, 'overlay');
    ctx.restore();

    ctx.save();
    traceFn();
    ctx.strokeStyle = hexRgba(leafCols[2], 0.42);
    ctx.lineWidth = 1.4;
    ctx.stroke();
    ctx.restore();
  }

  // ---- 3D Mechanical Keyboard, Mouse & Gamepad ----
  var KB_THEMES = {
    maydayBlueSea: {
      mouseBody: '#F0F6FC', mouseBorder: '#162544', wheel: '#1EB8FF',
      base: '#0E1C36', deck: '#16294D', key: '#F4F8FD',
      keyBorder: 'rgba(130,175,220,0.62)', accent: '#38BDF8', darkText: true,
      glow: [30, 184, 255]
    },
    classicMilk: {
      mouseBody: '#F4F2EC', mouseBorder: '#242429', wheel: '#FF7B24',
      base: '#1A1A1F', deck: '#242429', key: '#F7F6F0',
      keyBorder: 'rgba(199,196,189,0.75)', accent: '#FFD22E', darkText: true,
      glow: [255, 136, 34]
    }
  };

  function hsvRgbCss(h, s, v, a) {
    var hh = ((h % 1) + 1) % 1;
    var i = Math.floor(hh * 6), f = hh * 6 - i;
    var p = v * (1 - s), q = v * (1 - f * s), t = v * (1 - (1 - f) * s);
    var r = v, g = t, b = p;
    if (i % 6 === 1) { r = q; g = v; b = p; }
    else if (i % 6 === 2) { r = p; g = v; b = t; }
    else if (i % 6 === 3) { r = p; g = q; b = v; }
    else if (i % 6 === 4) { r = t; g = p; b = v; }
    else if (i % 6 === 5) { r = v; g = p; b = q; }
    return 'rgba(' + Math.round(r * 255) + ',' + Math.round(g * 255) + ',' + Math.round(b * 255) + ',' + a + ')';
  }

  function drawMouse(ctx, state, th) {
    var cx = MOUSE_BASE.x + (state.mouseOffsetX || 0);
    var cy = MOUSE_BASE.y + (state.mouseOffsetY || 0) + (state.mousePress || 0) * 1.6;
    ctx.save();
    ctx.translate(cx, cy);
    ctx.rotate(0.22);
    ctx.fillStyle = 'rgba(0,0,0,0.20)';
    ctx.beginPath(); ctx.ellipse(0, 6.0, 13.5, 15.5, 0, 0, Math.PI * 2); ctx.fill();
    ctx.fillStyle = th.mouseBody;
    ctx.beginPath(); ctx.ellipse(0, 0, 13.5, 16.5, 0, 0, Math.PI * 2); ctx.fill();
    ctx.strokeStyle = 'rgba(36,36,41,0.32)';
    ctx.lineWidth = 1.05;
    ctx.beginPath(); ctx.moveTo(0, 16); ctx.lineTo(0, 1.5); ctx.stroke();
    ctx.fillStyle = th.wheel;
    roundedRectPath(ctx, -1.9, 2.5, 3.8, 8.5, 1.9); ctx.fill();
    ctx.strokeStyle = th.mouseBorder;
    ctx.lineWidth = 1.7;
    ctx.beginPath(); ctx.ellipse(0, 0, 13.5, 16.5, 0, 0, Math.PI * 2); ctx.stroke();
    ctx.restore();
  }

  function drawKeyboard(ctx, state, th, glowRgb) {
    var tl = screenQuadPoint(-0.012, -0.04), tr = screenQuadPoint(1.012, -0.04);
    var bl = screenQuadPoint(-0.016, 1.04), br = screenQuadPoint(1.016, 1.04);
    var depth = 4.5;
    ctx.save();
    roundedQuadPath(ctx,
      { x: tl.x, y: tl.y + depth + 2 }, { x: tr.x, y: tr.y + depth + 2 },
      { x: br.x, y: br.y + depth + 3 }, { x: bl.x, y: bl.y + depth + 3 }, 6);
    ctx.fillStyle = 'rgba(0,0,0,0.20)'; ctx.fill();
    roundedQuadPath(ctx,
      { x: tl.x, y: tl.y + depth }, { x: tr.x, y: tr.y + depth },
      { x: br.x, y: br.y + depth }, { x: bl.x, y: bl.y + depth }, 5.5);
    ctx.fillStyle = th.base; ctx.fill();
    roundedQuadPath(ctx, tl, tr, br, bl, 5.0);
    ctx.fillStyle = th.deck; ctx.fill();

    var padU = 0.0028, padV = 0.014;
    var gRgb = glowRgb || th.glow;
    for (var i = 0; i < KEYCAPS.length; i++) {
      var cap = KEYCAPS[i];
      var glow = (state.keyGlow && state.keyGlow[cap.id]) || 0;
      var su0 = (1.0 - (cap.xUnits + cap.widthUnits)) + padU;
      var su1 = (1.0 - cap.xUnits) - padU;
      var sv0 = (1.0 - (cap.row + 1) / 5.0) + padV;
      var sv1 = (1.0 - cap.row / 5.0) - padV;
      var dy = glow * 1.9;
      var kTL = screenQuadPoint(su0, sv0); kTL.y += dy;
      var kTR = screenQuadPoint(su1, sv0); kTR.y += dy;
      var kBR = screenQuadPoint(su1, sv1); kBR.y += dy;
      var kBL = screenQuadPoint(su0, sv1); kBL.y += dy;

      roundedQuadPath(ctx, kTL, kTR, kBR, kBL, 1.5);
      ctx.fillStyle = cap.isAccent ? th.accent : th.key;
      ctx.fill();
      if (state.marqueeEnabled !== false) {
        var phase = ((state.marqueePhase || 0) % 1 + 1) % 1;
        var ku = (su0 + su1) * 0.5;
        var dist = Math.abs(ku - phase);
        if (dist > 0.5) dist = 1.0 - dist;
        if (dist < 0.24) {
          var w = Math.cos((dist / 0.24) * Math.PI * 0.5);
          ctx.fillStyle = hsvRgbCss(phase + ku * 0.18, 0.72, 1.0, (w * w * 0.22).toFixed(3));
          ctx.fill();
        }
      }
      if (glow > 0.03) {
        ctx.fillStyle = 'rgba(' + gRgb[0] + ',' + gRgb[1] + ',' + gRgb[2] + ',' + (glow * 0.62).toFixed(3) + ')';
        ctx.fill();
      }
      ctx.strokeStyle = th.keyBorder;
      ctx.lineWidth = 0.65;
      ctx.stroke();

      var cx = (kTL.x + kTR.x + kBR.x + kBL.x) * 0.25;
      var cy = (kTL.y + kTR.y + kBR.y + kBL.y) * 0.25;
      if (cap.isSpace) {
        var sp = screenQuadPoint(su0 + (su1 - su0) * 0.82, (sv0 + sv1) * 0.5);
        cx = sp.x; cy = sp.y + dy;
      }
      ctx.save();
      ctx.translate(cx, cy);
      ctx.rotate(Math.PI);
      ctx.font = '600 ' + (cap.legend.length <= 1 ? 5.1 : 4.1) + 'px -apple-system, sans-serif';
      ctx.textAlign = 'center';
      ctx.textBaseline = 'middle';
      ctx.fillStyle = (cap.isAccent || th.darkText) ? 'rgba(28,25,23,0.78)' : 'rgba(224,230,235,0.82)';
      ctx.fillText(cap.legend, 0, 0);
      ctx.restore();
    }
    ctx.restore();
  }

  function drawGamepad(ctx, seatX, state, accentHex) {
    var pad = state.gamepad;
    if (!pad || !pad.layout) return;
    var t = state.time;
    var cy = 246 + Math.sin(t * 2.4) * 1.5;
    var ang = (pad.x || 0) * 0.08 + Math.sin(t * 1.8) * 0.02;
    ctx.save();
    ctx.translate(seatX, cy);
    ctx.rotate(ang);
    // White sticker rim
    ctx.save();
    ctx.strokeStyle = '#FFFFFF';
    ctx.lineWidth = 5.5;
    ctx.lineJoin = 'round';
    tracePadShell(ctx);
    ctx.stroke();
    ctx.restore();
    // Controller shell
    var g = ctx.createLinearGradient(0, -24, 0, 28);
    g.addColorStop(0, '#363C4B');
    g.addColorStop(1, '#1E222D');
    tracePadShell(ctx);
    ctx.fillStyle = g;
    ctx.fill();
    ctx.strokeStyle = '#12151C';
    ctx.lineWidth = 1.6;
    ctx.stroke();
    // Left stick (animated!)
    var sx = -24 + (pad.x || 0) * 4.2, sy = -4 + (pad.y || 0) * 3.5;
    ctx.fillStyle = '#14171F';
    ctx.beginPath(); ctx.arc(-24, -4, 9.5, 0, Math.PI * 2); ctx.fill();
    ctx.fillStyle = '#4B5568';
    ctx.beginPath(); ctx.arc(sx, sy, 6.8, 0, Math.PI * 2); ctx.fill();
    // D-pad
    ctx.fillStyle = '#14171F';
    roundedRectPath(ctx, -17, 7, 13, 4.5, 1.5); ctx.fill();
    roundedRectPath(ctx, -12.75, 2.75, 4.5, 13, 1.5); ctx.fill();
    // Face buttons (glow when pressed!)
    var btns = [
      { x: 24, y: 1, col: '#22C55E', bit: 1 },
      { x: 31, y: -5, col: '#EF4444', bit: 2 },
      { x: 17, y: -5, col: '#3B82F6', bit: 4 },
      { x: 24, y: -11, col: '#FACC15', bit: 8 }
    ];
    for (var i = 0; i < btns.length; i++) {
      var b = btns[i];
      var on = (pad.keys & b.bit) !== 0;
      ctx.fillStyle = on ? '#FFFFFF' : b.col;
      ctx.beginPath(); ctx.arc(b.x, b.y, on ? 4.0 : 3.2, 0, Math.PI * 2); ctx.fill();
    }
    // Center Mayday glow LED
    ctx.fillStyle = hexRgba(accentHex || 0x1EB8FF);
    ctx.beginPath(); ctx.arc(0, -6, 3.2, 0, Math.PI * 2); ctx.fill();
    ctx.restore();
  }

  function tracePadShell(ctx) {
    ctx.beginPath();
    ctx.moveTo(-26, -20);
    ctx.quadraticCurveTo(0, -23, 26, -20);
    ctx.bezierCurveTo(42, -18, 52, 4, 46, 22);
    ctx.bezierCurveTo(42, 31, 28, 30, 22, 16);
    ctx.quadraticCurveTo(0, 12, -22, 16);
    ctx.bezierCurveTo(-28, 30, -42, 31, -46, 22);
    ctx.bezierCurveTo(-52, 4, -42, -18, -26, -20);
    ctx.closePath();
  }

  // ---- Top Accessories for all 12 Dolls ----
  function drawTopAccessory(ctx, center, state, pal, outlineOnly, yawRad, pitchRad, fold, twitch) {
    var id = pal.id;
    if (id === 'watermelon-bro') return;
    var lieS = smoothstep(0, 1, clamp(state.lieIntensity || 0, 0, 1));
    var scruff = clamp(state.scruffDrag || 0, 0, 1);
    var liftScale = 1 - scruff * 0.18;
    var foldOut = clamp(fold || 0, 0, 1.2);
    var musicBounce = Math.sin((state.musicPhase || 0) * 2) * 0.14 * clamp(state.musicIntensity || 0, 0, 1);
    var squashLag = (1 - (state.bodySquash || 1)) * 0.60;
    var t = state.time || 0;

    function strokeWhite() {
      ctx.strokeStyle = '#FFFFFF';
      ctx.lineWidth = WHITE_OUTLINE_W * 2;
      ctx.lineJoin = 'round';
      ctx.stroke();
    }

    // Red Apple & Green Apple
    if (id === 'red-apple' || id === 'green-apple') {
      var crownY = (-44.5 + scruff * 4) + lieS * 10.5;
      var base = projectHead3D(0, crownY, -1, yawRad, pitchRad);
      var sway = Math.sin(t * 2.55) * 0.08 + Math.sin(t * 4.9 + 0.5) * 0.02;
      var stemRot = -0.14 + twitch * 1.4 + sway * 0.45 + musicBounce * 0.4;
      var leafRot = (id === 'red-apple' ? 0.96 : 0.90) + foldOut * 0.38 + squashLag * 0.55 - twitch * 3.8 + sway + musicBounce;
      var lLen = 35 * liftScale, lHW = 14.5 * liftScale;
      var traceStem = function () {
        ctx.beginPath();
        ctx.moveTo(-4.4, 5);
        ctx.quadraticCurveTo(-5.4, -8 * liftScale, -4, -19.5 * liftScale);
        ctx.quadraticCurveTo(0.4, -22.5 * liftScale, 4.8, -19 * liftScale);
        ctx.quadraticCurveTo(3.4, -7 * liftScale, 4.2, 5);
        ctx.closePath();
      };
      ctx.save();
      ctx.translate(center.x + base.x, center.y + base.y);
      ctx.rotate(stemRot);
      if (outlineOnly) { traceStem(); strokeWhite(); }
      else drawPlushStem(ctx, traceStem, { x: -6, y: -23 * liftScale, w: 12, h: 28 * liftScale }, pal.stem);
      ctx.restore();

      ctx.save();
      ctx.translate(center.x + base.x + 3, center.y + base.y - 3.5);
      ctx.rotate(leafRot);
      var trLeaf = function () { traceOvalLeaf(ctx, lLen, lHW); };
      if (outlineOnly) { trLeaf(); strokeWhite(); }
      else drawThickLeaf(ctx, trLeaf, lLen, lHW, pal.leaf, true, true, 1);
      ctx.restore();
      return;
    }

    // Sweet Peach
    if (id === 'sweet-peach') {
      var crownY = (-46 + scruff * 4) + lieS * 10.5;
      var base = projectHead3D(0, crownY, -0.5, yawRad, pitchRad);
      var lSway = Math.sin(t * 2.65) * 0.075, rSway = -Math.sin(t * 2.40 + 0.9) * 0.075;
      var lRot = -(1.28 + foldOut * 0.25 + squashLag * 0.4) + twitch * 3.5 + lSway - musicBounce * 0.8;
      var rRot = +(1.28 + foldOut * 0.25 + squashLag * 0.4) - twitch * 3.5 + rSway + musicBounce * 0.8;
      var lLen = 31 * liftScale, lHW = 13 * liftScale;
      var trLeaf = function () { traceOvalLeaf(ctx, lLen, lHW); };
      var pairs = [[-2, lRot], [2, rRot]];
      for (var i = 0; i < 2; i++) {
        ctx.save();
        ctx.translate(center.x + base.x + pairs[i][0], center.y + base.y + 4);
        ctx.rotate(pairs[i][1]);
        if (outlineOnly) { trLeaf(); strokeWhite(); }
        else drawThickLeaf(ctx, trLeaf, lLen, lHW, pal.leaf, false, true, 1);
        ctx.restore();
      }
      ctx.save();
      ctx.translate(center.x + base.x, center.y + base.y - 4.5);
      var trNub = function () { roundedRectPath(ctx, -6.2, -13.5 * liftScale, 12.4, 13.5 * liftScale, 5.6); };
      if (outlineOnly) { trNub(); strokeWhite(); }
      else drawPlushStem(ctx, trNub, { x: -7, y: -14 * liftScale, w: 14, h: 14 * liftScale }, pal.stem);
      ctx.restore();
      return;
    }

    // Shy Strawberry (back stem + side petals; front draping calyx draws in drawFace)
    if (id === 'shy-strawberry') {
      var crownY = (-43.5 + scruff * 4) + lieS * 10.5;
      var base = projectHead3D(0, crownY, 2, yawRad * 0.72, pitchRad * 0.72);
      var sway = Math.sin(t * 2.6) * 0.065;
      var stemRot = twitch * 2.2 + sway + musicBounce * 0.65;
      var flair = foldOut * 0.24 + squashLag * 0.35;
      var trStem = function () { roundedRectPath(ctx, -5.4, -19.5 * liftScale, 10.8, 21.5 * liftScale, 4.5); };
      ctx.save();
      ctx.translate(center.x + base.x, center.y + base.y);
      ctx.rotate(stemRot);
      if (outlineOnly) { trStem(); strokeWhite(); }
      else drawThickLeaf(ctx, trStem, 20 * liftScale, 5.5, pal.leaf, false, false, 1);
      ctx.restore();

      var sides = [[-3, -(1.32 - flair) + twitch * 2.6 + sway], [3, (1.32 - flair) - twitch * 2.6 - sway]];
      for (var i = 0; i < 2; i++) {
        ctx.save();
        ctx.translate(center.x + base.x + sides[i][0], center.y + base.y + 1);
        ctx.rotate(sides[i][1]);
        var trP = function () { traceOvalLeaf(ctx, 42 * liftScale, 14.2 * liftScale); };
        if (outlineOnly) { trP(); strokeWhite(); }
        else drawThickLeaf(ctx, trP, 42 * liftScale, 14.2 * liftScale, pal.leaf, false, true, 1);
        ctx.restore();
      }
      return;
    }

    // Banana Bro
    if (id === 'banana-bro') {
      var crownY = (-38 + scruff * 3.5) + lieS * 12;
      var base = projectHead3D(42, crownY, 0, yawRad * 0.5, pitchRad * 0.5);
      var rot = 0.28 + twitch * 2.6 + Math.sin(t * 2.4) * 0.07 + musicBounce * 0.6;
      var trStalk = function () {
        ctx.beginPath();
        ctx.moveTo(-10.5, 5);
        ctx.bezierCurveTo(-9.5, -5, -13, -12, -11.5, -17 * liftScale);
        ctx.quadraticCurveTo(0, -23 * liftScale, 11.5, -17 * liftScale);
        ctx.bezierCurveTo(13, -12, 9.5, -5, 10.5, 5);
        ctx.closePath();
      };
      ctx.save();
      ctx.translate(center.x + base.x, center.y + base.y);
      ctx.rotate(rot);
      if (outlineOnly) { trStalk(); strokeWhite(); }
      else drawPlushStem(ctx, trStalk, { x: -13, y: -23 * liftScale, w: 26, h: 28 * liftScale }, pal.stem);
      ctx.restore();
      return;
    }

    // Cherry Twins
    if (id === 'cherry-twins') {
      var crownY = (-17 - scruff * 6) + lieS * 11;
      var sway = Math.sin(t * 2.55) * 0.08 + musicBounce * 0.55;
      var apex = projectHead3D(6 + sway * 14, crownY - 40 * liftScale, 0, yawRad * 0.6, pitchRad * 0.6);
      var lRoot = projectHead3D(-26.5, crownY + 2, 0, yawRad * 0.5, pitchRad * 0.5);
      var rRoot = projectHead3D(26.5, crownY + 2, 0, yawRad * 0.5, pitchRad * 0.5);
      var stemW = 10 * liftScale;
      var strokeStems = function (color, lw) {
        ctx.strokeStyle = color;
        ctx.lineWidth = lw;
        ctx.lineCap = 'round';
        ctx.beginPath();
        ctx.moveTo(center.x + lRoot.x, center.y + lRoot.y);
        ctx.quadraticCurveTo(center.x + lRoot.x * 0.68, center.y + crownY - 24 * liftScale, center.x + apex.x, center.y + apex.y);
        ctx.moveTo(center.x + rRoot.x, center.y + rRoot.y);
        ctx.quadraticCurveTo(center.x + rRoot.x * 0.72, center.y + crownY - 24 * liftScale, center.x + apex.x, center.y + apex.y);
        ctx.stroke();
      };
      var lLen = 31 * liftScale, lHW = 12.2 * liftScale;
      var leafRot = -(1.12 + foldOut * 0.35 + squashLag * 0.45) + twitch * 3.8 + sway;
      var trLeaf = function () { traceOvalLeaf(ctx, lLen, lHW); };
      if (outlineOnly) {
        strokeStems('#FFFFFF', stemW + WHITE_OUTLINE_W * 2);
        ctx.save();
        ctx.translate(center.x + apex.x - 1, center.y + apex.y + 4);
        ctx.rotate(leafRot);
        trLeaf(); strokeWhite();
        ctx.restore();
        return;
      }
      strokeStems(hexRgba(pal.leaf[2]), stemW + 1.2);
      strokeStems(hexRgba(pal.leaf[1]), stemW - 1.2);
      strokeStems(hexRgba(pal.leaf[0]), stemW * 0.45);
      ctx.save();
      ctx.translate(center.x + apex.x - 1, center.y + apex.y + 4);
      ctx.rotate(leafRot);
      drawThickLeaf(ctx, trLeaf, lLen, lHW, pal.leaf, true, true, 1);
      ctx.restore();
      return;
    }

    // Little Chili
    if (id === 'little-chili') {
      var crownY = (-46 + scruff * 4) + lieS * 10.5;
      var base = projectHead3D(0, crownY, 0, yawRad * 0.72, pitchRad * 0.72);
      var rot = 0.08 + twitch * 2.8 + Math.sin(t * 2.75) * 0.08 + musicBounce * 0.65;
      var trStalk = function () {
        ctx.beginPath();
        ctx.moveTo(-5, 4);
        ctx.quadraticCurveTo(-6.5, -10 * liftScale, -2, -23 * liftScale);
        ctx.quadraticCurveTo(4, -27.5 * liftScale, 9, -21 * liftScale);
        ctx.quadraticCurveTo(4.5, -9 * liftScale, 5, 4);
        ctx.closePath();
      };
      var bowCols = [0xFF4452, 0xDF1828, 0x9C0814];
      var trBow = function () { traceOvalLeaf(ctx, 20 * liftScale, 10.5 * liftScale); };
      var trKnot = function () { ctx.beginPath(); ctx.ellipse(0, -10 * liftScale, 6, 5.5, 0, 0, Math.PI * 2); };
      ctx.save();
      ctx.translate(center.x + base.x, center.y + base.y);
      ctx.rotate(rot);
      if (outlineOnly) {
        trStalk(); strokeWhite();
        ctx.save(); ctx.translate(4, -8 * liftScale); ctx.rotate(-0.95); trBow(); strokeWhite(); ctx.restore();
        ctx.save(); ctx.translate(6, -8 * liftScale); ctx.rotate(0.95); trBow(); strokeWhite(); ctx.restore();
        trKnot(); strokeWhite();
      } else {
        drawThickLeaf(ctx, trStalk, 24 * liftScale, 6.5, pal.leaf, false, false, 1);
        ctx.save(); ctx.translate(4, -8 * liftScale); ctx.rotate(-0.95); drawThickLeaf(ctx, trBow, 20 * liftScale, 10.5 * liftScale, bowCols, false, true, 1); ctx.restore();
        ctx.save(); ctx.translate(6, -8 * liftScale); ctx.rotate(0.95); drawThickLeaf(ctx, trBow, 20 * liftScale, 10.5 * liftScale, bowCols, false, true, 1); ctx.restore();
        fillVelvet(ctx, trKnot, { x: -6, y: -16 * liftScale, w: 12, h: 11 }, { top: bowCols[0], mid: bowCols[1], bottom: bowCols[2] }, 0, 0, 1, 1, true);
      }
      ctx.restore();
      return;
    }

    // Bass Bro
    if (id === 'bass-bro') {
      var bSc = 1 - scruff * 0.25;
      var crownY = (-30 + scruff * 6) + lieS * 10.5;
      var base = projectHead3D(0, crownY, -0.5, yawRad * 0.55, pitchRad * 0.55);
      var rot = 0.04 + twitch * 2.4 + yawRad * 0.16 + Math.sin(t * 2.4) * 0.055 + musicBounce * 0.95;
      var neckH = 34 * bSc;
      var hsY = -neckH;
      var trNeck = function () {
        ctx.beginPath();
        ctx.moveTo(-10.5, 10); ctx.lineTo(-7.8, hsY); ctx.lineTo(7.8, hsY); ctx.lineTo(10.5, 10);
        ctx.closePath();
      };
      var trHead = function () {
        ctx.beginPath();
        ctx.moveTo(-8.2, hsY + 2);
        ctx.bezierCurveTo(-13, hsY - 5 * bSc, -14.5, hsY - 15 * bSc, -12, hsY - 22 * bSc);
        ctx.bezierCurveTo(-8, hsY - 31 * bSc, 4.5, hsY - 33.5 * bSc, 9.5, hsY - 29 * bSc);
        ctx.bezierCurveTo(15, hsY - 25 * bSc, 15.5, hsY - 15 * bSc, 12, hsY - 10 * bSc);
        ctx.bezierCurveTo(10, hsY - 5 * bSc, 9, hsY - 1 * bSc, 8.2, hsY + 2);
        ctx.closePath();
      };
      ctx.save();
      ctx.translate(center.x + base.x, center.y + base.y);
      ctx.rotate(rot);
      if (outlineOnly) {
        trNeck(); strokeWhite();
        trHead(); strokeWhite();
      } else {
        fillVelvet(ctx, trNeck, { x: -11, y: hsY, w: 22, h: neckH + 10 }, { top: pal.leaf[0], mid: pal.leaf[1], bottom: pal.leaf[2] }, 0, 0, 1, 1, false);
        ctx.save(); trNeck(); ctx.clip();
        ctx.strokeStyle = 'rgba(255,255,255,0.75)'; ctx.lineWidth = 1.0;
        var frets = [0.22, 0.50, 0.78];
        for (var f = 0; f < 3; f++) {
          var fy = 6 - frets[f] * (neckH + 4);
          ctx.beginPath(); ctx.moveTo(-11, fy); ctx.lineTo(11, fy); ctx.stroke();
        }
        ctx.strokeStyle = 'rgba(255,255,255,0.68)'; ctx.lineWidth = 0.85;
        for (var k = 0; k < 4; k++) {
          var s = (k - 1.5) / 1.5;
          ctx.beginPath(); ctx.moveTo(s * 6.2, 10); ctx.lineTo(s * 4.6, hsY); ctx.stroke();
        }
        ctx.restore();
        fillVelvet(ctx, trHead, { x: -15, y: hsY - 34 * bSc, w: 30, h: 36 * bSc }, { top: pal.top, mid: pal.mid, bottom: pal.bottom }, 0, 0, 1, 1, true);
        for (var p = 0; p < 3; p++) {
          var py = hsY - (8.5 + p * 7.8) * bSc, px = -2 + p * 1.4;
          ctx.fillStyle = '#464C56'; ctx.beginPath(); ctx.arc(px, py, 3.3, 0, Math.PI * 2); ctx.fill();
          ctx.fillStyle = '#D4DAE4'; ctx.beginPath(); ctx.arc(px, py, 2.3, 0, Math.PI * 2); ctx.fill();
        }
      }
      ctx.restore();
      return;
    }

    // Pure Bunny
    if (id === 'pure-bunny') {
      var crownY = (-42 + scruff * 4) + lieS * 10.5;
      var lBase = projectHead3D(-16.5, crownY + 2, -1, yawRad, pitchRad);
      var rBase = projectHead3D(16.5, crownY + 2, -1, yawRad, pitchRad);
      var lRot = -(0.22 + foldOut * 0.58 + squashLag * 0.55) + twitch * 4.2 + Math.sin(t * 2.65) * 0.075 - musicBounce;
      var rRot = +(0.22 + foldOut * 0.58 + squashLag * 0.55) - twitch * 4.0 - Math.sin(t * 2.40 + 0.95) * 0.08 + musicBounce;
      var earLen = 46 * liftScale * (1 - foldOut * 0.06), earHW = 12.2 * liftScale;
      var trEar = function () {
        ctx.beginPath();
        ctx.moveTo(-earHW * 0.72, 4);
        ctx.bezierCurveTo(-earHW * 0.92, -earLen * 0.16, -earHW * 1.06, -earLen * 0.40, -earHW, -earLen * 0.62);
        ctx.bezierCurveTo(-earHW * 0.96, -earLen * 0.90, -earHW * 0.52, -earLen, 0, -earLen);
        ctx.bezierCurveTo(earHW * 0.52, -earLen, earHW * 0.96, -earLen * 0.90, earHW, -earLen * 0.62);
        ctx.bezierCurveTo(earHW * 1.06, -earLen * 0.40, earHW * 0.92, -earLen * 0.16, earHW * 0.72, 4);
        ctx.closePath();
      };
      var ears = [[lBase, lRot], [rBase, rRot]];
      for (var i = 0; i < 2; i++) {
        ctx.save();
        ctx.translate(center.x + ears[i][0].x, center.y + ears[i][0].y);
        ctx.rotate(ears[i][1]);
        if (outlineOnly) {
          trEar(); strokeWhite();
          if (i === 0) {
            ctx.save(); ctx.translate(-5.5, -15.5 * liftScale); ctx.rotate(-0.35);
            ctx.beginPath(); ctx.ellipse(-0.5, 0.2, 11, 6.8, 0, 0, Math.PI * 2); strokeWhite();
            ctx.restore();
          }
        } else {
          fillVelvet(ctx, trEar, { x: -earHW, y: -earLen, w: earHW * 2, h: earLen + 4 }, { top: pal.top, mid: pal.mid, bottom: pal.bottom, edge: pal.bottom }, 0, 0, 1, 1, false);
          // Mini STAYREAL Bubu carrot hairclip on left ear!
          if (i === 0) {
            ctx.save();
            ctx.translate(-5.5, -15.5 * liftScale);
            ctx.rotate(-0.35);
            var leafAngs = [[-4, 0.65], [0, 1.55], [4, 2.35]];
            for (var k = 0; k < 3; k++) {
              ctx.save(); ctx.translate(9, leafAngs[k][0]); ctx.rotate(leafAngs[k][1]);
              drawThickLeaf(ctx, function () { traceOvalLeaf(ctx, 8.5, 3.4); }, 8.5, 3.4, [0x5AC846, 0x2E9022, 0x185C12], false, false, 1);
              ctx.restore();
            }
            var trClip = function () { ctx.beginPath(); ctx.ellipse(-0.5, 0.2, 11, 6.8, 0, 0, Math.PI * 2); };
            fillVelvet(ctx, trClip, { x: -12, y: -7, w: 23, h: 14 }, { top: 0xFF9632, mid: 0xEE6E10, bottom: 0xC24804 }, 0, 0, 1, 1, true);
            ctx.restore();
          }
        }
        ctx.restore();
      }
      return;
    }

    // Bubu Orange & Bubu Blue: approved varied-width 3-wave scalloped plush radish leaves!
    var crownY = (-47.5 + scruff * 4.5) + lieS * 11.5;
    var bSc = 1 - scruff * 0.22;
    var bLag = (1 - (state.bodySquash || 1)) * 0.65;
    var lBase = projectHead3D(-2.6, crownY + 2.0, -2.2, yawRad, pitchRad);
    var mBase = projectHead3D(-0.4, crownY + 1.5, -0.6, yawRad, pitchRad);
    var rBase = projectHead3D(2.8, crownY + 2.0, 0.8, yawRad, pitchRad);
    var lSway = Math.sin(t * 2.75) * 0.088 + Math.sin(t * 5.2 + 0.4) * 0.022;
    var rSway = -Math.sin(t * 2.45 + 1.05) * 0.095 - Math.sin(t * 4.8) * 0.022;
    var mSway = Math.sin(t * 2.20 + 0.55) * 0.058;
    var leaves = [
      { base: lBase, rot: -(0.54 + foldOut * 0.52 + bLag) + twitch * 4.5 + lSway - musicBounce, len: 47.5 * bSc * (1 - foldOut * 0.07), hw: 11.6 * bSc, v: 0 },
      { base: mBase, rot: -0.04 + twitch * 2.2 + yawRad * 0.28 + mSway + musicBounce * 0.65, len: 58.4 * bSc * (1 - foldOut * 0.10), hw: 14.3 * bSc, v: 1 },
      { base: rBase, rot: +(0.45 + foldOut * 0.52 + bLag) - twitch * 4.0 + rSway + musicBounce, len: 51.8 * bSc * (1 - foldOut * 0.07), hw: 18.0 * bSc, v: 2 }
    ];
    if (yawRad < -0.25) leaves.reverse();

    if (!outlineOnly) {
      var sBase = projectHead3D(0, crownY + 2.8, -1.6, yawRad, pitchRad);
      ctx.save();
      ctx.translate(center.x + sBase.x, center.y + sBase.y);
      roundedRectPath(ctx, -5.3, -9, 10.6, 10.9, 3.2);
      ctx.fillStyle = hexRgba(pal.leaf[1]);
      ctx.fill();
      ctx.restore();
    }

    for (var i = 0; i < leaves.length; i++) {
      var l = leaves[i];
      ctx.save();
      ctx.translate(center.x + l.base.x, center.y + l.base.y);
      ctx.rotate(l.rot);
      var trW = (function (lf) { return function () { traceLeaf3Wave(ctx, lf.len, lf.hw, lf.v); }; })(l);
      if (outlineOnly) { trW(); strokeWhite(); }
      else drawThickLeaf(ctx, trW, l.len, l.hw, pal.leaf, true, i > 0, l.v);
      ctx.restore();
    }
  }

  // ---- Body Silhouette + Character Interior Details ----
  function bodyMetricsFor(id) {
    switch (id) {
      case 'red-apple': case 'green-apple': return { baseW: 51.5, baseH: 92, topDrop: 46.5 };
      case 'sweet-peach': return { baseW: 53, baseH: 90, topDrop: 45.5 };
      case 'shy-strawberry': return { baseW: 51, baseH: 92, topDrop: 46 };
      case 'watermelon-bro': return { baseW: 58.5, baseH: 84, topDrop: 42 };
      case 'banana-bro': return { baseW: 60, baseH: 88, topDrop: 44 };
      case 'cherry-twins': return { baseW: 59, baseH: 80, topDrop: 36 };
      case 'little-chili': return { baseW: 46, baseH: 96, topDrop: 48 };
      case 'bass-bro': return { baseW: 52, baseH: 94, topDrop: 46 };
      case 'pure-bunny': return { baseW: 50.5, baseH: 93, topDrop: 46.5 };
      default: return { baseW: 51, baseH: 95, topDrop: 48 };
    }
  }

  function traceBodyById(ctx, id, topY, botY, w, lieS) {
    if (id === 'red-apple' || id === 'green-apple') traceApplePath(ctx, topY, botY, w, lieS, 5.5);
    else if (id === 'sweet-peach') traceApplePath(ctx, topY, botY, w, lieS, 3.5);
    else if (id === 'shy-strawberry') traceStrawberryPath(ctx, topY, botY, w, lieS);
    else if (id === 'watermelon-bro') traceWatermelonPath(ctx, topY, botY, w, lieS);
    else if (id === 'banana-bro') traceBananaPath(ctx, topY, botY, w, lieS);
    else if (id === 'little-chili') traceChiliPath(ctx, topY, botY, w, lieS);
    else if (id === 'bass-bro') traceBassBodyPath(ctx, topY, botY, w, lieS);
    else traceBallPath(ctx, topY, botY, w, lieS);
  }

  function drawWatermelonInterior(ctx, topY, botY, w, lieS, pal, sx, sy, sSX, sSY) {
    var bb = { x: -w, y: topY, w: w * 2, h: botY - topY };
    var trOuter = function () { traceWatermelonPath(ctx, topY, botY, w, lieS); };
    ctx.save();
    trOuter();
    ctx.clip();
    fillVelvet(ctx, trOuter, bb, { top: pal.leaf[0], mid: pal.leaf[1], bottom: pal.leaf[2] }, sx, sy, sSX, sSY, false);
    var pithInset = Math.max(8.5, w * 0.185);
    var trPith = function () { traceWatermelonPath(ctx, topY - 4, botY - pithInset, w - pithInset * 0.92, lieS); };
    ctx.save(); trPith(); ctx.fillStyle = '#CEF2B8'; ctx.fill(); ctx.clip();
    drawPlushGrain(ctx, bb, sx, sy, sSX, sSY, 0.55, 'soft-light');
    ctx.restore();
    var fleshInset = pithInset + 4.2;
    var trFlesh = function () { traceWatermelonPath(ctx, topY - 6, botY - fleshInset, w - fleshInset * 0.92, lieS); };
    fillVelvet(ctx, trFlesh, bb, { top: pal.top, mid: pal.mid, bottom: pal.bottom }, sx, sy, sSX, sSY, false);
    // 4 teardrop seeds
    ctx.save(); trFlesh(); ctx.clip();
    var h = botY - topY;
    var seeds = [[-w * 0.58, topY + h * 0.25, -0.35], [-w * 0.42, topY + h * 0.46, -0.22],
      [w * 0.58, topY + h * 0.25, 0.35], [w * 0.42, topY + h * 0.46, 0.22]];
    ctx.fillStyle = 'rgba(43,20,22,0.88)';
    for (var i = 0; i < seeds.length; i++) {
      ctx.save();
      ctx.translate(seeds[i][0] + sx * 0.65, seeds[i][1] + sy * 0.55);
      ctx.rotate(seeds[i][2]);
      ctx.beginPath();
      ctx.moveTo(0, -3.4);
      ctx.bezierCurveTo(2.5, -0.6, 2.4, 3.2, 0, 3.4);
      ctx.bezierCurveTo(-2.4, 3.2, -2.5, -0.6, 0, -3.4);
      ctx.fill();
      ctx.restore();
    }
    ctx.restore();
    ctx.restore();
    ctx.save(); trOuter(); ctx.strokeStyle = hexRgba(pal.leaf[1], 0.42); ctx.lineWidth = 1.4; ctx.stroke(); ctx.restore();
  }

  function drawCharacterBodyDetails(ctx, id, topY, botY, w, lieS, pal, sx, sy) {
    var h = botY - topY;
    if (id === 'shy-strawberry') {
      var seeds = [[-w * 0.62, topY + h * 0.38, -0.18], [-w * 0.44, topY + h * 0.26, -0.10],
        [-w * 0.64, topY + h * 0.62, -0.24], [-w * 0.30, topY + h * 0.80, -0.12],
        [w * 0.62, topY + h * 0.38, 0.18], [w * 0.44, topY + h * 0.26, 0.10],
        [w * 0.64, topY + h * 0.62, 0.24], [w * 0.30, topY + h * 0.80, 0.12], [0, topY + h * 0.86, 0]];
      ctx.fillStyle = 'rgba(118,6,28,0.72)';
      for (var i = 0; i < seeds.length; i++) {
        ctx.save();
        ctx.translate(seeds[i][0] + sx * 0.65, seeds[i][1] + sy * 0.55);
        ctx.rotate(seeds[i][2]);
        ctx.beginPath(); ctx.ellipse(0, 0, 1.6, 2.9, 0, 0, Math.PI * 2); ctx.fill();
        ctx.restore();
      }
    } else if (id === 'banana-bro') {
      var tipX = -w * 1.12, tipY = topY + h * (0.12 + lieS * 0.14);
      var trTip = function () { ctx.beginPath(); ctx.ellipse(tipX + 8.75, tipY + 7.5, 8.75, 7.5, 0, 0, Math.PI * 2); };
      drawPlushStem(ctx, trTip, { x: tipX, y: tipY, w: 17.5, h: 15 }, pal.stem);
      ctx.strokeStyle = hexRgba(pal.bottom, 0.24);
      ctx.lineWidth = 1.6; ctx.lineCap = 'round';
      ctx.beginPath();
      ctx.moveTo(-w * 0.72, topY + h * 0.56);
      ctx.quadraticCurveTo(0, botY - 11, w * 0.62, topY + h * 0.44);
      ctx.stroke();
    } else if (id === 'bass-bro') {
      ctx.strokeStyle = 'rgba(250,91,118,0.78)'; ctx.lineWidth = 1.6;
      roundedRectPath(ctx, -w * 0.68 + sx * 0.45, topY + h * 0.25 + sy * 0.4, w * 1.36, h * 0.62, w * 0.30);
      ctx.stroke();
      var bx = sx * 0.55, by = botY - h * 0.17 + sy * 0.40;
      ctx.fillStyle = 'rgba(46,36,40,0.92)';
      roundedRectPath(ctx, bx - 17.5, by - 4.5, 35, 8.5, 2.5); ctx.fill();
      ctx.fillStyle = 'rgba(216,222,232,0.92)';
      for (var k = 0; k < 4; k++) ctx.fillRect(bx - 10.5 + k * 7 - 1.1, by - 3.6, 2.2, 6.8);
      ctx.fillStyle = 'rgba(174,182,194,0.90)';
      ctx.fillRect(bx - 13, by + 5.8, 26, 2.8);
    } else if (id === 'pure-bunny') {
      var bibY = botY - h * 0.24 + sy * 0.45;
      var trBib = function () {
        ctx.beginPath();
        ctx.moveTo(-w * 1.1, botY + 6);
        ctx.lineTo(-w * 1.1, bibY + 6);
        ctx.quadraticCurveTo(sx * 0.5, bibY - 4.5, w * 1.1, bibY + 6);
        ctx.lineTo(w * 1.1, botY + 6);
        ctx.closePath();
      };
      fillVelvet(ctx, trBib, { x: -w, y: bibY - 4, w: w * 2, h: botY - bibY + 10 }, { top: 0x3B6FD6, mid: 0x2352B0, bottom: 0x16367C }, sx, sy, 1, 1, false);
      ctx.strokeStyle = 'rgba(255,255,255,0.40)'; ctx.lineWidth = 1; ctx.setLineDash([3, 2.4]);
      ctx.beginPath(); ctx.moveTo(-w * 0.72, bibY + 4.5); ctx.quadraticCurveTo(sx * 0.5, bibY - 1.5, w * 0.72, bibY + 4.5); ctx.stroke();
      ctx.setLineDash([]);
      for (var s = -1; s <= 1; s += 2) {
        var bx2 = s * 16.5 + sx * 0.65, by2 = bibY + 7;
        ctx.fillStyle = '#D89A08'; ctx.beginPath(); ctx.arc(bx2, by2 + 0.2, 4.4, 0, Math.PI * 2); ctx.fill();
        ctx.fillStyle = '#FFD944'; ctx.beginPath(); ctx.arc(bx2, by2, 3.8, 0, Math.PI * 2); ctx.fill();
      }
    }
  }

  function drawSilhouette(ctx, seatX, seatY, head, state, pal, outlineOnly) {
    var lieS = smoothstep(0, 1, clamp(state.lieIntensity || 0, 0, 1));
    var squash = state.bodySquash || 1;
    var sy = squash * (1 - lieS * RIG.lieSquash);
    var sx = (1 + (1 - squash) * RIG.squashWiden) * (1 + lieS * 0.08);
    var breath = Math.sin((state.time || 0) * 2.1) * 1.6 * (1 - lieS);
    var m = bodyMetricsFor(pal.id);
    var w = m.baseW * (1 + lieS * 0.09) / sx;
    var ballH = m.baseH - lieS * 22;
    var topY = ((head.y - seatY) - (m.topDrop - lieS * 10.5) + breath * 0.5) / Math.max(0.3, sy);
    var botY = topY + ballH / Math.max(0.3, sy);

    var yawRad = (state.headYaw || 0) * RIG.yawPerUnit;
    var pitchRad = (state.headPitch || 0) * RIG.pitchPerUnit;
    var surfProj = projectHead3D(0, 0, 32, yawRad * 0.72, pitchRad * 0.78);
    var sOx = surfProj.x / Math.max(0.5, sx), sOy = surfProj.y / Math.max(0.5, sy);
    var sSX = Math.max(0.70, Math.cos(yawRad * 0.65)), sSY = Math.max(0.78, Math.cos(pitchRad * 0.55));

    ctx.save();
    ctx.translate(seatX, seatY);
    ctx.rotate(state.bodyTilt || 0);
    ctx.scale(sx, sy);

    if (pal.id === 'cherry-twins') {
      var ry = Math.min((botY - topY) * 0.46, 33 * (1 - lieS * 0.16));
      var rx = w * 0.54, cy = botY - ry, sep = rx * 0.87;
      var drawTwin = function (dx, shad) {
        ctx.save(); ctx.translate(dx, 0);
        var tr = function () { traceBallPath(ctx, cy - ry, cy + ry, rx, lieS * 0.5); };
        if (outlineOnly) {
          tr(); ctx.strokeStyle = '#FFFFFF'; ctx.lineWidth = (WHITE_OUTLINE_W * 2) / Math.max(0.6, Math.min(sx, sy)); ctx.lineJoin = 'round'; ctx.stroke();
        } else {
          fillVelvet(ctx, tr, { x: -rx, y: cy - ry, w: rx * 2, h: ry * 2 }, { top: pal.top, mid: pal.mid, bottom: pal.bottom }, sOx, sOy, sSX, sSY, shad);
        }
        ctx.restore();
      };
      drawTwin(-sep, false);
      drawTwin(sep, true);
      ctx.restore();
      return;
    }

    var tr = function () { traceBodyById(ctx, pal.id, topY, botY, w, lieS); };
    if (outlineOnly) {
      tr();
      ctx.strokeStyle = '#FFFFFF';
      ctx.lineWidth = (WHITE_OUTLINE_W * 2) / Math.max(0.6, Math.min(sx, sy));
      ctx.lineJoin = 'round';
      ctx.stroke();
    } else if (pal.id === 'watermelon-bro') {
      drawWatermelonInterior(ctx, topY, botY, w, lieS, pal, sOx, sOy, sSX, sSY);
    } else {
      var bb = { x: -w * 1.05, y: topY, w: w * 2.1, h: botY - topY };
      fillVelvet(ctx, tr, bb, { top: pal.top, mid: pal.mid, bottom: pal.bottom, edge: pal.id === 'pure-bunny' ? pal.bottom : pal.mid }, sOx, sOy, sSX, sSY, false);
      ctx.save();
      tr();
      ctx.clip();
      drawCharacterBodyDetails(ctx, pal.id, topY, botY, w, lieS, pal, sOx, sOy);
      ctx.restore();
    }
    ctx.restore();
  }

  // ---- Face & Expressions (all 12+ live expressions!) ----
  function drawFrontCalyx(ctx, state, pal, isChili, yawRad, pitchRad) {
    var lieS = smoothstep(0, 1, clamp(state.lieIntensity || 0, 0, 1));
    var scruff = clamp(state.scruffDrag || 0, 0, 1);
    var lSc = 1 - scruff * 0.14;
    var crownY = (isChili ? -43.5 : -42.5) + scruff * 0.5 + lieS * 10;
    var base = projectHead3D(0, crownY, 16, yawRad * 0.72, pitchRad * 0.72);
    var sway = Math.sin((state.time || 0) * 2.6) * 0.045;
    var petals = isChili
      ? [[-16, 3, -2.35 + sway, 26 * lSc, 11.5 * lSc, false], [16, 3, 2.35 - sway, 26 * lSc, 11.5 * lSc, false], [0, 2, Math.PI + sway * 0.5, 25 * lSc, 14.5 * lSc, true]]
      : [[-15.5, 3.5, -2.28 + sway, 31 * lSc, 12.6 * lSc, true], [15.5, 3.5, 2.28 - sway, 31 * lSc, 12.6 * lSc, true], [0, 3, Math.PI + sway * 0.4, 29 * lSc, 15.2 * lSc, true]];
    for (var i = 0; i < petals.length; i++) {
      var p = petals[i];
      ctx.save();
      ctx.translate(base.x + p[0], base.y + p[1]);
      ctx.rotate(p[2]);
      drawThickLeaf(ctx, (function (len, hw) { return function () { traceOvalLeaf(ctx, len, hw); }; })(p[3], p[4]), p[3], p[4], pal.leaf, p[5], true, 1);
      ctx.restore();
    }
  }

  function drawEyelid(ctx, x, y, rx, ry, open, pal) {
    var lidY = (y - ry) + ry * 2 * (1 - open);
    ctx.save();
    ctx.beginPath(); ctx.ellipse(x, y, rx, ry, 0, 0, Math.PI * 2); ctx.clip();
    ctx.beginPath(); ctx.rect(x - rx - 1, y - ry - 1, rx * 2 + 2, Math.max(0, lidY - (y - ry)) + 1.2); ctx.clip();
    var g = ctx.createLinearGradient(x - rx, y - ry, x + rx, lidY);
    g.addColorStop(0, hexRgba(pal.top)); g.addColorStop(1, hexRgba(pal.mid));
    ctx.fillStyle = g;
    ctx.fillRect(x - rx - 2, y - ry - 2, rx * 2 + 4, ry * 2 + 4);
    ctx.strokeStyle = hexRgba(pal.bottom, 0.70);
    ctx.lineWidth = 1.3; ctx.lineCap = 'round';
    ctx.beginPath(); ctx.moveTo(x - rx - 1, lidY + 0.4); ctx.quadraticCurveTo(x, lidY + 2.6, x + rx + 1, lidY + 0.4); ctx.stroke();
    ctx.restore();
  }

  function drawFaceUnit(ctx, state, pal, scruffStartle, isTwin, showAnger) {
    var id = pal.id;
    var isWatermelon = id === 'watermelon-bro', isStrawberry = id === 'shy-strawberry';
    var isApple = id === 'red-apple' || id === 'green-apple', isPeach = id === 'sweet-peach';
    var isBanana = id === 'banana-bro', isChili = id === 'little-chili';
    var isBass = id === 'bass-bro', isBunny = id === 'pure-bunny';

    var dizzy = clamp(state.dizzyIntensity || 0, 0, 1);
    var happy = (state.petHead || 0) > 0.35;
    var squint = !happy && (state.petBody || 0) > 0.35;
    var anger = clamp(state.angerIntensity || 0, 0, 1);
    var startle = clamp(scruffStartle || 0, 0, 1);
    var yawn = clamp(state.yawnAmount || 0, 0, 1);
    var music = clamp(state.musicIntensity || 0, 0, 1);
    var password = (state.coverEyes || 0) > 0.45;
    var sleeping = (state.sleepiness || 0) >= 0.75;
    var t = state.time || 0;

    var fierceGrin = anger > 0.25 && dizzy < 0.28 && !password && !sleeping && !happy && !squint && yawn < 0.05 && startle < 0.25;
    // Starry-eyed chorus burst during music (shows clearly on webpage music mode + bursts periodically)
    var musicCycle = Math.abs(state.musicPhase || 0) % 72;
    var musicChorus = music > 0.48 && (state.forceStarry || (musicCycle >= 0.4 && musicCycle <= 26));
    var starryExcited = (musicChorus || (state.huntIntensity || 0) > 0.68) && !fierceGrin && dizzy < 0.28 && !password && !sleeping && !happy && !squint && yawn < 0.05 && startle < 0.25;
    var hunt = clamp(Math.max(state.huntIntensity || 0, state.shakeHunt || 0, startle * 0.9), 0, 1);

    // Blush
    if (id === 'red-apple' || isStrawberry || isPeach) {
      var cnt = isPeach ? 3 : 2;
      ctx.strokeStyle = hexRgba(pal.blush[0], pal.blush[1]);
      ctx.lineWidth = isPeach ? 1.7 : 2.1; ctx.lineCap = 'round';
      for (var side = -1; side <= 1; side += 2) {
        var bx = side * (isPeach ? 22.5 : 23);
        for (var k = 0; k < cnt; k++) {
          var dx = (k - (cnt - 1) / 2) * (isPeach ? 3.4 : 4.2) + (cnt === 2 ? (k === 0 ? -1.8 : 1.8) : 0);
          ctx.beginPath(); ctx.moveTo(bx + dx - 1.2 * side, 10.5); ctx.lineTo(bx + dx + 1.5 * side, 5.5); ctx.stroke();
        }
      }
    } else if (id === 'green-apple' || isChili || isBunny) {
      var bx2 = isBunny ? 26 : (isChili ? 24.5 : 23), bw = isChili ? 12 : 10.5, bh = isChili ? 9 : 7;
      ctx.fillStyle = hexRgba(pal.blush[0], pal.blush[1]);
      ctx.beginPath(); ctx.ellipse(-bx2, 6 + bh * 0.5, bw * 0.5, bh * 0.5, 0, 0, Math.PI * 2); ctx.fill();
      ctx.beginPath(); ctx.ellipse(bx2, 6 + bh * 0.5, bw * 0.5, bh * 0.5, 0, 0, Math.PI * 2); ctx.fill();
    } else if (!isWatermelon && !isBanana && !isBass) {
      ctx.fillStyle = hexRgba(pal.blush[0], password ? Math.min(0.95, pal.blush[1] + 0.32) : pal.blush[1]);
      ctx.beginPath(); ctx.ellipse(-22.5, 9.8, password ? 6.5 : 5, password ? 3.8 : 2.8, 0, 0, Math.PI * 2); ctx.fill();
      ctx.beginPath(); ctx.ellipse(22.5, 9.8, password ? 6.5 : 5, password ? 3.8 : 2.8, 0, 0, Math.PI * 2); ctx.fill();
    }

    // Mouth
    ctx.lineCap = 'round'; ctx.lineJoin = 'round';
    var mouthY = isBunny ? 10.5 : 16.5;
    if (startle > 0.25) {
      var r = 3.4 + startle * 1.6;
      ctx.fillStyle = INK; ctx.beginPath(); ctx.ellipse(0, mouthY, r, r * 1.15, 0, 0, Math.PI * 2); ctx.fill();
      ctx.fillStyle = '#D9463F'; ctx.beginPath(); ctx.ellipse(0, mouthY + r * 0.6, r * 0.5, r * 0.45, 0, 0, Math.PI * 2); ctx.fill();
    } else if (starryExcited) {
      var beatOpen = 1 + (music > 0.35 ? Math.sin((state.musicPhase || 0) * 2) * 0.07 : 0);
      ctx.save(); ctx.translate(0, mouthY + 4.8); ctx.scale(1, beatOpen);
      var trM = function () {
        ctx.beginPath();
        ctx.moveTo(-13.2, -5.8);
        ctx.quadraticCurveTo(-1, -4, 11.2, -6.4);
        ctx.bezierCurveTo(17.8, 0.8, 16.8, 16.8, 1.6, 17.5);
        ctx.bezierCurveTo(-10.8, 18.2, -12.2, 5, -13.2, -5.8);
        ctx.closePath();
      };
      trM(); ctx.fillStyle = INK; ctx.fill();
      ctx.save(); trM(); ctx.clip();
      ctx.beginPath();
      ctx.moveTo(-10.5, 19);
      ctx.bezierCurveTo(-11.5, 4.5, -5.5, -0.5, -1.4, 3.6);
      ctx.bezierCurveTo(3.5, -3.2, 16, 0, 15, 17);
      ctx.closePath();
      ctx.fillStyle = '#E47D94'; ctx.fill();
      ctx.strokeStyle = INK; ctx.lineWidth = 1.5; ctx.stroke();
      ctx.restore();
      trM(); ctx.strokeStyle = INK; ctx.lineWidth = 3.0; ctx.stroke();
      ctx.beginPath(); ctx.moveTo(-16.8, -9.2); ctx.quadraticCurveTo(-15.6, -6.2, -12.6, -5.6); ctx.stroke();
      ctx.restore();
    } else if (fierceGrin) {
      ctx.save(); ctx.translate(1.5, mouthY + 1.5);
      var trT = function () {
        ctx.beginPath();
        ctx.moveTo(-11.2, 0.4);
        ctx.quadraticCurveTo(-0.2, -2, 10.6, -4.8);
        ctx.bezierCurveTo(13.8, -4.2, 14.4, 3.8, 11, 5.4);
        ctx.quadraticCurveTo(0.2, 7.4, -10.8, 4.8);
        ctx.bezierCurveTo(-13, 4, -13.2, 1.2, -11.2, 0.4);
        ctx.closePath();
      };
      trT(); ctx.fillStyle = '#FFFFFF'; ctx.fill();
      ctx.save(); trT(); ctx.clip();
      ctx.strokeStyle = INK; ctx.lineWidth = 1.8;
      ctx.beginPath(); ctx.moveTo(-12.5, 2.6); ctx.quadraticCurveTo(0.8, 1.8, 13.5, -0.4); ctx.stroke();
      ctx.restore();
      trT(); ctx.strokeStyle = INK; ctx.lineWidth = 3.1; ctx.stroke();
      ctx.restore();
    } else if (yawn > 0.04 && dizzy < 0.28) {
      var rr = 4 + yawn * 6, yy = mouthY + 0.5 + yawn;
      ctx.fillStyle = INK; ctx.beginPath(); ctx.ellipse(0, yy, rr, rr * 0.95, 0, 0, Math.PI * 2); ctx.fill();
      ctx.fillStyle = '#7A1E2B'; ctx.beginPath(); ctx.ellipse(0, yy, rr * 0.74, rr * 0.70, 0, 0, Math.PI * 2); ctx.fill();
      ctx.fillStyle = '#E8606B'; ctx.beginPath(); ctx.ellipse(0, yy + rr * 0.4, rr * 0.45, rr * 0.31, 0, 0, Math.PI * 2); ctx.fill();
    } else if (dizzy > 0.28) {
      ctx.strokeStyle = INK; ctx.lineWidth = 3.0;
      ctx.beginPath(); ctx.moveTo(-7.5, mouthY); ctx.bezierCurveTo(-4, mouthY - 3, 4, mouthY + 3.5, 7.5, mouthY); ctx.stroke();
    } else if (isWatermelon) {
      ctx.strokeStyle = INK; ctx.lineWidth = 3.3;
      var my = mouthY - 1.5;
      ctx.beginPath();
      ctx.moveTo(-17.5, my + 2.5);
      ctx.quadraticCurveTo(-13.2, my - 3.6, -8.8, my - 3.2);
      ctx.quadraticCurveTo(-4.4, my + 3.4, 0, my + 3);
      ctx.quadraticCurveTo(4.4, my - 3.6, 8.8, my - 3.2);
      ctx.quadraticCurveTo(13.2, my + 3.4, 17.5, my + 2.5);
      ctx.stroke();
    } else if (isBanana) {
      ctx.strokeStyle = INK; ctx.lineWidth = 3.5;
      ctx.beginPath(); ctx.moveTo(-15.5, mouthY - 4); ctx.quadraticCurveTo(1.5, mouthY + 8.5, 16.5, mouthY - 6); ctx.stroke();
      ctx.beginPath();
      ctx.moveTo(-1.5, mouthY + 1);
      ctx.bezierCurveTo(1, mouthY + 6.5, -1, mouthY + 13.5, -5.5, mouthY + 12.5);
      ctx.bezierCurveTo(-9.5, mouthY + 11.5, -5.5, mouthY + 4.5, -1.5, mouthY + 1);
      ctx.fillStyle = '#46C8FF'; ctx.fill();
      ctx.strokeStyle = INK; ctx.lineWidth = 1.8; ctx.stroke();
    } else if (isChili) {
      ctx.strokeStyle = INK; ctx.lineWidth = 3.6;
      ctx.beginPath(); ctx.moveTo(-10.5, mouthY - 2); ctx.quadraticCurveTo(-1, mouthY + 6.2, 8.5, mouthY - 1.5); ctx.stroke();
      ctx.beginPath(); ctx.moveTo(11.5, mouthY - 4.5); ctx.quadraticCurveTo(6.5, mouthY - 0.8, 10.5, mouthY + 3.2); ctx.stroke();
    } else if (isBass) {
      ctx.beginPath();
      ctx.moveTo(-11.5, mouthY + 2.5);
      ctx.quadraticCurveTo(1, mouthY - 1.5, 12, mouthY - 4.8);
      ctx.bezierCurveTo(14.2, mouthY - 3, 14, mouthY + 2.2, 11.2, mouthY + 3.2);
      ctx.quadraticCurveTo(0, mouthY + 4.2, -11.5, mouthY + 2.5);
      ctx.closePath();
      ctx.fillStyle = '#FFFFFF'; ctx.fill();
      ctx.strokeStyle = INK; ctx.lineWidth = 3.0; ctx.stroke();
    } else if (isApple || isStrawberry) {
      var lift = (happy ? 1.4 : 0) + (squint ? 1 : 0);
      ctx.strokeStyle = INK; ctx.lineWidth = 3.6;
      ctx.beginPath();
      ctx.moveTo(-6.8, mouthY - 2.6 - lift);
      ctx.quadraticCurveTo(-3.2, mouthY + 3.4 - lift, 0, mouthY + 3.2 - lift);
      ctx.quadraticCurveTo(3.2, mouthY + 3.4 - lift, 6.8, mouthY - 2.6 - lift);
      ctx.stroke();
    } else if (isPeach || isTwin) {
      var lift2 = (happy ? 1.4 : 0) + (squint ? 1 : 0);
      ctx.strokeStyle = INK; ctx.lineWidth = 3.5;
      ctx.beginPath(); ctx.moveTo(-6.5, mouthY - 2.4 - lift2); ctx.quadraticCurveTo(0, mouthY + 5.2 - lift2, 6.5, mouthY - 2.4 - lift2); ctx.stroke();
    } else if (isBunny) {
      // Cute bunny nose + Y-w smile
      ctx.fillStyle = '#F28AA8';
      ctx.beginPath(); ctx.ellipse(0, mouthY - 7.5, 4.2, 2.8, 0, 0, Math.PI * 2); ctx.fill();
      ctx.strokeStyle = INK; ctx.lineWidth = 2.8;
      ctx.beginPath(); ctx.moveTo(0, mouthY - 4.5); ctx.lineTo(0, mouthY + 1.5); ctx.stroke();
      ctx.beginPath();
      ctx.moveTo(-8.5, mouthY + 1.8); ctx.quadraticCurveTo(-4.2, mouthY + 7.2, 0, mouthY + 1.5);
      ctx.quadraticCurveTo(4.2, mouthY + 7.2, 8.5, mouthY + 1.8);
      ctx.stroke();
    } else {
      // Classic STAYREAL Bubu thick `ω` mouth!
      var lift3 = (happy ? 1.5 : 0) + (squint ? 1 : 0);
      ctx.strokeStyle = INK; ctx.lineWidth = 4.2;
      ctx.beginPath();
      ctx.moveTo(-14.0, mouthY - 1.4 - lift3);
      ctx.quadraticCurveTo(-7.2, mouthY + 7.2 - lift3, 0, mouthY - 0.6 - lift3);
      ctx.quadraticCurveTo(7.2, mouthY + 7.2 - lift3, 14.0, mouthY - 1.4 - lift3);
      ctx.stroke();
    }

    // Eyes
    var blink = clamp(state.blinkProgress || 0, 0, 1);
    var sleepClose = clamp((state.sleepiness || 0) * 1.15, 0, 1);
    var open = clamp(1 - Math.max(blink, sleepClose), 0, 1);
    var gazeX = clamp(state.eyeGazeX || 0, -1, 1) * 3.0;
    var gazeY = clamp(state.eyeGazeY || 0, -1, 1) * 3.2;
    var grow = hunt * 0.20 + startle * 0.12;
    var eyeSep = isBunny ? 16.5 : (isTwin ? 13.0 : 11.2);
    var whiteRX = (isTwin ? 9.6 : 8.8) + grow * 2.0;
    var whiteRY = (isTwin ? 11.8 : 13.8) + grow * 2.0;
    var calmWinkRight = (isChili || isBass) && !starryExcited && !fierceGrin && startle < 0.25 && dizzy < 0.28 && !happy && !squint && !sleeping && open > 0.25;

    var xs = [-eyeSep, eyeSep];
    for (var ei = 0; ei < 2; ei++) {
      var x = xs[ei];
      if (dizzy > 0.28) {
        ctx.save(); ctx.translate(x, -3);
        ctx.fillStyle = '#FFFFFF'; ctx.beginPath(); ctx.arc(0, 0, 9.4, 0, Math.PI * 2); ctx.fill();
        ctx.strokeStyle = 'rgba(30,26,24,0.35)'; ctx.lineWidth = 0.7; ctx.stroke();
        ctx.strokeStyle = INK; ctx.lineWidth = 2.0;
        var dir = x < 0 ? 1 : -1;
        ctx.beginPath();
        for (var st = 0; st <= 28; st++) {
          var tt = st / 28, ang = tt * Math.PI * 4 + (state.dizzyPhase || 0) * dir, rad = 1 + tt * 6.6;
          if (st === 0) ctx.moveTo(Math.cos(ang) * rad, Math.sin(ang) * rad);
          else ctx.lineTo(Math.cos(ang) * rad, Math.sin(ang) * rad);
        }
        ctx.stroke(); ctx.restore(); continue;
      }
      if (happy || squint) {
        ctx.save(); ctx.translate(x, -3);
        ctx.strokeStyle = INK; ctx.lineWidth = 3.4;
        ctx.beginPath(); ctx.moveTo(-7.5, 3); ctx.quadraticCurveTo(0, happy ? -6.5 : -4, 7.5, 3); ctx.stroke();
        ctx.restore(); continue;
      }
      if (open <= 0.25 || sleeping || password) {
        ctx.save(); ctx.translate(x, -1);
        ctx.strokeStyle = INK; ctx.lineWidth = 3.0;
        ctx.beginPath(); ctx.moveTo(-7, -3); ctx.quadraticCurveTo(0, 4.5, 7, -3); ctx.stroke();
        ctx.restore(); continue;
      }
      if (calmWinkRight && x > 0) {
        ctx.save(); ctx.translate(x + 1, -2);
        ctx.strokeStyle = INK; ctx.lineWidth = 3.6;
        ctx.beginPath();
        if (isBass) {
          ctx.moveTo(7.5, -5.5); ctx.quadraticCurveTo(0, -3, -6.5, 0); ctx.quadraticCurveTo(0, 3, 7.5, 5.5);
        } else {
          ctx.moveTo(-7.8, 1.5); ctx.quadraticCurveTo(0.2, -7.2, 8.2, 2.5);
        }
        ctx.stroke(); ctx.restore(); continue;
      }
      if (isBunny && !starryExcited) {
        var bx = x + gazeX * 0.85, by = -3 + gazeY * 0.85;
        var bRx = 6.2 + grow * 1.4, bRy = 9.4 + grow * 1.6;
        ctx.fillStyle = INK; ctx.beginPath(); ctx.ellipse(bx, by, bRx, bRy, 0, 0, Math.PI * 2); ctx.fill();
        ctx.fillStyle = 'rgba(255,255,255,0.92)'; ctx.beginPath(); ctx.ellipse(bx - bRx * 0.3, by - bRy * 0.36, 1.6, 2.0, 0, 0, Math.PI * 2); ctx.fill();
        if (open < 0.98) drawEyelid(ctx, bx, by, bRx, bRy, open, pal);
        continue;
      }

      // White embroidered eye oval
      ctx.save();
      ctx.shadowColor = 'rgba(0,0,0,0.20)'; ctx.shadowBlur = 1.4; ctx.shadowOffsetY = 0.8;
      ctx.fillStyle = '#FFFFFF';
      ctx.beginPath(); ctx.ellipse(x, -3, whiteRX, whiteRY, 0, 0, Math.PI * 2); ctx.fill();
      ctx.restore();

      ctx.save();
      ctx.beginPath(); ctx.ellipse(x, -3, whiteRX, whiteRY, 0, 0, Math.PI * 2); ctx.clip();
      var irisRX = (isTwin ? 6.2 : 5.2) + grow * 2.2, irisRY = (isTwin ? 7.8 : 8.8) + grow * 2.8;
      var icx = x + gazeX, icy = -3 + gazeY;
      var iCols = starryExcited ? [0x1D8DF2, 0x0857B8] : pal.iris;
      var ig = ctx.createLinearGradient(icx, icy - irisRY, icx, icy + irisRY);
      ig.addColorStop(0, hexRgba(iCols[0])); ig.addColorStop(1, hexRgba(iCols[1]));
      ctx.fillStyle = ig;
      ctx.beginPath(); ctx.ellipse(icx, icy, irisRX, irisRY, 0, 0, Math.PI * 2); ctx.fill();

      if (starryExcited) {
        var sp = 1 + Math.sin(t * 6.5 + (x < 0 ? 0 : 0.6)) * 0.08;
        var srx = irisRX * sp, sry = irisRY * 0.92 * sp;
        ctx.beginPath();
        for (var sk = 0; sk < 8; sk++) {
          var a = sk * (Math.PI / 4) - Math.PI / 2;
          var rm = (sk % 2 === 0) ? 1 : 0.40;
          var px = icx + Math.cos(a) * srx * rm, py = icy + Math.sin(a) * sry * rm;
          if (sk === 0) ctx.moveTo(px, py); else ctx.lineTo(px, py);
        }
        ctx.closePath();
        ctx.fillStyle = '#F5D61E'; ctx.fill();
        ctx.strokeStyle = 'rgba(200,148,0,0.85)'; ctx.lineWidth = 0.85; ctx.stroke();
      } else {
        var hcx = icx - irisRX * 0.38, hcy = icy - irisRY * 0.42, hr = 3.0 + grow * 1.2;
        var hg = ctx.createRadialGradient(hcx, hcy, 0, hcx, hcy, hr);
        hg.addColorStop(0, '#FFFFFF'); hg.addColorStop(1, 'rgba(255,255,255,0)');
        ctx.fillStyle = hg; ctx.beginPath(); ctx.arc(hcx, hcy, hr, 0, Math.PI * 2); ctx.fill();
      }
      var effOpen = (isWatermelon && !starryExcited && startle < 0.25 && anger < 0.20) ? Math.min(open, 0.58) : open;
      if (effOpen < 0.98) drawEyelid(ctx, x, -3, whiteRX, whiteRY, effOpen, pal);
      ctx.restore();
      ctx.strokeStyle = 'rgba(0,0,0,0.16)'; ctx.lineWidth = 0.7;
      ctx.beginPath(); ctx.ellipse(x, -3, whiteRX, whiteRY, 0, 0, Math.PI * 2); ctx.stroke();
    }

    // Brows
    var hideStub = starryExcited || happy || squint || sleeping || yawn > 0.12 || startle > 0.25;
    var showStub = pal.stubbornBrows && !hideStub;
    var angryBrows = anger > 0.15 ? Math.min(1, (anger - 0.15) / 0.5) : 0;
    if (dizzy < 0.28 && (showStub || angryBrows > 0.01)) {
      var fierce = angryBrows, alpha = showStub ? 1 : angryBrows, raise = (1 - alpha) * 3;
      for (var bi = 0; bi < 2; bi++) {
        var bx3 = xs[bi], sign = bx3 < 0 ? -1 : 1;
        var calmLift = (showStub && fierce <= 0.20) ? -2.2 : 0;
        var ox = bx3 + sign * 10, oy = -15.6 - fierce * 1.4 + raise + calmLift;
        var ix = bx3 - sign * 7.8, iy = -11.4 + fierce * 4.8 + raise * 1.2 + calmLift * 0.7;
        var cx2 = bx3 + sign * 1.2, cy2 = (oy + iy) * 0.5;
        ctx.save();
        ctx.globalAlpha = alpha;
        if (fierce > 0.20) {
          ctx.beginPath();
          ctx.moveTo(ox, oy - 10); ctx.lineTo(ix, iy - 12); ctx.lineTo(ix, iy);
          ctx.quadraticCurveTo(cx2, cy2, ox, oy); ctx.closePath();
          ctx.fillStyle = hexRgba(pal.top); ctx.fill();
        }
        ctx.strokeStyle = INK; ctx.lineWidth = 3.3 + fierce * 0.9;
        ctx.beginPath(); ctx.moveTo(ox, oy); ctx.quadraticCurveTo(cx2, cy2, ix, iy); ctx.stroke();
        ctx.restore();
      }
    }

    // 💢 Anger cross mark
    var angerShow = showAnger ? Math.max(0, anger - 0.15) / 0.85 : 0;
    if (angerShow > 0.01) {
      var pulse = 0.75 + 0.25 * Math.sin(t * 11);
      ctx.save(); ctx.translate(31, -29); ctx.scale(angerShow, angerShow);
      ctx.lineCap = 'round';
      var trAnger = function () {
        ctx.beginPath();
        for (var ak = 0; ak < 4; ak++) {
          var a = ak * (Math.PI / 2) + Math.PI / 4;
          var dx = Math.cos(a), dy = Math.sin(a), nx = -dy, ny = dx;
          ctx.moveTo(dx * 3, dy * 3);
          ctx.quadraticCurveTo(dx * 7 + nx * 2.4, dy * 7 + ny * 2.4, dx * 11, dy * 11);
        }
      };
      trAnger(); ctx.strokeStyle = '#FFFFFF'; ctx.lineWidth = 5.4; ctx.stroke();
      trAnger(); ctx.strokeStyle = 'rgba(232,28,46,' + (0.55 + 0.45 * pulse).toFixed(2) + ')'; ctx.lineWidth = 2.6; ctx.stroke();
      ctx.restore();
    }
  }

  function drawFace(ctx, head, state, pal, yawRad, pitchRad, scruffStartle) {
    ctx.save();
    ctx.translate(head.x, head.y);
    ctx.rotate(state.headTilt || 0);
    if (pal.id === 'shy-strawberry' || pal.id === 'little-chili') {
      drawFrontCalyx(ctx, state, pal, pal.id === 'little-chili', yawRad, pitchRad);
    }
    if (pal.id === 'cherry-twins') {
      var lieS = smoothstep(0, 1, clamp(state.lieIntensity || 0, 0, 1));
      var scruff = clamp(state.scruffDrag || 0, 0, 1);
      var cy = (12 - scruff * 6) + lieS * 5;
      for (var side = -1; side <= 1; side += 2) {
        var fp = projectHead3D(side * (26.5 - scruff * 2.5), cy, 22, yawRad * 0.65, pitchRad * 0.72);
        ctx.save();
        ctx.translate(fp.x, fp.y);
        ctx.scale(0.64 * Math.max(0.42, Math.cos(yawRad)), 0.64 * Math.max(0.58, Math.cos(pitchRad)));
        drawFaceUnit(ctx, state, pal, scruffStartle, true, side > 0);
        ctx.restore();
      }
      ctx.restore();
      return;
    }
    var faceX = pal.id === 'banana-bro' ? 3.5 : 0;
    var faceY = -5.5, faceScale = 1.0;
    if (pal.id === 'shy-strawberry') { faceY = 5.5; faceScale = 0.96; }
    else if (pal.id === 'watermelon-bro') { faceY = -9.5; faceScale = 0.96; }
    else if (pal.id === 'banana-bro') { faceY = 7.5; faceScale = 0.84; }
    else if (pal.id === 'little-chili') { faceY = 2.0; faceScale = 0.94; }
    else if (pal.id === 'bass-bro') { faceY = -1.5; faceScale = 0.92; }
    else if (pal.id === 'pure-bunny') { faceY = -7.5; faceScale = 0.98; }
    var fp2 = projectHead3D(faceX, faceY, 24, yawRad * 0.72, pitchRad * 0.78);
    ctx.translate(fp2.x, fp2.y);
    ctx.scale(faceScale * Math.max(0.35, Math.cos(yawRad)), faceScale * Math.max(0.55, Math.cos(pitchRad)));
    drawFaceUnit(ctx, state, pal, scruffStartle, false, true);
    ctx.restore();
  }

  // ---- Articulated Plush Arms & Round Paws ----
  function drawPlushArm(ctx, p0, p1, p2, wStart, wEnd, pal, outlineOnly) {
    var steps = 12, left = [], right = [];
    for (var i = 0; i <= steps; i++) {
      var u = i / steps, v = 1 - u;
      var x = v * v * p0.x + 2 * v * u * p1.x + u * u * p2.x;
      var y = v * v * p0.y + 2 * v * u * p1.y + u * u * p2.y;
      var tx = 2 * v * (p1.x - p0.x) + 2 * u * (p2.x - p1.x);
      var ty = 2 * v * (p1.y - p0.y) + 2 * u * (p2.y - p1.y);
      var tl = Math.hypot(tx, ty) || 1;
      var nx = -ty / tl, ny = tx / tl;
      var hw = (wStart + (wEnd - wStart) * u) * 0.5;
      left.push({ x: x + nx * hw, y: y + ny * hw });
      right.push({ x: x - nx * hw, y: y - ny * hw });
    }
    var trArm = function () {
      ctx.beginPath();
      ctx.moveTo(left[0].x, left[0].y);
      for (var k = 1; k < left.length; k++) ctx.lineTo(left[k].x, left[k].y);
      for (var k2 = right.length - 1; k2 >= 0; k2--) ctx.lineTo(right[k2].x, right[k2].y);
      ctx.closePath();
    };
    var pr = wEnd * 0.62;
    if (outlineOnly) {
      ctx.save();
      ctx.strokeStyle = '#FFFFFF';
      ctx.lineWidth = WHITE_OUTLINE_W * 2;
      ctx.lineJoin = 'round';
      trArm(); ctx.stroke();
      ctx.beginPath(); ctx.arc(p2.x, p2.y, pr, 0, Math.PI * 2); ctx.stroke();
      ctx.restore();
      return;
    }
    // Arm shading + wool fleece
    var minX = Math.min(p0.x, p1.x, p2.x) - wStart, maxX = Math.max(p0.x, p1.x, p2.x) + wStart;
    var minY = Math.min(p0.y, p1.y, p2.y) - wStart, maxY = Math.max(p0.y, p1.y, p2.y) + wStart;
    ctx.save();
    ctx.shadowColor = 'rgba(0,0,0,0.16)'; ctx.shadowBlur = 3.5; ctx.shadowOffsetY = 1.8;
    trArm(); ctx.fillStyle = hexRgba(pal.armMid); ctx.fill();
    ctx.restore();

    ctx.save();
    trArm(); ctx.clip();
    var ag = ctx.createLinearGradient(minX, minY, maxX, maxY);
    ag.addColorStop(0, hexRgba(pal.armTop));
    ag.addColorStop(0.58, hexRgba(pal.armMid));
    ag.addColorStop(1, hexRgba(pal.armBottom));
    ctx.fillStyle = ag; ctx.fillRect(minX, minY, maxX - minX, maxY - minY);
    drawPlushGrain(ctx, { x: minX, y: minY, w: maxX - minX, h: maxY - minY }, p0.x - (minX + maxX) * 0.5, p0.y - (minY + maxY) * 0.5, 1, 1, 0.72, 'soft-light');
    ctx.restore();

    // Puffy cotton paw ball
    ctx.save();
    ctx.beginPath(); ctx.arc(p2.x, p2.y, pr, 0, Math.PI * 2); ctx.clip();
    var pg = ctx.createRadialGradient(p2.x - pr * 0.28, p2.y - pr * 0.34, 0, p2.x, p2.y, pr * 1.15);
    pg.addColorStop(0, hexRgba(pal.armTop));
    pg.addColorStop(0.65, hexRgba(pal.armMid));
    pg.addColorStop(1, hexRgba(pal.armBottom));
    ctx.fillStyle = pg;
    ctx.fillRect(p2.x - pr - 2, p2.y - pr - 2, pr * 2 + 4, pr * 2 + 4);
    drawPlushGrain(ctx, { x: p2.x - pr, y: p2.y - pr, w: pr * 2, h: pr * 2 }, 0, 0, 1, 1, 0.70, 'soft-light');
    ctx.restore();
    ctx.save();
    ctx.strokeStyle = hexRgba(pal.armBottom, 0.42); ctx.lineWidth = 1.0;
    ctx.beginPath(); ctx.arc(p2.x, p2.y, pr - 0.5, 0, Math.PI * 2); ctx.stroke();
    ctx.restore();
  }

  function drawArms(ctx, seatX, seatY, state, pal, outlineOnly, holdingGamepad) {
    var lieS = smoothstep(0, 1, clamp(state.lieIntensity || 0, 0, 1));
    if (lieS > 0.76) return;
    var dizzy = clamp(state.dizzyVisual !== undefined ? state.dizzyVisual : (state.dizzyIntensity || 0), 0, 1);
    if (dizzy >= 0.48) return;
    var dizzyFade = 1 - smoothstep(0.34, 0.48, dizzy);
    if (outlineOnly && dizzy > 0.40) return;
    ctx.save();
    if (!outlineOnly && dizzyFade < 0.999) ctx.globalAlpha *= dizzyFade;
    var shX = 34.5;
    var sy = seatY - 22 + lieS * 10;
    var ls = { x: seatX - shX, y: sy };
    var rs = { x: seatX + shX, y: sy };
    var lPos = state.leftPaw || LEFT_PAW_REST;
    var rPos = state.rightPaw || RIGHT_PAW_REST;
    var lActive = state.leftPawActive || holdingGamepad || Math.hypot(lPos.x - LEFT_PAW_REST.x, lPos.y - LEFT_PAW_REST.y) > 5;
    var rActive = state.rightPawActive || holdingGamepad || Math.hypot(rPos.x - RIGHT_PAW_REST.x, rPos.y - RIGHT_PAW_REST.y) > 5;

    var lTip = lActive ? lPos : { x: seatX - 26, y: seatY + 1 + lieS * 6 };
    var rTip = rActive ? rPos : { x: seatX + 26, y: seatY + 1 + lieS * 6 };
    var lMid = { x: (ls.x + lTip.x) * 0.5 - (lActive ? 6 : 6), y: (ls.y + lTip.y) * 0.5 - (lActive ? 5 : 0) };
    var rMid = { x: (rs.x + rTip.x) * 0.5 + (rActive ? 6 : 6), y: (rs.y + rTip.y) * 0.5 - (rActive ? 5 : 0) };
    drawPlushArm(ctx, ls, lMid, lTip, 17.5, 14.2, pal, outlineOnly);
    drawPlushArm(ctx, rs, rMid, rTip, 17.5, 14.2, pal, outlineOnly);
    ctx.restore();
  }

  // ---- Straight Cylindrical Mayday Concert Lightstick + Blue-Sea Halo + Stars & Notes ----
  function drawStar4(ctx, x, y, size, color, rot) {
    ctx.save();
    ctx.translate(x, y); ctx.rotate(rot || 0);
    ctx.beginPath();
    for (var k = 0; k < 8; k++) {
      var a = k * (Math.PI / 4), r = (k % 2 === 0) ? size : size * 0.38;
      if (k === 0) ctx.moveTo(Math.cos(a) * r, Math.sin(a) * r);
      else ctx.lineTo(Math.cos(a) * r, Math.sin(a) * r);
    }
    ctx.closePath();
    ctx.fillStyle = color; ctx.fill();
    ctx.restore();
  }

  function drawEighthNote(ctx, x, y, size, color, rot) {
    ctx.save();
    ctx.translate(x, y); ctx.rotate(rot || 0);
    ctx.fillStyle = color; ctx.strokeStyle = color;
    ctx.lineWidth = Math.max(1.4, size * 0.16); ctx.lineCap = 'round';
    ctx.beginPath(); ctx.ellipse(-size * 0.14, size * 0.32, size * 0.32, size * 0.22, -0.25, 0, Math.PI * 2); ctx.fill();
    ctx.beginPath(); ctx.moveTo(size * 0.14, size * 0.30); ctx.lineTo(size * 0.14, -size * 0.58);
    ctx.quadraticCurveTo(size * 0.54, -size * 0.42, size * 0.48, -size * 0.08);
    ctx.stroke();
    ctx.restore();
  }

  function drawMaydayLightstick(ctx, center, state, pal) {
    var m = clamp(state.musicIntensity || 0, 0, 1);
    var pop = m * m * (3 - 2 * m);
    if (pop < 0.01) return;
    var phase = state.musicPhase || 0;
    var beat = 0.5 + 0.5 * Math.sin(phase * 2);
    var t = state.time || 0;
    var stickHex = pal.stick || 0x1EB8FF;
    var tubeHex = blendHex(stickHex, 0x7CE0FF, 0.30 + beat * 0.25, 1);

    var handX = center.x + 68, handY = center.y + 46;
    var sway = 0.24 + Math.sin(phase * 1.15) * 0.32 * pop;
    var totalH = 88, w = 13.6, handleH = 31;

    ctx.save();
    ctx.globalAlpha = pop;
    ctx.translate(handX, handY);
    ctx.rotate(sway);

    // 1. Soft blue-sea concert halo around the upper glowing tube
    var haloR = 38 + beat * 10;
    var hg = ctx.createRadialGradient(0, -totalH * 0.68, 2, 0, -totalH * 0.68, haloR);
    hg.addColorStop(0, hexRgba(stickHex, 0.62 + beat * 0.22));
    hg.addColorStop(0.55, hexRgba(stickHex, 0.22));
    hg.addColorStop(1, hexRgba(stickHex, 0));
    ctx.fillStyle = hg;
    ctx.beginPath(); ctx.arc(0, -totalH * 0.68, haloR, 0, Math.PI * 2); ctx.fill();

    // 2. White sticker rim for the 100% STRAIGHT cylindrical stick (no waist indentation!)
    ctx.save();
    roundedRectPath(ctx, -w * 0.5, -totalH, w, totalH, w * 0.5);
    ctx.strokeStyle = '#FFFFFF';
    ctx.lineWidth = 4.6;
    ctx.stroke();
    ctx.restore();

    // 3. Straight glowing upper tube (clipped cleanly inside straight cylinder!)
    ctx.save();
    roundedRectPath(ctx, -w * 0.5, -totalH, w, totalH, w * 0.5);
    ctx.clip();
    // Upper glowing Mayday tube
    var tg = ctx.createLinearGradient(-w * 0.5, 0, w * 0.5, 0);
    tg.addColorStop(0, hexRgba(stickHex, 0.96));
    tg.addColorStop(0.38, '#E0F7FF');
    tg.addColorStop(0.68, tubeHex);
    tg.addColorStop(1, hexRgba(stickHex, 0.92));
    ctx.fillStyle = tg;
    ctx.fillRect(-w * 0.5, -totalH, w, totalH - handleH);
    // Straight white cylindrical handle (exact same width `w` — zero indentation!)
    var hdg = ctx.createLinearGradient(-w * 0.5, 0, w * 0.5, 0);
    hdg.addColorStop(0, '#DCE4EE');
    hdg.addColorStop(0.35, '#FFFFFF');
    hdg.addColorStop(0.85, '#E4EBF2');
    hdg.addColorStop(1, '#CBD5E1');
    ctx.fillStyle = hdg;
    ctx.fillRect(-w * 0.5, -handleH, w, handleH);
    // Silver collar ring separating glowing tube & white handle
    ctx.fillStyle = '#94A3B8';
    ctx.fillRect(-w * 0.5, -handleH - 2.2, w, 3.6);
    // Crisp blue 'M' badge on the straight white handle
    ctx.fillStyle = hexRgba(stickHex, 0.95);
    ctx.beginPath(); ctx.arc(0, -handleH * 0.52, 4.6, 0, Math.PI * 2); ctx.fill();
    ctx.strokeStyle = '#FFFFFF'; ctx.lineWidth = 1.25; ctx.lineCap = 'round'; ctx.lineJoin = 'round';
    ctx.beginPath();
    ctx.moveTo(-2.5, -handleH * 0.52 + 1.8); ctx.lineTo(-2.1, -handleH * 0.52 - 1.9);
    ctx.lineTo(0, -handleH * 0.52 + 0.5);
    ctx.lineTo(2.1, -handleH * 0.52 - 1.9); ctx.lineTo(2.5, -handleH * 0.52 + 1.8);
    ctx.stroke();
    // Subtle cylindrical gloss streak on tube
    ctx.fillStyle = 'rgba(255,255,255,0.45)';
    roundedRectPath(ctx, -w * 0.28, -totalH + 6, 2.2, totalH - handleH - 12, 1.1);
    ctx.fill();
    ctx.restore();

    // Crisp outer rim
    roundedRectPath(ctx, -w * 0.5, -totalH, w, totalH, w * 0.5);
    ctx.strokeStyle = 'rgba(28,36,54,0.68)';
    ctx.lineWidth = 1.35;
    ctx.stroke();

    // Top twinkle star
    drawStar4(ctx, 0, -totalH + 6, 5.2 + beat * 1.4, 'rgba(255,255,255,' + (0.65 + beat * 0.35).toFixed(2) + ')', t * 1.6);

    // 4 rising sky-blue notes & stars
    for (var i = 0; i < 4; i++) {
      var a = phase * 0.9 + i * (Math.PI * 0.5);
      var rise = (t * 22 + i * 12) % 44;
      var nx = Math.sin(a) * 18 + (i % 2 === 0 ? 10 : -10);
      var ny = -totalH * 0.84 - rise;
      var fade = Math.sin((rise / 44) * Math.PI);
      if (i % 2 === 0) drawEighthNote(ctx, nx, ny, 9.5, hexRgba(stickHex, 0.95 * fade), Math.sin(a) * 0.3);
      else drawStar4(ctx, nx, ny, 4.4, 'rgba(255,255,255,' + (0.9 * fade).toFixed(2) + ')', a);
    }
    ctx.restore();
  }

  // ---- Scruff-Lifted Plush Scene ----
  function drawScruffScene(ctx, state, pal, th, scruff) {
    var deskAlpha = 1 - smoothstep(0, 0.55, scruff);
    if (deskAlpha > 0.01) {
      ctx.save();
      ctx.globalAlpha = deskAlpha;
      ctx.translate(0, scruff * 26);
      drawMouse(ctx, state, th);
      drawKeyboard(ctx, state, th, hexRgb(pal.stick));
      ctx.restore();
    }
    var swing = clamp(state.scruffSwing || 0, -0.55, 0.55);
    var head = { x: SEAT_ANCHOR.x + (state.bodyShiftX || 0), y: 122 - scruff * 10 };
    var yawRad = (state.headYaw || 0) * RIG.yawPerUnit * 0.5;
    var pitchRad = (state.headPitch || 0) * RIG.pitchPerUnit * 0.5;
    var t = state.time || 0;

    ctx.save();
    ctx.translate(head.x, head.y - 42);
    ctx.rotate(swing * 0.32);
    ctx.translate(-head.x, -(head.y - 42));

    // White outline pass
    drawTopAccessory(ctx, head, state, pal, true, yawRad, pitchRad, 0.35, 0);
    drawScruffBody(ctx, head, state, pal, true);
    // Dangling arms outline
    var sway = Math.sin(t * 4.5) * 6 + swing * 18;
    var ls = { x: head.x - 32, y: head.y + 18 }, rs = { x: head.x + 32, y: head.y + 18 };
    var lt = { x: head.x - 38 + sway, y: head.y + 62 }, rt = { x: head.x + 38 + sway, y: head.y + 62 };
    drawPlushArm(ctx, ls, { x: (ls.x + lt.x) * 0.5 - 3, y: (ls.y + lt.y) * 0.5 }, lt, 15, 12.5, pal, true);
    drawPlushArm(ctx, rs, { x: (rs.x + rt.x) * 0.5 + 3, y: (rs.y + rt.y) * 0.5 }, rt, 15, 12.5, pal, true);

    // Fill pass
    drawTopAccessory(ctx, head, state, pal, false, yawRad, pitchRad, 0.35, 0);
    drawScruffBody(ctx, head, state, pal, false);
    drawPlushArm(ctx, ls, { x: (ls.x + lt.x) * 0.5 - 3, y: (ls.y + lt.y) * 0.5 }, lt, 15, 12.5, pal, false);
    drawPlushArm(ctx, rs, { x: (rs.x + rt.x) * 0.5 + 3, y: (rs.y + rt.y) * 0.5 }, rt, 15, 12.5, pal, false);
    drawFace(ctx, head, state, pal, yawRad, pitchRad, scruff);
    drawMaydayLightstick(ctx, head, state, pal);
    ctx.restore();
  }

  function drawScruffBody(ctx, head, state, pal, outlineOnly) {
    var topY = -43.5, botY = 58, w = 46.5;
    if (pal.id === 'watermelon-bro') { topY = -37; botY = 52; w = 55; }
    else if (pal.id === 'banana-bro') { topY = -38; botY = 54; w = 56; }
    else if (pal.id === 'cherry-twins') { topY = -26; botY = 46; w = 54; }
    else if (pal.id === 'bass-bro') { topY = -40; botY = 58; w = 49; }
    else if (pal.id === 'little-chili') { topY = -43; botY = 62; w = 44; }
    else if (pal.id === 'shy-strawberry') { topY = -42; botY = 59; w = 47; }

    ctx.save();
    ctx.translate(head.x, head.y);
    if (pal.id === 'cherry-twins') {
      var rx = w * 0.54, ry = 31, cy = botY - ry, sep = rx * 0.87;
      for (var s = -1; s <= 1; s += 2) {
        ctx.save(); ctx.translate(s * sep, 0);
        var tr = function () { traceBallPath(ctx, cy - ry, cy + ry, rx, 0); };
        if (outlineOnly) { tr(); ctx.strokeStyle = '#FFFFFF'; ctx.lineWidth = WHITE_OUTLINE_W * 2; ctx.stroke(); }
        else fillVelvet(ctx, tr, { x: -rx, y: cy - ry, w: rx * 2, h: ry * 2 }, { top: pal.top, mid: pal.mid, bottom: pal.bottom }, 0, 0, 1, 1, s > 0);
        ctx.restore();
      }
      ctx.restore();
      return;
    }
    var tr2 = function () { traceBodyById(ctx, pal.id, topY, botY, w, 0); };
    if (outlineOnly) {
      tr2(); ctx.strokeStyle = '#FFFFFF'; ctx.lineWidth = WHITE_OUTLINE_W * 2; ctx.lineJoin = 'round'; ctx.stroke();
    } else if (pal.id === 'watermelon-bro') {
      drawWatermelonInterior(ctx, topY, botY, w, 0, pal, 0, 0, 1, 1);
    } else {
      fillVelvet(ctx, tr2, { x: -w * 1.05, y: topY, w: w * 2.1, h: botY - topY }, { top: pal.top, mid: pal.mid, bottom: pal.bottom, edge: pal.id === 'pure-bunny' ? pal.bottom : pal.mid }, 0, 0, 1, 1, false);
      ctx.save(); tr2(); ctx.clip();
      drawCharacterBodyDetails(ctx, pal.id, topY, botY, w, 0, pal, 0, 0);
      ctx.restore();
    }
    ctx.restore();
  }

  // ---- Sleep Zzz Bubbles ----
  function drawSleepZzz(ctx, head, state) {
    var sl = clamp(state.sleepiness || 0, 0, 1);
    if (sl < 0.72) return;
    var a = smoothstep(0.72, 0.95, sl);
    var t = state.time || 0;
    ctx.save();
    for (var i = 0; i < 3; i++) {
      var ph = (t * 0.45 + i * 0.33) % 1;
      var x = head.x + 36 + ph * 18 + Math.sin(ph * 6) * 3;
      var y = head.y - 18 - ph * 38;
      var fade = Math.sin(ph * Math.PI) * a;
      ctx.globalAlpha = fade;
      ctx.font = '900 ' + Math.round(11 + ph * 6) + 'px -apple-system, sans-serif';
      ctx.strokeStyle = '#FFFFFF'; ctx.lineWidth = 3.2; ctx.lineJoin = 'round';
      ctx.strokeText('Z', x, y);
      ctx.fillStyle = '#0EA5E9';
      ctx.fillText('Z', x, y);
    }
    ctx.restore();
  }

  function drawSparklesAndBadges(ctx, state) {
    if (state.sparkles && state.sparkles.length) {
      ctx.save();
      for (var i = 0; i < state.sparkles.length; i++) {
        var sp = state.sparkles[i];
        var t = clamp(sp.age / Math.max(0.01, sp.lifetime), 0, 1);
        var a = Math.sin(t * Math.PI);
        var r = (sp.size || 6) * (1.15 + 0.35 * a);
        ctx.save();
        ctx.globalAlpha = Math.min(1, a * 1.15);
        ctx.translate(sp.x, sp.y);
        ctx.rotate((t - 0.5) * 0.8);
        var hg = ctx.createRadialGradient(0, 0, 0, 0, 0, r * 1.7);
        hg.addColorStop(0, 'rgba(255,214,46,0.45)');
        hg.addColorStop(1, 'rgba(255,214,46,0)');
        ctx.fillStyle = hg;
        ctx.beginPath(); ctx.arc(0, 0, r * 1.7, 0, Math.PI * 2); ctx.fill();
        drawStar4(ctx, 0, 0, r + 2.0, '#FFFFFF', 0);
        drawStar4(ctx, 0, 0, r + 0.7, '#D97706', 0);
        drawStar4(ctx, 0, 0, r - 0.4, '#FFD62E', 0);
        ctx.fillStyle = 'rgba(255,255,255,0.92)';
        ctx.beginPath(); ctx.arc(0, 0, r * 0.22, 0, Math.PI * 2); ctx.fill();
        ctx.restore();
      }
      ctx.restore();
    }
    if (state.floatingBadges && state.floatingBadges.length) {
      ctx.save();
      ctx.font = '800 9.5px -apple-system, BlinkMacSystemFont, sans-serif';
      ctx.textAlign = 'center';
      ctx.textBaseline = 'middle';
      for (var j = 0; j < state.floatingBadges.length; j++) {
        var b = state.floatingBadges[j];
        var bt = clamp(b.age / Math.max(0.01, b.lifetime), 0, 1);
        var ba = bt < 0.15 ? (bt / 0.15) : (1 - (bt - 0.15) / 0.85);
        if (ba <= 0.02) continue;
        var tw = Math.max(18, ctx.measureText(b.label).width + 11);
        ctx.save();
        ctx.globalAlpha = ba;
        ctx.translate(b.x, b.y);
        roundedRectPath(ctx, -tw * 0.5, -8.5, tw, 17, 6);
        ctx.fillStyle = '#FFFFFF';
        ctx.fill();
        ctx.strokeStyle = '#1C1917';
        ctx.lineWidth = 1.4;
        ctx.stroke();
        ctx.fillStyle = '#1C1917';
        ctx.fillText(b.label, 0, 0.5);
        ctx.restore();
      }
      ctx.restore();
    }
  }

  // ---- Orbiting Dizzy Halo Stars (matches desktop CatRenderer.swift 1:1!) ----
  function drawDizzyStars(ctx, worldHeadX, worldHeadY, state, dizzy, dizzyFall) {
    if (dizzy < 0.12) return;
    var dAlpha = Math.min(1, (dizzy - 0.10) / 0.22);
    var starLift = 42 + dizzyFall * 10;
    var ph = state.dizzyPhase || 0;
    ctx.save();
    ctx.translate(worldHeadX, worldHeadY - starLift);
    // Subtle tilted halo ring
    ctx.strokeStyle = 'rgba(255,214,46,' + (0.42 * dAlpha).toFixed(2) + ')';
    ctx.lineWidth = 1.6;
    ctx.setLineDash([4, 4]);
    ctx.beginPath();
    ctx.ellipse(0, 0, 27, 8, -0.08, 0, Math.PI * 2);
    ctx.stroke();
    ctx.setLineDash([]);
    // 3 orbiting bright golden stars with crisp dark/white outline
    for (var i = 0; i < 3; i++) {
      var a = ph * 0.85 + i * ((Math.PI * 2) / 3);
      var sx = Math.cos(a) * 27;
      var sy = Math.sin(a) * 8;
      var depth = 0.78 + 0.28 * ((Math.sin(a) + 1) * 0.5);
      var sz = 6.2 * depth;
      ctx.save();
      ctx.globalAlpha = dAlpha * (0.7 + 0.3 * depth);
      drawStar4(ctx, sx, sy, sz + 1.8, '#FFFFFF', a * 1.2);
      drawStar4(ctx, sx, sy, sz, '#FFD426', a * 1.2);
      ctx.restore();
    }
    ctx.restore();
  }

  // ---- Shy Eye-Covering Paws (passwordFieldFocused / coverEyes 0..1) ----
  function drawCoverEyesPaws(ctx, seatX, seatY, head, state, pal, coverP) {
    if (coverP < 0.01) return;
    var s = coverP * coverP * (3 - 2 * coverP);
    var ls = { x: seatX - 34.5, y: seatY - 22 };
    var rs = { x: seatX + 34.5, y: seatY - 22 };
    var lRest = { x: seatX - 26, y: seatY + 1 };
    var rRest = { x: seatX + 26, y: seatY + 1 };
    var lEye = { x: head.x - 13.5, y: head.y - 12.5 };
    var rEye = { x: head.x + 13.5, y: head.y - 12.5 };
    var lTip = { x: lRest.x + (lEye.x - lRest.x) * s, y: lRest.y + (lEye.y - lRest.y) * s };
    var rTip = { x: rRest.x + (rEye.x - rRest.x) * s, y: rRest.y + (rEye.y - rRest.y) * s };
    var lMid = { x: (ls.x + lTip.x) * 0.5 - 10 * s, y: (ls.y + lTip.y) * 0.5 + 3 };
    var rMid = { x: (rs.x + rTip.x) * 0.5 + 10 * s, y: (rs.y + rTip.y) * 0.5 + 3 };
    // Soft plush drop-shadow only (no stark white sticker seam cutting across the doll's own cheeks!)
    drawPlushArm(ctx, ls, lMid, lTip, 16.5, 16.5, pal, false);
    drawPlushArm(ctx, rs, rMid, rTip, 16.5, 16.5, pal, false);
  }

  // ---- Head-Butt Skin-Swap Choreography (new doll trots in from left & knocks old doll flying off right!) ----
  function drawDollBodyUnit(ctx, seatX, seatY, head, state, pal, yawRad, pitchRad, holdingGamepad, forceStartle) {
    var coverP = clamp(state.coverEyes || 0, 0, 1);
    // Pass 1: White sticker outline
    drawTopAccessory(ctx, head, state, pal, true, yawRad, pitchRad, state.earFold || 0, (state.earTwitch || 0) * 0.045);
    drawSilhouette(ctx, seatX, seatY, head, state, pal, true);
    if (coverP < 0.02) drawArms(ctx, seatX, seatY, state, pal, true, holdingGamepad);

    // Pass 2: Coral-fleece plush layers
    drawTopAccessory(ctx, head, state, pal, false, yawRad, pitchRad, state.earFold || 0, (state.earTwitch || 0) * 0.045);
    drawSilhouette(ctx, seatX, seatY, head, state, pal, false);
    if (coverP < 0.02) {
      if (holdingGamepad) {
        drawArms(ctx, seatX, seatY, state, pal, false, true);
        drawGamepad(ctx, seatX, state, pal.stick);
      } else {
        drawArms(ctx, seatX, seatY, state, pal, false, false);
      }
    }
    drawFace(ctx, head, state, pal, yawRad, pitchRad, forceStartle || 0);
    if (coverP >= 0.02) drawCoverEyesPaws(ctx, seatX, seatY, head, state, pal, coverP);
    drawMaydayLightstick(ctx, head, state, pal);
    drawSleepZzz(ctx, head, state);
  }

  function drawSkinSwapImpact(ctx, x, y, k) {
    if (k <= 0.01 || k >= 1) return;
    var a = 1 - k;
    var rad = 14 + k * 28;
    ctx.save();
    ctx.translate(x, y);
    ctx.globalAlpha = a;
    // Comic burst ring
    ctx.strokeStyle = '#FFFFFF';
    ctx.lineWidth = 5 * (1 - k * 0.6);
    ctx.beginPath(); ctx.arc(0, 0, rad * 0.72, 0, Math.PI * 2); ctx.stroke();
    ctx.strokeStyle = '#FF6B1A';
    ctx.lineWidth = 2.4 * (1 - k * 0.5);
    ctx.beginPath(); ctx.arc(0, 0, rad * 0.72, 0, Math.PI * 2); ctx.stroke();
    // 6 radial comic impact sparks
    for (var i = 0; i < 6; i++) {
      var ang = i * (Math.PI / 3) + 0.35;
      drawStar4(ctx, Math.cos(ang) * rad, Math.sin(ang) * rad, 5.5 * (1 - k * 0.4), i % 2 === 0 ? '#FFD22E' : '#FF6B1A', ang);
    }
    ctx.restore();
  }

  // ---- Main Entry Point: drawMojoLiveScene(ctx, dollId, state, opts) ----
  function drawMojoLiveScene(ctx, dollId, state, opts) {
    var options = opts || {};
    var pal = getPal(dollId);
    var th = KB_THEMES[options.kbTheme] || KB_THEMES.maydayBlueSea;
    var scruff = clamp(state.scruffDrag || 0, 0, 1);

    ctx.save();
    ctx.setTransform(1, 0, 0, 1, 0, 0);
    ctx.clearRect(0, 0, ctx.canvas.width, ctx.canvas.height);
    ctx.scale(ctx.canvas.width / 360, ctx.canvas.height / 320);

    if (scruff > 0.04) {
      drawScruffScene(ctx, state, pal, th, scruff);
      drawSparklesAndBadges(ctx, state);
      ctx.restore();
      return;
    }

    var t = state.time || 0;
    var breath = Math.sin(t * 2.1) * 1.6;
    var lie = clamp(state.lieIntensity || 0, 0, 1);
    var lieS = lie * lie * (3 - 2 * lie);
    var dizzy = clamp(state.dizzyVisual !== undefined ? state.dizzyVisual : (state.dizzyIntensity || 0), 0, 1);
    var dizzyFallRaw = clamp((dizzy - 0.38) / 0.58, 0, 1);
    var dizzyFall = dizzyFallRaw * dizzyFallRaw * (3 - 2 * dizzyFallRaw);
    var preWobble = clamp((dizzy - 0.08) / 0.30, 0, 1) * (1 - dizzyFall);
    var fallAngle = -dizzyFall * 1.44 + Math.sin(t * 9.5) * 0.16 * preWobble;
    var fallShiftX = dizzyFall * 46.0;
    var fallShiftY = dizzyFall * 16.0;

    var anger = clamp(state.angerIntensity || 0, 0, 1);
    var angerShakeX = anger > 0.12 && dizzy < 0.2 ? Math.sin(t * 46) * 2.4 * anger : 0;

    var seatX = SEAT_ANCHOR.x + (state.bodyShiftX || 0) + angerShakeX;
    var seatY = SEAT_ANCHOR.y + lieS * 10;
    var head = {
      x: seatX + (state.bodyTilt || 0) * 32 + (state.headYaw || 0) * RIG.headShiftPerYaw - lieS * 3,
      y: 178 + (state.headOffsetY || 0) + (state.headPitch || 0) * 4.8 + breath * 1.1 + lieS * 28
    };
    var holdingGamepad = !!(KR.holdsGamepad && KR.holdsGamepad(state));
    var yawRad = (state.headYaw || 0) * RIG.yawPerUnit;
    var pitchRad = (state.headPitch || 0) * RIG.pitchPerUnit;

    if (!holdingGamepad) {
      drawMouse(ctx, state, th);
      drawKeyboard(ctx, state, th, hexRgb(pal.stick));
    }

    // ---- Iconic KuroCat Head-Butt Skin Swap Animation! ----
    var swap = state.skinSwap;
    if (swap && swap.fromId && swap.fromId !== dollId && !holdingGamepad) {
      var el = swap.elapsed || 0;
      var impactT = 0.36;
      var oldPal = getPal(swap.fromId);

      // 1. Old doll: sits until impactT, then gets launched spinning & flying off the right edge!
      if (el < 0.92) {
        var flyK = clamp((el - impactT) / 0.56, 0, 1);
        var ox = flyK > 0 ? (flyK * flyK * 230 + flyK * 40) : 0;
        var oy = flyK > 0 ? (-Math.sin(flyK * Math.PI) * 58 + flyK * 28) : 0;
        var orot = flyK > 0 ? flyK * 2.4 : 0;
        var oAlpha = flyK > 0.65 ? clamp(1 - (flyK - 0.65) / 0.35, 0, 1) : 1;
        ctx.save();
        ctx.globalAlpha = oAlpha;
        ctx.translate(seatX + ox, seatY + oy);
        ctx.rotate(orot);
        ctx.translate(-seatX, -seatY);
        drawDollBodyUnit(ctx, seatX, seatY, head, state, oldPal, flyK > 0 ? 0.25 : 0, 0, false, flyK > 0 ? 1.0 : 0);
        ctx.restore();
      }

      // 2. New doll: trots/hops in from the left edge, head-butts at impactT, bounces into seat!
      var nx = 0, ny = 0, nrot = 0, nsx = 1, nsy = 1;
      if (el < impactT) {
        var runK = clamp(el / impactT, 0, 1);
        var easeIn = runK * runK;
        nx = -175 * (1 - easeIn);
        ny = -Math.abs(Math.sin(runK * Math.PI * 3)) * 12;
        nrot = 0.16 * (1 - runK * 0.3);
      } else {
        var setK = clamp((el - impactT) / 0.45, 0, 1);
        var damp = Math.exp(-setK * 6.5) * Math.cos(setK * Math.PI * 3);
        nx = -14 * Math.exp(-setK * 7);
        nsx = 1 + damp * 0.14;
        nsy = 1 - damp * 0.14;
        nrot = 0.10 * Math.exp(-setK * 7);
      }
      ctx.save();
      ctx.translate(seatX + nx, seatY + ny);
      ctx.rotate(nrot);
      ctx.scale(nsx, nsy);
      ctx.translate(-seatX, -seatY);
      drawDollBodyUnit(ctx, seatX, seatY, head, state, pal, el < impactT ? 0.38 : yawRad, pitchRad, false, 0);
      ctx.restore();

      // 3. Comic impact burst right at collision!
      if (el >= impactT && el < impactT + 0.36) {
        drawSkinSwapImpact(ctx, seatX + 18, head.y - 6, (el - impactT) / 0.36);
      }
      drawSparklesAndBadges(ctx, state);
      ctx.restore();
      return;
    }

    ctx.save();
    if (Math.abs(fallAngle) > 0.001 || Math.abs(fallShiftX) > 0.1 || Math.abs(fallShiftY) > 0.1) {
      ctx.translate(seatX + fallShiftX, seatY + fallShiftY);
      ctx.rotate(fallAngle);
      ctx.translate(-seatX, -seatY);
    }

    drawDollBodyUnit(ctx, seatX, seatY, head, state, pal, yawRad, pitchRad, holdingGamepad, 0);

    ctx.restore();
    // Draw orbiting dizzy stars in world space right above the collapsed head!
    if (dizzy > 0.12) {
      var relX = head.x - seatX, relY = head.y - seatY;
      var wHeadX = seatX + fallShiftX + relX * Math.cos(fallAngle) - relY * Math.sin(fallAngle);
      var wHeadY = seatY + fallShiftY + relX * Math.sin(fallAngle) + relY * Math.cos(fallAngle);
      drawDizzyStars(ctx, wHeadX, wHeadY, state, dizzy, dizzyFall);
    }
    drawSparklesAndBadges(ctx, state);
    ctx.restore();
  }

  function hitTestMojo(pos, state) {
    var lieS = smoothstep(0, 1, clamp((state && state.lieIntensity) || 0, 0, 1));
    var cx = SEAT_ANCHOR.x + ((state && state.bodyShiftX) || 0);
    var cy = 178 + lieS * 26;
    var dx = (pos.x - cx) / 62;
    var dy = (pos.y - cy) / 68;
    if (dx * dx + dy * dy <= 1.0) return pos.y < cy + 8 ? 'head' : 'body';
    return null;
  }

  global.MojoLiveRenderer = {
    DOLL_PALETTES: DOLL_PALETTES,
    DOLL_IDS: Object.keys(DOLL_PALETTES),
    drawScene: drawMojoLiveScene,
    hitTest: hitTestMojo,
    getPalette: getPal
  };
})(window);
