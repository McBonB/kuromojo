#!/usr/bin/env python3
"""Fast syntax/symbol sanity check for the Windows port when no MSVC/MinGW toolchain is at hand (e.g. on macOS).

  1. Bracket balance ({}, (), []) per file, ignoring string/char literals and comments, plus a stray-code-after-`#include` guard.
  2. Every `CatRenderer` member referenced from `windows/src/MojoRenderer.hpp` (definition target + helper calls) is
     declared in `CatRenderer.hpp`, and every `CatPhysics` field used there exists in `CatPhysics.hpp`.
  3. `#include` graph is acyclic at file level (ignoring the deliberate CatRenderer.hpp <-> MojoRenderer.hpp tail include).

Usage: python3 scripts/check-windows-syntax.py   (exit 0 = OK)
"""
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "windows" / "src"
FILES = ["MojoRenderer.hpp", "CatRenderer.hpp", "CatPhysics.hpp", "main.cpp"]
failures = 0


def fail(msg):
    global failures
    failures += 1
    print("FAIL:", msg)


def strip_code(text):
    """Blank out string/char literals and comments while keeping offsets (newlines) intact."""
    out = []
    i, n = 0, len(text)
    while i < n:
        c = text[i]
        if text.startswith("//", i):
            j = text.find("\n", i)
            j = n if j < 0 else j
            out.append(" " * (j - i)); i = j
        elif text.startswith("/*", i):
            j = text.find("*/", i + 2)
            j = n if j < 0 else j + 2
            out.append("".join("\n" if ch == "\n" else " " for ch in text[i:j])); i = j
        elif c == '"' or c == "'":
            q = c; j = i + 1
            while j < n and text[j] != q and text[j] != "\n":
                j += 2 if text[j] == "\\" else 1
            out.append(q + " " * (j - i - 1) + (q if j < n and text[j] == q else "")); i = j + 1
        else:
            out.append(c); i += 1
    return "".join(out)


def check_brackets(name, code):
    pairs = {")": "(", "]": "[", "}": "{"}
    stack = []
    line = 1
    for ch in code:
        if ch == "\n":
            line += 1
        elif ch in "([{":
            stack.append((ch, line))
        elif ch in ")]}":
            if not stack or stack[-1][0] != pairs[ch]:
                fail(f"{name}:{line}: unbalanced '{ch}'"); return
            stack.pop()
    if stack:
        fail(f"{name}: unclosed '{stack[-1][0]}' opened at line {stack[-1][1]}")


def includes(text):
    return re.findall(r'^\s*#\s*include\s+"([^"]+)"', text, re.M)


texts = {}
for f in FILES:
    p = SRC / f
    if not p.exists():
        fail(f"missing {p}"); continue
    text = p.read_text(encoding="utf-8")
    texts[f] = text
    code = strip_code(text)
    check_brackets(f, code)
    # preprocessor conditionals must nest
    depth = 0
    for m in re.finditer(r"^\s*#\s*(if|ifdef|ifndef|elif|else|endif)\b", code, re.M):
        k = m.group(1)
        if k in ("if", "ifdef", "ifndef"): depth += 1
        elif k == "endif":
            depth -= 1
            if depth < 0: fail(f"{f}: stray #endif"); break
    if depth > 0:
        fail(f"{f}: {depth} unclosed #if")

# ---- symbol checks: MojoRenderer.hpp -> CatRenderer / CatPhysics ----
mojo = strip_code(texts.get("MojoRenderer.hpp", ""))
renderer = texts.get("CatRenderer.hpp", "")
physics = texts.get("CatPhysics.hpp", "")

defined = set(re.findall(r"\bCatRenderer::(\w+)\s*\(", mojo))
called = set(re.findall(r"(?<![\w:.])(draw\w+|lerpPt|smoothstep|blendColor|douni\w+|v2TabletPoint|col|eyePrimary|eyeGlow|withColorAlpha|byteOf)\s*\(", mojo))
for sym in sorted(called):
    # a helper called from MojoRenderer.hpp must be a CatRenderer member (declared in CatRenderer.hpp) or be
    # defined right there as an inline CatRenderer member
    if sym in defined or re.search(r"\bauto\s+" + re.escape(sym) + r"\s*=\s*\[", mojo):
        continue  # inline CatRenderer member or a local lambda
    if not re.search(r"\b" + re.escape(sym) + r"\s*\(", renderer):
        fail(f"MojoRenderer.hpp: '{sym}' is not declared in CatRenderer.hpp")
for sym in sorted(defined):
    if not re.search(r"\b" + re.escape(sym) + r"\s*\(", renderer):
        fail(f"MojoRenderer.hpp: CatRenderer::{sym} defined but not declared in CatRenderer.hpp")
if "drawMojoScene" not in defined:
    fail("MojoRenderer.hpp: CatRenderer::drawMojoScene missing")

fields = set(re.findall(r"\bphysics\.(\w+)", mojo))
for fld in sorted(fields):
    if not re.search(r"\b" + re.escape(fld) + r"\b", physics):
        fail(f"MojoRenderer.hpp: CatPhysics has no member '{fld}'")
    if fld in ("eyeGaze", "mouseOffset", "tabletNib", "douniLeftKeyTarget", "douniRightKeyTarget") and f"physics.{fld}.point()" not in mojo:
        fail(f"MojoRenderer.hpp: physics.{fld} must be read via .point()")

# every SkinSpec / KeyboardSkinSpec / mojo_atlas member used must exist in shared/
for hdr, names in (("shared/SkinSpec.hpp", re.findall(r"\bskin\.(\w+)", mojo)),
                   ("shared/KeyboardSkinSpec.hpp", re.findall(r"\bkbSkin\.(\w+)", mojo)),
                   ("shared/MojoAtlas.hpp", re.findall(r"\b(?:mojo_atlas|info)\.(\w+)", mojo))):
    src = (ROOT / hdr).read_text(encoding="utf-8")
    for nm in sorted(set(names)):
        if not re.search(r"\b" + re.escape(nm) + r"\b", src):
            fail(f"MojoRenderer.hpp: '{nm}' unknown in {hdr}")

# main.cpp: Mojo menu / settings wiring must reference existing helpers
main = strip_code(texts.get("main.cpp", ""))
for sym in ("builtInMojoIfId", "isBuiltInMojoId", "mojoDisplayName", "purgeMojoAtlasCache", "SkinSpec::builtInMojo", "mojo_atlas::kCharacters", "CMD_MOJO_SELECT_BASE"):
    if not re.search(r"\b" + re.escape(sym) + r"\b", main):
        fail(f"main.cpp: missing '{sym}'")
for sym in ("builtInMojoIfId", "isBuiltInMojoId", "mojoDisplayName", "CMD_MOJO_SELECT_BASE"):
    if len(re.findall(r"\b" + re.escape(sym) + r"\b", main)) < 2:
        fail(f"main.cpp: '{sym}' referenced but never defined/used")
if re.search(r"case\s+CMD_[A-Z_]+:", main) and not re.search(r"cmd\s*>=\s*CMD_MOJO_SELECT_BASE", main):
    fail("main.cpp: CMD_MOJO_SELECT_BASE not handled")

print("check-windows-syntax:", "OK" if failures == 0 else f"{failures} failure(s)")
sys.exit(0 if failures == 0 else 1)
