<p align="center">

# KuroMojo

### Mayday × STAYREAL MOJO FAMILY 2.5D Plush Desktop Pet
**Forked from [KuroCat](https://github.com/chanke17/KuroCat) · Unofficial · Non-commercial · Fan project**

<b>English</b> · <a href="README.zh-CN.md">简体中文</a> · <a href="https://mcbonb.github.io/kuromojo/">Homepage & Live Demo</a> · <a href="https://github.com/McBonB/kuromojo/releases/latest">Latest Release (v1.10.2)</a>

</p>

> ⚠️ **Unofficial & non-commercial notice**: KuroMojo is an **open-source fork maintained by fans**. It is **not affiliated with, endorsed by, or licensed by STAYREAL, B'in Music, Mayday** or any of their companies. **All commercial activity is strictly prohibited** (selling, paid distribution, traffic monetisation, merchandising, corporate use, claiming official endorsement, etc.). Character visuals and brand names are **not covered by the MIT license**. See [ASSET-NOTICE.md](ASSET-NOTICE.md).

---

KuroMojo brings **8 hand-crafted 1:1 coral-fleece STAYREAL MOJO FAMILY plush dolls** onto your desktop. They sit behind a 3D mechanical keyboard and mouse and **mirror your hands in real time** — press a key and they press it, move the cursor and they track it in 2.5D, stroke their head for happy `^ ^` smiles & floating stars, shake the mouse fast to make them roll dizzy `@ @`, or play music to wave a **Mayday blue-sea concert lightstick**!

All three desktop platforms (**macOS / Windows / Linux**) are **pure-native apps** (Swift / Win32 C++17 / GTK3) — zero Electron, zero Tauri, tiny footprint, and your keyboard/mouse input never leaves your machine.

### Download

Direct downloads (no redirects) + live interactive 60fps web demo: **[https://mcbonb.github.io/kuromojo/](https://mcbonb.github.io/kuromojo/)**

- **macOS (Apple Silicon & Intel, macOS 11+)**: `KuroMojo-macOS-universal.dmg` (or `.zip`)
- **Windows (x64, portable)**: `KuroMojo-Windows-x64.exe` (or `.zip`)
- **Linux / UOS 20 / Kylin V10 (glibc 2.28+)**: `KuroMojo-Linux-amd64.deb` / `arm64.deb` / `.tar.gz`

> 🔄 **In-App Auto-Updater (`v1.10.1+`)**: All three platforms automatically check `McBonB/kuromojo` releases, verify SHA-256 checksums, and hot-swap + restart in one click. Users on `v1.10.0` only need to reinstall once.

### Key features

| Feature | Details |
| :--- | :--- |
| **4-Platform Single Source of Truth** | One canonical [`shared/mojo-skins.json`](shared/mojo-skins.json) generates silhouettes, interior details, attachments, anchors, and palettes across macOS (`Sources/MojoRenderer.swift`), Windows (`windows/src/MojoRenderer.hpp`), Linux (`linux/src/MojoRenderer.hpp`), and Web (`homepage/pet/mojo-live-renderer.js`) |
| **8 approved coral-fleece MOJO dolls** | Switch anytime from the tray/right-click **MOJO Dolls 🥕** menu or Settings window — more family members are in development |
| **Mayday Blue-Sea Lightstick & 12+ Live Moods** | Typing recoil, fast-typing fierce grin, head/belly petting with floating stars, dizzy collapse, password-field shy cover, scruff lift, yawn & keyboard nap, gamepad mode, and music-synced lightstick cheering |
| **In-App Online Auto-Updater** | SHA-256 verified against official GitHub Releases with automatic GitHub Pages mirror fallback (`mcbonb.github.io/kuromojo/downloads/`) |
| **Inherited Engine Capabilities** | 2.5D spherical head tracking, 3D mechanical keyboard + RGB glow, mechanical switch sounds, click-through, OBS transparent capture, tri-lingual UI (ZH / EN / RU) |

### Approved MOJO FAMILY Lineup (8)

| # | Name | 中文名 | `mojoId` | Lightstick |
| :-: | :--- | :--- | :--- | :--- |
| 1 | Orange Bubu | 橙色卜卜 | `bubu-orange` | `#1EB8FF` Mayday blue |
| 2 | Blue Stubborn Bubu | 蓝色倔强卜 | `bubu-blue` | `#38BDF8` sky blue |
| 3 | Acoustic Guitar | 木吉他弟 | `acoustic-guitar` | `#D97706` amber gold |
| 4 | Bass Bro | 律动人心·贝斯弟 | `bass-bro` | `#E11D48` rock crimson |
| 5 | Golden Shrimp | 窝心暖暖·金多虾 | `golden-shrimp` | `#F97316` coral orange |
| 6 | Sweet Green Apple | 野蛮甜·青苹果 | `green-apple` | `#4ADE80` apple green |
| 7 | Banana Bro | 四处流香·香蕉哥 | `banana-bro` | `#FACC15` cheer gold |
| 8 | Watermelon Bro | 紧张西西·西瓜哥 | `watermelon-bro` | `#22C55E` melon green |

> ✨ *More MOJO FAMILY members are in development — stay tuned!*

---

## Building from source

### macOS (macOS 11+, Apple Silicon & Intel)

Requirements: Xcode Command Line Tools and `cmake` (for bundled `third_party/mediaremote-adapter`).

```bash
chmod +x build.sh
./build.sh
open KuroMojo.app
```

On first run, enable the app under **System Settings → Privacy & Security → Input Monitoring**, then restart from the menu-bar icon.

### Windows (Windows 7 SP1 / 8 / 10 / 11 x64)

Requirements: MSVC (Visual Studio Build Tools).

```bat
cd windows
build.bat
```

### Linux / UOS / Kylin (x86_64 & ARM64)

```bash
sudo apt install g++ pkg-config libgtk-3-dev libcairo2-dev libx11-dev libxi-dev
cd linux && chmod +x build.sh build_deb.sh
./build.sh
./build_deb.sh 1.10.2
```

<details>
<summary><b>📁 Repository layout</b></summary>

```text
KuroMojo/
├── Sources/                    # macOS native Swift (incl. MojoRenderer.swift)
├── windows/                    # Windows native C++17 (incl. src/MojoRenderer.hpp)
├── linux/                      # Linux native C++17 (incl. src/MojoRenderer.hpp)
├── shared/                     # 4-platform SSoT (mojo-skins.json, MojoGeometry.hpp, UpdateVerify.hpp, rig.json)
├── scripts/                    # Generators & CI checks (gen-mojo-skins.py, build-macos-dmg.sh, …)
├── homepage/                   # Live interactive web demo + direct downloads mirror
└── build.sh                    # macOS universal build script
```

</details>

---

## Acknowledgements & License

- **Code upstream**: [`chanke17/KuroCat`](https://github.com/chanke17/KuroCat) ([MIT License](LICENSE), Copyright (c) 2026 chanke17).
- The MIT license in [`LICENSE`](LICENSE) applies only to the upstream KuroCat code and original code added by this fork.
- **MOJO FAMILY / Bubu character visuals, Mayday lightstick concepts, and brand/band names are NOT covered by MIT.** See [ASSET-NOTICE.md](ASSET-NOTICE.md) for non-commercial terms and the rights-holder takedown channel.
