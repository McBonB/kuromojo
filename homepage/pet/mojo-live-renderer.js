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

  // ---- 8 User-Approved 1:1 STAYREAL MOJO FAMILY Palettes & Metadata ----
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
    'acoustic-guitar': {
      no: '03', zh: '木吉他弟', en: 'Acoustic Guitar',
      top: 0xFFD23A, mid: 0xF49E0E, bottom: 0xC66E04,
      leaf: [0x8E5D3E, 0x663E25, 0x3F2313],
      stem: [0x784B30, 0x52301B, 0x361C0E],
      blush: [0xFF8C52, 0.36], iris: [0x16A64E, 0x066B2E],
      stick: 0x34D399
    },
    'bass-bro': {
      no: '04', zh: '律动人心·贝斯弟', en: 'Bass Bro',
      top: 0xCE1032, mid: 0xA40824, bottom: 0x6E0416,
      leaf: [0x28262C, 0x17161A, 0x0B0A0E],
      blush: [0xFF6B86, 0.38], iris: [0x168BF6, 0x095BC4],
      stick: 0x3B82F6
    },
    'golden-shrimp': {
      no: '05', zh: '窝心暖暖·金多虾', en: 'Golden Shrimp',
      top: 0xFFE03E, mid: 0xFFC416, bottom: 0xE29606,
      leaf: [0xFA4C3A, 0xDE2618, 0xA4120A],
      blush: [0xFF8832, 0.42], iris: [0x1E1C1E, 0x0B0A0C],
      stick: 0xFF9F1C
    },
    'green-apple': {
      no: '06', zh: '野蛮甜·青苹果', en: 'Sweet Green Apple',
      top: 0x8EE82E, mid: 0x66C416, bottom: 0x3D9008,
      leaf: [0x34965A, 0x1F7442, 0x114B28],
      stem: [0x845638, 0x5E3820, 0x3C2010],
      blush: [0xF0A414, 0.96], iris: [0x1E1C1E, 0x0B0A0C],
      stick: 0x4ADE80
    },
    'banana-bro': {
      no: '07', zh: '四处流香·香蕉哥', en: 'Banana Bro',
      top: 0xFFE648, mid: 0xF8C81C, bottom: 0xD89A08,
      leaf: [0x7C634A, 0x5C4734, 0x3D2E20],
      stem: [0x7C634A, 0x5C4734, 0x3D2E20],
      blush: [0xFF9666, 0.38], iris: [0x1E1C1E, 0x0B0A0C],
      stick: 0xFACC15
    },
    'watermelon-bro': {
      no: '08', zh: '紧张西西·西瓜哥', en: 'Watermelon Bro',
      top: 0xFA383C, mid: 0xDE1E24, bottom: 0xAE0D16,
      leaf: [0x88E8A6, 0x5FD484, 0x36A45A],
      arm: [0x88E8A6, 0x5FD484, 0x36A45A],
      blush: [0xFF8C94, 0.30], iris: [0x1E1C1E, 0x0B0A0C],
      stick: 0x22C55E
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

  function traceRealApplePath(ctx, topY, botY, w, lieS) {
    var h = botY - topY;
    var dimpleY = topY + h * (0.034 - lieS * 0.012);
    var cheekY = topY + h * (0.48 + lieS * 0.04);
    ctx.beginPath();
    ctx.moveTo(0, dimpleY);
    ctx.bezierCurveTo(w * 0.15, dimpleY, w * 0.28, topY, w * 0.44, topY);
    ctx.bezierCurveTo(w * 0.78, topY, w * 1.02, topY + h * 0.22, w * 1.01, cheekY);
    ctx.bezierCurveTo(w * 1.00, topY + h * 0.78, w * 0.56, botY + 1, 0, botY);
    ctx.bezierCurveTo(-w * 0.56, botY + 1, -w * 1.00, topY + h * 0.78, -w * 1.01, cheekY);
    ctx.bezierCurveTo(-w * 1.02, topY + h * 0.22, -w * 0.78, topY, -w * 0.44, topY);
    ctx.bezierCurveTo(-w * 0.28, topY, -w * 0.15, dimpleY, 0, dimpleY);
    ctx.closePath();
  }

  function traceWatermelonPath(ctx, topY, botY, w, lieS) {
    var h = botY - topY;
    var topMidY = topY + h * (0.04 + lieS * 0.05);
    var cornerY = topMidY + h * 0.14;
    var drop = botY - cornerY;
    ctx.beginPath();
    ctx.moveTo(-w * 0.90, topMidY + 1.5);
    ctx.quadraticCurveTo(0, topMidY - 2.5, w * 0.90, topMidY + 1.5);
    ctx.bezierCurveTo(w * 0.99, topMidY + 2, w * 1.01, cornerY - 4, w, cornerY);
    ctx.bezierCurveTo(w * 0.99, cornerY + drop * 0.56, w * 0.55, botY, 0, botY);
    ctx.bezierCurveTo(-w * 0.55, botY, -w * 0.99, cornerY + drop * 0.56, -w, cornerY);
    ctx.bezierCurveTo(-w * 1.01, cornerY - 4, -w * 0.99, topMidY + 2, -w * 0.90, topMidY + 1.5);
    ctx.closePath();
  }

  function traceBananaPath(ctx, topY, botY, w, lieS) {
    var h = botY - topY;
    var tax = -w * 0.96, tay = topY + h * (0.54 + lieS * 0.07);
    var tusx = -w * 0.78, tusy = topY + h * (0.535 + lieS * 0.07);
    var nlx = w * 0.36, nly = topY + h * (0.08 + lieS * 0.08);
    var nrx = w * 0.72, nry = topY + h * (0.08 + lieS * 0.08);
    var slimBot = botY - h * 0.065;
    var lbx = -w * 0.74, lby = topY + h * (0.76 + lieS * 0.04);
    ctx.beginPath();
    ctx.moveTo(tax, tay);
    ctx.bezierCurveTo(-w * 0.92, topY + h * (0.485 + lieS * 0.072), -w * 0.85, topY + h * (0.505 + lieS * 0.071), tusx, tusy);
    ctx.bezierCurveTo(-w * 0.56, topY + h * (0.625 + lieS * 0.062), -w * 0.04, topY + h * (0.60 + lieS * 0.06), w * 0.14, topY + h * (0.48 + lieS * 0.06));
    ctx.bezierCurveTo(w * 0.28, topY + h * (0.37 + lieS * 0.06), w * 0.36, topY + h * (0.22 + lieS * 0.07), nlx, nly);
    ctx.quadraticCurveTo(w * 0.54, topY + h * (0.05 + lieS * 0.08), nrx, nry);
    ctx.bezierCurveTo(w * 0.84, topY + h * (0.24 + lieS * 0.06), w * 0.84, topY + h * (0.37 + lieS * 0.05), w * 0.74, topY + h * (0.50 + lieS * 0.04));
    ctx.bezierCurveTo(w * 0.62, topY + h * 0.79, w * 0.34, slimBot + 1, -w * 0.04, slimBot);
    ctx.bezierCurveTo(-w * 0.36, slimBot - 0.5, -w * 0.58, topY + h * (0.87 + lieS * 0.02), lbx, lby);
    ctx.bezierCurveTo(-w * 0.87, topY + h * (0.68 + lieS * 0.05), -w * 1.00, topY + h * (0.60 + lieS * 0.065), tax, tay);
    ctx.closePath();
  }

  function traceAcousticGuitarPath(ctx, topY, botY, w, lieS) {
    var h = botY - topY;
    var upperY = topY + h * (0.20 + lieS * 0.04);
    var waistY = topY + h * 0.43;
    var lowerY = topY + h * 0.74;
    ctx.beginPath();
    ctx.moveTo(0, topY);
    ctx.bezierCurveTo(w * 0.56, topY, w * 0.84, topY + h * 0.07, w * 0.82, upperY);
    ctx.bezierCurveTo(w * 0.80, topY + h * 0.33, w * 0.64, topY + h * 0.38, w * 0.66, waistY);
    ctx.bezierCurveTo(w * 0.70, topY + h * 0.50, w * 1.02, topY + h * 0.56, w * 1.02, lowerY);
    ctx.bezierCurveTo(w * 1.01, botY - h * 0.04, w * 0.52, botY + 1, 0, botY);
    ctx.bezierCurveTo(-w * 0.52, botY + 1, -w * 1.01, botY - h * 0.04, -w * 1.02, lowerY);
    ctx.bezierCurveTo(-w * 1.02, topY + h * 0.56, -w * 0.70, topY + h * 0.50, -w * 0.66, waistY);
    ctx.bezierCurveTo(-w * 0.64, topY + h * 0.38, -w * 0.80, topY + h * 0.33, -w * 0.82, upperY);
    ctx.bezierCurveTo(-w * 0.84, topY + h * 0.07, -w * 0.56, topY, 0, topY);
    ctx.closePath();
  }

  function shrimpUncoilState(state, w, topY, botY) {
    var h = botY - topY;
    var rIn = { x: w * 0.36, y: topY + h * 0.30 }, rOut = { x: w * 0.64, y: topY + h * 0.24 };
    var rC = { x: (rIn.x + rOut.x) * 0.5, y: (rIn.y + rOut.y) * 0.5 };
    return { u: 0, tipCenter: rC, tipAngle: -1.78, innerTip: rIn, outerTip: rOut };
  }

  function traceGoldenShrimpPath(ctx, topY, botY, w, lieS, u, tipIn, tipOut) {
    var h = botY - topY;
    function mix(ax, ay, bx, by, t) { return [ax + (bx - ax) * t, ay + (by - ay) * t]; }
    ctx.beginPath();
    ctx.moveTo(-w * 0.42, topY);
    if (!u || u < 0.005) {
      ctx.bezierCurveTo(-w * 0.06, topY + h * 0.01, w * 0.09, topY + h * 0.14, w * 0.05, topY + h * 0.30);
      ctx.bezierCurveTo(w * 0.03, topY + h * 0.42, -w * 0.01, topY + h * 0.49, 0, topY + h * 0.56);
      ctx.bezierCurveTo(w * 0.04, topY + h * 0.67, w * 0.25, topY + h * 0.66, w * 0.32, topY + h * 0.54);
      ctx.bezierCurveTo(w * 0.38, topY + h * 0.46, w * 0.38, topY + h * 0.37, w * 0.36, topY + h * 0.30);
      ctx.bezierCurveTo(w * 0.45, topY + h * 0.26, w * 0.55, topY + h * 0.24, w * 0.64, topY + h * 0.24);
      var eqY = topY + h * (0.52 + lieS * 0.03), drop = botY - eqY;
      ctx.bezierCurveTo(w * 0.77, topY + h * 0.30, w * 0.88, eqY - drop * 0.32, w * 0.88, eqY);
      ctx.bezierCurveTo(w * 0.88, eqY + drop * 0.58, w * 0.46, botY, -w * 0.04, botY);
      ctx.bezierCurveTo(-w * 0.56, botY, -w * 0.97, eqY + drop * 0.56, -w * 0.97, topY + h * (0.49 + lieS * 0.03));
      ctx.bezierCurveTo(-w * 0.97, topY + h * 0.20, -w * 0.76, topY - h * 0.01, -w * 0.42, topY);
    } else {
      var sIn = tipIn, sOut = tipOut;
      var ce = mix(w * 0.05, topY + h * 0.30, w * 0.14, topY + h * 0.36, u);
      var c2 = mix(w * 0.09, topY + h * 0.14, w * 0.11, topY + h * 0.16, u);
      ctx.bezierCurveTo(-w * 0.04, topY + h * 0.01, c2[0], c2[1], ce[0], ce[1]);
      var d1 = mix(w * 0.02, topY + h * 0.62, w * 0.26, topY + h * 0.58, u);
      var d2 = mix(w * 0.28, topY + h * 0.52, sIn.x - w * 0.24, sIn.y - h * 0.14, u);
      ctx.bezierCurveTo(d1[0], d1[1], d2[0], d2[1], sIn.x, sIn.y);
      ctx.lineTo(sOut.x, sOut.y);
      var nx = -w * 0.12, ny = botY + 1.5, eqY2 = topY + h * 0.48, drop2 = ny - eqY2;
      ctx.bezierCurveTo(sOut.x - w * 0.34, sOut.y + h * 0.03, nx + w * 0.38, ny + 1, nx, ny);
      ctx.bezierCurveTo(nx - w * 0.48, ny - 1.2, -w * 0.97, eqY2 + drop2 * 0.56, -w * 0.97, eqY2);
      ctx.bezierCurveTo(-w * 0.97, topY + h * 0.20, -w * 0.76, topY - h * 0.01, -w * 0.42, topY);
    }
    ctx.closePath();
  }

  function traceBassBodyPath(ctx, topY, botY, w, lieS) {
    var h = botY - topY;
    var neckY = topY + h * (0.21 + lieS * 0.05);
    var waistY = topY + h * 0.48;
    var boutY = topY + h * 0.74;
    ctx.beginPath();
    ctx.moveTo(-7.5, neckY);
    ctx.lineTo(14.5, neckY + 2);
    ctx.bezierCurveTo(24, neckY + 3, w * 0.62, topY + h * 0.12, w * 0.84, topY + h * 0.19);
    ctx.bezierCurveTo(w * 1.04, topY + h * 0.27, w * 0.84, topY + h * 0.39, w * 0.74, waistY);
    ctx.bezierCurveTo(w * 0.70, waistY + h * 0.10, w * 1.02, waistY + h * 0.14, w * 0.98, boutY);
    ctx.bezierCurveTo(w * 0.96, botY - h * 0.03, w * 0.46, botY + 1, 0, botY);
    ctx.bezierCurveTo(-w * 0.46, botY + 1, -w * 1.00, botY - h * 0.03, -w * 1.02, boutY);
    ctx.bezierCurveTo(-w * 1.04, waistY + h * 0.14, -w * 0.78, waistY + h * 0.08, -w * 0.78, waistY);
    ctx.bezierCurveTo(-w * 0.94, topY + h * 0.30, -w * 0.96, topY + h * 0.04, -w * 0.62, topY - h * 0.01);
    ctx.bezierCurveTo(-w * 0.30, topY - h * 0.05, -16, neckY + 2, -7.5, neckY);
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

  // Authentic KuroCat back-view gamepad vector artwork (buttons face the doll, back shell + LB/RB/LT/RT triggers face viewer!)
  var GAMEPAD_SHAPES = [
    ["#535866", false, 7, [[-29.0, -19.6, 11.0, 5.0]]],
    ["#535866", false, 7, [[18.0, -19.6, 11.0, 5.0]]],
    ["#272A32", false, 4, [[-39.0, -18.0], [39.0, -18.0], [42.0, -18.0, 42.0, -18.0, 42.0, -15.0], [42.0, -13.0], [42.0, -10.0, 42.0, -10.0, 39.0, -10.0], [-39.0, -10.0], [-42.0, -10.0, -42.0, -10.0, -42.0, -13.0], [-42.0, -15.0], [-42.0, -18.0, -42.0, -18.0, -39.0, -18.0]]],
    ["#7F8595", false, 4, [[-36.6, -16.9], [36.6, -16.9], [37.0, -16.9, 37.0, -16.9, 37.0, -16.5], [37.0, -16.5], [37.0, -16.1, 37.0, -16.1, 36.6, -16.1], [-36.6, -16.1], [-37.0, -16.1, -37.0, -16.1, -37.0, -16.5], [-37.0, -16.5], [-37.0, -16.9, -37.0, -16.9, -36.6, -16.9]]],
    ["#414552", true, 5, [[-44.0, -25.0], [-32.0, -25.0], [-29.0, -25.0, -29.0, -25.0, -29.0, -22.0], [-29.0, -15.0], [-29.0, -12.0, -29.0, -12.0, -32.0, -12.0], [-44.0, -12.0], [-47.0, -12.0, -47.0, -12.0, -47.0, -15.0], [-47.0, -22.0], [-47.0, -25.0, -47.0, -25.0, -44.0, -25.0]]],
    ["#414552", true, 5, [[44.0, -25.0], [32.0, -25.0], [29.0, -25.0, 29.0, -25.0, 29.0, -22.0], [29.0, -15.0], [29.0, -12.0, 29.0, -12.0, 32.0, -12.0], [44.0, -12.0], [47.0, -12.0, 47.0, -12.0, 47.0, -15.0], [47.0, -22.0], [47.0, -25.0, 47.0, -25.0, 44.0, -25.0]]],
    ["#393D46", true, 2, [[-44.0, -25.0], [-34.0, -25.0], [-29.0, -25.0, -29.0, -25.0, -29.0, -20.0], [-29.0, -17.0], [-29.0, -12.0, -29.0, -12.0, -34.0, -12.0], [-44.0, -12.0], [-49.0, -12.0, -49.0, -12.0, -49.0, -17.0], [-49.0, -20.0], [-49.0, -25.0, -49.0, -25.0, -44.0, -25.0]]],
    ["#393D46", true, 2, [[44.0, -25.0], [34.0, -25.0], [29.0, -25.0, 29.0, -25.0, 29.0, -20.0], [29.0, -17.0], [29.0, -12.0, 29.0, -12.0, 34.0, -12.0], [44.0, -12.0], [49.0, -12.0, 49.0, -12.0, 49.0, -17.0], [49.0, -20.0], [49.0, -25.0, 49.0, -25.0, 44.0, -25.0]]],
    ["#656C7D", false, 3, [[-46.0, -20.4], [-30.0, -20.4], [-27.0, -20.4, -27.0, -20.4, -27.0, -17.4], [-27.0, -13.4], [-27.0, -10.4, -27.0, -10.4, -30.0, -10.4], [-46.0, -10.4], [-49.0, -10.4, -49.0, -10.4, -49.0, -13.4], [-49.0, -17.4], [-49.0, -20.4, -49.0, -20.4, -46.0, -20.4]]],
    ["#656C7D", false, 3, [[46.0, -20.4], [30.0, -20.4], [27.0, -20.4, 27.0, -20.4, 27.0, -17.4], [27.0, -13.4], [27.0, -10.4, 27.0, -10.4, 30.0, -10.4], [46.0, -10.4], [49.0, -10.4, 49.0, -10.4, 49.0, -13.4], [49.0, -17.4], [49.0, -20.4, 49.0, -20.4, 46.0, -20.4]]],
    ["#454B57", false, 4, [[-46.0, -20.4], [-30.0, -20.4], [-27.0, -20.4, -27.0, -20.4, -27.0, -17.4], [-27.0, -13.4], [-27.0, -10.4, -27.0, -10.4, -30.0, -10.4], [-46.0, -10.4], [-49.0, -10.4, -49.0, -10.4, -49.0, -13.4], [-49.0, -17.4], [-49.0, -20.4, -49.0, -20.4, -46.0, -20.4]]],
    ["#454B57", false, 4, [[46.0, -20.4], [30.0, -20.4], [27.0, -20.4, 27.0, -20.4, 27.0, -17.4], [27.0, -13.4], [27.0, -10.4, 27.0, -10.4, 30.0, -10.4], [46.0, -10.4], [49.0, -10.4, 49.0, -10.4, 49.0, -13.4], [49.0, -17.4], [49.0, -20.4, 49.0, -20.4, 46.0, -20.4]]],
    ["#8F96A5", false, 7, [[-43.7, -23.5], [-33.3, -23.5], [-33.0, -23.5, -33.0, -23.5, -33.0, -23.2], [-33.0, -23.1], [-33.0, -22.8, -33.0, -22.8, -33.3, -22.8], [-43.7, -22.8], [-44.0, -22.8, -44.0, -22.8, -44.0, -23.1], [-44.0, -23.2], [-44.0, -23.5, -44.0, -23.5, -43.7, -23.5]]],
    ["#8F96A5", false, 7, [[43.7, -23.5], [33.3, -23.5], [33.0, -23.5, 33.0, -23.5, 33.0, -23.2], [33.0, -23.1], [33.0, -22.8, 33.0, -22.8, 33.3, -22.8], [43.7, -22.8], [44.0, -22.8, 44.0, -22.8, 44.0, -23.1], [44.0, -23.2], [44.0, -23.5, 44.0, -23.5, 43.7, -23.5]]],
    ["#A0A7B9", true, 3, [[-31.0, -14.0], [-13.0, -17.0, 13.0, -17.0, 31.0, -14.0], [47.0, -17.0, 52.0, -7.0, 57.0, 13.0], [63.0, 32.0, 52.0, 33.0, 43.0, 25.0], [37.0, 21.0, 34.0, 16.0, 28.0, 12.0], [12.0, 14.0, -12.0, 14.0, -28.0, 12.0], [-34.0, 16.0, -37.0, 21.0, -43.0, 25.0], [-52.0, 33.0, -63.0, 32.0, -57.0, 13.0], [-52.0, -7.0, -47.0, -17.0, -31.0, -14.0]]],
    ["#E3E5EE", false, 3, [[-30.0, -13.0], [-12.0, -16.0, 12.0, -16.0, 30.0, -13.0], [46.0, -16.0, 51.0, -6.0, 56.0, 13.0], [61.0, 30.0, 52.0, 31.0, 44.0, 24.0], [38.0, 20.0, 34.0, 15.0, 28.0, 11.0], [12.0, 13.0, -12.0, 13.0, -28.0, 11.0], [-34.0, 15.0, -38.0, 20.0, -44.0, 24.0], [-52.0, 31.0, -61.0, 30.0, -56.0, 13.0], [-51.0, -6.0, -46.0, -16.0, -30.0, -13.0]]],
    ["#4A4C59", true, 4, [[-31.0, -14.0], [-13.0, -17.0, 13.0, -17.0, 31.0, -14.0], [47.0, -17.0, 52.0, -7.0, 57.0, 13.0], [63.0, 32.0, 52.0, 33.0, 43.0, 25.0], [37.0, 21.0, 34.0, 16.0, 28.0, 12.0], [12.0, 14.0, -12.0, 14.0, -28.0, 12.0], [-34.0, 16.0, -37.0, 21.0, -43.0, 25.0], [-52.0, 33.0, -63.0, 32.0, -57.0, 13.0], [-52.0, -7.0, -47.0, -17.0, -31.0, -14.0]]],
    ["#606473", false, 4, [[-30.0, -13.0], [-12.0, -16.0, 12.0, -16.0, 30.0, -13.0], [46.0, -16.0, 51.0, -6.0, 56.0, 13.0], [61.0, 30.0, 52.0, 31.0, 44.0, 24.0], [38.0, 20.0, 34.0, 15.0, 28.0, 11.0], [12.0, 13.0, -12.0, 13.0, -28.0, 11.0], [-34.0, 15.0, -38.0, 20.0, -44.0, 24.0], [-52.0, 31.0, -61.0, 30.0, -56.0, 13.0], [-51.0, -6.0, -46.0, -16.0, -30.0, -13.0]]],
    ["#353946", false, 2, [[-40.0, -13.0], [40.0, -13.0], [38.0, -10.0, 36.0, -8.0, 34.0, -5.0], [29.0, 1.0, 26.0, 9.0, 24.0, 12.0], [-24.0, 12.0], [-26.0, 9.0, -29.0, 1.0, -34.0, -5.0], [-36.0, -8.0, -38.0, -10.0, -40.0, -13.0]]],
    ["#3D404E", false, 4, [[-40.0, -13.0], [40.0, -13.0], [38.0, -10.0, 36.0, -8.0, 34.0, -5.0], [29.0, 1.0, 26.0, 9.0, 24.0, 12.0], [-24.0, 12.0], [-26.0, 9.0, -29.0, 1.0, -34.0, -5.0], [-36.0, -8.0, -38.0, -10.0, -40.0, -13.0]]],
    ["#629DD3", false, 2, [[-35.0, -11.0], [-24.0, -14.0, 24.0, -14.0, 35.0, -11.0], [31.0, -9.0], [-22.0, -12.0, -29.0, -9.0, -31.0, -9.0], [-35.0, -11.0]]],
    ["#ACDFF8", false, 2, [[-33.0, -11.0], [-18.0, -14.0, 18.0, -14.0, 33.0, -11.0], [31.0, -10.0], [-19.0, -12.8, -22.0, -12.8, -31.0, -10.0]]],
    ["#A6ADBF", false, 1, [[-24.5, -10.6], [24.5, -10.6], [27.5, -10.6, 27.5, -10.6, 27.5, -7.6], [27.5, 7.4], [27.5, 10.4, 27.5, 10.4, 24.5, 10.4], [-24.5, 10.4], [-27.5, 10.4, -27.5, 10.4, -27.5, 7.4], [-27.5, -7.6], [-27.5, -10.6, -27.5, -10.6, -24.5, -10.6]]],
    ["#D5D9E6", false, 1, [[-24.4, -9.8], [24.4, -9.8], [26.6, -9.8, 26.6, -9.8, 26.6, -7.6], [26.6, 7.4], [26.6, 9.6, 26.6, 9.6, 24.4, 9.6], [-24.4, 9.6], [-26.6, 9.6, -26.6, 9.6, -26.6, 7.4], [-26.6, -7.6], [-26.6, -9.8, -26.6, -9.8, -24.4, -9.8]]],
    ["#E9EBF3", false, 1, [[-22.6, 7.4], [22.6, 7.4], [23.0, 7.4, 23.0, 7.4, 23.0, 7.8], [23.0, 7.9], [23.0, 8.3, 23.0, 8.3, 22.6, 8.3], [-22.6, 8.3], [-23.0, 8.3, -23.0, 8.3, -23.0, 7.9], [-23.0, 7.8], [-23.0, 7.4, -23.0, 7.4, -22.6, 7.4]]],
    ["#9EA5B6", false, 1, [[-3.15, -7.4], [3.15, -7.4], [4.0, -7.4, 4.0, -7.4, 4.0, -6.55], [4.0, -6.45], [4.0, -5.6, 4.0, -5.6, 3.15, -5.6], [-3.15, -5.6], [-4.0, -5.6, -4.0, -5.6, -4.0, -6.45], [-4.0, -6.55], [-4.0, -7.4, -4.0, -7.4, -3.15, -7.4]]],
    ["#F4F4FA", false, 3, [[-45.0, -8.0], [-50.0, -2.0, -55.0, 14.0, -53.0, 21.0], [-51.0, 21.0], [-52.0, 14.0, -48.0, 0.0, -44.0, -7.0]]],
    ["#F4F4FA", false, 3, [[45.0, -8.0], [50.0, -2.0, 55.0, 14.0, 53.0, 21.0], [51.0, 21.0], [52.0, 14.0, 48.0, 0.0, 44.0, -7.0]]],
    ["#858C9F", false, 4, [[-45.0, -8.0], [-50.0, -2.0, -55.0, 14.0, -53.0, 21.0], [-51.0, 21.0], [-52.0, 14.0, -48.0, 0.0, -44.0, -7.0]]],
    ["#858C9F", false, 4, [[45.0, -8.0], [50.0, -2.0, 55.0, 14.0, 53.0, 21.0], [51.0, 21.0], [52.0, 14.0, 48.0, 0.0, 44.0, -7.0]]],
    ["#A3AABD", false, 3, [[-47.0, 6.4, 1.7, 1.7]]],
    ["#A3AABD", false, 3, [[45.3, 6.4, 1.7, 1.7]]],
    ["#A0A7BD", false, 4, [[-47.0, 6.4, 1.7, 1.7]]],
    ["#A0A7BD", false, 4, [[45.3, 6.4, 1.7, 1.7]]]
  ];
  var GAMEPAD_LABELS = [
    ['A', 'B', 'X', 'Y', 'LB', 'RB', 'LT', 'RT', 'LS', 'RS', 'View', 'Menu', '▲', '▼', '◄', '►'],
    ['✕', '○', '□', '△', 'L1', 'R1', 'L2', 'R2', 'L3', 'R3', 'Create', 'Options', '▲', '▼', '◄', '►'],
    ['B', 'A', 'Y', 'X', 'L', 'R', 'ZL', 'ZR', 'LS', 'RS', '-', '+', '▲', '▼', '◄', '►']
  ];
  var GAMEPAD_BADGE_COLORS = [
    ['#28724E', '#AA3F4B', '#3F68A2', '#9A6B17'],
    ['#4E70AE', '#AD5269', '#8B5D91', '#428679'],
    ['#4C4965', '#4C4965', '#4C4965', '#4C4965']
  ];
  var gpArtworkCache = null;

  function traceGpShape(ctx, segs) {
    var s = segs[0];
    ctx.beginPath();
    if (segs.length === 1) {
      ctx.ellipse(s[0] + s[2] * 0.5, s[1] + s[3] * 0.5, s[2] * 0.5, s[3] * 0.5, 0, 0, Math.PI * 2);
      return;
    }
    ctx.moveTo(s[0], s[1]);
    for (var i = 1; i < segs.length; i++) {
      var n = segs[i];
      if (n.length === 2) ctx.lineTo(n[0], n[1]);
      else ctx.bezierCurveTo(n[0], n[1], n[2], n[3], n[4], n[5]);
    }
    ctx.closePath();
  }

  function gpLeftKey(k) { return k === 4 || k === 6 || k === 8 || k === 10 || k >= 12; }

  function drawGamepad(ctx, seatX, state, accentHex) {
    var pad = state.gamepad;
    if (!pad || !pad.layout) return;
    var t = state.time || 0;
    var recoil = pad.recoil || 0;
    var cy = 248 + Math.sin(t * 3.2) * 1.8 + (pad.y || 0) * 1.2 + recoil * 2.1;
    var ang = Math.sin(t * 2.6) * 0.016 + ((pad.rightLift || 0) - (pad.leftLift || 0)) * 0.075 + (pad.x || 0) * 0.034 + (pad.recoilX || 0) * recoil * 0.043;
    var sc = 0.88 * (1 + recoil * 0.023);
    var layoutIdx = clamp((pad.layout || 1) - 1, 0, 2);
    var bit = 1 << layoutIdx;

    ctx.save();
    ctx.translate(seatX, cy);
    ctx.rotate(ang);
    ctx.scale(sc, sc);
    // Subtle drop shadow underneath held controller
    ctx.save();
    ctx.shadowColor = 'rgba(0,0,0,0.18)';
    ctx.shadowBlur = 8;
    ctx.shadowOffsetY = 5;
    for (var si = 0; si < GAMEPAD_SHAPES.length; si++) {
      var sh = GAMEPAD_SHAPES[si];
      if (!(sh[2] & bit)) continue;
      if (sh[1]) {
        traceGpShape(ctx, sh[3]);
        ctx.strokeStyle = '#FFFFFF';
        ctx.lineJoin = 'round';
        ctx.lineWidth = 4.2;
        ctx.stroke();
      }
      ctx.shadowColor = 'transparent';
      traceGpShape(ctx, sh[3]);
      ctx.fillStyle = sh[0];
      ctx.fill();
    }
    ctx.restore();
    ctx.restore();

    // Floating button press badges (matching desktop KuroCat drawGamepadBadges 1:1!)
    if (pad.badges) {
      for (var sideIdx = 0; sideIdx < 2; sideIdx++) {
        var onLeft = sideIdx === 0;
        var sign = onLeft ? -1 : 1;
        var activeKeys = [];
        for (var k = 0; k < 16; k++) {
          if (gpLeftKey(k) === onLeft && (pad.badges[k] || 0) >= 0.035) activeKeys.push(k);
        }
        activeKeys.sort(function (a, b) {
          var ia = (pad.keys & (1 << a)) !== 0, ib = (pad.keys & (1 << b)) !== 0;
          if (ia !== ib) return ia ? -1 : 1;
          return ((pad.order && pad.order[b]) || 0) - ((pad.order && pad.order[a]) || 0);
        });
        for (var bi = 0; bi < Math.min(2, activeKeys.length); bi++) {
          var key = activeKeys[bi];
          var bVal = pad.badges[key];
          var px = sign * (62 + bi * 28) * sc, py = (-32 - bi * 9) * sc;
          var bx = seatX + px * Math.cos(ang) - py * Math.sin(ang);
          var by = cy + px * Math.sin(ang) + py * Math.cos(ang);
          var label = GAMEPAD_LABELS[layoutIdx][key];
          ctx.save();
          ctx.font = '700 10px -apple-system, "Segoe UI", "PingFang SC", sans-serif';
          var bw = Math.max(21, ctx.measureText(label).width + 12);
          ctx.translate(bx, by + 6 * (1 - bVal));
          var pop = 0.82 + 0.18 * bVal;
          ctx.scale(pop, pop);
          ctx.globalAlpha = bVal;
          roundedRectPath(ctx, -bw * 0.5, -7, bw, 18, 5);
          ctx.fillStyle = '#B5BBCA'; ctx.fill();
          roundedRectPath(ctx, -bw * 0.5, -9, bw, 18, 5);
          ctx.fillStyle = '#FFFEF8'; ctx.fill();
          ctx.strokeStyle = '#B5BBCA'; ctx.lineWidth = 0.8; ctx.stroke();
          ctx.fillStyle = key < 4 ? GAMEPAD_BADGE_COLORS[layoutIdx][key] : '#2A2C34';
          ctx.textAlign = 'center'; ctx.textBaseline = 'middle';
          ctx.fillText(label, 0, 0.5);
          ctx.restore();
        }
      }
    }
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

    // Characters whose structural parts are welded in BODY SPACE inside drawBodyAttachments (zero detachment!)
    if (id === 'watermelon-bro' || id === 'banana-bro' || id === 'acoustic-guitar' || id === 'bass-bro' || id === 'golden-shrimp' || id === 'green-apple') {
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
      case 'green-apple': return { baseW: 55.5, baseH: 92, topDrop: 46 };
      case 'watermelon-bro': return { baseW: 67.5, baseH: 90, topDrop: 43 };
      case 'banana-bro': return { baseW: 69.5, baseH: 120, topDrop: 60 };
      case 'acoustic-guitar': return { baseW: 49, baseH: 98, topDrop: 48 };
      case 'bass-bro': return { baseW: 50, baseH: 96, topDrop: 47 };
      case 'golden-shrimp': return { baseW: 58.5, baseH: 95, topDrop: 47 };
      default: return { baseW: 51, baseH: 95, topDrop: 48 };
    }
  }

  function traceBodyById(ctx, id, topY, botY, w, lieS, state) {
    if (id === 'green-apple') traceRealApplePath(ctx, topY, botY, w, lieS);
    else if (id === 'watermelon-bro') traceWatermelonPath(ctx, topY, botY, w, lieS);
    else if (id === 'banana-bro') traceBananaPath(ctx, topY, botY, w, lieS);
    else if (id === 'acoustic-guitar') traceAcousticGuitarPath(ctx, topY, botY, w, lieS);
    else if (id === 'bass-bro') traceBassBodyPath(ctx, topY, botY, w, lieS);
    else if (id === 'golden-shrimp') {
      var st = state ? shrimpUncoilState(state, w, topY, botY) : { u: 0 };
      traceGoldenShrimpPath(ctx, topY, botY, w, lieS, st.u, st.innerTip, st.outerTip);
    } else traceBallPath(ctx, topY, botY, w, lieS);
  }

  function drawWatermelonInterior(ctx, topY, botY, w, lieS, pal, sx, sy, sSX, sSY) {
    var bb = { x: -w, y: topY, w: w * 2, h: botY - topY }, h = botY - topY;
    var trOuter = function () { traceWatermelonPath(ctx, topY, botY, w, lieS); };
    ctx.save(); trOuter(); ctx.clip();
    fillVelvet(ctx, trOuter, bb, { top: 0x38A852, mid: 0x238238, bottom: 0x145B24 }, sx, sy, sSX, sSY, false);
    var trMint = function () { traceWatermelonPath(ctx, topY - 2, botY - 2.8, w - 2.6, lieS); };
    fillVelvet(ctx, trMint, bb, { top: pal.leaf[0], mid: pal.leaf[1], bottom: pal.leaf[2] }, sx, sy, sSX, sSY, false);
    var fIn = Math.max(11, w * 0.195);
    var trFlesh = function () { traceWatermelonPath(ctx, topY - 4, botY - fIn, w - fIn * 0.94, lieS); };
    fillVelvet(ctx, trFlesh, bb, { top: pal.top, mid: pal.mid, bottom: pal.bottom }, sx, sy, sSX, sSY, false);
    // 2 asymmetric big bright white nervous sweat teardrops (ZERO black seeds!)
    ctx.save(); trFlesh(); ctx.clip();
    var drops = [[-w * 0.60, topY + h * 0.30, -0.06, 0.96], [w * 0.60, topY + h * 0.21, 0.04, 1.06]];
    for (var i = 0; i < 2; i++) {
      ctx.save();
      ctx.translate(drops[i][0] + sx * 0.60, drops[i][1] + sy * 0.50);
      ctx.rotate(drops[i][2]); ctx.scale(drops[i][3], drops[i][3]);
      ctx.beginPath();
      ctx.moveTo(0, -8.5);
      ctx.bezierCurveTo(2.2, -4, 4.8, 0.5, 4.4, 4.5);
      ctx.bezierCurveTo(4, 7.4, 2.2, 8.2, 0, 8.2);
      ctx.bezierCurveTo(-2.2, 8.2, -4, 7.4, -4.4, 4.5);
      ctx.bezierCurveTo(-4.8, 0.5, -2.2, -4, 0, -8.5);
      ctx.closePath();
      ctx.fillStyle = '#F8FAFC'; ctx.fill();
      ctx.strokeStyle = 'rgba(210,218,228,0.85)'; ctx.lineWidth = 1.1; ctx.stroke();
      ctx.restore();
    }
    ctx.restore();
    ctx.restore();
    ctx.save(); trOuter(); ctx.strokeStyle = hexRgba(pal.leaf[1], 0.42); ctx.lineWidth = 1.4; ctx.stroke(); ctx.restore();
  }

  function drawAcousticGuitarInterior(ctx, topY, botY, w, lieS, pal, sx, sy, sSX, sSY) {
    var bb = { x: -w * 1.05, y: topY, w: w * 2.1, h: botY - topY }, h = botY - topY;
    var trOuter = function () { traceAcousticGuitarPath(ctx, topY, botY, w, lieS); };
    ctx.save(); trOuter(); ctx.clip();
    // Chocolate fuzzy plush binding outer wall
    fillVelvet(ctx, trOuter, bb, { top: pal.leaf[0], mid: pal.leaf[1], bottom: pal.leaf[2] }, sx, sy, sSX, sSY, false);
    // Warm honey-amber velvet top inset cleanly inside chocolate binding
    var trTop = function () { traceAcousticGuitarPath(ctx, topY + 3.8, botY - 4.2, w - 4.2, lieS); };
    fillVelvet(ctx, trTop, bb, { top: pal.top, mid: pal.mid, bottom: pal.bottom }, sx, sy, sSX, sSY, false);
    ctx.save(); trTop(); ctx.clip();
    var shX = sx * 0.45, shY = topY + h * 0.25 + sy * 0.35;
    // 3 tortoiseshell pickguard splashes on right side of soundhole
    ctx.fillStyle = 'rgba(66,34,16,0.92)';
    ctx.beginPath(); ctx.ellipse(shX + 20.5, shY + 3, 5.2, 10.5, -0.22, 0, Math.PI * 2); ctx.fill();
    ctx.beginPath(); ctx.ellipse(shX + 14.5, shY + 14, 3.8, 5.2, 0.35, 0, Math.PI * 2); ctx.fill();
    ctx.beginPath(); ctx.ellipse(shX + 22, shY + 18, 2.8, 6.0, -0.10, 0, Math.PI * 2); ctx.fill();
    // Soundhole + rosette ring + 4 white strings
    ctx.fillStyle = '#56311A'; ctx.beginPath(); ctx.arc(shX, shY, 15.2, 0, Math.PI * 2); ctx.fill();
    ctx.strokeStyle = '#331A0C'; ctx.lineWidth = 2.2; ctx.stroke();
    ctx.strokeStyle = 'rgba(232,196,144,0.65)'; ctx.lineWidth = 1.0;
    ctx.beginPath(); ctx.arc(shX, shY, 13.0, 0, Math.PI * 2); ctx.stroke();
    ctx.fillStyle = '#6A3F24'; ctx.fillRect(shX - 9.2, topY - 4, 18.4, (shY - topY) + 5);
    ctx.strokeStyle = 'rgba(255,255,255,0.90)'; ctx.lineWidth = 1.25;
    for (var s = 0; s < 4; s++) {
      var u = (s - 1.5) / 1.5;
      ctx.beginPath(); ctx.moveTo(shX + u * 6.2, topY - 4); ctx.lineTo(shX + u * 5.8, shY + 14.5); ctx.stroke();
    }
    // Smiling curved embroidered acoustic bridge + dark saddle + 3 white bridge pins
    var brY = botY - h * 0.165 + sy * 0.36;
    ctx.beginPath();
    ctx.moveTo(shX - 21.5, brY - 5);
    ctx.quadraticCurveTo(shX, brY - 2, shX + 21.5, brY - 5);
    ctx.quadraticCurveTo(shX + 22, brY + 2, shX + 15.5, brY + 4.5);
    ctx.quadraticCurveTo(shX, brY + 12.5, shX - 15.5, brY + 4.5);
    ctx.quadraticCurveTo(shX - 22, brY + 2, shX - 21.5, brY - 5);
    ctx.closePath();
    ctx.fillStyle = '#8B5939'; ctx.fill();
    ctx.strokeStyle = '#4B2A15'; ctx.lineWidth = 1.8; ctx.stroke();
    ctx.fillStyle = '#3B2010'; roundedRectPath(ctx, shX - 10.5, brY + 0.5, 21, 3.6, 1.6); ctx.fill();
    ctx.strokeStyle = '#FFFFFF'; ctx.lineWidth = 1.8; ctx.lineCap = 'round';
    for (var p = -1; p <= 1; p++) {
      ctx.beginPath(); ctx.moveTo(shX + p * 5.6, brY - 4); ctx.lineTo(shX + p * 5.6, brY + 0.2); ctx.stroke();
    }
    ctx.restore();
    ctx.restore();
  }

  function drawCharacterBodyDetails(ctx, id, topY, botY, w, lieS, pal, sx, sy, state) {
    var h = botY - topY, ox = sx * 0.45, oy = sy * 0.36;
    if (id === 'green-apple') {
      var dimpleY = topY + h * 0.034;
      ctx.lineCap = 'round';
      ctx.strokeStyle = 'rgba(46,116,4,0.22)'; ctx.lineWidth = 1.4;
      ctx.beginPath(); ctx.moveTo(ox, dimpleY); ctx.lineTo(ox, topY + h * 0.34); ctx.stroke();
      ctx.strokeStyle = 'rgba(198,248,120,0.22)'; ctx.lineWidth = 1.0;
      ctx.beginPath(); ctx.moveTo(ox + 1.4, dimpleY + 1); ctx.lineTo(ox + 1.4, topY + h * 0.32); ctx.stroke();
    } else if (id === 'banana-bro') {
      ctx.lineCap = 'round';
      var drawRidge = function (fn) {
        ctx.save(); ctx.translate(0.4, 1.0);
        fn(); ctx.strokeStyle = 'rgba(168,74,4,0.38)'; ctx.lineWidth = 3.1; ctx.stroke();
        ctx.restore();
        fn(); ctx.strokeStyle = 'rgba(234,120,18,0.96)'; ctx.lineWidth = 2.2; ctx.stroke();
      };
      drawRidge(function () {
        ctx.beginPath();
        ctx.moveTo(-w * 0.74 + ox, topY + h * (0.68 + lieS * 0.04) + oy);
        ctx.bezierCurveTo(-w * 0.48 + ox, botY - h * 0.145 + oy, -w * 0.04 + ox, botY - h * 0.115 + oy, w * 0.28 + ox, topY + h * 0.78 + oy);
      });
      drawRidge(function () {
        ctx.beginPath();
        ctx.moveTo(w * 0.56 + ox, topY + h * 0.16 + oy);
        ctx.bezierCurveTo(w * 0.68 + ox, topY + h * 0.28 + oy, w * 0.70 + ox, topY + h * 0.39 + oy, w * 0.64 + ox, topY + h * 0.48 + oy);
      });
      // Seamlessly integrated cocoa-taupe plush tail tip clipped inside liveBananaPath
      var stx = -w * 0.75, sty = topY + h * (0.46 + lieS * 0.07);
      var smx = -w * 0.79, smy = topY + h * (0.59 + lieS * 0.06);
      var sbx = -w * 0.87, sby = topY + h * (0.74 + lieS * 0.05);
      ctx.save();
      ctx.beginPath();
      ctx.moveTo(stx, sty);
      ctx.quadraticCurveTo(smx, smy, sbx, sby);
      ctx.lineTo(-w * 1.15, topY + h * 0.82);
      ctx.lineTo(-w * 1.15, topY + h * 0.38);
      ctx.closePath();
      ctx.clip();
      var trBB = { x: -w * 1.04, y: topY + h * (0.46 + lieS * 0.06), w: w * 0.30, h: h * 0.28 };
      var tg = ctx.createLinearGradient(trBB.x + trBB.w * 0.20, trBB.y, trBB.x + trBB.w, trBB.y + trBB.h);
      tg.addColorStop(0, hexRgba(pal.stem[0]));
      tg.addColorStop(0.52, hexRgba(pal.stem[1]));
      tg.addColorStop(1, hexRgba(pal.stem[2]));
      ctx.fillStyle = tg;
      ctx.fillRect(trBB.x - 4, trBB.y - 4, trBB.w + 8, trBB.h + 8);
      drawPlushGrain(ctx, trBB, sx, sy, 0.85, 0.85, 0.86, 'soft-light');
      ctx.restore();
      ctx.beginPath();
      ctx.moveTo(stx, sty);
      ctx.quadraticCurveTo(smx, smy, sbx, sby);
      ctx.strokeStyle = 'rgba(74,54,38,0.42)';
      ctx.lineWidth = 1.5;
      ctx.stroke();
    } else if (id === 'bass-bro') {
      // Sculpted raised cherry-magenta P-Bass pickguard w/ teardrop lower-right lobe
      var trPg = function () {
        ctx.beginPath();
        ctx.moveTo(-w * 0.34 + ox, topY + h * 0.24 + oy);
        ctx.bezierCurveTo(4 + ox, topY + h * 0.30 + oy, w * 0.56 + ox, topY + h * 0.18 + oy, w * 0.74 + ox, topY + h * 0.25 + oy);
        ctx.bezierCurveTo(w * 0.86 + ox, topY + h * 0.32 + oy, w * 0.62 + ox, topY + h * 0.42 + oy, w * 0.62 + ox, topY + h * 0.52 + oy);
        ctx.bezierCurveTo(w * 0.64 + ox, topY + h * 0.59 + oy, w * 0.84 + ox, topY + h * 0.65 + oy, w * 0.74 + ox, topY + h * 0.72 + oy);
        ctx.bezierCurveTo(w * 0.64 + ox, topY + h * 0.80 + oy, w * 0.48 + ox, topY + h * 0.75 + oy, w * 0.36 + ox, topY + h * 0.69 + oy);
        ctx.bezierCurveTo(w * 0.10 + ox, topY + h * 0.64 + oy, -w * 0.28 + ox, topY + h * 0.67 + oy, -w * 0.52 + ox, topY + h * 0.66 + oy);
        ctx.bezierCurveTo(-w * 0.72 + ox, topY + h * 0.64 + oy, -w * 0.72 + ox, topY + h * 0.54 + oy, -w * 0.64 + ox, topY + h * 0.45 + oy);
        ctx.bezierCurveTo(-w * 0.58 + ox, topY + h * 0.34 + oy, -w * 0.52 + ox, topY + h * 0.22 + oy, -w * 0.34 + ox, topY + h * 0.24 + oy);
        ctx.closePath();
      };
      fillVelvet(ctx, trPg, { x: -w, y: topY, w: w * 2, h: h }, { top: 0xE21644, mid: 0xC20E36, bottom: 0x980828 }, sx, sy, 1, 1, false);
      ctx.lineJoin = 'round';
      trPg(); ctx.strokeStyle = 'rgba(116,4,28,0.62)'; ctx.lineWidth = 3.0; ctx.stroke();
      trPg(); ctx.strokeStyle = 'rgba(238,60,104,0.90)'; ctx.lineWidth = 1.6; ctx.stroke();
      // Jet-black 3-pole pickup + silver bridge bar
      var bx = sx * 0.52 - 1, by = botY - h * 0.205 + oy;
      ctx.save();
      roundedRectPath(ctx, bx - 17.5, by - 5.5, 35, 11.2, 4.8);
      ctx.fillStyle = '#161418'; ctx.fill(); ctx.clip();
      ctx.strokeStyle = 'rgba(255,255,255,0.95)'; ctx.lineWidth = 2.4;
      for (var k = -1; k <= 1; k++) {
        ctx.beginPath(); ctx.moveTo(bx + k * 7.8, by - 6.2); ctx.lineTo(bx + k * 7.8, by + 6.2); ctx.stroke();
      }
      ctx.restore();
      roundedRectPath(ctx, bx - 14.5, by + 8.6, 29, 3.4, 1.7);
      ctx.fillStyle = '#C6CCD6'; ctx.fill();
      ctx.strokeStyle = 'rgba(76,74,82,0.75)'; ctx.lineWidth = 0.85; ctx.stroke();
    } else if (id === 'golden-shrimp') {
      var st = state ? shrimpUncoilState(state, w, topY, botY) : { u: 0 };
      var drawStripe = function (ax, ay, bx2, by2, tx, ty) {
        var trS = function () {
          ctx.beginPath();
          ctx.moveTo(ax, ay); ctx.lineTo(bx2, by2);
          ctx.quadraticCurveTo((bx2 + tx) * 0.5 + (ty - by2) * 0.06, (by2 + ty) * 0.5 - (tx - bx2) * 0.06, tx, ty);
          ctx.quadraticCurveTo((ax + tx) * 0.5 - (ty - ay) * 0.06, (ay + ty) * 0.5 + (tx - ax) * 0.06, ax, ay);
          ctx.closePath();
        };
        fillVelvet(ctx, trS, { x: -w, y: topY, w: w * 2, h: h }, { top: 0xFD8D20, mid: 0xF27210, bottom: 0xCC5004 }, sx, sy, 1, 1, false);
      };
      drawStripe(-w * 1.06 + ox, topY + h * 0.59 + oy, -w * 0.90 + ox, topY + h * 0.80 + oy, -w * 0.32 + ox, topY + h * 0.65 + oy);
      drawStripe(-w * 0.62 + ox, botY + 6 + oy, -w * 0.24 + ox, botY + 6 + oy, -w * 0.08 + ox, topY + h * 0.71 + oy);
      if (st.u > 0.35 && st.tipCenter) {
        var tc = st.tipCenter, p0x = -w * 0.06, p0y = botY - h * 0.16;
        var p1x = (p0x + tc.x) * 0.52, p1y = (p0y + tc.y) * 0.50 - h * 0.06;
        var frs = [0.22, 0.54, 0.84];
        for (var fi = 0; fi < 3; fi++) {
          var tf = frs[fi], omt = 1 - tf;
          var cx = omt * omt * p0x + 2 * omt * tf * p1x + tf * tf * tc.x + ox * 0.4;
          var cy = omt * omt * p0y + 2 * omt * tf * p1y + tf * tf * tc.y + oy * 0.4;
          var tgx = 2 * omt * (p1x - p0x) + 2 * tf * (tc.x - p1x);
          var tgy = 2 * omt * (p1y - p0y) + 2 * tf * (tc.y - p1y);
          var tlen = Math.max(1, Math.hypot(tgx, tgy)), ux = tgx / tlen, uy = tgy / tlen;
          var nx = -uy, ny = ux, shw = fi === 0 ? 9.5 : (fi === 1 ? 8.8 : 7.5), inD = fi === 2 ? 10.5 : 13.5;
          drawStripe(cx + nx * 24 - ux * shw, cy + ny * 24 - uy * shw, cx + nx * 24 + ux * shw, cy + ny * 24 + uy * shw, cx - nx * inD, cy - ny * inD);
        }
      } else {
        drawStripe(-w * 0.02 + ox, botY + 6 + oy, w * 0.34 + ox, botY + 6 + oy, w * 0.14 + ox, topY + h * 0.68 + oy);
        drawStripe(w * 0.62 + ox, topY + h * 0.96 + oy, w * 0.96 + ox, topY + h * 0.70 + oy, w * 0.30 + ox, topY + h * 0.63 + oy);
        drawStripe(w * 1.06 + ox, topY + h * 0.57 + oy, w * 1.02 + ox, topY + h * 0.38 + oy, w * 0.32 + ox, topY + h * 0.46 + oy);
      }
      // Fluffy pale-butter-cream wavy hair cap
      var trCap = function () {
        ctx.beginPath();
        ctx.moveTo(-w * 1.10 + ox, topY - 10); ctx.lineTo(w * 0.22 + ox, topY - 10); ctx.lineTo(w * 0.16 + ox, topY + h * 0.55 + oy);
        ctx.bezierCurveTo(-w * 0.04 + ox, topY + h * 0.50 + oy, -w * 0.12 + ox, topY + h * 0.34 + oy, -w * 0.28 + ox, topY + h * 0.34 + oy);
        ctx.bezierCurveTo(-w * 0.44 + ox, topY + h * 0.34 + oy, -w * 0.50 + ox, topY + h * 0.20 + oy, -w * 0.64 + ox, topY + h * 0.21 + oy);
        ctx.bezierCurveTo(-w * 0.80 + ox, topY + h * 0.22 + oy, -w * 0.94 + ox, topY + h * 0.31 + oy, -w * 1.08 + ox, topY + h * 0.35 + oy);
        ctx.closePath();
      };
      fillVelvet(ctx, trCap, { x: -w, y: topY, w: w * 1.4, h: h * 0.65 }, { top: 0xFFF3AC, mid: 0xFBE486, bottom: 0xE6C35A }, sx, sy, 1, 1, false);
    }
  }

  // ---- Body-Space Welded Plush Attachments (ZERO detachment across yaw/pitch/sleep/scruff!) ----
  function drawBodyAttachments(ctx, id, topY, botY, w, lieS, state, pal, sOx, outlineOnly, outlineW, isScruff) {
    var h = botY - topY, t = (state && state.time) || 0;
    var musicBounce = Math.sin(((state && state.musicPhase) || 0) * 2) * 0.12 * clamp((state && state.musicIntensity) || 0, 0, 1);
    var twitch = ((state && state.earTwitch) || 0) * 0.045;
    var foldOut = clamp((state && state.earFold) || 0, 0, 1.2);
    var squashLag = (1 - ((state && state.bodySquash) || 1)) * 0.55;
    function strokeWhite() {
      ctx.strokeStyle = '#FFFFFF'; ctx.lineWidth = outlineW; ctx.lineJoin = 'round'; ctx.stroke();
    }

    if (id === 'banana-bro') {
      var bS = (w / 69.5) * 1.15;
      var crownX = w * 0.54, crownY = topY + h * (0.095 + lieS * 0.08);
      var crownRot = -0.04 + Math.sin(t * 2.2) * 0.025 + musicBounce * 0.25;
      var trStalk = function () {
        ctx.beginPath();
        ctx.moveTo(-12.0 * bS, 5.5);
        ctx.bezierCurveTo(-13.4 * bS, -2 * bS, -17.4 * bS, -10.5 * bS, -15.4 * bS, -16.8 * bS);
        ctx.bezierCurveTo(-9.8 * bS, -23 * bS, 9.5 * bS, -24 * bS, 15.2 * bS, -17.8 * bS);
        ctx.bezierCurveTo(17.6 * bS, -11.2 * bS, 14.0 * bS, -2 * bS, 12.2 * bS, 5.5);
        ctx.quadraticCurveTo(0, 7.4, -12.0 * bS, 5.5);
        ctx.closePath();
      };
      ctx.save(); ctx.translate(crownX, crownY); ctx.rotate(crownRot);
      if (outlineOnly) { trStalk(); strokeWhite(); }
      else drawPlushStem(ctx, trStalk, { x: -18 * bS, y: -24 * bS, w: 36 * bS, h: 32 * bS }, pal.stem);
      ctx.restore();
      return;
    }

    if (id === 'acoustic-guitar') {
      var gSc = isScruff ? 0.88 : 1.0;
      var rot = Math.sin(t * 2.35) * 0.032 + twitch * 1.1 + musicBounce * 0.55;
      var neckH = 32 * gSc, hsY = -neckH;
      var trNeck = function () {
        ctx.beginPath();
        ctx.moveTo(-13.5, 18); ctx.bezierCurveTo(-11.8, 2, -10.5, hsY + 12, -11, hsY + 2);
        ctx.lineTo(11, hsY + 2); ctx.bezierCurveTo(10.5, hsY + 12, 11.8, 2, 13.5, 18);
        ctx.closePath();
      };
      var trHead = function () { roundedRectPath(ctx, -15.5 * gSc, hsY - 33 * gSc, 31 * gSc, 35 * gSc, 7.5 * gSc); };
      ctx.save(); ctx.translate(sOx * 0.30, topY + h * (0.08 + lieS * 0.04)); ctx.rotate(rot);
      if (outlineOnly) { trNeck(); strokeWhite(); trHead(); strokeWhite(); }
      else {
        fillVelvet(ctx, trNeck, { x: -14, y: hsY, w: 28, h: neckH + 18 }, { top: pal.leaf[0], mid: pal.leaf[1], bottom: pal.leaf[2] }, 0, 0, 1, 1, false);
        ctx.save(); trNeck(); ctx.clip();
        ctx.strokeStyle = 'rgba(255,255,255,0.88)'; ctx.lineWidth = 1.25;
        var gFrets = [0.32, 0.68];
        for (var gf = 0; gf < 2; gf++) {
          var fy = 4 - gFrets[gf] * (neckH + 2);
          ctx.beginPath(); ctx.moveTo(-10, fy); ctx.lineTo(10, fy); ctx.stroke();
        }
        for (var gs = 0; gs < 4; gs++) {
          var sx2 = (gs - 1.5) * 4.2;
          ctx.beginPath(); ctx.moveTo(sx2, 16); ctx.lineTo(sx2 * 0.92, hsY); ctx.stroke();
        }
        ctx.restore();
        fillVelvet(ctx, trHead, { x: -16 * gSc, y: hsY - 34 * gSc, w: 32 * gSc, h: 36 * gSc }, { top: 0x7B4E31, mid: 0x5A351F, bottom: 0x3B2011 }, 0, 0, 1, 1, true);
        for (var row = 0; row < 3; row++) {
          var py = hsY - (6.8 + row * 8.6) * gSc;
          for (var col = -1; col <= 1; col += 2) {
            var px = col * (6.2 + row * 0.35);
            ctx.fillStyle = '#E2E8F0'; ctx.beginPath(); ctx.arc(px, py, 3.2, 0, Math.PI * 2); ctx.fill();
            ctx.fillStyle = '#5A606C'; ctx.beginPath(); ctx.arc(px, py, 2.0, 0, Math.PI * 2); ctx.fill();
          }
        }
      }
      ctx.restore();
      return;
    }

    if (id === 'bass-bro') {
      var bSc = isScruff ? 0.86 : 1.0;
      var rot = 0.13 + Math.sin(t * 2.4) * 0.035 + twitch * 1.2 + musicBounce * 0.65;
      var neckH = 35 * bSc, hsY = -neckH;
      var trNeck = function () {
        ctx.beginPath();
        ctx.moveTo(-11.5 * bSc, 12 * bSc); ctx.lineTo(-9 * bSc, hsY); ctx.lineTo(9 * bSc, hsY); ctx.lineTo(11.5 * bSc, 12 * bSc);
        ctx.closePath();
      };
      var trHead = function () {
        ctx.beginPath();
        ctx.moveTo(-9.5 * bSc, hsY + 2.5 * bSc);
        ctx.bezierCurveTo(-14.8 * bSc, hsY - 4 * bSc, -15.6 * bSc, hsY - 12 * bSc, -13.5 * bSc, hsY - 19 * bSc);
        ctx.bezierCurveTo(-11 * bSc, hsY - 29 * bSc, -5 * bSc, hsY - 35.5 * bSc, 3.5 * bSc, hsY - 34.5 * bSc);
        ctx.bezierCurveTo(12 * bSc, hsY - 33.5 * bSc, 16.5 * bSc, hsY - 27 * bSc, 14.5 * bSc, hsY - 20.5 * bSc);
        ctx.bezierCurveTo(12 * bSc, hsY - 15 * bSc, 14.8 * bSc, hsY - 10.5 * bSc, 12.5 * bSc, hsY - 6 * bSc);
        ctx.bezierCurveTo(10.5 * bSc, hsY - 2 * bSc, 9.8 * bSc, hsY + 0.5 * bSc, 9.5 * bSc, hsY + 2.5 * bSc);
        ctx.closePath();
      };
      ctx.save(); ctx.translate(w * 0.08 + sOx * 0.25, topY + h * (0.20 + lieS * 0.04)); ctx.rotate(rot);
      if (outlineOnly) { trNeck(); strokeWhite(); trHead(); strokeWhite(); }
      else {
        fillVelvet(ctx, trNeck, { x: -12 * bSc, y: hsY, w: 24 * bSc, h: neckH + 12 * bSc }, { top: pal.leaf[0], mid: pal.leaf[1], bottom: pal.leaf[2] }, 0, 0, 1, 1, false);
        ctx.save(); trNeck(); ctx.clip();
        ctx.strokeStyle = 'rgba(255,255,255,0.92)'; ctx.lineWidth = 1.55;
        var frets = [0.18, 0.48, 0.78];
        for (var f = 0; f < 3; f++) {
          var fy = 9 * bSc - frets[f] * (neckH + 8 * bSc);
          ctx.beginPath(); ctx.moveTo(-13, fy); ctx.lineTo(13, fy); ctx.stroke();
        }
        for (var k = -1; k <= 1; k++) {
          ctx.beginPath(); ctx.moveTo(k * 5.8 * bSc, 12.5 * bSc); ctx.lineTo(k * 4.7 * bSc, hsY - 1); ctx.stroke();
        }
        ctx.restore();
        fillVelvet(ctx, trHead, { x: -16 * bSc, y: hsY - 36 * bSc, w: 33 * bSc, h: 39 * bSc }, { top: pal.top, mid: pal.mid, bottom: pal.bottom }, 0, 0, 1, 1, true);
        for (var p = 0; p < 3; p++) {
          var py2 = hsY - (8.8 + p * 9.0) * bSc, px2 = (-3.6 + p * 2.2) * bSc;
          ctx.fillStyle = '#464B54'; ctx.beginPath(); ctx.arc(px2, py2, 3.6 * bSc, 0, Math.PI * 2); ctx.fill();
          ctx.fillStyle = '#E2E6EE'; ctx.beginPath(); ctx.arc(px2, py2, 2.6 * bSc, 0, Math.PI * 2); ctx.fill();
          ctx.fillStyle = '#A6AEBA'; ctx.beginPath(); ctx.arc(px2, py2, 1.2 * bSc, 0, Math.PI * 2); ctx.fill();
        }
      }
      ctx.restore();
      return;
    }

    if (id === 'golden-shrimp') {
      var sSc = (isScruff ? 0.94 : 1.06) * (w / 58.5);
      var st = shrimpUncoilState(state, w, topY, botY);
      var idleSway = st.u < 0.005 ? (Math.sin(t * 2.55) * 0.065 + twitch * 1.8 + musicBounce * 0.85) : 0;
      var finRot = st.tipAngle + Math.PI * 0.5 + idleSway;
      var trHeart = function () {
        ctx.beginPath();
        ctx.moveTo(0, 12 * sSc);
        ctx.bezierCurveTo(-14 * sSc, 7 * sSc, -27.5 * sSc, 1 * sSc, -24.5 * sSc, -10 * sSc);
        ctx.bezierCurveTo(-22.5 * sSc, -21 * sSc, -17.5 * sSc, -27.5 * sSc, -11 * sSc, -26.5 * sSc);
        ctx.bezierCurveTo(-4.5 * sSc, -25.5 * sSc, -2 * sSc, -20.5 * sSc, 0, -17 * sSc);
        ctx.bezierCurveTo(2.5 * sSc, -21.5 * sSc, 7.5 * sSc, -28.5 * sSc, 14.5 * sSc, -28 * sSc);
        ctx.bezierCurveTo(22.5 * sSc, -27.5 * sSc, 27.5 * sSc, -19.5 * sSc, 24.5 * sSc, -9.5 * sSc);
        ctx.bezierCurveTo(21.5 * sSc, 2 * sSc, 11 * sSc, 8.5 * sSc, 0, 12 * sSc);
        ctx.closePath();
      };
      ctx.save(); ctx.translate(st.tipCenter.x, st.tipCenter.y); ctx.rotate(finRot);
      if (outlineOnly) { trHeart(); strokeWhite(); }
      else {
        fillVelvet(ctx, trHeart, { x: -26 * sSc, y: -29 * sSc, w: 52 * sSc, h: 42 * sSc }, { top: pal.leaf[0], mid: pal.leaf[1], bottom: pal.leaf[2] }, 0, 0, 1, 1, true);
        var pills = [[-9.5 * sSc, -7 * sSc, -0.46, 10.5 * sSc], [0.5 * sSc, -9.5 * sSc, -0.14, 9.2 * sSc], [10 * sSc, -10.5 * sSc, 0.24, 11.2 * sSc]];
        ctx.fillStyle = 'rgba(142,12,12,0.90)';
        for (var pi = 0; pi < 3; pi++) {
          ctx.save(); ctx.translate(pills[pi][0], pills[pi][1]); ctx.rotate(pills[pi][2]);
          roundedRectPath(ctx, -2 * sSc, -pills[pi][3] * 0.5, 4 * sSc, pills[pi][3], 2 * sSc); ctx.fill();
          ctx.restore();
        }
      }
      ctx.restore();
      return;
    }

    if (id === 'green-apple') {
      var aSc = isScruff ? 0.90 : 1.0;
      var stX = sOx * 0.45 - 1.0, stY = topY + h * 0.065;
      var sway = Math.sin(t * 2.55) * 0.075 + Math.sin(t * 4.9 + 0.5) * 0.018;
      var stemRot = -0.09 + twitch * 1.1 + sway * 0.35 + musicBounce * 0.30;
      var leafRot = 1.44 + foldOut * 0.22 + squashLag * 0.35 - twitch * 2.8 + sway + musicBounce;
      var lLen = 65 * aSc, lHW = 25.2 * aSc;
      var traceStem = function () {
        ctx.beginPath();
        ctx.moveTo(-6.2 * aSc, 8);
        ctx.bezierCurveTo(-6.5 * aSc, -5 * aSc, -7.6 * aSc, -16 * aSc, -6.4 * aSc, -25 * aSc);
        ctx.bezierCurveTo(-3.6 * aSc, -29.8 * aSc, 3.6 * aSc, -29.2 * aSc, 6.0 * aSc, -24.2 * aSc);
        ctx.bezierCurveTo(5.4 * aSc, -14 * aSc, 5.5 * aSc, -4 * aSc, 5.8 * aSc, 8);
        ctx.closePath();
      };
      ctx.save(); ctx.translate(stX, stY); ctx.rotate(stemRot);
      if (outlineOnly) { traceStem(); strokeWhite(); }
      else drawPlushStem(ctx, traceStem, { x: -8 * aSc, y: -30 * aSc, w: 16 * aSc, h: 38 * aSc }, pal.stem);
      ctx.restore();

      ctx.save(); ctx.translate(stX + 5.5, stY - 4.0); ctx.rotate(leafRot);
      var trLeaf = function () { traceOvalLeaf(ctx, lLen, lHW); };
      if (outlineOnly) { trLeaf(); strokeWhite(); }
      else {
        drawThickLeaf(ctx, trLeaf, lLen, lHW, pal.leaf, false, true, 1);
        ctx.save(); trLeaf(); ctx.clip();
        ctx.lineCap = 'round';
        var drawVeins = function (col, lw, dy) {
          ctx.strokeStyle = col; ctx.lineWidth = lw;
          ctx.beginPath();
          ctx.moveTo(0, -lLen * 0.16 + dy); ctx.lineTo(0, -lLen * 0.78 + dy);
          ctx.moveTo(-1.8, -lLen * 0.34 + dy); ctx.lineTo(-lHW * 0.56, -lLen * 0.50 + dy);
          ctx.moveTo(1.8, -lLen * 0.34 + dy); ctx.lineTo(lHW * 0.56, -lLen * 0.50 + dy);
          ctx.moveTo(-1.6, -lLen * 0.54 + dy); ctx.lineTo(-lHW * 0.48, -lLen * 0.69 + dy);
          ctx.moveTo(1.6, -lLen * 0.54 + dy); ctx.lineTo(lHW * 0.48, -lLen * 0.69 + dy);
          ctx.stroke();
        };
        drawVeins('rgba(82,184,122,0.32)', 3.4, 1.0);
        drawVeins('rgba(13,64,32,0.88)', 2.1, 0);
        ctx.restore();
      }
      ctx.restore();
      return;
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
    var rimW = (WHITE_OUTLINE_W * 2) / Math.max(0.6, Math.min(sx, sy));
    var attachBefore = pal.id === 'acoustic-guitar' || pal.id === 'green-apple';
    var attachAfter = pal.id === 'banana-bro' || pal.id === 'bass-bro' || pal.id === 'golden-shrimp';

    ctx.save();
    ctx.translate(seatX, seatY);
    ctx.rotate(state.bodyTilt || 0);
    ctx.scale(sx, sy);

    var tr = function () { traceBodyById(ctx, pal.id, topY, botY, w, lieS, state); };
    if (outlineOnly) {
      if (attachBefore || attachAfter) {
        drawBodyAttachments(ctx, pal.id, topY, botY, w, lieS, state, pal, sOx, true, rimW, false);
      }
      tr();
      ctx.strokeStyle = '#FFFFFF';
      ctx.lineWidth = rimW;
      ctx.lineJoin = 'round';
      ctx.stroke();
    } else {
      if (attachBefore) {
        drawBodyAttachments(ctx, pal.id, topY, botY, w, lieS, state, pal, sOx, false, rimW, false);
      }
      if (pal.id === 'watermelon-bro') {
        drawWatermelonInterior(ctx, topY, botY, w, lieS, pal, sOx, sOy, sSX, sSY);
      } else if (pal.id === 'acoustic-guitar') {
        drawAcousticGuitarInterior(ctx, topY, botY, w, lieS, pal, sOx, sOy, sSX, sSY);
      } else {
        var bb = { x: -w * 1.05, y: topY, w: w * 2.1, h: botY - topY };
        fillVelvet(ctx, tr, bb, { top: pal.top, mid: pal.mid, bottom: pal.bottom, edge: pal.mid }, sOx, sOy, sSX, sSY, false);
        ctx.save();
        tr();
        ctx.clip();
        drawCharacterBodyDetails(ctx, pal.id, topY, botY, w, lieS, pal, sOx, sOy, state);
        ctx.restore();
      }
      if (attachAfter) {
        drawBodyAttachments(ctx, pal.id, topY, botY, w, lieS, state, pal, sOx, false, rimW, false);
      }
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
    var isBass = id === 'bass-bro', isGuitar = id === 'acoustic-guitar';
    var isShrimp = id === 'golden-shrimp', isBunny = id === 'pure-bunny';
    var isGreenApple = id === 'green-apple';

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
    var musicCycle = Math.abs(state.musicPhase || 0) % 72;
    var musicChorus = music > 0.48 && (state.forceStarry || (musicCycle >= 0.4 && musicCycle <= 26));
    var starryExcited = (musicChorus || (state.huntIntensity || 0) > 0.68) && !fierceGrin && dizzy < 0.28 && !password && !sleeping && !happy && !squint && yawn < 0.05 && startle < 0.25;
    var hunt = clamp(Math.max(state.huntIntensity || 0, state.shakeHunt || 0, startle * 0.9), 0, 1);

    // Blush
    if (isGreenApple) {
      // Official STAYREAL Green Apple: bold round golden-mustard embroidered cheek circles!
      for (var gs = -1; gs <= 1; gs += 2) {
        var gcx = gs * 29, gcy = 10.3;
        ctx.fillStyle = 'rgba(238,158,18,0.96)';
        ctx.beginPath(); ctx.ellipse(gcx, gcy, 5.6, 5.8, 0, 0, Math.PI * 2); ctx.fill();
        ctx.fillStyle = 'rgba(255,208,74,0.48)';
        ctx.beginPath(); ctx.ellipse(gcx - 0.6, gcy - 0.8, 3.4, 3.4, 0, 0, Math.PI * 2); ctx.fill();
        ctx.strokeStyle = 'rgba(189,114,6,0.72)'; ctx.lineWidth = 1.0;
        ctx.beginPath(); ctx.ellipse(gcx, gcy, 5.6, 5.8, 0, 0, Math.PI * 2); ctx.stroke();
      }
    } else if (!isWatermelon && !isBanana && !isBass && !isGuitar && !isShrimp) {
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
      // Official STAYREAL Watermelon Bro: chunky bold black 3-peak trembling zigzag mouth!
      ctx.strokeStyle = INK; ctx.lineWidth = 4.5;
      var my = mouthY - 0.5;
      ctx.beginPath();
      ctx.moveTo(-22.5, my + 4.2);
      ctx.quadraticCurveTo(-18.5, my - 3.8, -14.8, my - 3.4);
      ctx.quadraticCurveTo(-11.0, my + 4.6, -7.2, my + 4.0);
      ctx.quadraticCurveTo(-3.6, my - 4.0, 0.0, my - 3.6);
      ctx.quadraticCurveTo(3.6, my + 4.6, 7.2, my + 4.0);
      ctx.quadraticCurveTo(11.0, my - 3.8, 14.8, my - 3.4);
      ctx.quadraticCurveTo(18.5, my + 4.4, 22.5, my + 4.2);
      ctx.stroke();
    } else if (isBanana) {
      // Official STAYREAL Banana Bro: cheerful crescent smile + iconic straight vertical turquoise snot bar!
      var bmy = mouthY - 2.5;
      ctx.strokeStyle = INK; ctx.lineWidth = 4.0;
      ctx.beginPath();
      ctx.moveTo(-18.0, bmy - 8.0);
      ctx.bezierCurveTo(-16.5, bmy + 4.8, -4.5, bmy + 7.2, 4.5, bmy + 5.8);
      ctx.quadraticCurveTo(12.0, bmy + 3.2, 18.5, bmy - 4.0);
      ctx.stroke();
      ctx.save();
      ctx.translate(-1.4, bmy - 5.5); ctx.rotate(0.05);
      roundedRectPath(ctx, -2.4, 0, 4.8, 21.0, 2.4);
      ctx.fillStyle = '#28C4D4'; ctx.fill();
      ctx.strokeStyle = 'rgba(20,138,152,0.88)'; ctx.lineWidth = 1.1; ctx.stroke();
      ctx.fillStyle = 'rgba(136,236,244,0.55)'; ctx.fillRect(-0.9, 2.2, 1.4, 15.5);
      ctx.restore();
    } else if (isGuitar) {
      // Official STAYREAL Acoustic Guitar: relaxed handlebar wavy mustache `~⌒~`
      var glift = (happy ? 1.2 : 0) + (squint ? 0.8 : 0);
      var gmy = mouthY - 2.0 - glift;
      ctx.strokeStyle = INK; ctx.lineWidth = 4.2;
      ctx.beginPath();
      ctx.moveTo(-14.8, gmy - 0.6);
      ctx.quadraticCurveTo(-11.2, gmy + 2.6, -6.2, gmy + 1.4);
      ctx.quadraticCurveTo(-2.8, gmy - 2.0, 0.0, gmy - 2.0);
      ctx.quadraticCurveTo(2.8, gmy - 2.0, 6.2, gmy + 1.4);
      ctx.quadraticCurveTo(11.2, gmy + 2.6, 14.8, gmy - 0.6);
      ctx.stroke();
    } else if (isBass) {
      // Official STAYREAL Bass Bro: crisp slanted smirk + single white triangular tooth on right corner + left cheek tick!
      var smy = mouthY - 0.6;
      ctx.beginPath();
      ctx.moveTo(-2.2, smy - 0.8); ctx.lineTo(13.5, smy - 5.2);
      ctx.quadraticCurveTo(15.2, smy + 0.8, 11.8, smy + 5.6);
      ctx.quadraticCurveTo(4.5, smy + 3.6, -2.2, smy - 0.8);
      ctx.closePath();
      ctx.fillStyle = '#FFFFFF'; ctx.fill();
      ctx.strokeStyle = INK; ctx.lineWidth = 3.3; ctx.stroke();
      ctx.lineWidth = 3.4;
      ctx.beginPath();
      ctx.moveTo(-12.6, smy + 1.8); ctx.lineTo(-1.8, smy - 0.9);
      ctx.moveTo(-13.8, smy + 2.8); ctx.lineTo(-10.8, smy - 1.6);
      ctx.stroke();
    } else if (isGreenApple) {
      // Official STAYREAL Green Apple: wide thick rounded black `v`-wave smile!
      var alift = (happy ? 1.4 : 0) + (squint ? 1.0 : 0);
      var amy = mouthY - 1.5 - alift;
      ctx.strokeStyle = INK; ctx.lineWidth = 4.1;
      ctx.beginPath();
      ctx.moveTo(-11.5, amy - 1.0);
      ctx.quadraticCurveTo(-5.2, amy - 0.6, 0.0, amy + 4.4);
      ctx.quadraticCurveTo(5.2, amy - 0.6, 11.5, amy - 1.0);
      ctx.stroke();
    } else if (isShrimp) {
      // Official STAYREAL Golden Shrimp: compact rounded thick black `u` smile!
      var shlift = (happy ? 1.2 : 0) + (squint ? 0.8 : 0);
      var shmy = mouthY - 3.6 - shlift;
      ctx.strokeStyle = INK; ctx.lineWidth = 4.0;
      ctx.beginPath();
      ctx.moveTo(-5.8, shmy - 1.2);
      ctx.quadraticCurveTo(0.0, shmy + 7.2, 5.8, shmy - 1.2);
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
    var gazeX = clamp(state.eyeGazeX || 0, -1, 1) * 2.4;
    var gazeY = clamp(state.eyeGazeY || 0, -1, 1) * 3.2;
    var grow = hunt * 0.20 + startle * 0.12;
    var eyeSep = isWatermelon ? 13.0 : (isBass ? 12.4 : (isShrimp ? 12.2 : 11.2));
    var whiteRX = (isWatermelon ? 10.6 : (isGreenApple ? 10.5 : (isGuitar ? 9.8 : (isBass ? 10.2 : (isShrimp ? 9.6 : (isBanana ? 9.0 : 8.8)))))) + grow * 2.0;
    var whiteRY = (isWatermelon ? 13.4 : (isGreenApple ? 14.5 : (isGuitar ? 13.0 : (isBass ? 14.4 : (isShrimp ? 12.8 : (isBanana ? 10.2 : 13.8)))))) + grow * 2.0;
    var calmWinkRight = isBass && !starryExcited && !fierceGrin && startle < 0.25 && dizzy < 0.28 && !happy && !squint && !sleeping && !password && open > 0.25;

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
        // Exact STAYREAL Bass Bro double-layered chunky curved wink + parallel arched brow!
        ctx.save(); ctx.translate(x + 0.5, -1.5);
        ctx.strokeStyle = INK; ctx.lineWidth = 3.4; ctx.lineCap = 'round';
        ctx.beginPath();
        ctx.moveTo(-8.6, 1.6); ctx.quadraticCurveTo(1.8, -5.4, 9.6, 6.2);
        ctx.moveTo(-8.2, -3.4); ctx.quadraticCurveTo(1.4, -10.8, 9.0, -0.4);
        ctx.stroke(); ctx.restore(); continue;
      }

      // White embroidered eye oval
      ctx.save();
      ctx.shadowColor = 'rgba(0,0,0,0.20)'; ctx.shadowBlur = 1.4; ctx.shadowOffsetY = 0.8;
      ctx.fillStyle = '#FFFFFF';
      ctx.beginPath(); ctx.ellipse(x, -3, whiteRX, whiteRY, 0, 0, Math.PI * 2); ctx.fill();
      ctx.restore();

      ctx.save();
      ctx.beginPath(); ctx.ellipse(x, -3, whiteRX, whiteRY, 0, 0, Math.PI * 2); ctx.clip();
      var irisRX = (isWatermelon ? 6.0 : (isGreenApple ? 7.2 : (isGuitar ? 7.4 : (isBass ? 7.2 : (isShrimp ? 6.8 : (isBanana ? 5.6 : 5.2)))))) + grow * 2.2;
      var irisRY = (isWatermelon ? 7.6 : (isGreenApple ? 10.5 : (isGuitar ? 10.4 : (isBass ? 11.2 : (isShrimp ? 9.8 : (isBanana ? 6.4 : 8.8)))))) + grow * 2.8;
      var icx = x + gazeX, icy = -3 + gazeY - (isWatermelon && !starryExcited ? 1.2 : 0);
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
      if (isWatermelon && !starryExcited && startle < 0.25 && anger < 0.20) {
        // Official STAYREAL Watermelon Bro: heavy coral-pink satin-embroidered worried `八`-tilt eyelids!
        var lidY = (-3 - whiteRY) + whiteRY * 2 * (0.44 + (1 - open) * 0.44);
        var slope = x < 0 ? -2.8 : 2.8;
        ctx.beginPath();
        ctx.moveTo(x - whiteRX - 2, -3 - whiteRY - 2);
        ctx.lineTo(x + whiteRX + 2, -3 - whiteRY - 2);
        ctx.lineTo(x + whiteRX + 2, lidY + slope);
        ctx.lineTo(x - whiteRX - 2, lidY - slope);
        ctx.closePath();
        ctx.fillStyle = '#F68599'; ctx.fill();
        ctx.strokeStyle = 'rgba(212,72,98,0.92)'; ctx.lineWidth = 1.6;
        ctx.beginPath(); ctx.moveTo(x - whiteRX - 1, lidY - slope); ctx.lineTo(x + whiteRX + 1, lidY + slope); ctx.stroke();
      } else if (open < 0.98) {
        drawEyelid(ctx, x, -3, whiteRX, whiteRY, open, pal);
      }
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
    var faceX = pal.id === 'banana-bro' ? 21.0 : (pal.id === 'bass-bro' ? 1.5 : (pal.id === 'golden-shrimp' ? -26.0 : 0));
    var faceY = -5.5, faceScale = 1.0;
    if (pal.id === 'watermelon-bro') { faceY = -7.5; faceScale = 1.02; }
    else if (pal.id === 'banana-bro') { faceY = 8.0; faceScale = 0.86; }
    else if (pal.id === 'acoustic-guitar') { faceY = 10.2; faceScale = 0.87; }
    else if (pal.id === 'bass-bro') { faceY = -1.2; faceScale = 0.90; }
    else if (pal.id === 'golden-shrimp') { faceY = -1.5; faceScale = 0.83; }
    else if (pal.id === 'green-apple') { faceY = -1.5; faceScale = 0.98; }
    var fp2 = projectHead3D(faceX, faceY, 24, yawRad * 0.72, pitchRad * 0.78);
    ctx.translate(fp2.x, fp2.y);
    if (pal.id === 'golden-shrimp' || pal.id === 'banana-bro') ctx.rotate(0.07);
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

    // Puffy cotton paw ball (or cute tangerine-coral plush shrimp claw for Golden Shrimp!)
    if (pal.id === 'golden-shrimp') {
      var cr = pr * 1.05;
      ctx.save();
      ctx.beginPath(); ctx.arc(p2.x, p2.y, cr, 0, Math.PI * 2); ctx.clip();
      var cg = ctx.createRadialGradient(p2.x - cr * 0.24, p2.y - cr * 0.28, 0, p2.x, p2.y, cr * 1.15);
      cg.addColorStop(0, '#FF8A38'); cg.addColorStop(0.58, '#F66424'); cg.addColorStop(1, '#D83A14');
      ctx.fillStyle = cg;
      ctx.fillRect(p2.x - cr - 2, p2.y - cr - 2, cr * 2 + 4, cr * 2 + 4);
      drawPlushGrain(ctx, { x: p2.x - cr, y: p2.y - cr, w: cr * 2, h: cr * 2 }, 0, 0, 1, 1, 0.65, 'soft-light');
      ctx.restore();
      ctx.save();
      ctx.strokeStyle = 'rgba(216,58,20,0.55)'; ctx.lineWidth = 1.0;
      ctx.beginPath(); ctx.arc(p2.x, p2.y, cr - 0.5, 0, Math.PI * 2); ctx.stroke();
      ctx.strokeStyle = 'rgba(158,30,10,0.68)'; ctx.lineWidth = 1.15; ctx.lineCap = 'round';
      ctx.beginPath(); ctx.moveTo(p2.x, p2.y + cr * 0.28); ctx.lineTo(p2.x, p2.y + cr * 0.85); ctx.stroke();
      ctx.restore();
      return;
    }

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

  function bodyShouldersFor(seatX, seatY, head, state, id) {
    var lieS = smoothstep(0, 1, clamp(state.lieIntensity || 0, 0, 1));
    var squash = state.bodySquash || 1;
    var sy = squash * (1 - lieS * RIG.lieSquash);
    var sx = (1 + (1 - squash) * RIG.squashWiden) * (1 + lieS * 0.08);
    var breath = Math.sin((state.time || 0) * 2.1) * 1.6 * (1 - lieS);
    var m = bodyMetricsFor(id);
    var w = m.baseW * (1 + lieS * 0.09) / sx;
    var ballH = m.baseH - lieS * 22;
    var topY = ((head.y - seatY) - (m.topDrop - lieS * 10.5) + breath * 0.5) / Math.max(0.3, sy);
    var botY = topY + ballH / Math.max(0.3, sy), h = botY - topY;
    var lfX = -0.62, lfY = 0.68, rfX = 0.62, rfY = 0.68, idleX = 28.0, w0 = 17.5, w1 = 14.2, flare = 6;
    if (id === 'banana-bro') { lfX = -0.44; lfY = 0.74; rfX = 0.42; rfY = 0.72; idleX = 31.0; }
    else if (id === 'bass-bro') { lfX = -0.74; lfY = 0.72; rfX = 0.74; rfY = 0.72; idleX = 36.5; }
    else if (id === 'watermelon-bro') { lfX = -0.60; lfY = 0.68; rfX = 0.60; rfY = 0.68; idleX = 36.0; }
    else if (id === 'acoustic-guitar') { lfX = -0.66; lfY = 0.72; rfX = 0.66; rfY = 0.72; idleX = 29.0; }
    else if (id === 'green-apple') { lfX = -0.60; lfY = 0.69; rfX = 0.60; rfY = 0.69; idleX = 28.5; }
    else if (id === 'golden-shrimp') { lfX = -0.48; lfY = 0.82; rfX = 0.48; rfY = 0.82; idleX = 26.5; w0 = 10.2; w1 = 8.2; flare = 11; }
    var c = Math.cos(state.bodyTilt || 0), s = Math.sin(state.bodyTilt || 0);
    function toW(lx, ly) {
      var px = lx * sx, py = ly * sy;
      return { x: seatX + px * c - py * s, y: seatY + px * s + py * c };
    }
    return { ls: toW(w * lfX, topY + h * lfY), rs: toW(w * rfX, topY + h * rfY), idleX: idleX, w0: w0, w1: w1, flare: flare };
  }

  function armSpecFor(id) {
    if (id === 'bass-bro') return { shX: 37.0, idleX: 36.5, shYOff: 22, w0: 17.5, w1: 14.2, flare: 6 };
    if (id === 'watermelon-bro') return { shX: 40.0, idleX: 36.0, shYOff: 22, w0: 17.5, w1: 14.2, flare: 6 };
    if (id === 'banana-bro') return { shX: 31.0, idleX: 31.0, shYOff: 18, w0: 17.5, w1: 14.2, flare: 6 };
    if (id === 'golden-shrimp') return { shX: 28.0, idleX: 26.5, shYOff: 12, w0: 10.2, w1: 8.2, flare: 11 };
    return { shX: 32.0, idleX: 28.0, shYOff: 22, w0: 17.5, w1: 14.2, flare: 6 };
  }

  function drawArms(ctx, seatX, seatY, head, state, pal, outlineOnly, holdingGamepad) {
    var lieS = smoothstep(0, 1, clamp(state.lieIntensity || 0, 0, 1));
    if (lieS > 0.76) return;
    var dizzy = clamp(state.dizzyVisual !== undefined ? state.dizzyVisual : (state.dizzyIntensity || 0), 0, 1);
    if (dizzy >= 0.48) return;
    var dizzyFade = 1 - smoothstep(0.34, 0.48, dizzy);
    if (outlineOnly && dizzy > 0.40) return;
    ctx.save();
    if (!outlineOnly && dizzyFade < 0.999) ctx.globalAlpha *= dizzyFade;
    var bs = bodyShouldersFor(seatX, seatY, head, state, pal.id);
    var ls = bs.ls, rs = bs.rs;
    var lPos = state.leftPaw || LEFT_PAW_REST;
    var rPos = state.rightPaw || RIGHT_PAW_REST;
    var lActive = state.leftPawActive || holdingGamepad || Math.hypot(lPos.x - LEFT_PAW_REST.x, lPos.y - LEFT_PAW_REST.y) > 5;
    var rActive = state.rightPawActive || holdingGamepad || Math.hypot(rPos.x - RIGHT_PAW_REST.x, rPos.y - RIGHT_PAW_REST.y) > 5;

    var idleBotY = Math.max(Math.max(ls.y, rs.y) + 12, seatY + 1 + lieS * 6);
    var lTip = lActive ? lPos : { x: seatX - bs.idleX, y: idleBotY };
    var rTip = rActive ? rPos : { x: seatX + bs.idleX, y: idleBotY };
    var lMid = { x: (ls.x + lTip.x) * 0.5 - bs.flare, y: (ls.y + lTip.y) * 0.5 - (lActive ? 7 : 0) };
    var rMid = { x: (rs.x + rTip.x) * 0.5 + bs.flare, y: (rs.y + rTip.y) * 0.5 - (rActive ? 7 : 0) };
    drawPlushArm(ctx, ls, lMid, lTip, bs.w0, bs.w1, pal, outlineOnly);
    drawPlushArm(ctx, rs, rMid, rTip, bs.w0, bs.w1, pal, outlineOnly);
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
    var tallDrop = (pal.id === 'acoustic-guitar' || pal.id === 'bass-bro') ? 18 : 0;
    var head = { x: SEAT_ANCHOR.x + (state.bodyShiftX || 0), y: 122 - scruff * 10 + tallDrop };
    var yawRad = (state.headYaw || 0) * RIG.yawPerUnit * 0.5;
    var pitchRad = (state.headPitch || 0) * RIG.pitchPerUnit * 0.5;
    var t = state.time || 0;
    var isSh = pal.id === 'golden-shrimp';
    var scW0 = isSh ? 9.6 : 15, scW1 = isSh ? 8.0 : 12.5;

    ctx.save();
    ctx.translate(head.x, head.y - 42);
    ctx.rotate(swing * 0.32);
    ctx.translate(-head.x, -(head.y - 42));

    // White outline pass
    drawTopAccessory(ctx, head, state, pal, true, yawRad, pitchRad, 0.35, 0);
    drawScruffBody(ctx, head, state, pal, true);
    var sway = Math.sin(t * 4.5) * 6 + swing * 18;
    var shW = armSpecFor(pal.id).shX;
    var ls = { x: head.x - shW, y: head.y + 18 }, rs = { x: head.x + shW, y: head.y + 18 };
    var lt = { x: head.x - (shW + 5) + sway, y: head.y + 62 }, rt = { x: head.x + (shW + 5) + sway, y: head.y + 62 };
    drawPlushArm(ctx, ls, { x: (ls.x + lt.x) * 0.5 - 3, y: (ls.y + lt.y) * 0.5 }, lt, scW0, scW1, pal, true);
    drawPlushArm(ctx, rs, { x: (rs.x + rt.x) * 0.5 + 3, y: (rs.y + rt.y) * 0.5 }, rt, scW0, scW1, pal, true);

    // Fill pass
    drawTopAccessory(ctx, head, state, pal, false, yawRad, pitchRad, 0.35, 0);
    drawScruffBody(ctx, head, state, pal, false);
    drawPlushArm(ctx, ls, { x: (ls.x + lt.x) * 0.5 - 3, y: (ls.y + lt.y) * 0.5 }, lt, scW0, scW1, pal, false);
    drawPlushArm(ctx, rs, { x: (rs.x + rt.x) * 0.5 + 3, y: (rs.y + rt.y) * 0.5 }, rt, scW0, scW1, pal, false);
    drawFace(ctx, head, state, pal, yawRad, pitchRad, scruff);
    drawMaydayLightstick(ctx, head, state, pal);
    ctx.restore();
  }

  function drawScruffBody(ctx, head, state, pal, outlineOnly) {
    var topY = -43.5, botY = 58, w = 46.5;
    if (pal.id === 'watermelon-bro') { topY = -41; botY = 53; w = 64.5; }
    else if (pal.id === 'banana-bro') { topY = -54; botY = 62; w = 66.5; }
    else if (pal.id === 'acoustic-guitar') { topY = -48; botY = 52; w = 48; }
    else if (pal.id === 'bass-bro') { topY = -40; botY = 58; w = 49; }
    else if (pal.id === 'golden-shrimp') { topY = -44; botY = 50; w = 56; }
    else if (pal.id === 'green-apple') { topY = -44; botY = 52; w = 54.5; }
    var rimW = WHITE_OUTLINE_W * 2;
    var attachBefore = pal.id === 'acoustic-guitar' || pal.id === 'green-apple';
    var attachAfter = pal.id === 'banana-bro' || pal.id === 'bass-bro' || pal.id === 'golden-shrimp';

    ctx.save();
    ctx.translate(head.x, head.y);
    var tr2 = function () { traceBodyById(ctx, pal.id, topY, botY, w, 0, null); };
    if (outlineOnly) {
      if (attachBefore || attachAfter) {
        drawBodyAttachments(ctx, pal.id, topY, botY, w, 0, state, pal, 0, true, rimW, true);
      }
      tr2(); ctx.strokeStyle = '#FFFFFF'; ctx.lineWidth = rimW; ctx.lineJoin = 'round'; ctx.stroke();
    } else {
      if (attachBefore) {
        drawBodyAttachments(ctx, pal.id, topY, botY, w, 0, state, pal, 0, false, rimW, true);
      }
      if (pal.id === 'watermelon-bro') {
        drawWatermelonInterior(ctx, topY, botY, w, 0, pal, 0, 0, 1, 1);
      } else if (pal.id === 'acoustic-guitar') {
        drawAcousticGuitarInterior(ctx, topY, botY, w, 0, pal, 0, 0, 1, 1);
      } else {
        fillVelvet(ctx, tr2, { x: -w * 1.05, y: topY, w: w * 2.1, h: botY - topY }, { top: pal.top, mid: pal.mid, bottom: pal.bottom, edge: pal.mid }, 0, 0, 1, 1, false);
        ctx.save(); tr2(); ctx.clip();
        drawCharacterBodyDetails(ctx, pal.id, topY, botY, w, 0, pal, 0, 0, null);
        ctx.restore();
      }
      if (attachAfter) {
        drawBodyAttachments(ctx, pal.id, topY, botY, w, 0, state, pal, 0, false, rimW, true);
      }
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
  function coverEyeGoalsFor(id) {
    switch (id) {
      case 'acoustic-guitar': return [{ x: -10.5, y: 7.5 }, { x: 10.5, y: 7.5 }];
      case 'bass-bro': return [{ x: -9.5, y: -3.5 }, { x: 12.5, y: -3.5 }];
      case 'golden-shrimp': return [{ x: -35.0, y: -4.0 }, { x: -17.0, y: -4.0 }];
      case 'banana-bro': return [{ x: 11.5, y: 6.5 }, { x: 30.5, y: 6.5 }];
      case 'watermelon-bro': return [{ x: -12.5, y: -11.5 }, { x: 12.5, y: -11.5 }];
      case 'green-apple': return [{ x: -11.5, y: -4.5 }, { x: 11.5, y: -4.5 }];
      default: return [{ x: -13.5, y: -13.5 }, { x: 13.5, y: -13.5 }];
    }
  }

  function drawCoverEyesPaws(ctx, seatX, seatY, head, state, pal, coverP) {
    if (coverP < 0.01) return;
    var s = coverP * coverP * (3 - 2 * coverP);
    var bs = bodyShouldersFor(seatX, seatY, head, state, pal.id);
    var ls = bs.ls, rs = bs.rs;
    var lRest = { x: seatX - bs.idleX, y: seatY + 1 };
    var rRest = { x: seatX + bs.idleX, y: seatY + 1 };
    var goals = coverEyeGoalsFor(pal.id);
    var lEye = { x: head.x + goals[0].x, y: head.y + goals[0].y };
    var rEye = { x: head.x + goals[1].x, y: head.y + goals[1].y };
    var lTip = { x: lRest.x + (lEye.x - lRest.x) * s, y: lRest.y + (lEye.y - lRest.y) * s };
    var rTip = { x: rRest.x + (rEye.x - rRest.x) * s, y: rRest.y + (rEye.y - rRest.y) * s };
    var lMid = { x: (ls.x + lTip.x) * 0.5 - 10 * s, y: (ls.y + lTip.y) * 0.5 + 3 };
    var rMid = { x: (rs.x + rTip.x) * 0.5 + 10 * s, y: (rs.y + rTip.y) * 0.5 + 3 };
    var cw0 = pal.id === 'golden-shrimp' ? 10.2 : 16.5;
    var cw1 = pal.id === 'golden-shrimp' ? 9.6 : 16.5;
    // Soft plush drop-shadow only (no stark white sticker seam cutting across the doll's own cheeks!)
    drawPlushArm(ctx, ls, lMid, lTip, cw0, cw1, pal, false);
    drawPlushArm(ctx, rs, rMid, rTip, cw0, cw1, pal, false);
  }

  // ---- Head-Butt Skin-Swap Choreography (new doll trots in from left & knocks old doll flying off right!) ----
  function drawDollBodyUnit(ctx, seatX, seatY, head, state, pal, yawRad, pitchRad, holdingGamepad, forceStartle) {
    var coverP = clamp(state.coverEyes || 0, 0, 1);
    // Pass 1: White sticker outline
    drawTopAccessory(ctx, head, state, pal, true, yawRad, pitchRad, state.earFold || 0, (state.earTwitch || 0) * 0.045);
    drawSilhouette(ctx, seatX, seatY, head, state, pal, true);
    if (coverP < 0.02) drawArms(ctx, seatX, seatY, head, state, pal, true, holdingGamepad);

    // Pass 2: Coral-fleece plush layers
    drawTopAccessory(ctx, head, state, pal, false, yawRad, pitchRad, state.earFold || 0, (state.earTwitch || 0) * 0.045);
    drawSilhouette(ctx, seatX, seatY, head, state, pal, false);
    if (coverP < 0.02) {
      if (holdingGamepad) {
        drawArms(ctx, seatX, seatY, head, state, pal, false, true);
        drawGamepad(ctx, seatX, state, pal.stick);
      } else {
        drawArms(ctx, seatX, seatY, head, state, pal, false, false);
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
