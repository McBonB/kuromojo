<p align="center">

# KuroMojo

### 五月天 STAYREAL MOJO FAMILY 玩偶桌面宠物
**基于 [KuroCat](https://github.com/chanke17/KuroCat) 二次开发 · 非官方 · 非商业 · 歌迷项目**

<a href="README.md">English</a> · <b>简体中文</b>

</p>

> ⚠️ **非官方、非商业声明**：KuroMojo 是由歌迷维护的 **开源二开 Fork**，与 STAYREAL、相信音乐、五月天及其所属公司 **无任何隶属、授权或合作关系**。本项目 **严禁一切商业行为**（售卖、收费分发、引流变现、周边变现、企业商用、宣称官方授权等）。角色视觉元素与品牌名称 **不在 MIT 协议范围内**。详见 [ASSET-NOTICE.md](ASSET-NOTICE.md)。

---

KuroMojo 会把 12 位正版 STAYREAL MOJO FAMILY 玩偶（橙色卜卜、蓝色倔强卜、香蕉哥、樱桃姐妹、红苹果、蜜桃桃、西瓜哥、小草莓、青苹果、小辣椒、纯真兔、贝斯弟）以官方 2D 粗黑描边原画搬到你的桌面上：它们蹲在小键盘和鼠标前 **实时复刻你双手的动作**——你按什么它按什么，晃鼠标它会进入"捕猎"模式，打字连击时会 **举起应援荧光棒** 亮起五迷蓝，听歌时荧光棒会随节拍 **蓝海 ↔ 彩虹呼吸摇摆** 并飘出星光音符。

三端（macOS / Windows / Linux）均为 **纯原生应用**（Swift / Win32 C++17 / GTK3），零 Electron、零 Tauri，体积小、占用低、数据不出本机。

### 核心特性

| 特性 | 说明 |
| :--- | :--- |
| **独立玩偶渲染引擎** | `.kurocat` 皮肤协议新增 `renderStyle: "mojo"`，macOS（`Sources/MojoRenderer.swift`）、Windows（`windows/src/MojoRenderer.hpp`）、Linux（`linux/src/MojoRenderer.hpp`）**三端同步**，支持坐姿 / 趴睡 / 被拎起 / 拍键盘 / 握鼠标等姿态与独立五官、头顶弹性配饰 |
| **12 位 MOJO FAMILY 内置皮肤** | 三端「皮肤」菜单内置「MOJO 家族 (12)」，无需手动导入即可秒切（见下表） |
| **五迷蓝海 / 变色荧光棒应援特效** | 播放音乐时荧光棒亮起并随节拍摇摆、蓝海 ↔ 彩虹渐变呼吸；打字连击 / 快打 / 摸头开心时自动举棒发光并飘出星光音符粒子 |
| **配套蓝海键盘皮肤** | `skins/mojo/mayday-blue-sea.kurokb` 五迷蓝海键盘主题，三端通用 |
| **自由扩展 `.kurocat` 玩偶皮肤** | 支持通过 `mojoAtlasPng` 携带自定义 1024×384 玩偶图集、`mojoLightstickColor` 自定义应援色、`mojoId` 指定角色；完全向后兼容既有猫咪皮肤 |
| **继承上游全部能力** | 2.5D 球面转头、捕猎大圆眼、用脚/尾巴按键、键盘流光、机械轴音效与呼噜声、游戏模式、鼠标穿透、插件系统、三语界面 |

### MOJO FAMILY 核心全员（12 位）

| # | 中文名 | 英文名 | `mojoId` | 皮肤文件 | 应援荧光棒 |
| :-: | :--- | :--- | :--- | :--- | :--- |
| 1 | 橙色卜卜 | Orange Bubu | `bubu-orange` | `skins/mojo/bubu-orange.kurocat` | `#1E90FF` 五迷蓝 |
| 2 | 蓝色倔强卜 | Blue Stubborn Bubu | `bubu-blue` | `skins/mojo/bubu-blue.kurocat` | `#38BDF8` 晴空蓝 |
| 3 | 四处流香香蕉哥 | Banana Bro | `banana-bro` | `skins/mojo/banana-bro.kurocat` | `#FFD43B` 应援金 |
| 4 | 红得发紫樱桃姐妹 | Cherry Twins | `cherry-twins` | `skins/mojo/cherry-twins.kurocat` | `#E11D48` 绯樱红 |
| 5 | 幸福刚好红苹果 | Red Apple | `red-apple` | `skins/mojo/red-apple.kurocat` | `#EF4444` 苹果红 |
| 6 | 桃你喜欢蜜桃桃 | Sweet Peach | `sweet-peach` | `skins/mojo/sweet-peach.kurocat` | `#F472B6` 蜜桃粉 |
| 7 | 紧张西西西瓜哥 | Watermelon Bro | `watermelon-bro` | `skins/mojo/watermelon-bro.kurocat` | `#22C55E` 西瓜绿 |
| 8 | 羞羞答答小草莓 | Shy Strawberry | `shy-strawberry` | `skins/mojo/shy-strawberry.kurocat` | `#FF4D6D` 草莓红 |
| 9 | 野蛮甜青苹果 | Sweet Green Apple | `green-apple` | `skins/mojo/green-apple.kurocat` | `#4ADE80` 青苹绿 |
| 10 | 心甜手辣小辣椒 | Little Chili | `little-chili` | `skins/mojo/little-chili.kurocat` | `#F97316` 辣椒橙 |
| 11 | 纯真兔 | Pure Bunny | `pure-bunny` | `skins/mojo/pure-bunny.kurocat` | `#FF85B3` 樱花粉 |
| 12 | 律动人心贝斯弟 | Bass Bro | `bass-bro` | `skins/mojo/bass-bro.kurocat` | `#A855F7` 贝斯紫 |

> 🖼️ **离线预览画廊**：直接用浏览器打开 [`homepage/mojo-gallery.html`](homepage/mojo-gallery.html)（单文件、不加载任何外部资源、可离线），查看全部 12 位玩偶卡片，并体验「蓝海应援夜场模式」荧光棒呼吸发光。

### 工作原理

- **macOS**：`IOHIDManager` + `CGEventTap` 硬件级输入监听，CoreGraphics 原生绘制透明叠加窗口。
- **Windows**：`Raw Input API` 硬件扫描码监听，GDI+ 原生绘制，支持 DirectX / Vulkan 游戏。
- **Linux / 统信 UOS / 银河麒麟**：`XInput2` + 内核 `evdev`，GTK3 / Cairo 原生绘制。
- 全程 **只在本地内存处理**，不记录按键、不写日志、不上传。

---

## 从源码构建

本仓库暂不提供预编译安装包，请按平台自行编译（需先 `git clone` 本仓库）。

### macOS（macOS 11+，Apple Silicon & Intel）

依赖：Xcode Command Line Tools、`cmake`（用于编译内置的 `third_party/mediaremote-adapter`，听歌应援特效依赖它读取系统播放状态）。

```bash
chmod +x build.sh
./build.sh
open KuroCat.app
```

首次运行请前往 **系统设置 → 隐私与安全性 → 输入监控** 勾选应用，再从菜单栏点「重启」。

### Windows（Windows 7 SP1 / 8 / 10 / 11 x64）

依赖：MSVC（Visual Studio Build Tools）或 MinGW，可选 CMake。

```bat
cd windows
build.bat
:: 或使用 CMake
cmake -B build && cmake --build build --config Release
```

游戏以管理员权限运行时需右键托盘图标 →「以管理员身份重新启动」。

### Linux & 统信 UOS / 银河麒麟（x86_64 & ARM64）

```bash
sudo apt install g++ pkg-config libgtk-3-dev libcairo2-dev libx11-dev libxi-dev
cd linux && chmod +x build.sh build_deb.sh
./build.sh        # 编译可执行文件
./build_deb.sh    # 一键打包 .deb 安装包（Wayland 下推荐，自动写入 udev uaccess 规则）
```

### 导入皮肤与键盘主题

- **内置皮肤**：三端右键菜单 →「皮肤」→「MOJO 家族 (12)」直接选择，无需导入。
- **外部 `.kurocat` / `.kurokb`**：将文件拖到桌宠窗口，或在「皮肤」菜单中选择「导入皮肤…」/「导入键盘…」，选中 `skins/mojo/<id>.kurocat` 或 `skins/mojo/mayday-blue-sea.kurokb`。
- **自制玩偶**：按 [皮肤格式规范](docs/skin-format.md) 编写 `JSON`（`formatVersion: 2`、`renderStyle: "mojo"`、`mojoId`、`mojoLightstickColor`，可选 `mojoAtlasPng` base64 图集 ≤ 512 KB），打包含入 `.kurocat` 后导入即可。

<details>
<summary><b>📁 项目目录结构</b></summary>

```text
KuroMojo/
├── Sources/                    # macOS 原生 Swift（含 MojoRenderer.swift / MojoAtlas.swift）
├── windows/                    # Windows 原生 C++17（含 src/MojoRenderer.hpp）
├── linux/                      # Linux 原生 C++17（含 src/MojoRenderer.hpp）
├── shared/                     # 三端共享协议与图集（rig.json / MojoAtlas.hpp / music-players.json）
├── scripts/                    # gen-mojo-atlases.py 等生成与校验脚本
├── skins/mojo/                 # 12 位 MOJO .kurocat 皮肤 + mayday-blue-sea.kurokb
├── homepage/mojo-gallery.html  # 离线 12 角色预览画廊
├── docs/                       # 皮肤格式规范与进度文档
└── build.sh                    # macOS 编译脚本
```

</details>

---

## 致谢与上游协议

| 项目 | 说明 |
| :--- | :--- |
| **[`chanke17/KuroCat`](https://github.com/chanke17/KuroCat)** | **代码上游**。[MIT License](LICENSE)，Copyright (c) 2026 chanke17。本仓库的三端桌宠引擎、皮肤协议、物理与渲染逻辑均源自该项目，在此致以诚挚感谢。 |
| **[`Jingjing-nx/mayday-bubu-digital-materials`](https://github.com/Jingjing-nx/mayday-bubu-digital-materials)** | **灵感来源**。歌迷整理的卜卜数字素材参考项目。角色原画版权归 STAYREAL 所有；全部 12 角色图集由 `scripts/gen-mojo-atlases.py` 对已审定原画做零白边抠图、四象限拆件与 19 槽位打包生成（非商业、仅限歌迷自用）。 |

- 本仓库 [`LICENSE`](LICENSE) 中的 MIT 协议 **仅适用于上游 KuroCat 代码及本 Fork 新增的原创程序代码与脚本**，已完整保留上游版权文本。
- **MOJO FAMILY / 卜卜等角色视觉元素、五月天应援荧光棒概念、品牌 / 团名 / 商标均不属于 MIT 商业授权范围。** 完整说明见 [ASSET-NOTICE.md](ASSET-NOTICE.md)。

## 严禁商业行为与免责声明

- 本项目为 **非官方歌迷二创**，与 STAYREAL、相信音乐、五月天 **无任何隶属、授权或合作关系**。
- **严禁任何形式的商业行为**，包括但不限于：付费下载 / 收费分发、闲鱼 / 淘宝 / 拼多多等平台倒卖、引流变现、商业广告、企业商用、周边变现、宣称官方授权。
- 本软件按 MIT 协议 **"按原样"提供**，不附带任何形式的担保；作者不对使用本软件造成的任何损失负责。
- 角色与乐团相关权利归其各自权利方所有，本项目不主张对这些元素的任何权利。

## 权利方侵权删除通道

如果 **STAYREAL / 相信音乐 / 五月天 或任何权利方** 认为本仓库任何内容需要调整或删除：

1. 通过本仓库 **GitHub Issues**（标题请注明「权利方通知 / Rights-holder Notice」）或通过仓库维护者 GitHub 主页公开的联系方式联系维护者；
2. 请说明所代表的权利方、涉及的具体文件 / 页面路径，以及需要调整或删除的理由；
3. 维护者 **核实后将第一时间删除相关资源**（通常不超过 72 小时），并在提交记录中注明；已发布版本将同步撤回或替换。

详细机制见 [ASSET-NOTICE.md §四](ASSET-NOTICE.md)。

## 参与贡献

- 欢迎提交 Issue / Pull Request 改进三端体验、补充角色或修复问题；
- 提交的任何角色 / 美术资源须为原创或已获得授权，并同意遵循本仓库的非商业声明；
- **请勿在 Issue / PR 中发布任何售卖、付费群、引流链接，此类内容将被立即删除。**

## License

代码部分基于 [MIT License](LICENSE)（Copyright (c) 2026 chanke17，本 Fork 新增代码沿用同一协议）。角色视觉元素、品牌与应援概念 **不在 MIT 范围内**，受 [ASSET-NOTICE.md](ASSET-NOTICE.md) 约束。
