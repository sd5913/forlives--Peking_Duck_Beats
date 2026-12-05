# Peking Duck Beats / 烤鸭小店

**[Play online / 在线试玩](https://sd5913.github.io/forlives--Peking_Duck_Beats/)**

Open the link in a browser. On phones, use landscape mode and allow camera access to play with gestures.

在浏览器中打开即可试玩；手机请横屏，使用手势时允许摄像头权限。


## Cooking gesture trial / 烹饪动作试验版

本分支新增独立的[摄像头手势试验台](tools/cooking_gestures/README.md)，以及[动作方案、Word／PDF 和六张图标](docs/design/cooking_gestures_v2/README.md)。已有摄像头环境可打开 `tools/cooking_gestures/run.command`（Mac）或 `run.bat`（Windows）。它用于组员试做和记录，不接管下方原有游戏入口。


Take orders, watch the roast and roll each duck wrap the way the customer likes it. We’re making a 2D time-management game inspired by Papa’s Burgeria, with a warm Beijing roast-duck shop as its setting.

记住顾客的要求，照看炉里的烤鸭，再把配菜卷进饼里。我们想做一款忙碌又有烟火气的 2D 经营游戏：灵感来自《老爹汉堡店》，场景是一间暖色调的北京烤鸭小店。

We’re designing it for players who enjoy short cooking and time-management sessions. Read a customer's ticket, divide attention between stations, and use the result to improve the next wrap. Mouse and keyboard provide a complete way to play; camera gestures are an optional input under development.

我们面向喜欢短局料理和时间管理游戏的玩家：读懂顾客要求，在几个工作区之间安排顺序，再根据评分调整下一单。鼠标和键盘可以完成整轮营业，摄像头手势作为可选输入继续开发。

## A shift in the kitchen / 小店的一轮营业

The game moves between four stations: take an order at the counter, roast the duck, assemble the wrap and serve it for a rating. Several customers may be waiting at once, so choosing what to do next matters as much as getting a single dish right. We’re exploring hand gestures for roasting and preparation, alongside mouse controls for orders.

一张订单会经过点单、烤制、料理和送餐评分四个环节。顾客不只来一位，除了把这一单做好，也要安排好下一步先忙什么。我们计划用手势完成烤制和料理操作，用鼠标管理订单。

| Station / 工作区 | What happens / 玩家做什么 |
| --- | --- |
| Order / 点单 | Read the customer’s request and accept the order / 查看顾客要求并接单 |
| Roasting / 烤制 | Turn and remove on cue; make three timed cuts / 按提示翻面出炉，对齐圆环切三刀 |
| Preparation / 料理 | Catch requested ingredients on the beat and roll on cue / 按节拍接取所需配料，并在提示点卷饼 |
| Serving / 送餐与评分 | Deliver the dish and see the result / 把餐点交给顾客，查看评分 |

## A first look / 看看小店

These low-fidelity screens show the flow we’re building. The [design gallery](docs/design/README.md) has all four stations, the shared UI Kit and downloadable assets.

下面的低保真展示了我们正在制作的流程。[设计页面](docs/design/README.md)里可以查看四个工作区、公共 UI Kit，也可以下载图片和图标。

| Order counter / 点单台 | Preparation / 料理台 |
| --- | --- |
| ![Order-counter design](docs/design/exports/low-fi/order.png) | ![Preparation-station design](docs/design/exports/low-fi/preparation.png) |

## Try the current build / 运行当前版本

Install [Godot 4.7.2 Standard](https://godotengine.org/download/archive/4.7.2-stable/), then clone or download [this repository](https://github.com/sd5913/forlives--magic_kitchen). In Godot’s Project Manager, choose **Import**, open [`game/project.godot`](game/project.godot) and click **Run Project**.

安装 [Godot 4.7.2 Standard](https://godotengine.org/download/archive/4.7.2-stable/)，克隆或下载[项目仓库](https://github.com/sd5913/forlives--magic_kitchen)。在 Godot 项目管理器中选择 **导入**，打开 [`game/project.godot`](game/project.godot)，再点击 **运行项目**。

Start from the cover and guide, read the arriving guest's request, then confirm the ticket. At Roasting Station, choose **Start roast**: **1 / 2 / 3** select the matching duck. The first cue turns it; the next cue takes it out. All three ducks must be out before slicing. Use **1** on the ring cue for three cuts per duck, then **2** to send each full plate. Send all three plates before cooking. Later accepted orders can use the remaining stock via **Use prepared plate**. Choose **Start rhythm** there. When a needed ingredient reaches the gold target, use **1 duck, 2 hawthorn, 3 scallion, 4 cucumber, 5 sauce**; let unwanted food and extra portions pass. Use **Space / fist on the ROLL cue** after collecting the ticket's ingredients. Mouse action cards work too. Click **Complete order** to reveal the three station scores; the total and return button unlock after three seconds. Five served or expired orders finish the shift.

从封面和引导进入，读完顾客诉求并确认小票。烤炉台点击 **Start roast**，用 **1／2／3** 操作对应鸭子，第一次提示翻面、第二次提示出炉。三只全部出炉后，圆环对齐时用 **1** 切片，每只三刀，再用 **2** 送出满盘；送满三盘后进入料理。后续已接订单可通过 **Use prepared plate** 领取余下备料。点击 **Start rhythm**；所需配料到达金色判定圈时，按 **1 鸭肉、2 山楂、3 葱、4 黄瓜、5 酱**，不需要的配料和重复份量放过。配料齐全后，在 **ROLL 提示点按空格／握拳**卷制，也可用鼠标点击动作卡。完成订单后依次查看三站评分，三秒后显示总分并可返回，交付或过期共五单后结束营业。

The default demo introduces guests one at a time; after serving or expiry, the next arrives. Four profiles carry their portraits and result expressions through the same ticket; the fifth order reuses the roster. Opt-in timed mode retains two oven slots and up to four tickets. Switching stations keeps progress. Rhythm pauses while changing work areas or inspecting tickets and resumes from the same beat; kitchen patience continues. **Esc** pauses everything; focus loss only clears held input. Missed food returns in the next cycle, while mistakes remain in the timing score. Timing now contributes to the preparation rating.

默认 Demo 顺序接待顾客，交付或超时后下一位入场。四套人物资料将点单立绘与结算表情绑定在同一订单里，第五单复用已有顾客。可选定时模式保留双炉位和四张小票容量。换站保留进度；换工作区或查看订单时节拍冻结，返回后从原拍点继续，厨房耐心计时继续运行。**Esc** 暂停全部流程，失焦只清除按住的输入。漏接的配料下一轮仍会出现，失误保留在节奏得分中，节奏表现计入料理评分。

The [guest notes](docs/technical/GUEST-INTEGRATION.md) explain the presets. Enmin Wu's roasting, slicing and ingredient rhythm worktops are now part of this same demo, using each customer's real ticket, the shared navigation and the existing result flow. See the [rhythm integration notes](docs/technical/RHYTHM-INTEGRATION.md) for timing and checks; the original standalone playtest remains on its source branch.

[顾客说明](docs/technical/GUEST-INTEGRATION.md)记录人物预设。恩敏的烤鸭、片鸭和配料音游已接入同一个 Demo，读取实际顾客小票，并沿用公共导航和结算流程；时序与检查见[音游整合说明](docs/technical/RHYTHM-INTEGRATION.md)，原独立试玩包仍保留在来源分支。

The team's music accompanies the shop; Cooking Station switches to the 100 BPM rhythm track during a round. Orders, ingredients, sauce, rhythm judgments and the final score have separate cues. Oven ambience plays while roasting at that station. Pause stops audio; **M** mutes it without changing rhythm timing.

组员提供的背景音乐贯穿小店，料理回合切换为 100 BPM 节奏曲；新订单、加料、涂酱、节拍判定和最终评分各有提示，烤炉台有烤制中的炉火声。暂停会暂停声音，按 **M** 静音或恢复，不改变节拍进度。

The integrated flow has been checked on macOS with Godot 4.7.2. Windows gameplay and live-camera verification of the current integrated version remain pending. Earlier teammate feedback and two tutor showings are recorded from team recollection in the [feedback notes](docs/assessment/FEEDBACK-AND-CHANGES.md); original dates and versions still need confirmation. Keyboard and mouse need no camera or API key. Optional camera setup and the trial rule values are in the [flow guide](docs/technical/SHIFT-FLOW.md); [integration handoff](docs/technical/INTEGRATION-HANDOFF.md) lists the remaining team decisions and assets.

整合流程已在 macOS、Godot 4.7.2 下检查。当前整合版的 Windows 实机和真人相机识别仍待验证。此前同学反馈、两次 tutor 展示已根据组内回忆写入[反馈记录](docs/assessment/FEEDBACK-AND-CHANGES.md)，原日期与版本待补。键鼠运行不需要摄像头或 API 密钥。可选相机配置与试运行规则见[流程说明](docs/technical/SHIFT-FLOW.md)，待对接的决策与素材见[对接清单](docs/technical/INTEGRATION-HANDOFF.md)。

| Shared preparation / 整合料理 | Order rating / 订单评分 |
| --- | --- |
| ![Integrated preparation](docs/images/shift_preparation.png) | ![Integrated rating](docs/images/shift_rating.png) |

Current rhythm worktop / 当前音游料理台：

![Integrated rhythm cooking](docs/images/rhythm/cooking.png)

The roasting stage now includes timed slicing / 烤制环节现包含节奏片鸭：

![Integrated slicing](docs/images/roast_rhythm/slicing.png)

[Roasting and slicing controls](docs/technical/ROAST-RHYTHM-INTEGRATION.md) / [烤鸭与片鸭操作说明](docs/technical/ROAST-RHYTHM-INTEGRATION.md)

The playable counter now uses our approved green-clothed customer design. Tickets, confirmation, the order list and pause controls are interactive, with the same order carried into roasting and preparation.

点单台现在使用已定稿的绿衣顾客界面。小票、接单、全部订单与暂停均可操作，同一张订单会继续流转到烤炉和料理台。

![Playable order counter](docs/images/approved_order_initial.png)

The [latest cooking/serving handoff](docs/design/COOKING-HANDOFF-1125.md) includes the original asset ZIP, editable scene source, PDF and Word files, plus the implemented cooking preview.

[最新料理／交付交接](docs/design/COOKING-HANDOFF-1125.md)包含原素材 ZIP、可编辑场景源文件、PDF、Word 和已接入的料理预览。

## Project Feedback & Improvement Plan / 项目反馈与改进计划

### Teacher’s Original Comments / 老师的原始意见

The following comments and proposed responses were provided after a teacher review. The improvement items are plans, not claims that the changes are already implemented.

以下意见及改进方向由老师审阅后提供。改进项属于后续计划，不代表相关功能已经完成。

#### 1. Increase gesture gameplay difficulty and challenge / 提高手势玩法的难度与挑战性

The current 1–5 finger counting mechanic is too simple and underwhelming, lacking challenge, risk, and entertainment value.

当前 1–5 根手指计数的手势玩法过于简单、体验平淡，没有挑战性、风险感和趣味性。

We will replace basic finger counting with richer gestures such as fist, thumbs-up, cross gestures, or sequence-based gesture memory modes, so the gameplay is skill-based instead of being overly easy.

我们将把简单数手指替换为拳头、点赞、交叉等复杂手势，或序列记忆式手势玩法，让游戏需要操作和记忆，不再过于简单。

#### 2. Embed the camera view in the game UI / 将摄像头画面嵌入游戏界面

The separate floating camera window causes a fragmented user experience.

独立弹出的摄像头窗口导致游戏体验割裂、不够沉浸。

We will remove the external camera window and embed a cropped hand-camera view directly inside the game interface, such as a fixed-size hand preview area in a corner.

我们将取消外置摄像头弹窗，把手部画面嵌入游戏 UI，例如在角落设置固定尺寸的手部预览区，提升整体沉浸感。

#### 3. Add immediate visual and audio feedback / 增加即时视觉与音频反馈

The current system provides no instant feedback after gesture recognition, making users unsure whether the gesture is detected successfully.

当前手势识别后缺少即时反馈，玩家无法判断手势是否识别成功。

We will add sound effects, icon highlight animations, and visual prompts for every successful gesture input, together with background music to enhance the game atmosphere.

我们会为每一次成功识别添加即时音效、图标点亮动效和视觉提示，并加入背景音乐，完善整体游戏氛围。

#### 4. Combine all four modules into one runnable game / 整合四个模块，形成完整可运行的游戏

The current four functional modules are separated and cannot run as a complete game flow.

目前四个功能模块相互独立，无法形成完整可运行的游戏流程。

We will integrate all modules as soon as possible to build a fully integrated, deployable game before the final submission stage.

我们会尽早整合所有模块，制作从头到尾完整可运行、可部署的成品版本，不拖延到最后才合并。

## Art and interface / 美术与界面

We’ve chosen wood, parchment and brass for the shop’s interface. Shared navigation, order tickets, buttons and decorative frames live in one [Figma UI Kit](https://www.figma.com/design/OUk4C7fCqrzPmnOuzZpYGZ?node-id=148-1119), so the stations can feel like parts of the same kitchen.

我们选定了木质、羊皮纸和黄铜的界面风格。导航、订单小票、按钮和装饰边框统一放在 [Figma UI Kit](https://www.figma.com/design/OUk4C7fCqrzPmnOuzZpYGZ?node-id=148-1119) 中，让玩家切换工作区时，始终感觉自己还在同一间店里。

The [order counter high-fidelity prototype](docs/design/ORDER-STATION.md) shows compact order tracking, expandable tickets and the shared controls in context. Its Figma interactions remain available to preview. The playable order counter follows that design, including its ticket and pause overlays. The supplied cooking scene is now connected to shared orders, food layers and actual serving scores. The supplied roasting and serving artwork is also connected to the shared session. Serving now shows the actual order, station scores, customer reaction and visual coin reward; returning keeps the shift running. Remaining planning decisions are listed in the team handoff.

[点单区高保真原型](docs/design/ORDER-STATION.md)展示紧凑订单栏、可展开小票和公共控件的组合效果，可以在 Figma 中预览交互。可玩点单台已按这份设计接入，包含小票和暂停弹层；组员交付的料理场景也已连接共享订单、食材叠层和真实交付评分；烤炉与交付美术也已连接共享状态；结算显示实际订单、三站分数、顾客反馈和铜钱视觉奖励，返回保留营业进度。剩余策划口径见对接清单。

[Design gallery](docs/design/README.md) · [Component guide](docs/design/UI-KIT.md) · [Shared Figma file](https://www.figma.com/design/OUk4C7fCqrzPmnOuzZpYGZ?node-id=0-1)

[设计展示](docs/design/README.md) · [组件用法](docs/design/UI-KIT.md) · [共享 Figma 文件](https://www.figma.com/design/OUk4C7fCqrzPmnOuzZpYGZ?node-id=0-1)

[High-fidelity cooking station](https://www.figma.com/design/OUk4C7fCqrzPmnOuzZpYGZ/forlives--magic_kitchen?node-id=292-7590&t=BEjKqzKKbmWPvlqU-0) / [高保真料理台](https://www.figma.com/design/OUk4C7fCqrzPmnOuzZpYGZ/forlives--magic_kitchen?node-id=292-7590&t=BEjKqzKKbmWPvlqU-0)

## Editing the scenes / 调整场景布局

The order and roasting stations now have saved, editable controls in Godot's 2D workspace. Layout changes are preserved when the shared game runs. See the [scene editing guide](game/scenes/shift/EDITING.md) for the source scenes and preview entries; F5 runs the complete shared demo.

点单与烤炉台现在可以在 Godot 的 2D 工作区直接调整已保存的控件，运行共享游戏时保留布局修改。源场景及预览入口见[场景编辑说明](game/scenes/shift/EDITING.md)，F5 运行完整共享 Demo。

## Development / 开发

We use Godot and GDScript. Scenes live in `game/scenes/`, runtime art belongs in `game/assets/`, and design files and notes live in `docs/design/`. The shared shift host owns gameplay state; contributor scenes remain available for independent editing. Game files use `snake_case`, and Godot nodes use `PascalCase`; Python development tools stay in their own directories at the repository root. The [engineering guide](docs/technical/ENGINEERING-STANDARDS.md) covers asset placement, scene ownership, Git and checks. The [technical overview](docs/technical/README.md) explains the project structure, and [CONTRIBUTING.md](CONTRIBUTING.md) explains how we work together.

我们用 Godot 和 GDScript 开发。统一营业主场景管理玩法状态，各组员独立场景仍可编辑。场景放在 `game/scenes/`，运行时素材放在 `game/assets/`，设计成果和说明放在 `docs/design/`。游戏文件用 `snake_case`，Godot 节点用 `PascalCase`，Python 开发工具放在仓库根目录的独立目录中。[工程规范](docs/technical/ENGINEERING-STANDARDS.md)说明素材归档、场景分工、Git 与检查方式，[技术总览](docs/technical/README.md)介绍工程结构，[协作说明](CONTRIBUTING.md)记录组内的开发流程。

For a repeatable review package, run `python3 tools/package_review.py --godot /path/to/Godot`. It imports resources, exports a project pack, checks startup and includes run instructions and source/font notices. The result still requires Godot; it is not a standalone application or a substitute for a player trial.

需要重新生成候选试玩包时，运行 `python3 tools/package_review.py --godot /path/to/Godot`。工具会导入资源、导出并检查启动，附运行方法和来源／字体声明。结果仍需 Godot，不是独立应用，也不替代真人试玩。

[Project board](https://github.com/orgs/sd5913/projects/23) · [Progress](docs/WEEKLY-PROGRESS.md) · [Credits and AI assistance](CREDITS.md)

[项目看板](https://github.com/orgs/sd5913/projects/23) · [开发进度](docs/WEEKLY-PROGRESS.md) · [致谢与 AI 辅助说明](CREDITS.md)

## 独立手势方案试玩

[打开六动作试验台](https://peking-duck-cooking-motion-lab.im-yoehi.chatgpt.site/)。代码保留在本分支，与正式游戏分开发布。
