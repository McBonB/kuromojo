<p align="center">

# KuroMojo

### Mayday × STAYREAL MOJO FAMILY Desktop Doll Pet
**Forked from [KuroCat](https://github.com/chanke17/KuroCat) · Unofficial · Non-commercial · Fan project**

<b>English</b> · <a href="README.zh-CN.md">简体中文</a>

</p>

> ⚠️ **Unofficial & non-commercial notice**: KuroMojo is an **open-source fork maintained by fans**. It is **not affiliated with, endorsed by, or licensed by STAYREAL, B'in Music, Mayday** or any of their companies. **All commercial activity is strictly prohibited** (selling, paid distribution, traffic monetisation, merchandising, corporate use, claiming official endorsement, etc.). Character visuals and brand names are **not covered by the MIT license**. See [ASSET-NOTICE.md](ASSET-NOTICE.md).

---

KuroMojo brings the 12 authentic STAYREAL MOJO FAMILY dolls (Orange Bubu, Blue Stubborn Bubu, Banana Bro, Cherry Twins, Red Apple, Sweet Peach, Watermelon Bro, Shy Strawberry, Sweet Green Apple, Little Chili, Pure Bunny, Bass Bro) onto your desktop, using the official 2D thick-ink character art. They sit in front of a tiny keyboard and mouse and **mirror your hands in real time** — press a key and they press it, shake the mouse and they go into "hunting" mode, chain keystrokes and they **raise a cheering light stick** in Mayday blue. While music plays, the light stick **sways and breathes between blue-ocean and rainbow**, with star-and-note particles floating around.

All three platforms (macOS / Windows / Linux) are **pure-native apps** (Swift / Win32 C++17 / GTK3) — zero Electron, zero Tauri, tiny footprint, and your input never leaves your machine.

### Key features

| Feature | Details |
| :--- | :--- |
| **Dedicated doll rendering engine** | The `.kurocat` skin protocol adds `renderStyle: "mojo"`, implemented in sync on macOS (`Sources/MojoRenderer.swift`), Windows (`windows/src/MojoRenderer.hpp`) and Linux (`linux/src/MojoRenderer.hpp`), with sitting / sleeping / lifted / typing / mouse-holding poses, seamless top accessories, symmetric paws and Q-bouncy squash & stretch |
| **12 built-in MOJO FAMILY skins** | Available in the "MOJO Family (12)" submenu on all three platforms — no manual import needed (see table below) |
| **Mayday blue-ocean / colour-changing light-stick effects** | Lights up and sways to the beat while music plays (blue-ocean ↔ rainbow breathing); automatically raises the glowing stick with star-note particles on typing combos, fast typing or happy head-pats |
| **Matching blue-ocean keyboard skin** | `skins/mojo/mayday-blue-sea.kurokb` works on all three platforms |
| **Freely extensible `.kurocat` doll skins** | Custom 1024×384 doll atlases via `mojoAtlasPng`, custom cheering colour via `mojoLightstickColor`, character via `mojoId`; fully backward compatible with existing cat skins |
| **Everything inherited from upstream** | 2.5D spherical head tracking, hunting big-eyes, foot / tail key presses, keyboard glow, mechanical-key & purr sounds, game mode, click-through, plugin system, tri-lingual UI |

### The full MOJO FAMILY lineup (12)

| # | English name | 中文名 | `mojoId` | Skin file | Light stick |
| :-: | :--- | :--- | :--- | :--- | :--- |
| 1 | 橙色卜卜 | Orange Bubu | `bubu-orange` | `skins/mojo/bubu-orange.kurocat` | `#1E90FF` Mayday blue |
| 2 | 蓝色倔强卜 | Blue Stubborn Bubu | `bubu-blue` | `skins/mojo/bubu-blue.kurocat` | `#38BDF8` sky blue |
| 3 | 四处流香香蕉哥 | Banana Bro | `banana-bro` | `skins/mojo/banana-bro.kurocat` | `#FFD43B` cheer gold |
| 4 | 红得发紫樱桃姐妹 | Cherry Twins | `cherry-twins` | `skins/mojo/cherry-twins.kurocat` | `#E11D48` cherry red |
| 5 | 幸福刚好红苹果 | Red Apple | `red-apple` | `skins/mojo/red-apple.kurocat` | `#EF4444` apple red |
| 6 | 桃你喜欢蜜桃桃 | Sweet Peach | `sweet-peach` | `skins/mojo/sweet-peach.kurocat` | `#F472B6` peach pink |
| 7 | 紧张西西西瓜哥 | Watermelon Bro | `watermelon-bro` | `skins/mojo/watermelon-bro.kurocat` | `#22C55E` watermelon green |
| 8 | 羞羞答答小草莓 | Shy Strawberry | `shy-strawberry` | `skins/mojo/shy-strawberry.kurocat` | `#FF4D6D` strawberry red |
| 9 | 野蛮甜青苹果 | Sweet Green Apple | `green-apple` | `skins/mojo/green-apple.kurocat` | `#4ADE80` apple green |
| 10 | 心甜手辣小辣椒 | Little Chili | `little-chili` | `skins/mojo/little-chili.kurocat` | `#F97316` chili orange |
| 11 | 纯真兔 | Pure Bunny | `pure-bunny` | `skins/mojo/pure-bunny.kurocat` | `#FF85B3` sakura pink |
| 12 | 律动人心贝斯弟 | Bass Bro | `bass-bro` | `skins/mojo/bass-bro.kurocat` | `#A855F7` bass purple |

> 🖼️ **Offline preview gallery**: open [`homepage/mojo-gallery.html`](homepage/mojo-gallery.html) in any browser (single file, loads no external resources, works offline) to browse all 12 doll cards and try the "Blue-Ocean Night Mode" with breathing light sticks.

### How it works

- **macOS**: `IOHIDManager` + `CGEventTap` hardware-level input, CoreGraphics rendering into a transparent overlay.
- **Windows**: `Raw Input API` hardware scancode listening, GDI+ rendering, works in DirectX / Vulkan games.
- **Linux / UOS / Kylin**: `XInput2` + kernel `evdev`, GTK3 / Cairo rendering.
- Everything is **processed in local memory only** — no key logging, no log files, no uploads.

---

## Building from source

No pre-built binaries are provided at the moment; please build per platform (after `git clone`).

### macOS (macOS 11+, Apple Silicon & Intel)

Requirements: Xcode Command Line Tools and `cmake` (needed for the bundled `third_party/mediaremote-adapter`, which the music-reactive light-stick effect uses to read system playback state).

```bash
chmod +x build.sh
./build.sh
open KuroCat.app
```

On first run, enable the app under **System Settings → Privacy & Security → Input Monitoring**, then "Restart" from the menu-bar icon.

### Windows (Windows 7 SP1 / 8 / 10 / 11 x64)

Requirements: MSVC (Visual Studio Build Tools) or MinGW; CMake optional.

```bat
cd windows
build.bat
:: or with CMake
cmake -B build && cmake --build build --config Release
```

If a game runs as administrator, right-click the tray icon → "Restart as administrator".

### Linux / UOS / Kylin (x86_64 & ARM64)

```bash
sudo apt install g++ pkg-config libgtk-3-dev libcairo2-dev libx11-dev libxi-dev
cd linux && chmod +x build.sh build_deb.sh
./build.sh        # build the executable
./build_deb.sh    # package a .deb (recommended on Wayland — writes the udev uaccess rule)
```

### Importing skins & keyboards

- **Built-in skins**: right-click the pet → "Skins" → "MOJO Family (12)" and pick one; no import needed.
- **External `.kurocat` / `.kurokb`**: drop the file onto the pet window, or use "Skins → Import skin… / Import keyboard…" and choose `skins/mojo/<id>.kurocat` or `skins/mojo/mayday-blue-sea.kurokb`.
- **Make your own doll**: write a `JSON` per the [skin format spec](docs/skin-format.en.md) (`formatVersion: 2`, `renderStyle: "mojo"`, `mojoId`, `mojoLightstickColor`, optional base64 `mojoAtlasPng` ≤ 512 KB), pack it into a `.kurocat`, and import it.

<details>
<summary><b>📁 Repository layout</b></summary>

```text
KuroMojo/
├── Sources/                    # macOS native Swift (incl. MojoRenderer.swift / MojoAtlas.swift)
├── windows/                    # Windows native C++17 (incl. src/MojoRenderer.hpp)
├── linux/                      # Linux native C++17 (incl. src/MojoRenderer.hpp)
├── shared/                     # Cross-platform specs & atlases (rig.json / MojoAtlas.hpp / music-players.json)
├── scripts/                    # Generator & check scripts (gen-mojo-atlases.py, …)
├── skins/mojo/                 # 12 MOJO .kurocat skins + mayday-blue-sea.kurokb
├── homepage/mojo-gallery.html  # Offline 12-character preview gallery
├── docs/                       # Skin format spec & progress docs
└── build.sh                    # macOS build script
```

</details>

---

## Acknowledgements & upstream license

| Project | Notes |
| :--- | :--- |
| **[`chanke17/KuroCat`](https://github.com/chanke17/KuroCat)** | **Code upstream**. [MIT License](LICENSE), Copyright (c) 2026 chanke17. This repository's three-platform pet engine, skin protocol and physics / rendering logic all originate from it — sincere thanks. |
| **[`Jingjing-nx/mayday-bubu-digital-materials`](https://github.com/Jingjing-nx/mayday-bubu-digital-materials)** | **Inspiration**. A fan-curated Bubu digital-material reference project. Character art © STAYREAL; the 12 character atlases are packed by `scripts/gen-mojo-atlases.py` from the approved art (zero-fringe cut-out, quadrant split, 19-slot packing) — non-commercial fan use only. |

- The MIT license in [`LICENSE`](LICENSE) **applies only to the upstream KuroCat code and the original code & scripts added by this fork**; the upstream copyright notice is preserved in full.
- **MOJO FAMILY / Bubu character visuals, the Mayday light-stick cheering concept, and all brand / band names & trademarks are outside the scope of the MIT license.** Full details in [ASSET-NOTICE.md](ASSET-NOTICE.md).

## No commercial use & disclaimer

- This is an **unofficial fan work**, not affiliated with, endorsed by, or licensed by STAYREAL, B'in Music or Mayday.
- **Every form of commercial activity is strictly prohibited**, including but not limited to: paid downloads / paid distribution, resale on Xianyu / Taobao / Pinduoduo or any other marketplace, traffic monetisation, commercial advertising, corporate use, merchandising, and claiming official endorsement.
- The software is provided **"as is"** under the MIT license without warranty of any kind; the authors are not liable for any loss arising from its use.
- Rights to characters and band names belong to their respective rights-holders; this project claims no rights over those elements.

## Rights-holder takedown channel

If **STAYREAL / B'in Music / Mayday or any rights-holder** believes any content in this repository should be adjusted or removed:

1. Open a **GitHub Issue** (title: "Rights-holder Notice / 权利方通知") or contact the maintainer via the contact details on their GitHub profile;
2. State the rights-holder you represent, the specific file / page paths, and the reason for adjustment or removal;
3. The maintainer will **remove the relevant assets immediately after verification** (typically within 72 hours) and note it in the commit history; released versions will be withdrawn or replaced accordingly.

Full process in [ASSET-NOTICE.md §4](ASSET-NOTICE.md).

## Contributing

- Issues and pull requests that improve the three platforms, add characters or fix bugs are welcome;
- Any character / art assets you submit must be original or properly licensed, and must follow this repository's non-commercial notice;
- **Do not post sales, paid-group or traffic links in Issues / PRs — they will be removed immediately.**

## License

Code is released under the [MIT License](LICENSE) (Copyright (c) 2026 chanke17; code added by this fork uses the same license). Character visuals, brands and cheering concepts are **not covered by MIT** and are governed by [ASSET-NOTICE.md](ASSET-NOTICE.md).
