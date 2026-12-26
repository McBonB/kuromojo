#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"
python3 scripts/gen-mojo-skins.py --check
node --check homepage/pet/mojo-live-renderer.js
c++ -std=c++17 -Wall -Wextra -O2 -I shared tests/mojo/mojo_cpp_test.cpp -o /tmp/mojo_cpp_test && /tmp/mojo_cpp_test
