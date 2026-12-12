# Credits / 致谢

The [project README](README.md) lists what each teammate worked on. Here are the sources for the art, music and code used in the game.

[项目 README](README.md)里有组员分工。这里记录游戏中用到的美术、音乐和程序来自哪里，以及用过哪些工具。

## Art, music and team materials / 美术、音乐与组内素材

### Art and design sources / 美术与设计来源

The [design page](docs/design/README.md) links our Figma work and exported files. The [manifest](docs/design/exports/manifest.json) records the source node for each export. The selected wood-and-parchment reference was co-created by the team with generative AI, confirmed on 25 November. We reused it to build shared frames and scene textures; this origin is a team declaration, not a newly identified external stock-image license. The exact original generator/model is not recorded.

[设计页面](docs/design/README.md)保存 Figma 与导出文件入口，[清单](docs/design/exports/manifest.json)记录每份导出的来源节点。木框与羊皮纸公共参考图由我们与 AIGC 协作生成，11 月 25 日已确认；随后用于拆分公共边框与场景纹理。这里按组内确认记录来源，不再将它写成来源未明的外部图库图片；最初使用的生成工具／模型尚未记录。

### Rhythm cooking handoff / 音游料理交接

The [roasting and slicing handoff](https://github.com/sd5913/forlives--Peking_Duck_Beats/blob/feature/roasting-station-art/roasting_playtest_readme.md) by Enmin Wu supplies eight roasting/carving PNGs, the approach-ring and board rendering, and the roasting music. The shared adapter binds these to accepted tickets, preserves its three-duck batch, three cuts per duck and three prepared plates with per-ticket reservations, and retains the original timing grades and overcooking deadline. The source package discloses art-generation and coding assistance. Codex assisted with the adaptation, input/state isolation, audio-clock handoff and regression checks; this integration generated no new artwork or music. Runtime Ogg audio loops at the supplied 38.4-second musical boundary.

恩敏提供的[烤鸭与片鸭交接](https://github.com/sd5913/forlives--Peking_Duck_Beats/blob/feature/roasting-station-art/roasting_playtest_readme.md)包含八张烤制／切片 PNG、接近圆环与案板绘制，以及烤制音乐。共享适配将它们绑定已接小票，保留三鸭批次、每只三刀和三盘备料，并按小票领取，保留原时序评分与烤焦时限。来源包说明使用了美术生成与编码辅助；Codex 协助适配、隔离输入与状态、衔接音乐时钟并做回归检查，本轮没有新生成美术或音乐。运行音频转换为 Ogg，按原定 38.4 秒音乐边界循环。

Enmin Wu supplied the rhythm playtest and its updated components on the [roasting-station branch](https://github.com/sd5913/forlives--Peking_Duck_Beats/blob/feature/roasting-station-art/rhythm_playtest_readme.md). The integrated worktop reuses its seven new PNGs, component scripts, 100 BPM groove and three feedback sounds. Identical existing food, gesture and font assets are referenced rather than copied. The supplied notes disclose AI assistance for scripting, synthetic music and checks. `make_groove_v4.py` and `make_sfx.py` are retained with the components; runtime audio is converted to Ogg Vorbis. This is a fixed-tempo chart, not automatic beat extraction from arbitrary music.

恩敏通过[烤炉分支](https://github.com/sd5913/forlives--Peking_Duck_Beats/blob/feature/roasting-station-art/rhythm_playtest_readme.md)提供音游试玩及新版组件。整合料理台复用其中七张新增 PNG、组件脚本、100 BPM 节奏曲和三段反馈音效；与现有文件相同的食物、手势和字体直接引用。交付说明记录脚本、合成音乐与检查使用 AI 辅助，`make_groove_v4.py` 与 `make_sfx.py` 随组件保留，运行音频转换为 Ogg Vorbis。本版本使用固定速度谱面，不自动提取任意音乐节拍。

Codex assisted with binding the components to real guest tickets, preserving per-ticket timing, connecting pause/navigation/audio and scoring, fixing layout and animation issues, and checking the complete desktop flow. No new artwork or music was generated during this integration.

Codex 协助将组件绑定实际顾客订单，保存每单节拍进度，连接暂停、导航、音频与评分，修复布局及动画问题，并检查完整桌面流程。本次整合没有生成新美术或音乐。

### Team cooking handoff / 组内料理交付

The roasting runtime integration reuses the team's approved Figma roasting layers and six duck sprites from the existing v3 asset pack, together with the shared gesture artwork and licensed Bree Serif font. Codex assisted with the Godot view adapter and integration checks; no new artwork was generated in this pass. Runtime behavior and limitations are recorded in `game/assets/roasting/README.md`.

The integrated preparation view reuses the team-supplied cooking asset review package received on 25 November, including 48 PNGs, layout, layered food and editable Godot source. The exact ZIP and cooking PDF/serving DOCX are retained in the [handoff archive](docs/design/COOKING-HANDOFF-1125.md). Codex assisted with normalized runtime paths, the shared-session adapter, layout clearance and regression checks; no new artwork was generated in this pass. The serving design's existing attribution is preserved in its integration notes.

本轮料理界面复用 11 月 25 日收到的组内素材审查包，包括 48 张 PNG、布局、食物叠层和可编辑 Godot 源文件；ZIP、料理 PDF 和交付 Word 原件保存在[交接归档](docs/design/COOKING-HANDOFF-1125.md)。Codex 协助规范运行路径、连接共享状态、处理文字间距和回归检查，没有新增美术；交付设计原有署名保留在其整合说明中。

### Team audio / 组内音频

The seven music and sound-effect files were supplied by a group member. JIN Minyi confirmed that they were made by a teammate; the individual author and production tools were not specified. We kept the [original package and filename map](docs/design/sources/audio_1201/) and converted the MP3s to Ogg Vorbis for runtime use. Codex assisted with conversion, persistent audio routing, pause/mute behavior and regression checks; no new audio was generated.

七段音乐及音效由组员提供，JIN Minyi 确认由小组成员制作，具体作者和工具未指定。我们保留[原包与文件映射](docs/design/sources/audio_1201/)，并将 MP3 转为运行使用的 Ogg Vorbis。Codex 协助格式转换、持续播放、事件触发、暂停／静音与回归检查，没有新增生成音频。

### Shared serving integration / 共享结算接入

We reused the team-supplied serving scene, customer expressions, comment panels and coin images already committed to this repository. Codex assisted with binding the scene to actual shift results, preserving pause and return behavior, and running integration checks. No new artwork was generated. The original standalone scene and its authorship remain intact.

我们复用组员已提交的结算场景、顾客表情、评价框及铜钱素材。Codex 协助连接真实营业结果、保持暂停和返回行为，并执行整合检查；没有新增美术，原独立场景与贡献记录保留。

### Customer profile integration / 顾客资料整合

We reused the three new five-state customer sets contributed by ZHANGYan-Sybil. The supplied RAR's 15 PNGs match those committed assets byte-for-byte. Codex assisted with order profiles, same-character result expressions, sequential arrivals, transparent-padding bounds and regression checks. Original art files are unchanged; no new characters or expressions were generated. Generic labels remain where final names were not supplied.

我们复用 ZHANGYan-Sybil 已提交的三套五态素材，收到的 RAR 内 15 张 PNG 与仓库原件完全一致。Codex 协助人物资料、同人结算、接续到店、透明留白边界与回归检查。原图未改，没有新增生成人物或表情；未定名的角色保留通用称呼。

## Implementation and tools / 程序与工具

### Tools and AI assistance / 工具与 AI 辅助

We built the game with [Godot](https://godotengine.org/) and GDScript. The input simulation and repository checks use Python’s standard library.

我们使用 [Godot](https://godotengine.org/) 和 GDScript 制作游戏，输入模拟与仓库检查使用 Python 标准库。

OpenAI Codex helped us draft and translate documentation, compare interaction references, write repository checks and work on the Python input router, simulation and tests. It also helped build the initial Godot workbench and input feedback. Documentation has also been edited with [Stop Slop](https://github.com/hardikpandya/stop-slop).

Codex also helped build the standalone cooking-station prototype, including placeholder food drawings and interaction logic, using the team's exported UI frames.

The cooking-station redesign uses the reference image embedded in the committed Figma backup (`images/049ea5164cd047abb08c95ffe9a2a5bf5b86517f`) alongside the exported shared UI frames. Codex helped assemble the scene and its interactive overlays. The team confirmed on 25 November that the selected shared reference was co-created with generative AI; the original generator/model was not recorded.

The 1440 × 900 cooking scene uses an AI-generated background made with OpenAI image generation using that reference, plus rectangular food and gesture crops from the reference. Codex assembled the editable Godot controls. The selected reference is the team's AIGC-assisted source described below.

OpenAI Codex 参与了文档起草与翻译、交互参考比较、仓库检查，以及 Python 输入路由、模拟和测试的编写，也协助制作了 Godot 初版工作台与输入反馈。文档曾使用 [Stop Slop](https://github.com/hardikpandya/stop-slop) 辅助编辑。

For the shared Figma kit, we used Codex to organise reusable controls, separate them from station content, extract decorative frame parts and check layout and resizing. This component pass reused the selected image; it did not generate new illustrations. The current workbench preview runs locally without a generative AI service.

整理公共 Figma 组件时，我们用 Codex 归纳共用控件、区分工作区内容、拆分装饰边框，并检查布局与拉伸效果。本轮组件制作复用了选定原图，没有新生成插画。当前工作台预览在本地运行，无需调用生成式 AI 服务。

On 21 November, we used Figma AI to generate the order-counter environment and customer illustration. Codex assisted with assembling the high-fidelity order page from the shared components, drawing the additional vector icons, configuring prototype links, and exporting and checking the design files. The reference-derived kit and the newly generated illustration are recorded separately in the design archive.

11 月 21 日，我们使用 Figma AI 生成点单柜台环境与顾客插画。Codex 协助使用公共组件组合点单区高保真、绘制新增矢量图标、配置原型连线，以及导出和检查设计文件。参考图拆出的公共组件与本次新生成插画在设计归档中分别记录。

The food-icon and numbered-gesture pass also used Figma AI. It produced two source atlases, from which we made separate raster components and transparent PNGs. Codex assisted with the asset organisation, reusable hint-card properties, recipe-row icon mapping and export checks. The hawthorn correction follows the team’s clarification: the fourth ingredient is red hawthorn strips.

食物图标和数字手势这一轮也使用了 Figma AI，生成两张源图集，再整理成独立位图组件与透明 PNG。Codex 协助素材整理、提示卡替换属性、配料行图标对应和导出检查。山楂条修正依据组内澄清：第 4 项食材为红色山楂条。

The current food and hand artwork is a Figma AI-assisted redraw in a simplified pixel game style, revised after feedback on the earlier realistic rendering. The source atlases, individual PNGs and Figma instances were updated together.

当前食物与手势使用 Figma AI 辅助重绘为简化像素游戏风格，依据对上一版偏写实效果的反馈调整。源图集、独立 PNG 和 Figma 实例已同步更新。

### Order station implementation / 点单实现

The order station uses four AI-generated image assets and a shared-clock prototype built with Codex assistance. See [runtime asset notes](docs/technical/ORDER-ASSETS.md). System fonts are referenced locally, not redistributed. The original workbench, manager, tests and shared-order flow remain in the source history.

点单台使用四份 AI 生成图像，公共计时与订单流程由 Codex 辅助实现，详见[运行素材说明](docs/technical/ORDER-ASSETS.md)。系统字体不随工程分发；原工作台、管理器与测试的历史保留。

### Approved order counter / 定稿点单界面

Codex assisted with porting our approved Figma counter (`217:1122`) and its detail, all-orders and pause states into editable Godot controls. The existing customer illustration, shared texture atlas, food atlas and SVG icons were reused; this pass generated no new artwork. Layout regions and asset paths are recorded in `game/data/approved_order_layout.json` and the [integration notes](docs/technical/ORDER-UI-INTEGRATION.md).

Codex 协助将已定稿的 Figma 点单台（`217:1122`）及详情、全部订单和暂停状态接入可编辑的 Godot 控件。本轮复用已有顾客插画、公共纹理图集、食物图集与 SVG 图标，没有新生成美术。布局区域与素材路径记录在 `game/data/approved_order_layout.json` 和[接入说明](docs/technical/ORDER-UI-INTEGRATION.md)中。

Bree Serif Regular is distributed under the SIL Open Font License 1.1. The font and its original copyright and license notice are included in `game/assets/fonts/`. Source: [Google Fonts / Bree Serif](https://github.com/google/fonts/tree/main/ofl/breeserif).

Bree Serif Regular 按 SIL Open Font License 1.1 分发，字体及原版权和许可声明保存在 `game/assets/fonts/`。来源：[Google Fonts / Bree Serif](https://github.com/google/fonts/tree/main/ofl/breeserif)。

Codex also assisted with the review-pack export/check utility, clean-source reproduction and submission-status documentation. These checks are recorded separately from the team's classmate trials and tutor feedback.

Codex 也协助编写候选包导出检查工具、验证干净源码复现，并整理提交状态；这些检查与同学试玩和 tutor 反馈分开记录。

### Shared shift integration / 统一营业整合

We used Codex to implement the team-supplied six-part flow, reconcile branches, connect shared state and input, add scoring and automated regression checks, and update setup and handoff notes. Existing cooking textures and the archived food/hand PNGs were reused; this integration did not generate new art. The shared camera bridge reuses the cooking contributor's landmark-count function with a separate raw-count transport.

我们使用 Codex 实现组内六部分流程、处理分支冲突、连接共享状态与输入、增加评分和回归检查，并整理环境及对接说明。本轮复用料理纹理和已归档食物手势 PNG，没有生成新美术。统一摄像头桥接复用料理模块的手指计数函数，另行传输原始数字。

### Current motion icons and camera dependency / 当前动作图标与相机依赖

The place/spread/roll icons in `game/assets/ui/cooking_motion/` were generated with OpenAI image generation using the existing team hand-art style as a reference. Codex assisted with integration and iteration. They are development assets, not images generated during play.

当前捏取、抹酱、卷饼动作图标使用 OpenAI 图像生成，以既有组内手势美术为风格参考；Codex 协助接入与迭代。运行时不生成图片。

Camera tracking uses MediaPipe Tasks Vision 0.10.21 and Hand Landmarker. MediaPipe is distributed under [Apache 2.0](https://github.com/google-ai-edge/mediapipe/blob/master/LICENSE); the browser build bundles the pinned runtime/model locally. Godot and the bundled font/symbol font notices remain with their original sources. Camera landmarks are processed on the player's device.

## References / 参考

The [interaction notes](docs/INTERACTION-REFERENCES.md) list the projects we consulted while exploring gesture controls. We did not copy their code or media.

探索手势操作时查阅的项目记录在[交互参考](docs/INTERACTION-REFERENCES.md)中，没有复制它们的代码或媒体。

For the README’s structure, we looked at [SuperTux](https://github.com/SuperTux/supertux/blob/master/README.md) and [Endless Sky](https://github.com/endless-sky/endless-sky/blob/master/README.md): introduce the game, show it, then explain how to run it and where to find development details.

整理 README 时，我们参考了 [SuperTux](https://github.com/SuperTux/supertux/blob/master/README.md) 和 [Endless Sky](https://github.com/endless-sky/endless-sky/blob/master/README.md) 的信息顺序：先介绍游戏和展示画面，再说明运行方法与开发资料入口。

We also looked at [Bemuse](https://github.com/bemusic/bemuse) for its browser play link, [BeatByte](https://github.com/pepperonas/beatbyte) for how it shows gameplay captures, and [Rhythia](https://github.com/Rhythia/Client) for how it groups player and developer setup.

[Bemuse](https://github.com/bemusic/bemuse) 的浏览器试玩入口、[BeatByte](https://github.com/pepperonas/beatbyte) 的实机截图，以及 [Rhythia](https://github.com/Rhythia/Client) 将玩家上手和开发环境分开的写法，也给了我们参考。

Our [private project board](https://github.com/orgs/sd5913/projects/23) was set up by MiaJiao5 using the course’s [Group Project 2026 template](https://github.com/orgs/sd5913/projects/1). Our [weekly notes](docs/WEEKLY-PROGRESS.md) are public.

[小组的私有看板](https://github.com/orgs/sd5913/projects/23)由 MiaJiao5 使用课程的 [Group Project 2026 模板](https://github.com/orgs/sd5913/projects/1)建立。大家都可以查看[每周的进展](docs/WEEKLY-PROGRESS.md)。
