#!/usr/bin/env bash
# Unified MOJO FAMILY gate (KuroMojo). Chains every check that must stay green across the three desktop ports:
#   1. atlas packing is current (scripts/gen-mojo-atlases.py --check)
#   2. C++17 embedded-byte contract test when present (tests/mojo/mojo_cpp_test.cpp)
#   3. cross-port contract + compliance static gate:
#        - every port renderer that exists has drawMojoScene, every port entry point resolves builtInMojo("mojo:<id>")
#        - LICENSE keeps the upstream chanke17 MIT notice; ASSET-NOTICE.md keeps the non-commercial + takedown pledge
#        - homepage/mojo-gallery.html lists all 12 character ids and loads no external resources
#   4. on macOS the headless real render (bash tests/mojo/run.sh)
# Exit 1 on the first failure. Ports not yet present in the working tree are reported as SKIP, not failures.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"
FAIL=0
step() { printf '\n[mojo] %s\n' "$1"; }
ok()   { printf '  ✓ %s\n' "$1"; }
skip() { printf '  - SKIP %s\n' "$1"; }
bad()  { printf '  ✗ %s\n' "$1"; FAIL=1; }
need() { if grep -qF -- "$2" "$1" 2>/dev/null; then ok "$1 contains $2"; else bad "$1 missing $2"; fi; }

step "1/4 atlas packing is current"
if python3 scripts/gen-mojo-atlases.py --check; then ok "gen-mojo-atlases --check"; else bad "gen-mojo-atlases --check"; fi

step "2/4 C++ embedded atlas contract"
if [ -f tests/mojo/mojo_cpp_test.cpp ]; then
    WORK="$(mktemp -d)"; trap 'rm -rf "$WORK"' EXIT
    if c++ -std=c++17 -O2 -I shared tests/mojo/mojo_cpp_test.cpp -o "$WORK/mojo_cpp_test" && "$WORK/mojo_cpp_test"; then ok "mojo_cpp_test"; else bad "mojo_cpp_test"; fi
else
    skip "tests/mojo/mojo_cpp_test.cpp not present"
fi

step "3/4 cross-port contract + compliance"
# Renderers: macOS, Windows (GDI+), and Linux (Cairo).
need Sources/MojoRenderer.swift "func drawMojoScene"
need Sources/MojoRenderer.swift "mojoTopAccNudges"
need Sources/MojoRenderer.swift "banana-bro"
need Sources/MojoRenderer.swift "bass-bro"
need Sources/MojoRenderer.swift "lightstickGlow"
if [ -f windows/src/MojoRenderer.hpp ]; then
    need windows/src/MojoRenderer.hpp "drawMojoScene"
    need windows/src/MojoRenderer.hpp "Bitmap::FromStream"
    need windows/src/MojoRenderer.hpp "mojoTopAccNudge"
    need windows/src/MojoRenderer.hpp "banana-bro"
    need windows/src/MojoRenderer.hpp "bass-bro"
    need windows/src/MojoRenderer.hpp "lightstickGlow"
    if python3 scripts/check-windows-syntax.py; then ok "check-windows-syntax.py"; else bad "check-windows-syntax.py"; fi
else
    skip "windows/src/MojoRenderer.hpp (not in this tree yet)"
fi
if [ -f linux/src/MojoRenderer.hpp ]; then
    need linux/src/MojoRenderer.hpp "drawMojoScene"
    need linux/src/MojoRenderer.hpp "cairo_image_surface_create_from_png_stream"
    need linux/src/MojoRenderer.hpp "mojoTopAccNudges"
    need linux/src/MojoRenderer.hpp "banana-bro"
    need linux/src/MojoRenderer.hpp "bass-bro"
    need linux/src/MojoRenderer.hpp "lightstickGlow"
else
    skip "linux/src/MojoRenderer.hpp (not in this tree yet)"
fi
# Entry points resolve the persisted "mojo:<id>" built-in skin on every port that is present.
need Sources/CatPhysics.swift "builtInMojoIfId"
if [ -f windows/src/MojoRenderer.hpp ]; then need windows/src/main.cpp "builtInMojo"; else skip "windows entry (MojoRenderer.hpp not in this tree yet)"; fi
if [ -f linux/src/main.cpp ]; then
    need linux/src/main.cpp "builtInMojo"
    need linux/src/main.cpp "purgeMojoAtlasCache"
    need linux/src/CatRenderer.hpp "drawMojoScene"
    need linux/src/CatPhysics.hpp "SkinRenderStyle::Mojo"
else skip "linux entry (not in this tree yet)"; fi
need shared/SkinSpec.hpp "builtInMojo"
# Licensing / compliance: upstream MIT author must survive; asset notice must keep the non-commercial + takedown pledge.
if grep -qi "chanke17" LICENSE && grep -q "MIT" LICENSE; then ok "LICENSE keeps chanke17 MIT"; else bad "LICENSE lost chanke17 / MIT"; fi
if grep -q "非商业" ASSET-NOTICE.md && grep -q "侵权" ASSET-NOTICE.md; then ok "ASSET-NOTICE non-commercial + takedown"; else bad "ASSET-NOTICE.md missing 非商业 / 侵权 statement"; fi
# Offline gallery: all 12 ids, no external subresources.
G=homepage/mojo-gallery.html
for ID in bubu-orange bubu-blue banana-bro cherry-twins red-apple sweet-peach watermelon-bro shy-strawberry green-apple little-chili pure-bunny bass-bro; do
    need "$G" "$ID"
done
if grep -Eqi 'src="(https?:)?//|<link[^>]+href="(https?:)?//|@import|url\((https?:)?//' "$G"; then bad "$G references external resources"; else ok "$G loads no external resources"; fi

step "4/4 headless macOS render (tests/mojo/run.sh)"
if [ "$(uname -s)" = "Darwin" ] && command -v swiftc >/dev/null; then
    if bash tests/mojo/run.sh; then ok "tests/mojo/run.sh"; else bad "tests/mojo/run.sh"; fi
else
    skip "not macOS (or no swiftc)"
fi

printf '\n[mojo] %s\n' "$([ "$FAIL" -eq 0 ] && echo 'ALL CHECKS PASSED' || echo 'FAILED')"
exit "$FAIL"
