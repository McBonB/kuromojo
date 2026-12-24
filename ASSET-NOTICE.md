# ASSET-NOTICE — 资产、致谢与非商业声明 / Asset Notice, Acknowledgements & Non-Commercial Declaration

> **简体中文** 见本节，**English** 见下半部分。/ Simplified Chinese first, **English** follows.
> 最后更新 / Last updated: 2026-12

---

## 一、本项目是什么（请先读）

**KuroMojo** 是一个 **非官方、非商业、由歌迷维护的开源二开项目（Fork）**：

- **代码上游**：[`chanke17/KuroCat`](https://github.com/chanke17/KuroCat)（MIT License，Copyright (c) 2026 chanke17）。本仓库的 macOS / Windows / Linux 三端桌宠引擎、皮肤协议、物理与渲染逻辑均源自上游，并在其基础上新增了 `renderStyle: "mojo"` 独立玩偶渲染引擎与 12 位 MOJO FAMILY 玩偶皮肤。
- **灵感来源**：[`Jingjing-nx/mayday-bubu-digital-materials`](https://github.com/Jingjing-nx/mayday-bubu-digital-materials)（歌迷整理的「卜卜」数字素材参考项目）。本仓库 **未搬运** 该项目的原始图片文件；全部 12 位角色图集由本仓库脚本 `scripts/gen-mojo-atlases.py` 对用户审定通过的正版 STAYREAL 2D 粗黑描边原画（`assets/mojo-sources/`）做零白边抠图、四象限拆件与 19 槽位打包生成（输出 1024×384 Indexed-256 PNG + tRNS 精灵图集与 `.kurocat` 皮肤），仅限非商业歌迷自用。

**本仓库与 STAYREAL、相信音乐、五月天（Mayday）及其所属公司、团队均无任何隶属、授权或合作关系。** 所有角色名称、乐团名称与应援概念仅用于歌迷同人创作与致敬。

---

## 二、协议范围（非常重要）

本仓库根目录的 [`LICENSE`](LICENSE)（MIT License）**仅适用于**：

1. 上游 `chanke17/KuroCat` 的原始程序代码；
2. 本 Fork 新增的 **原创程序代码与脚本**（例如 `Sources/MojoRenderer.swift`、`windows/src/MojoRenderer.hpp`、`linux/src/MojoRenderer.hpp`、`scripts/gen-mojo-atlases.py` 等）。

**MIT 协议不涵盖、也不授予以下内容的任何商业授权：**

- **MOJO FAMILY / 卜卜 等角色的视觉元素**（角色形象、名称、配色设定及其任何衍生设计）——相关权利归 STAYREAL 及/或其他权利方所有；
- **五月天应援荧光棒概念**（含「蓝海」「变色荧光棒」等应援文化元素）——相关权利归相信音乐 / 五月天及/或其他权利方所有；
- **任何品牌名、乐团名称、商标、Logo**（包括但不限于 STAYREAL、MOJO FAMILY、相信音乐、五月天 / Mayday、KuroCat、KuroMojo）；
- 上游项目的名称与品牌资产（归 `chanke17` 所有）。

换言之：**你可以依据 MIT 协议自由使用、修改、再分发本项目的"代码"，但这不等于你获得了任何"角色 / 品牌 / 应援元素"的商业使用许可。**

---

## 三、严禁一切商业行为

**本项目严禁任何形式的商业行为。** 包括但不限于：

- ❌ **付费下载 / 收费分发**：在任何平台（包括但不限于闲鱼、淘宝、拼多多、小红书、微信、网盘、独立站点）出售、打包出售或以"打赏解锁""付费进群"等变相方式收费分发本仓库的 MOJO 皮肤、角色图集、含角色资产的发行包或衍生作品；
- ❌ **倒卖 / 二次贩售**：将本仓库资源（含 AI 再生成、重绘、改色的版本）作为商品上架；
- ❌ **引流变现 / 商业推广**：以本仓库资源作为付费课程、会员、广告、带货内容的诱因或卖点；
- ❌ **周边变现**：制作并销售实体周边（贴纸、玩偶、钥匙扣、手机壳等）或数字周边（付费壁纸、付费表情包等）；
- ❌ **企业商用**：在企业活动、商业演出、商品包装、广告投放中直接使用本仓库的角色图集或皮肤；
- ❌ **宣称官方授权**：声称本项目、本仓库的资源或其衍生作品 "由官方发布 / 官方授权 / 与 STAYREAL、相信音乐、五月天有合作"。

允许的范围仅限：**个人非商业使用、学习研究、非营利的歌迷同人分享（须保留本声明与上游 MIT 版权声明，且不得收取任何费用）。**

---

## 四、权利方侵权通知与删除机制

如果 **STAYREAL、相信音乐、五月天 或任何权利方** 认为本仓库的任何内容（角色设计、名称、图集、皮肤、文案、页面等）侵犯了您的权利，或您希望其做出调整 / 删除：

1. **渠道**：通过本仓库的 **GitHub Issues**（标题请注明「权利方通知 / Rights-holder Notice」）或通过仓库维护者在 GitHub 主页公开的联系方式 **联系仓库维护者**；
2. **材料**：请尽量说明 (a) 您所代表的权利方与身份，(b) 涉及的具体文件或页面路径，(c) 认为需要调整或删除的理由；
3. **处理**：维护者 **核实后将在第一时间（通常不超过 72 小时）删除或调整相关资源**，并在提交记录中注明；如涉及已发布版本，维护者会同步撤回或替换相应资源；
4. **原则**：本仓库为歌迷非商业项目，维护者 **无意、也绝不会** 就权利方的删除请求进行争辩或拖延。

---

## 五、致谢

- **上游项目**：[`chanke17/KuroCat`](https://github.com/chanke17/KuroCat) — MIT License，Copyright (c) 2026 chanke17。感谢作者开源了跨三端的原生桌宠框架。
- **灵感参考**：[`Jingjing-nx/mayday-bubu-digital-materials`](https://github.com/Jingjing-nx/mayday-bubu-digital-materials) — 歌迷整理的卜卜数字素材参考项目，本仓库的角色设定灵感由此而来。
- **致 STAYREAL / 相信音乐 / 五月天**：感谢多年来的作品与陪伴。本仓库仅为歌迷的私下分享，无任何商业目的；如有不妥，请随时通过上述通道告知，我们会立即处理。

---

# English

## 1. What this project is (please read first)

**KuroMojo** is an **unofficial, non-commercial, fan-maintained open-source fork**:

- **Code upstream**: [`chanke17/KuroCat`](https://github.com/chanke17/KuroCat) (MIT License, Copyright (c) 2026 chanke17). The macOS / Windows / Linux desktop-pet engine, the skin protocol, and the physics / rendering logic all originate from upstream. This fork adds an independent doll rendering engine (`renderStyle: "mojo"`) and 12 MOJO FAMILY doll skins on top of it.
- **Inspiration**: [`Jingjing-nx/mayday-bubu-digital-materials`](https://github.com/Jingjing-nx/mayday-bubu-digital-materials) (a fan-curated reference project of "Bubu" digital materials). **No original image files from that project were copied.** All 12 character atlases are packed by this repository's script `scripts/gen-mojo-atlases.py` from the user-approved authentic STAYREAL 2D thick-ink art (`assets/mojo-sources/`) via zero-fringe cut-out, quadrant split and 19-slot packing (output: 1024×384 Indexed-256 PNG + tRNS sprite atlases and `.kurocat` skins), for non-commercial fan use only.

**This repository is not affiliated with, endorsed by, or licensed by STAYREAL, B'in Music, Mayday, or any of their companies or teams.** All character names, band names and cheering concepts are used solely for fan-made tribute.

## 2. Scope of the license (important)

The MIT [`LICENSE`](LICENSE) at the repository root **applies only to**:

1. the original program code of upstream `chanke17/KuroCat`;
2. the **original program code and scripts added by this fork** (e.g. `Sources/MojoRenderer.swift`, `windows/src/MojoRenderer.hpp`, `linux/src/MojoRenderer.hpp`, `scripts/gen-mojo-atlases.py`).

**The MIT license does NOT cover, and grants no commercial rights to:**

- the **visual elements of the MOJO FAMILY / Bubu characters** (designs, names, colour schemes and any derivative designs) — rights belong to STAYREAL and/or other rights-holders;
- the **Mayday light-stick cheering concept** (including the "blue ocean" and "colour-changing light stick" fan culture) — rights belong to B'in Music / Mayday and/or other rights-holders;
- any **brand, band name, trademark or logo** (including but not limited to STAYREAL, MOJO FAMILY, B'in Music, Mayday, KuroCat, KuroMojo);
- the upstream project's name and brand assets (owned by `chanke17`).

In short: **you may freely use, modify and redistribute the "code" under MIT, but this does not grant you any commercial licence over the "characters / brands / cheering elements".**

## 3. All commercial use is strictly prohibited

**Every form of commercial activity is strictly prohibited**, including but not limited to:

- ❌ **Paid downloads / paid distribution** — selling or bundling this repository's MOJO skins, character atlases, asset-bundled distributions, or derivatives on any platform (Xianyu, Taobao, Pinduoduo, Xiaohongshu, WeChat, cloud drives, standalone sites), including "donation-to-unlock" or "paid group access";
- ❌ **Resale** — listing this repository's assets (including AI-regenerated, re-drawn or re-coloured versions) as products;
- ❌ **Traffic monetisation / commercial promotion** — using these assets as bait for paid courses, memberships, ads or influencer commerce;
- ❌ **Merchandising** — making and selling physical merch (stickers, plush toys, keychains, phone cases) or paid digital merch (wallpapers, sticker packs);
- ❌ **Corporate commercial use** — using the character atlases or skins in corporate events, commercial performances, product packaging or advertising;
- ❌ **Claiming official endorsement** — stating that this project, its assets or derivatives are "officially released / officially licensed / in partnership with STAYREAL, B'in Music or Mayday".

Permitted: **personal, non-commercial use; study and research; non-profit fan sharing** (this notice and the upstream MIT copyright notice must be kept, and no fee may be charged).

## 4. Rights-holder takedown request & removal process

If **STAYREAL, B'in Music, Mayday or any rights-holder** believes that any content in this repository (character designs, names, atlases, skins, copy, pages) infringes your rights, or you would like it adjusted or removed:

1. **Channel**: open a GitHub Issue in this repository (title: "Rights-holder Notice / 权利方通知") or contact the repository maintainer via the contact details on their GitHub profile;
2. **Information**: please state (a) the rights-holder you represent and your identity, (b) the specific file or page paths involved, (c) the reason for adjustment or removal;
3. **Action**: once verified, the maintainer will **remove or adjust the relevant assets immediately (typically within 72 hours)** and note it in the commit history; if a released version is affected, the maintainer will withdraw or replace the assets accordingly;
4. **Principle**: this is a non-commercial fan project; the maintainer **will not argue or delay** a rights-holder's removal request.

## 5. Acknowledgements

- **Upstream**: [`chanke17/KuroCat`](https://github.com/chanke17/KuroCat) — MIT License, Copyright (c) 2026 chanke17. Thank you for open-sourcing the cross-platform native desktop-pet framework.
- **Inspiration**: [`Jingjing-nx/mayday-bubu-digital-materials`](https://github.com/Jingjing-nx/mayday-bubu-digital-materials) — a fan-curated Bubu digital-material reference project from which this repository's character concepts are derived.
- **To STAYREAL / B'in Music / Mayday**: thank you for the years of music and company. This repository is a fan's private, non-commercial sharing; if anything here is inappropriate, please let us know via the channel above and we will act immediately.
