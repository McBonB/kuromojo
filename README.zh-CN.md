<p align="center">

# KuroMojo

### 五月天 STAYREAL MOJO FAMILY 2.5D 毛绒桌面宠物
**基于 [KuroCat](https://github.com/chanke17/KuroCat) 二次开发 · 非官方 · 非商业 · 歌迷项目**

<a href="README.md">English</a> · <b>简体中文</b> · <a href="https://mcbonb.github.io/kuromojo/">官网与在线试玩</a> · <a href="https://github.com/McBonB/kuromojo/releases/latest">最新版本 (v1.10.2)</a>

</p>

> ⚠️ **非官方、非商业声明**：KuroMojo 是由歌迷维护的 **开源二开 Fork**，与 STAYREAL、相信音乐、五月天及其所属公司 **无任何隶属、授权或合作关系**。本项目 **严禁一切商业行为**（售卖、收费分发、引流变现、周边变现、企业商用、宣称官方授权等）。角色视觉元素与品牌名称 **不在 MIT 协议范围内**。详见 [ASSET-NOTICE.md](ASSET-NOTICE.md)。

---

KuroMojo 将 **8 位 1:1 复刻珊瑚绒 STAYREAL MOJO FAMILY 毛绒玩偶** 搬到你的桌面上：它们蹲在 3D 机械键盘和鼠标前 **实时复刻你双手的动作**——敲键跟着拍键、移动光标 2.5D 扭头追视线、摸头眯眼飘星星、狂甩鼠标晕倒翻滚、听歌举起 **五月天蓝海荧光棒** 随节拍挥舞！

三端（**macOS / Windows / Linux**）均为 **纯原生应用**（Swift / Win32 C++17 / GTK3），零 Electron、零 Tauri，体积小、占用低，键盘与鼠标输入全程纯本地处理、绝不上传。

### 直接下载

官网直连下载（无需跳转）+ 60fps 网页实时互动试玩：**[https://mcbonb.github.io/kuromojo/](https://mcbonb.github.io/kuromojo/)**

- **macOS（Apple Silicon & Intel 通用版，macOS 11+）**：`KuroMojo-macOS-universal.dmg`（拖拽安装）或 `.zip`
- **Windows（x64 单文件绿色版）**：`KuroMojo-Windows-x64.exe` 或 `.zip`
- **Linux / 统信 UOS 20 / 银河麒麟 V10（glibc 2.28+）**：`KuroMojo-Linux-amd64.deb` / `arm64.deb` / `.tar.gz`

> 🔄 **应用内在线自动更新（`v1.10.1+`）**：三端现已接入 `McBonB/kuromojo` 官方发布源，自动检测新版本并内置 SHA-256 校验，支持应用内一键热更新重启（此前安装过 `v1.10.0` 的老用户覆盖安装一次 `v1.10.1` 即可）。

### 核心特性

| 特性 | 说明 |
| :--- | :--- |
| **四端皮肤真·单一数据源（SSoT）** | 一份 [`shared/mojo-skins.json`](shared/mojo-skins.json) 自动生成 macOS（`Sources/MojoRenderer.swift`）、Windows（`windows/src/MojoRenderer.hpp`）、Linux（`linux/src/MojoRenderer.hpp`）与官网（`homepage/pet/mojo-live-renderer.js`）全部几何、配饰、锚点与配色 |
| **首批 8 位珊瑚绒 MOJO 玩偶** | 右键菜单「MOJO 玩偶 🥕」或设置窗口一键切换；后续家族成员持续开发中 |
| **五月天蓝海荧光棒 & 12+ 活体表情** | 敲键回弹、狂打咬牙、摸头眯眼飘星、晕倒滚键盘、输密码害羞捂眼、拎起惊吓、打哈欠趴睡、游戏手柄模式、听歌自动挥棒应援 |
| **应用内自动更新** | 对接 GitHub Releases 官方 SHA-256 摘要，并自动通过 GitHub Pages 镜像加速下载 |
| **完整继承原生引擎能力** | 2.5D 球面转头、3D 机械键盘与流光、机械轴音效、完全鼠标穿透、OBS 透明直播捕捉、三语界面（中 / 英 / 俄） |

### 首批上线 MOJO FAMILY 成员（8 位）

| # | 中文名 | 英文名 | `mojoId` | 应援荧光棒 |
| :-: | :--- | :--- | :--- | :--- |
| 1 | 橙色卜卜 | Orange Bubu | `bubu-orange` | `#1EB8FF` 五迷蓝 |
| 2 | 蓝色倔强卜 | Blue Stubborn Bubu | `bubu-blue` | `#38BDF8` 晴空蓝 |
| 3 | 木吉他弟 | Acoustic Guitar | `acoustic-guitar` | `#D97706` 琥珀金 |
| 4 | 律动人心·贝斯弟 | Bass Bro | `bass-bro` | `#E11D48` 摇滚红 |
| 5 | 窝心暖暖·金多虾 | Golden Shrimp | `golden-shrimp` | `#F97316` 珊瑚橙 |
| 6 | 野蛮甜·青苹果 | Sweet Green Apple | `green-apple` | `#4ADE80` 青苹绿 |
| 7 | 四处流香·香蕉哥 | Banana Bro | `banana-bro` | `#FACC15` 应援金 |
| 8 | 紧张西西·西瓜哥 | Watermelon Bro | `watermelon-bro` | `#22C55E` 西瓜绿 |

> ✨ *后续家族成员正在开发中，敬请期待！*

---

## 从源码构建

### macOS（macOS 11+，Apple Silicon & Intel）

依赖：Xcode Command Line Tools、`cmake`（用于编译内置 `third_party/mediaremote-adapter`）。

```bash
chmod +x build.sh
./build.sh
open KuroMojo.app
```

首次运行请前往 **系统设置 → 隐私与安全性 → 输入监控** 勾选应用，再从菜单栏重启一次。

### Windows（Windows 7 SP1 / 8 / 10 / 11 x64）

依赖：MSVC（Visual Studio Build Tools）。

```bat
cd windows
build.bat
```

### Linux & 统信 UOS / 银河麒麟（x86_64 & ARM64）

```bash
sudo apt install g++ pkg-config libgtk-3-dev libcairo2-dev libx11-dev libxi-dev
cd linux && chmod +x build.sh build_deb.sh
./build.sh
./build_deb.sh 1.10.2
```

<details>
<summary><b>📁 项目目录结构</b></summary>

```text
KuroMojo/
├── Sources/                    # macOS 原生 Swift（含 MojoRenderer.swift）
├── windows/                    # Windows 原生 C++17（含 src/MojoRenderer.hpp）
├── linux/                      # Linux 原生 C++17（含 src/MojoRenderer.hpp）
├── shared/                     # 四端单一真源（mojo-skins.json / MojoGeometry.hpp / UpdateVerify.hpp / rig.json）
├── scripts/                    # 代码生成与打包校验脚本（gen-mojo-skins.py / build-macos-dmg.sh 等）
├── homepage/                   # 官网交互试玩页与直连下载镜像
└── build.sh                    # macOS 通用版编译脚本
```

</details>

---

## 致谢与协议

- **代码上游**：[`chanke17/KuroCat`](https://github.com/chanke17/KuroCat)（[MIT License](LICENSE)，Copyright (c) 2026 chanke17）。
- [`LICENSE`](LICENSE) 中的 MIT 协议仅适用于上游 KuroCat 代码及本 Fork 新增的原创程序代码。
- **MOJO FAMILY / 卜卜角色视觉元素、五月天应援荧光棒概念及品牌/团名不在 MIT 授权范围内**，非商业条款与权利方侵权删除通道详见 [ASSET-NOTICE.md](ASSET-NOTICE.md)。
