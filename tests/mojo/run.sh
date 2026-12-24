#!/usr/bin/env bash
# Headless MOJO plush render check (tests/mojo/render_mojo.swift) — real CatRenderer.draw into an offscreen CGContext.
# Writes _tmp/mojo-verify/bubu-poses.png and _tmp/mojo-verify/all-12-live.png; exit 1 if a check fails.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
python3 - "$ROOT" "$WORK" <<'PY'
from pathlib import Path
import sys
root, out = map(Path, sys.argv[1:])
(out/'CatPhysics.swift').write_text((root/'Sources/CatPhysics.swift').read_text().replace('private(set) ',''))
src = (root/'Sources/CatRenderer.swift').read_text().replace('enum CatRenderer {','enum CurrentRenderer {').replace('CatSettings.shared','RenderSettings.shared')
src += '\n' + (root/'Sources/MojoRenderer.swift').read_text().replace('extension CatRenderer','extension CurrentRenderer')
(out/'CurrentRenderer.swift').write_text(src)
# top-level code needs a file named main.swift; keep the source as tests/mojo/render_mojo.swift
(out/'main.swift').write_text((root/'tests/mojo/render_mojo.swift').read_text())
PY
swiftc -module-cache-path "$WORK/cache" \
 "$ROOT/Sources/KeyMap.swift" "$ROOT/Sources/InputEngine.swift" "$ROOT/Sources/CoatPatterns.swift" "$ROOT/Sources/BeagleAtlas.swift" "$ROOT/Sources/MojoAtlas.swift" \
 "$WORK/CatPhysics.swift" "$WORK/CurrentRenderer.swift" "$WORK/main.swift" -o "$WORK/render_mojo" \
 -framework AppKit -framework CoreGraphics -framework QuartzCore -framework IOKit -framework ApplicationServices -framework Carbon -framework ImageIO
"$WORK/render_mojo" "$ROOT"
