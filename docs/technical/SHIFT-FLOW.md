> 1 December: the cover and guest dialogue now lead into sequential service with four profiles and five orders. Focus loss clears input without pausing. See [current guest integration](GUEST-INTEGRATION.md); earlier sections retain the timed-mode setup.
> 12 月 1 日：封面与对话进入顺序接待，四套人物对应五单；失焦只清除输入。现状见[顾客整合](GUEST-INTEGRATION.md)，下文保留早期定时模式说明。

# Shared shift flow / 统一营业流程

## Current rhythm flow / 当前音游流程

The main game now uses both rhythm handoffs: accept a real ticket, start roasting, use 1 for turn/remove cues, then make three timed cuts with 1 and send the full plate with 2. The same ticket continues into ingredient rhythm and serving. [Roasting/slicing details](ROAST-RHYTHM-INTEGRATION.md) and [ingredient rhythm details](RHYTHM-INTEGRATION.md) describe current timing, controls and checks. While a round is off-screen or a ticket overlay is open, its chart/music/heat freeze; patience continues. Esc pauses the whole shift. Gesture stability/release are 120 ms in both rhythm stations.

主游戏现使用两份音游交接：接收实际小票，开始烤制，用 1 在提示点翻面／出炉，再用 1 对齐圆环切三刀、用 2 送出满盘，继续同一小票的配料音游和交付。[烤鸭／片鸭说明](ROAST-RHYTHM-INTEGRATION.md)与[配料音游说明](RHYTHM-INTEGRATION.md)记录当前判定、控制和检查。离开回合或打开小票弹窗时，该轮谱面、音乐和火候冻结，耐心继续计时；Esc 暂停整轮营业。两个音游工作区的手势稳定／释放均为 120 毫秒。

We now play one shift across ordering, roasting, preparation and serving. The [six-part team flow](../design/sources/interaction_flow_six_parts.pdf), supplied on 23 November, is the implementation reference. The original order and cooking scenes remain available for independent editing; `shift_game.tscn` is the integrated entry.

我们把点单、烤制、料理和交付接到同一轮营业中。实现依据是 11 月 23 日收到的[六部分流程图](../design/sources/interaction_flow_six_parts.pdf)。原点单和料理场景保留，可单独编辑；整合入口为 `shift_game.tscn`。

## Legacy free-roast/preparation flow / 旧版自由烤制与料理流程

1. Read the ticket and click **Accept order**. Select **Roast**.
2. In Roast, use **1** to place the duck, **2** to take it out, then **3** to slice it. Slicing takes one second. Two ducks can roast at once; switching tickets does not stop them.
3. Select **Prepare**. Use **1 duck, 2 hawthorn strips, 3 scallion, 4 cucumber, 5 sweet bean sauce**. Click an added side ingredient on the ticket to remove it before rolling. Only the recipe's required ingredients are needed.
4. Use **Space** or the fist card to roll. After one second, click **Complete order**. A wrap with duck can be served even with incorrect sides; the preparation score records those mistakes.
5. Read the three scores. **Return to work** unlocks after three seconds. Five served or expired tickets end the shift.

1. 看清小票，点击 **确认接单**，切换到 **烤炉台**。
2. 烤炉台使用[三鸭音游流程](ROAST-RHYTHM-INTEGRATION.md)：**1／2／3** 分别对应三只鸭的翻面与出炉。全部出炉后，每只按圆环提示用 **1** 切三刀，用 **2** 送出满盘。送满三盘后进入料理，余下备料供后续订单使用。旧的一秒片鸭仅用于兼容测试。
3. 进入 **料理台**，按 **1 鸭肉、2 山楂条、3 葱丝、4 黄瓜丝、5 甜面酱**。卷制前，点击小票上已加入的配菜可移除。只加配方要求的内容。
4. 按 **空格** 或点击握拳卡卷制，一秒后点击 **完成订单**。有鸭肉但漏加或多加配菜的卷仍可交付，错误会反映在料理分中。
5. 查看三站评分，三秒后可返回。交付或过期共五单后进入营业汇总。

Action cards and ingredient cards execute the same gameplay commands as keyboard input. **Esc** pauses; focus loss clears held input without pausing. Details and the order list keep the kitchen clock running. A new guest never steals the selected ticket.

动作卡、食材卡和键盘共用玩法入口。**Esc** 暂停；窗口失焦只清除按住的输入，不自动暂停。查看详情和全部订单时厨房计时继续。新顾客到达不会抢走正在查看的订单。

## Rules and state / 规则与状态

`game/data/shift_rules.json` contains the trial values marked † in the supplied flow. They are adjustable implementation defaults, not a claim that the group has approved the final balance.

`game/data/shift_rules.json` 集中保存流程中带 † 的试运行数值，作为可调整的实现默认值；不代表组内已经确认最终平衡。

| Rule / 规则 | Legacy free-mode value / 旧版自由模式数值 |
| --- | --- |
| Arrivals / 到达 | First guest at start, then every 20 gameplay seconds; delay while four tickets are active / 开始时首位顾客到店，之后每 20 秒；四单已满时延后 |
| Patience / 耐心 | 120 seconds from arrival; accepting does not reset it / 到店起 120 秒，接单不重置 |
| Roast / 火候 | Raw <12s; cooked 12–<18s; burnt ≥18s / 未熟、适熟、烤焦三段 |
| Ratings / 评分 | Wait = remaining patience ÷120×100; roast = 40/100/0; preparation = five ingredient-presence comparisons ×20 / 点单按剩余耐心，烘烤 40/100/0，五种食材逐项比较，每项 20 分 |
| Total / 总分 | Round the three-score average / 三站平均，四舍五入 |
| Goal / 目标 | At least 3 served; served-order average ≥70 / 至少交付 3 单，已交付平均分 ≥70 |
| Gesture / 手势 | Stable 0.5s, then neutral for 0.25s before the next action / 稳定 0.5 秒触发，释放 0.25 秒后才可再次触发 |

`shift_session.gd` owns the clock, arrivals, per-order food and scores. It uses the existing order manager with explicit four-ticket capacity. UI and input adapters submit actions; neither advances a second clock. Rating freezes all other kitchen timers until returning. Expiry frees food and oven slots; restart resets the shift while retaining monotonic order IDs.

`shift_session.gd` 统一管理时间、到达、每单食材与分数，并复用原订单管理器，明确设置四单容量。界面和输入只提交动作，不另开计时。评分期间其他计时暂停；返回后恢复。过期清空对应食物和炉位，重开清空本轮状态，订单编号仍保持不重复。

The original recipe catalog is preserved. The integrated session uses a private copy: sugar/melon recipes are excluded and portions are capped at one to match the new five-input flow. This must be reviewed with the planning owner before final balance is frozen.

原配方文件保留。整合流程使用独立副本：暂不生成白糖和哈密瓜配方，每种食材一份，以符合本次五输入流程；最终配方与份量需策划确认。

### Expired ticket modal / 超时订单弹窗

When patience runs out, `shift_game` raises a modal instead of leaving the news in the notice strip: a parchment panel with the guest's `angry` expression (the same `expressions.angry` texture the rating screen uses), the order id and guest name, what was cleared, and one **Back to Order Station** button. The bad-news cue plays once.

耐心归零时，`shift_game` 会弹出窗口，而不是只在提示条里写一行：羊皮纸面板 + 顾客的 `angry` 立绘（与评分场景共用 `expressions.angry` 贴图）、订单号与客人名、被清空了哪些东西，以及一个 **返回点单台** 按钮，并播一次“坏消息”音效。

- The shift clock and the rhythm clock **freeze** while it is open, so reading it cannot cost the next ticket its patience or eat beats. Order patience resumes the moment it closes.
- Expiries are queued: two tickets timing out in the same frame produce two modals in sequence, never a stacked window.
- It defers while the shift is paused or the summary is on screen, and it is dropped on restart (`session.shift_id` mismatch) so a stale modal can never freeze a fresh shift.
- The modal lives on the game root, not on `_canvas`, so the view refresh that follows an expiry cannot delete it.

- 窗口打开时**冻结**营业时钟与节奏时钟：读提示不会让下一单的耐心流失，也不会白吃节拍。关闭后立即恢复。
- 超时事件排队：同一帧两单超时会先后弹出，不会叠窗。
- 暂停中或结算页时不弹；重开后（`session.shift_id` 不匹配）直接丢弃，避免旧弹窗冻住新一轮营业。
- 弹窗挂在游戏根节点而非 `_canvas`，因此超时后触发的界面重绘不会把它删掉。

The guest library has no dedicated cross sound, so the modal reuses `score_reveal.ogg` pitched to 0.72 and 4 dB quieter (see `assets/audio/README.md`). Replace the `angry` row in `shift_audio.gd` once the team records one.

组内没有专门的“生气”音效，弹窗复用 `score_reveal.ogg`，降调至 0.72、音量再低 4 dB（见 `assets/audio/README.md`）。组内录好后替换 `shift_audio.gd` 里的 `angry` 一行即可。

## Camera / 摄像头

Use Python 3.10–3.12, preferably 3.12, from the repository root:

在仓库根目录使用 Python 3.10–3.12，推荐 3.12：

```sh
python3.12 tools/setup_shift_camera.py
```

Then click **Camera**. On Windows, `py -3.12 tools/setup_shift_camera.py` creates the equivalent environment. `tools/shift_camera.py` reuses the cooking contributor's landmark-count function, sending only raw counts to loopback UDP 4243. The game maps the same count to the current station's action. The older standalone cooking bridge keeps its original port and behavior.

之后点击 **摄像头**。Windows 可用 `py -3.12 tools/setup_shift_camera.py`。`tools/shift_camera.py` 复用料理模块的手指计数函数，仅把数字发到本机 UDP 4243，由游戏按当前工作区解释动作；旧独立料理桥接保留原端口和行为。

Pause, switching stations/tickets and restart require a neutral release before another camera action. Stale signals are released. Camera setup errors leave keyboard/mouse controls usable. Exported packs currently support keyboard/mouse; camera launch requires the source checkout and its local environment.

暂停、切换工作区或订单、重开后，都要释放手势再触发；信号中断会释放输入。相机环境异常不会阻断键鼠。导出资源包支持键鼠；从游戏启动摄像头需要源码目录和本地环境。

### Camera gate on the roasting station / 烤鸭台摄像头门槛

The roasting mini-game is gesture-only, so it refuses to start until the worker is actually streaming: `gesture_receiver.camera_streaming()` requires a worker pid, at least one received sample and a sample age under 0.8 s. Merely spawning the worker does not count.

烤鸭小游戏只能用手势玩，所以在画面真正流入前不允许开始：`camera_streaming()` 要求 worker 进程号、至少收到过一帧样本、且样本新鲜度在 0.8 秒内。仅启动进程不算就绪。

While a ticket is accepted and waiting on that station without a feed, `shift_game.sync_station_hint()` dims the rest of the canvas (`camera_spotlight.gd`, four bands around a transparent slot plus a warm halo) and draws the same breathing dashed frame on the Camera tab, so the next action is unmistakable. The first-visit coaching line is lifted above the dim so it stays readable. Clicking **Start roast** anyway shows a 4.5 s reminder instead of opening the station guide; a live feed clears both the dim and the reminder immediately.

订单已接、停在该站、画面未流入时，`sync_station_hint()` 会把画布其余区域压暗（`camera_spotlight.gd`：四段矩形留出透明窗口 + 暖色光晕），并在摄像头标签上画同样的呼吸虚线框。首次指引文字被提到遮罩之上，保持可读。此时点 **Start roast** 不会打开工作区指引，而是弹出 4.5 秒提示；画面流入后遮罩与提示同时消失。

`shift_game.require_camera_for_roast` (default `true`) is the demo escape hatch: turning it off restores the old behaviour with no gate, no dim and no reminder.

`require_camera_for_roast`（默认 `true`）是演示用逃生开关：关掉即回到无门槛、无遮罩、无提示的旧行为。

Booting is not nagging. The worker needs several seconds to import MediaPipe and open the lens, so `gesture_receiver.camera_starting()` reports that window and the level stops pushing: no dim, no dashed frame, and the button reads **Starting…** while it is disabled. Only after `STARTUP_TIMEOUT` (8 s) of silence does the prompt come back, because silence past that deadline means a real failure. Pressing the button again during the boot is ignored on purpose — a second click used to kill a worker that was one frame from being ready, which is what made the level look frozen.

启动中不算“需要处理”。worker 需要几秒导入 MediaPipe 并打开镜头，这段时间由 `camera_starting()` 报出，界面就不推销了：不压暗、不画虚线框，按钮显示 **Starting…** 并禁用。只有超过 `STARTUP_TIMEOUT`（8 秒）还没有画面，才重新提示——那说明是真失败。启动期间再点按钮会被故意忽略：以前第二次点击会杀掉只差一帧就绪的 worker，这也是“画面像卡住”的原因之一。

### Hand framing feedback / 手部取景反馈

MediaPipe only returns normalised 2D landmarks, so distance is inferred, never measured. `gesture_receiver.gd` classifies the hand every frame into `ok` / `far` / `near` / `absent`:

MediaPipe 只返回归一化二维坐标，所以“远近”只能推断、无法实测。`gesture_receiver.gd` 每帧把手分成 `ok` / `far` / `near` / `absent` 四档：

| State | Rule | Coaching line |
|---|---|---|
| `absent` | no landmarks in the sample | No hand seen · move closer |
| `far` | palm span (index↔pinky knuckle) below `far_span` | Too far · move closer |
| `near` | landmarks inside the 1.2% border, or palm span above `near_span` | Too close · step back |
| `ok` | everything else | — (neutral camera status stays) |

Palm span is measured in frame-height units: x is multiplied by 16/9 first, because MediaPipe normalises x and y separately and a raw 2D distance would call every player "too far". Defaults are 0.085 and 0.34 (roughly 1.15 m and 0.3 m from a 60° webcam); override per venue without a rebuild:

掌心跨度按“画幅高度”计：x 先乘 16/9，因为 MediaPipe 的 x、y 分别归一化，直接用二维距离会把所有人都判成“太远”。默认阈值 0.085 / 0.34（约 60° 摄像头下 1.15 m 与 0.3 m），现场可用环境变量改，无需重编译：

```sh
MAGIC_KITCHEN_HAND_FAR=0.095 MAGIC_KITCHEN_HAND_NEAR=0.30
```

A state must hold `STATE_HOLD` (0.15 s) before it is reported, so a single dropped frame never flashes a hint. The line appears in the camera status slot with a dark plate behind it, and the hand-preview ring breathes amber while the framing is off. Both rhythm stations share this feedback, and nothing here pauses or scores anything — it is coaching only.

状态需要连续保持 0.15 秒才会上报，单帧掉手不会闪提示。提示出现在摄像头状态栏（带深色底板），同时手势预览圆环以琥珀色呼吸。烤鸭与料理两个节奏站都共用这套反馈；它只负责提示，不暂停、不判分。

## Checks / 检查

```sh
python3 tools/check_repository.py
python3 -m unittest discover -s tests -v
python3 tools/run_game_checks.py --godot /path/to/Godot
```

Verified on macOS with Godot 4.7.2: all ten game suites passed, including 67 new flow checks and 9 UDP checks; the existing manager (38), order UI (378), legacy shift (27) and cooking checks still pass. Eight shared-flow states and eight approved-counter states were rendered and inspected. The approved-counter suite adds 20 behavior/layout checks. The camera environment imported OpenCV 4.11.0 and MediaPipe 0.10.21 and initialized the hand model against a blank frame. A project pack exported and launched successfully.

本轮在 macOS、Godot 4.7.2 下验证：十组游戏检查通过，包括新增流程 67 项、UDP 9 项；原管理器 38 项、点单界面 378 项、旧试玩 27 项和料理检查仍通过。整合流程八种状态和定稿点单八种状态已实际渲染检查；定稿点单新增 20 项行为与布局检查。摄像头环境导入 OpenCV 4.11.0 与 MediaPipe 0.10.21，并完成模型初始化和空白帧处理；资源包已导出并成功启动。

Windows gameplay, real-camera gesture accuracy, an uncoached human playtest and tutor review remain pending. GitHub's three-platform repository checks do not substitute for those tests. The [integration handoff](INTEGRATION-HANDOFF.md) lists the specific decisions and assets still needed.

Windows 实机玩法、真人摄像头识别、未预先解释玩法的试玩和 tutor review 仍待完成。GitHub 三平台仓库检查不替代这些测试。需要补齐的决策与素材见[整合对接清单](INTEGRATION-HANDOFF.md)。

## Approved counter / 定稿点单台

The shared entry now opens the green-clothed customer counter from Figma node `217:1122`. Only the order view uses the 1536 × 1024 design canvas; other integrated stations keep their existing 1440 × 900 layout. See [implementation and verification](ORDER-UI-INTEGRATION.md).

统一入口现在打开 Figma `217:1122` 的绿衣顾客点单台。点单按 1536 × 1024 设计画布实现，其他整合工作区保留原有 1440 × 900 布局。详见[接入与验证记录](ORDER-UI-INTEGRATION.md)。

## Team cooking scene / 组内料理场景

The supplied 1440 × 900 cooking scene is integrated through `game/scenes/preparation_handoff/`. Its 25 behavior checks (31 including six screenshot saves) cover source controls, correction, order/station round trips, food layers, locking, scoring and return. Source files, runtime mappings and screenshots are in the [handoff record](../design/COOKING-HANDOFF-1125.md). Existing shared recipe-error/scoring rules remain authoritative while the planning differences are resolved.

组内 1440 × 900 料理场景通过 `game/scenes/preparation_handoff/` 接入，25 项行为检查（含六张图片保存共 31 项）覆盖控件、修正、切单切站、叠层、锁定、评分返回。[交接记录](../design/COOKING-HANDOFF-1125.md)保留源文件、路径映射与截图。策划差异统一前继续采用现有共享配方失误／评分规则。

The 26 November feedback pass also checks recipe-specific missing/extra hints and the five-row compact ticket for a full recipe. Scoring reveals the three station scores before the total and return unlock. `test_demo_feedback.gd` adds 17 checks, or 20 including three saved previews, without changing scoring rules.

11 月 26 日反馈优化补查配方缺料／误加提示和满配小票，三站评分依次出现后再显示总分并开放返回。`test_demo_feedback.gd` 新增 17 项，含三张预览共 20 项，不改计分规则。
