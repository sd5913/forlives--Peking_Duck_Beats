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

### Automatic plate hand-off / 三刀切完自动松盘

The chopping board no longer asks for a separate "send plate" input. The third cut queues the plate (`roast_round.send_at = time + AUTO_SEND_DELAY`, 0.35s so the full plate is readable), then `advance()` serves it and the next duck starts on a fresh plate with a cut chart realigned to the next strong beat. The round still validates the manual `strike(2)` path for keyboard players, and `auto_send` can be switched off per round.

切板不再要求额外的「送盘」输入。第三刀落下后由 `roast_round` 排队送盘（`send_at = time + AUTO_SEND_DELAY`，0.35 秒，确保满盘看得清），`advance()` 到点自动结算，下一只鸭子带着重新对齐强拍的切割谱面接上。手动 `strike(2)` 保留给键盘与旧套件，回合上的 `auto_send` 可关闭。

- One plate = three cuts; the third plate closes the batch (`completed`, `stage = ready`).
- The paused / expired / rating states still freeze the queue, because the queue is driven by `round.advance()`.
- `_begin_send()` is the single exit path, so an automatic send and a manual send can never double-serve.
- 一块板三刀；第三块送走后整批结束（`completed`、`stage = ready`）。
- 暂停、超时弹窗、评分期间队列不推进，因为它走 `round.advance()`。
- `_begin_send()` 是唯一出口，自动送盘与手动送盘不可能重复结算。

### Roasting gestures / 烤鸭台手势

| 手势 | 判定 | 作用 |
|---|---|---|
| Slap（右手，从右往左） | 0.50s 窗口内 `总位移 ≥ 0.22`、`dx < 0`、`|dx|/|dy| ≥ 1.3` | 翻光环最快闭合的那只鸭（`roast_round.slap_target()`） |
| Chop（右手，向下） | `总位移 ≥ 0.20`、`dy > 0`、`dy/|dx| ≥ 1.3` | 切板阶段切一刀 |

- **只看轨迹，不看手型**：判定量是掌心点（landmark 0 与 9 的中点）在时间窗内的位移，所以拳头、平掌、刀掌、手转什么角度都一样算——这正是"捕捉动态"的含义。"做对没有"仍由光圈/环线是否对上决定。
- **烤鸭台只吃动态手势**：`shift_game._receive_gesture()` 在烤鸭台（且开了节奏模式）直接 return，静态手指数不会挥刀/翻面；数字键 1–5 仍走 `_perform_action`，键盘玩家不受影响。
- 识别器 `hand_stroke.gd`：纯计算，无节点无摄像头，测试可直接喂合成轨迹。防连发靠三件套——冷却 0.5s、静止复位 0.15s、静默 0.9s 兜底复位（手离开画面时帧不再进来，复位计时不会累积）。
- 只吃右手：`receiver.right_hand_only` 在烤鸭台为 true，`side == "Left"` 的样本按"没有手"处理，既不出手指数也不出动作。
- **手性标签原样转发，不要翻**（2026-12-03 两次踩坑后的定论）：MediaPipe 的 handedness 官方约定就是「按镜像自拍画面」判定，而 `tools/shift_camera.py` 推理前已经 `cv2.flip(frame, 1)`，所以标签**本来就是玩家自己的手性**。
  - 第一次的坑在 `select_left_hand()`：它只接受 `"Left"`，等于只让**玩家的左手**通过，而烤鸭台又按右手过滤，结果永远没有手 → 骨架冻在占位姿势。
  - 第二次的坑是我把标签反了一次（`Left→Right`），于是玩家举右手送出去变成 `"Left"`，被 `right_hand_only` 丢掉 → 状态行一直显示 "No hand seen"。
  - 实测确认：旁听 UDP 4243，有手的帧 `side` 一律是 `"Right"`。所以 `player_side()` 只做合法性校验（非 Left/Right 归空），不做映射。
- 手性去抖：`SideLatch` 保留最近一个稳定标签，新标签要连续 3 帧才采纳。移动时 MediaPipe 偶尔翻一帧，未去抖时那一帧会被当成"没有手"，整条骨架闪断。
- 缺 label（`side == ""`）时骨架照样动，只是不出动作——宁可少一个手势，也不要让左手冒充右手。
- 只吃取景合格的手：`hand_state != "ok"` 时不出事件——手太远时整条轨迹被压缩，位移阈值最容易骗人。
- **时机窗口**：扇巴掌走 `strike(8)` → `slap_target()` 选中鸭子后仍走原判定，`|time - targets[i]| > WINDOW(0.28s)` 就 `fail("Wait for the aura")`，不进 `grade()`；切菜同理，`|time - next_cut| > WINDOW` 就 `fail("Wait until the rings meet")`。所以手势本身只负责"做了什么动作"，"做对没有"仍然由光圈/环线是否对上决定。
- 扇巴掌没有目标：`strike(8)` 是伪动作号，`slap_target()` 在 WINDOW 内优先、否则取最近、平局取最左，判定仍走原来的 Perfect/Good/Early/Late。
- 送盘不再需要手势（三刀自动松盘），所以切板阶段的扇巴掌被忽略（`_receive_stroke` 里 chop 也只在 `stage == "slice"` 生效）。
- 键盘 1/2/3 与 `strike(1/2)` 保留：老套件与无障碍输入都还依赖它们。
- 底部两张卡：`CARD_ACTIONS = [8, 1]`（扇 / 切），图标是 `hand_slap.png`（摊掌 + 黄色闪光）与 `hand_chop.png`（并指刀掌 + 三道黄色冲击线），都在 `assets/ui/gestures/`，统一 256×256 透明 PNG。
- 图标归一化按**手掌本体**算，不按整图：两张原图都带黄色动效笔触，按整体 bbox 缩放会让刀掌明显小一圈（多出三块三角形占宽）。做法是连通域分析取最大连通块（即手）的 bbox，再把手高统一缩放到 216/256，并以手掌中心对齐画布中心。以后换图沿用这个规则。
- 卡片是**通栏长条**，不是小方块：`CARD_MARGIN = 20`、`CARD_GAP = 16`、`CARD_WIDTH = (1440 - 20*2 - 16)/2 = 692`，两张卡占 `20..712` / `728..1420`，上下仍是 `CARD_TOP = 724`、`CARD_HEIGHT = 157`。
- 底图 `gesture_card_base.png` 是 **480×160（3:1）**，卡片却是 4.4:1。**不能**直接拉伸 `TextureRect`：`STRETCH_KEEP_ASPECT_CENTERED` 会在非 3:1 的 rect 里 letterbox（左右露背景，看起来像卡片旁边多挂了一个空框），`STRETCH_SCALE` 又会把圆角压成椭圆。所以底图走 `card_plate()` → `NinePatchRect`，`CARD_PATCH = 36` 的左右端帽保留原始像素，只有中间平坦的羊皮纸被拉伸；上下 margin 故意留 0，让贯穿整幅的两条细线保持连续，纵向只缩 157/160（不到 2%），看不出差别。
- 文字按钮铺满整块卡片（`card_x + 6`，宽 `CARD_WIDTH - 12`），所以标签中心落在**卡片中心**而不是「图标右侧剩余空间」的中心；顺带整张卡都可点。图标 112×136 贴 `+30`，长行 "Turns the duck whose aura closes" 距图标还有 60px 余量。
- 想调宽窄/间距只改 `CARD_MARGIN` / `CARD_GAP`，`CARD_WIDTH` 会自动跟着算，别再单独改一个。
- 摄像头圆圈（`hand_preview.live`，仅烤鸭台为 true）：不再画固定姿势，改为 21 点实时骨架；尺寸用**实时掌心宽**定标（掌心恒 43px），位置用**慢漂移锚点**（时间常数 ≈0.5s，偏移夹到圈内 0.31 半径），所以快扇会看到位移、慢移手会归中。识别成功时圆环闪一次金色并画出方向箭头。
- 圆圈的空闲态必须和"正在跟踪"区分开：没有 21 点时不画亮骨架，改为 `alpha 0.40` 的幽灵占位，并在内环画 8 段慢转虚线（`IDLE_SPIN = 1.1 rad/s`）表示"正在找手"。之前用固定姿势 + 0.62 透明度，看起来像已经在跟踪了，玩家不会怀疑摄像头没认到手。
- 右手这件事在三个地方讲清楚：引导页第 01 条「Right hand only — the camera ignores your left hand.」、提示行前缀 `Right hand · ...`、两张卡第一行括号 `(right hand)`。

### Teaching ghosts / 手势演示幽灵手

两次「先看动作、再对时机」的教学，都画在 `demo`（`Node2D`，`z_index = 8`）上，不画在 `_draw()` 里——Control 是先画自己再画子节点，写在 `_draw()` 会被鸭子和砧板盖住。这与 `draw_judgement` 走 `judge` 节点是同一个套路：所有绘制都必须通过持有该 `draw` 信号的节点调用（`demo.draw_line` 等），否则报 "Drawing is only allowed inside this node's `_draw()`"。

| 演示 | 位置 | 进度来源 | 何时消失 |
|---|---|---|---|
| 扇巴掌：摊掌从右上弧线扫到左下 | 第一只鸭（`DEMO_CENTER = (530,515)`） | `1 - (targets[0] - now)/0.65`，与光环 alpha 用同一条斜坡 | 第一只鸭两面都翻完 → `session.slap_demo_seen` |
| 刀掌：并指手刀从上方直落 | 砧板（`CHOP_CENTER = (925,535)`） | `1 - (next_cut - now)/APPROACH`，与双环合拢同一条斜坡 | 第一盘送走 → `session.chop_demo_seen` |

- 两条斜坡都让**手正好在判定点落地**，所以"跟着做"和"卡点"是同一个动作。
- 扇巴掌的手在主扫到终点时淡出（`sweep_alpha`，两端为 0），否则它会一直停在画面上，看起来像玩家自己的手；刀掌的手**只在起手淡入、落地时保持不透明**（`chop_alpha`）——落地那一帧才是教学重点。
- 刀掌贴图旋转 `PI - 0.12`（`CHOP_TILT`），让并起的四指朝下，读起来才是"往下切"而不是"举手"。
- 两个标记都在 `shift_session` 上，`restart()` 里清零，所以开新班次会重新教一次。

### Camera restart / 摄像头重启

- 头部按钮走 `restart_camera()`：先 `toggle_camera()` 杀掉旧进程，然后**等 `RESTART_DELAY = 0.6s`** 再由 `_process` 启动新进程。原来在同一帧里"杀完立刻起"，Windows 还没释放镜头，新 worker 直接以 "camera unavailable" 退出——表现就是点了按钮毫无反应。
- `_restart_in > 0` 期间按钮再点不会叠第三个进程；状态行显示 "Camera restarting…"。
- 失败时必须说清原因：`preview_status()` 不再返回 "Camera unavailable · hover for details"，改成 "Camera failed · click Start Camera to retry"——旁边那个按钮就是重试入口。

### Cooking auto-start / 料理台自动开始

Two ways in, two behaviours:

| 进入方式 | 行为 |
|---|---|
| 烤鸭台交盘（`_use_roast_plate`）· 第一次 | 弹一次性站点引导 → 点 **Got it** 后**自动开始**，不出现 Start Game 按钮 |
| 烤鸭台交盘 · 之后每次 | 直接开始，无引导、无按钮 |
| 手动切到 Cooking Station（`navigate`） | `navigate()` 清空该标记，玩家需要点 Start Game；按钮外面套一圈与工作台标签同款的**动效虚线框**（`StationPulse`，节点名 `StartGameHint`） |

- `sync_auto_start()` 放在 `_process` 而不是 `_refresh` 里：料理台视图可能走「原地刷新」分支（`_refresh` 第 924 行）而不重建，写在 `_refresh` 里会漏掉自动开始。
- 自动开始走常规的 `start_station_game()`：引导未看过就弹引导（「Got it」的回调就是 `session.start_rhythm`），看过就直接开始。所以「学会一次、之后全自动」是同一条路径自然产生的。
- 虚线框在回合开始、暂停、弹窗、引导、评分、离开料理台时都会自动移除，且 `MOUSE_FILTER_IGNORE`，不挡按钮点击。引导打开时不会出现虚线框（否则会压在教学层上）。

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
| `absent` | no landmarks in the sample | No hand seen · hold your right hand up in front of the lens |
| `far` | palm span (index↔pinky knuckle) below `far_span` | Too far · move closer to the camera |
| `near`, top border | landmark inside the 1.2% top margin | Hand too high · lower it a little |
| `near`, bottom border | landmark inside the 1.2% bottom margin | Hand too low · raise it a little |
| `near`, side border | landmark inside the 1.2% left/right margin | Hand off the edge · keep it in the middle |
| `near`, oversized | palm span above `near_span` | Too close · move back a little |
| `left hand` | `right_hand_only` and `_side_reject ≥ SIDE_HOLD` | That is your left hand · show the right one |
| `ok` | everything else | — (neutral camera status stays) |

A cropped hand is named by the border it runs into, because half a hand in frame is the usual reason a gesture is only half read: "too close" would be the wrong advice for a hand that simply slid off the bottom. Up and down read the same way in a mirrored picture; left and right do not, so the side case asks the player to centre the hand instead of naming a direction.

Palm span is measured in frame-height units: x is multiplied by 16/9 first, because MediaPipe normalises x and y separately and a raw 2D distance would call every player "too far". Defaults are 0.085 and 0.34 (roughly 1.15 m and 0.3 m from a 60° webcam); override per venue without a rebuild:

掌心跨度按“画幅高度”计：x 先乘 16/9，因为 MediaPipe 的 x、y 分别归一化，直接用二维距离会把所有人都判成“太远”。默认阈值 0.085 / 0.34（约 60° 摄像头下 1.15 m 与 0.3 m），现场可用环境变量改，无需重编译：

```sh
MAGIC_KITCHEN_HAND_FAR=0.095 MAGIC_KITCHEN_HAND_NEAR=0.30
```

A state must hold `STATE_HOLD` (0.15 s) before it is reported, so a single dropped frame never flashes a hint. The line appears in the camera status slot with a dark plate behind it, and the hand-preview ring breathes amber while the framing is off. Both rhythm stations share this feedback, and nothing here pauses or scores anything — it is coaching only.

### Continuous tracking / 连续识别

Four separate things used to make the skeleton stutter, and each has its own guard now. Numbers are the shipped defaults.

骨架“一卡一卡”是四件事叠出来的，现在各有一道闸：

| Layer | Failure | Guard |
|---|---|---|
| Camera driver | a deep driver buffer replays stale frames after a stall | `CAP_PROP_BUFFERSIZE = 1`, 30 fps requested |
| MediaPipe detector | dim rooms fail the 0.60 detection gate | `MAGIC_KITCHEN_HAND_DETECT` (0.55) |
| MediaPipe tracker | a fast sweep drops below the 0.50 tracking gate | `MAGIC_KITCHEN_HAND_TRACK` (0.45) |
| Worker replay | one lost frame is sent as "no hand" | last sample replayed for 0.22 s |
| Handedness label | a rotating or blurred hand reads `Left` for a frame or two | latch holds 3 frames; a sustained `Left` keeps the skeleton for `SIDE_HOLD` 0.35 s |
| Game preview | no sample this frame | last 21 points held 0.35 s and faded |

The handedness rule is the subtle one: strokes stop on the *first* `Left` frame (the right-hand rule lives in `hand_side`, checked by `_feed_stroke`), while only a sustained wrong label actually throws the hand away. Blanking on the first frame was the main cause of a slap visibly breaking in the middle.

手性这条最容易被忽略：**第一帧** `Left` 就停掉动作（右手规则由 `hand_side` 判定，`_feed_stroke` 里卡），但只有标签持续错 0.35 秒才真的丢掉这只手。原来第一帧错就清空骨架，正是扇巴掌中途“断掉”的主因。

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
