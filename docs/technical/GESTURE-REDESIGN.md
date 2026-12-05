# 手势系统改造方案：从「1 / 2 / 3 手指」到「扇巴掌 + 切」

> 状态：方案待确认（未改代码）
> 目标场景：Roasting Station（烤鸭台）
> 参考实现：`game/scenes/shift/gesture_receiver.gd`、`tools/shift_camera.py`、`game/scenes/rhythm/roast_round.gd`

---

## 1. 结论摘要

1. **技术上完全可行，而且不需要改 Python 端**：`tools/shift_camera.py` 每帧已经在发 21 个归一化关键点（`{"type":"sample","number":n,"hand":[[x,y]×21]}`），GDScript 侧 `gesture_receiver.hand_landmarks` 拿得到完整轨迹，动作类手势在 Godot 内算就行。
2. **现有「数字手势」不要删，只做降级**：键盘 1/2/3 与 `perform_action(n)` 保留，26 个回归套件全部不受影响；新增的是「动作手势 → 动作」的另一条通道，两条并存。
3. **关键改动是三个「判定入口」**：掌心轨迹识别器（新文件）、`roast_round` 的自动选鸭、`roast_visual` 的三张卡变两张。
4. **最大风险不是识别率，是「扇谁」**：只有一种翻面手势时，必须由游戏决定目标鸭子；本方案用「光环最近的那只」自动锁定，误差必须用现有 `WINDOW=0.28s` 兜住。
5. **建议先做「石板模式」验收**：识别器允许被测试脚本直接喂轨迹，先在无摄像头情况下跑通 5 组样例，再上真机调阈值。

---

## 2. 现状与口径

| 项 | 现状 | 依据 |
|---|---|---|
| 引擎 | Godot 4.7.2 stable | `project.godot` |
| 数据源 | MediaPipe Hands（model_complexity=0），约 30 fps | `tools/shift_camera.py` |
| 已发字段 | `number`（0–5 手指数）、`hand`（21 点归一化坐标）、`side` | 同上 |
| 游戏侧 | `latest_number` → `gesture_gate.sample()` → `gesture_triggered(n)` → `_perform_action(n)` | `gesture_receiver.gd:134`、`shift_game.gd:641` |
| 烤鸭判定 | `roast_round.strike(number)`：roast 阶段 1/2/3 翻鸭，slice 阶段 1=切、2=送盘 | `roast_round.gd:90` |
| 节奏参数 | `BEAT=0.6 / WINDOW=0.28 / PERFECT=0.09 / GOOD=0.18` | `roast_round.gd` |
| 待核验 | 实机摄像头分辨率与有效帧率（阈值标定依赖它） | 需现场跑一次 `shift_camera.py` 打印 fps |

---

## 3. 动作手势怎么算（依据与推导）

### 3.1 用掌心轨迹，不用手指数量

MediaPipe 的 21 点用 index 0（腕）、9（中指根）最稳。取 **掌心 P = (landmark[0] + landmark[9]) / 2**，按画面比例校正 `x *= 16/9`（复用现有 `_aspect_point()`），避免横屏拉伸把「横向速度」放大 1.78 倍。

### 3.2 两个动作的特征

| 动作 | 判定特征 | 阈值（归一化单位） | 反例 |
|---|---|---|---|
| 扇巴掌 Slap | 窗口内横向位移大、竖向位移小 | `|ΔX| ≥ 0.30`、`|ΔX| / max(|ΔY|, 0.02) ≥ 1.8` | 手上下晃、慢慢划过 |
| 切 Chop | 竖向向下位移大、横向位移小 | `ΔY ≥ +0.28`（y 向下为正）、`ΔY / max(|ΔX|, 0.02) ≥ 1.6` | 抬手、斜甩、收手回中 |

窗口取 **0.35 s**（30 fps 约 10 帧），保证一次快动作一定有 3 帧以上落在窗内。

### 3.3 极值验算（这条必须可复算）

- 最快可辨速度 = `0.30 / 0.35 ≈ 0.86 /s`（归一化宽度/秒）；
- 人手一次真实扇动覆盖画面宽度约 40%–90%、耗时 0.2–0.3 s → 速度 `1.4–4.5 /s`；
- 即阈值约为**真实动作速度的 1/2 到 1/5**，误判空间落在「慢速漂移」区间，再由「静止复位」条件二次过滤。

### 3.4 防连发三件套（缺一就会一巴掌声出 3 次）

1. **冷却** 0.55 s；
2. **复位**：触发后要求连续 0.15 s 速度 `< 0.30 /s`，才允许下一次；
3. **取景门禁**：复用上一版 `hand_state != "ok"`（太远/太近/出框）时直接不产事件——太远时位移被压缩，是最容易误判的状态。

---

## 4. 动作 → 游戏动词的映射

| 阶段 | 扇巴掌 Slap | 切 Chop |
|---|---|---|
| roast / transition | **翻最近的那只鸭**（替代 1/2/3） | 忽略 |
| slice | 忽略（送盘已自动化，见 §4.2） | **切一刀**（替代原手势 1） |
| 其它工作站 | 不接 | 不接 |

> **已定**：不再需要「送盘」手势。第三刀落下后 `roast_round` 自动排队送盘（0.35s 后 `_begin_send()`），下一只鸭子自动接上，切割谱面重新对齐强拍。已经在 `roast_round.gd` 实现并有独立套件 `test_roast_auto_send.gd` 覆盖。手动 `strike(2)` 仅作为键盘兜底保留。

### 4.2 自动松盘（已实现）

```
第三刀 → send_at = time + 0.35s → advance() 到点 → _begin_send()
       → served += 1 / sending = true → 0.35s 后 cuts = 0、next_cut = strong_beat(time)
       → 第三块送走 → completed = true、stage = "ready"
```

判定与计分一行未改：切的三刀仍然按 `next_cut ± WINDOW` 判定，`_begin_send()` 只是把原先由手势 2 触发的收尾自动化。

### 4.1 「扇谁」的自动锁定规则（新增）

```
候选 = 三只鸭中 sides < 2 的
选中 = argmin |time - targets[i]|
先判：若存在 |time - targets[i]| ≤ WINDOW 的，直接选它（此时判定为 Perfect/Good）
否则选 argmin，交给原有 Early/Late/Miss 逻辑（保持教学反馈不变）
平局 → 取编号小的（左→右），保证可复现
```

这条规则让「判定逻辑一行不改」，只是把「玩家选鸭」换成「系统选鸭」。

---

## 5. 代码骨架（可直接落盘）

### 5.1 新文件 `game/scenes/shift/hand_stroke.gd`

```gdscript
extends RefCounted
## Turns a per-frame palm trajectory into "slap" / "chop" strokes.
## Pure math: no node, no camera — the test suite feeds it synthetic paths.

const WINDOW := 0.35
const SLAP_SPAN := 0.30
const CHOP_SPAN := 0.28
const AXIS_RATIO := 1.6
const COOLDOWN := 0.55
const REST_SPEED := 0.30
const REST_HOLD := 0.15

var _samples: Array = []      # [{t: float, p: Vector2}]
var _cooldown := 0.0
var _rest := 0.0
var _armed := true

func reset() -> void:
	_samples.clear()
	_cooldown = 0.0
	_rest = 0.0
	_armed = true

## Returns "slap", "chop" or "" for this frame.
func feed(palm: Vector2, now: float, delta: float) -> String:
	_cooldown = maxf(0.0, _cooldown - delta)
	_samples.append({"t": now, "p": palm})
	while _samples.size() > 1 and now - float(_samples[0].t) > WINDOW:
		_samples.pop_front()
	if _samples.size() < 3:
		return ""
	var first: Vector2 = _samples[0].p
	var last: Vector2 = _samples[-1].p
	var span: float = now - float(_samples[0].t)
	if span < 0.1:
		return ""
	var speed: float = (last - first).length() / span
	if speed < REST_SPEED:
		_rest += delta
		if _rest >= REST_HOLD:
			_armed = true
		return ""
	_rest = 0.0
	if not _armed or _cooldown > 0.0:
		return ""
	var dx: float = last.x - first.x
	var dy: float = last.y - first.y
	var kind := ""
	if absf(dx) >= SLAP_SPAN and absf(dx) / maxf(absf(dy), 0.02) >= AXIS_RATIO:
		kind = "slap"
	elif dy >= CHOP_SPAN and dy / maxf(absf(dx), 0.02) >= AXIS_RATIO:
		kind = "chop"
	if kind.is_empty():
		return ""
	_armed = false
	_cooldown = COOLDOWN
	_samples.clear()
	return kind
```

### 5.2 `gesture_receiver.gd`（改 3 处）

```gdscript
signal stroke_triggered(kind: String)

var stroke := HandStroke.new()

# _process 内，替换原 gate 段：
var action := gate.sample(latest_number, minf(delta, 0.1))
if action >= 0:
	gesture_triggered.emit(action)
# 动作手势与数字手势并行；取景不合格时不产事件（太远时位移失真）
if enabled and hand_state == "ok" and hand_landmarks.size() == 21:
	var palm: Vector2 = (_aspect_point(hand_landmarks[0]) + _aspect_point(hand_landmarks[9])) * 0.5
	var kind := stroke.feed(palm, Time.get_ticks_msec() / 1000.0, minf(delta, 0.1))
	if not kind.is_empty():
		stroke_triggered.emit(kind)
```

`_clear_hand()` 里加 `stroke.reset()`。

### 5.3 `roast_round.gd`（新增两个方法，`strike()` 不动）

```gdscript
## Slap: the game picks the duck whose aura is closest to closing.
func auto_target() -> int:
	var best := -1
	var best_gap := INF
	for i in range(3):
		if sides[i] >= 2:
			continue
		var gap: float = absf(time - targets[i])
		if gap <= WINDOW:
			return i
		if gap < best_gap:
			best_gap = gap
			best = i
	return best

func slap() -> bool:
	if stage == "slice":
		return strike(2)          # 扇走整盘 = 送盘
	var i := auto_target()
	return false if i < 0 else strike(i + 1)
```

### 5.4 `shift_game.gd` / `shift_session.gd`

```gdscript
# shift_game._ready()
receiver.stroke_triggered.connect(_receive_stroke)

func _receive_stroke(kind: String) -> void:
	if _popup_open() or session.station != "roast":
		return
	var round = session.roast_round()
	if round == null or not round.started or round.completed:
		return
	if kind == "slap":
		session.perform_action(8)     # 8 = slap 伪动作号，见下
	elif kind == "chop":
		session.perform_action(1)     # 复用原「切」判定
```

> 8 号不必进 `ingredient_actions`：在 `roast_strike()` 开头加 `if number == 8: return round.slap()`，其它工位自然返回 false。

---

## 6. UI 改动（三张卡 → 两张）

| 元素 | 现在 | 改成 |
|---|---|---|
| 卡片底板 | `466×157`，`x = 16 + i*480`，三张 | `690×157`，`x = 16 / 726`，两张 |
| 手部图标 | `hand_1 / hand_2 / hand_3`，`95×125` | `hand_slap`（并掌横挥）/ `hand_chop`（并掌下切），`110×125` |
| 卡片文案 | `1. Turn duck N` | `Slap — turn the duck` / `Chop — slice the board` |
| 提示行 | `Watch each aura — 1 / 2 / 3 select the matching duck` | `Slap when an aura closes — nearest duck turns`（切盘阶段：`Chop 3 times · Slap to send`） |
| 键盘 | 1/2/3 | 保留（调试与无障碍） |

hint 行已在上一版改成 `HINT_RECT` 固定锚点 + 静态文案，这次只需换字符串，位置不会再跳动。

---

## 7. 落地顺序与验证

| 步 | 动作 | 验证方式 |
|---|---|---|
| 1 | 落 `hand_stroke.gd` + `tests/test_hand_stroke.gd` | 喂 5 组合成轨迹：横挥/下切/慢漂/斜甩/连挥，断言只触发 1 次 |
| 2 | `roast_round.auto_target()/slap()` + 单元断言 | 造 3 鸭不同 `targets`，断言锁最近、`WINDOW` 内优先、平局取左 |
| 3 | receiver 接线 + `stroke_triggered` | 改 `test_shift_udp.gd`，直接注入 `sample` 包断言信号 |
| 4 | 两张卡 UI | 截图比对 `cuts 0/1/2` 与 `roast` 四态 |
| 5 | 真机阈值标定 | `shift_camera.py` 打印 fps，按 §3.2 表格 ±20% 微调，阈值全部走 env（`MK_SLAP_SPAN` 等） |

**回归风险**：`roast_visual.cards` 从 3 个变 2 个，任何按 `cards[2]` 取第三张的测试都会挂——目前仓库里只有新写的 `test_roast_slice_hint.gd` 引用它，改卡片数时必须同步改。

---

## 8. 边界与待核实

| 事项 | 影响 | 提供方 | 闭合方式 | 不闭合后果 | 当前状态 |
|---|---|---|---|---|---|
| 实机 fps | 窗口内样本数，决定阈值 | 现场跑一次 | 打印 fps | 阈值偏松/偏紧，误判 | 待核验 |
| 摄像头分辨率 | 归一化位移的真实像素 | 同上 | 记录 `frame.shape` | 同上 | 待核验 |
| 两张手绘图 | 卡片图标 | 你出图 | 256×256 透明 PNG | 用旧图标临时占位 | **已提供**：`hand_slap.png` / `hand_chop.png` |
| 送盘方式（自动 vs 扇走） | 玩法手感 | 你决定（Q2） | 见 Q2 | 可能砍掉收尾操作 | 待确认 |
| 「扇巴掌」姿态要求 | 误触发率 | 你决定（Q3） | 见 Q3 | 挥手聊天就翻鸭 | 待确认 |

---

## 9. 待确认清单

- **Q1**：扇巴掌要不要**方向无关**（左右都能翻）？我按「无关」实现，若要求「必须从左往右」请说。
- **Q2**：~~三刀切完后，整盘是扇一下送走还是自动送走？~~ **已定：自动松盘**，第三刀后 0.35s 自动送出并切到下一只，代码已落地。
- **Q3**：扇巴掌是否要求**张开手掌**（≥4 指伸直）？要求会显著降低误触发，但玩家得先摆好手型。
- **Q4**：原来的 1/2/3 手指手势，是**彻底删掉**还是**保留为备用输入**（键盘/兜底）？我建议保留。
- **Q5**：~~两张卡片的手绘图，是你出还是我用现有图标占位？~~ **已定**：你用摊掌 + 刀掌两张图，已落在 `assets/ui/gestures/hand_slap.png` 与 `hand_chop.png`，按手掌本体归一化到 216/256 高度对齐。


---

## 10. 摄像头预览：从"假骨架"到实时骨架（已落地 2026-12-03）

### 10.1 事实核对（改前必须知道）

| 位置 | 现在的行为 | 结论 |
|---|---|---|
| `hand_preview.gd:82` | `_process()` 每帧把 `_flat_gesture(gesture_number)` 送进 `normalized_positions()` | 画的是**程序生成的固定姿势** |
| `hand_preview.gd:56-73` | `_flat_gesture()` 从 `REST_POSE` 出发，按手指数把手指折进掌心 | 只有 6 种姿势：0–5 指 |
| `hand_preview.gd:127` | `active := landmarks.size() == 21` | 21 点关键点**只被用来判断"有没有手"**，几何数据从未用来画图 |
| `shift_game.gd:154-156` | 每帧 `set_gesture()` + `set_landmarks()` | 数据送到了，但预览没用 |
| `normalized_positions():93-112` | 掌心宽度定标 43px、半径上限 63px | **尺寸固定机制已经存在**，可以整体保留 |

所以「圆圈里大小固定」这件事已经成立，「不过固定那几个手势」则要换实现——不是调参，是把 `_flat_gesture()` 换成 `landmarks`。

### 10.2 改法：实时骨架 + 固定尺寸 + 慢漂移锚点

三个约束同时成立：

1. **尺寸固定**：用**实时掌心宽度**做缩放分母（`index_knuckle[5]` 到 `pinky_knuckle[17]` 的距离），远近不影响绘制大小；
2. **姿势真实**：直接把 21 点喂进去，扇巴掌时手腕倾斜、切菜时掌缘绷直都会显示出来；
3. **不飞出圆**：锚点（画面中心）跟随掌心的速度做**慢漂移**（时间常数 ≈0.5s），快动作（0.3s）会明显偏离中心，慢速移手 1 秒内被拉回中心；偏移再夹到圈内半径的 0.62 倍。

```gdscript
# hand_preview.gd —— 替换 _process() 的 target 计算
var _anchor := Vector2(0.5, 0.5)          # 归一化画面坐标的漂移中心
const ANCHOR_DRIFT := 2.2                 # 越大越快回到中心

func _live_target(delta: float) -> Array[Vector2]:
	if landmarks.size() != 21:
		return []
	var palm_center := Vector2.ZERO
	for i in [0, 5, 9, 13, 17]:
		palm_center += landmarks[i]
	palm_center /= 5.0
	# 慢漂移：快动作留在画面里当位移，慢速移动被慢慢拉回中心
	_anchor = _anchor.lerp(palm_center, 1.0 - exp(-ANCHOR_DRIFT * minf(delta, 0.1)))
	var palm := (landmarks[5] - landmarks[17]).length()
	var scale_factor := 43.0 / maxf(palm, 0.001)   # 掌心恒为 43px
	var points: Array[Vector2] = []
	for item in landmarks:
		var offset: Vector2 = (item - _anchor) * scale_factor
		points.append(size * 0.5 + Vector2(0, -6) + offset.limit_length(size.x * 0.31))
	return points
```

- 无手时自动落回 `_flat_gesture(5)` 的灰骨架（现有行为保留，玩家不会看到空圈）。
- 平滑沿用现有 `exp(-12*delta)` 的插值权重，只是目标从固定姿势换成实时点。

### 10.3 识别成功的即时反馈

现在的圈只在"取景异常"时变琥珀色呼吸。动作手势玩家最怕「我扇了，它认没认」。建议：**识别到 slap / chop 时圆环闪一次金色 + 内侧一圈短促扩散**（0.25s），复用 `_draw()` 里已有的 `draw_arc`，不引入新资源。

### 10.4 改动清单

| 文件 | 改动 | 风险 |
|---|---|---|
| `hand_preview.gd` | 新增 `_live_target()`、`_anchor`、`_stroke_flash`；`_process` 目标改为实时点；`_draw` 加闪环 | 低（纯表现层） |
| `hand_stroke.gd`（新） | 掌迹 → slap / chop | 低（纯计算，可单测） |
| `gesture_receiver.gd` | 新增 `stroke_triggered` 信号；`_process` 里把掌心喂给 `hand_stroke` | 中（要和已有 `gate` 并存） |
| `roast_round.gd` | `slap_target()`；`strike(8)` 走 slap | 低（纯新增分支） |
| `roast_visual.gd` | 目标鸭金圈 + 两卡布局 + 提示行 | 中（卡片数变化波及测试） |
| `shift_game.gd` | `stroke_triggered` 接线 | 低 |

### 10.5 验证方式

- `hand_stroke`：喂合成轨迹（横挥 / 下切 / 慢漂 / 斜甩 / 连挥），断言各触发 1 次、慢漂 0 次；
- 预览：把 21 点摆成"竖掌"与"横掌"两组，断言 `_live_target()` 的掌心相对画面中心偏移 < 1px（尺寸固定），且指端坐标随姿势变化 > 8px（姿势真实）；
- 真机：录一段自己扇 + 切的视频喂 `shift_camera.py`，看圈里骨架是否跟着动。

---

### 10.3 落地结果与两个手性 bug（第一个结论是错的，已纠正）

实时骨架已按 10.2 实现（`hand_preview.live`，仅烤鸭台为 true）。但落地后圆圈仍然不动，原因全在手性标签上，而且我先后判断反了两次：

| 版本 | 判断 | 实际后果 |
|---|---|---|
| 原始 | `select_left_hand()` 只接受 `"Left"` | 只有玩家的**左手**能通过，烤鸭台按右手过滤 → 永远没有手 |
| 我第一次修 | 认为镜像会让标签反转，做了 `Left→Right` 映射 | 玩家举右手送出去变成 `"Left"` → 被丢掉，状态行一直 "No hand seen" |
| 现在 | 标签**原样转发** | 正确 |

根因：MediaPipe 的 handedness 官方约定就是「按镜像自拍画面判定」。worker 在推理前已经 `cv2.flip(frame, 1)`，所以标签**本来就是玩家自己的手性**，任何映射都是错的。旁听 UDP 4243 实测：有手的帧 `side` 一律 `"Right"`。

另外两点：
- `SideLatch` 去抖（连续 3 帧才换标签），移动时偶发翻帧不再让骨架闪断。
- 空闲态不再画假骨架，改为画玩家的右手手绘图 + 慢转虚线，避免"看起来已经在跟踪"。
- `min_tracking_confidence` 从 0.65 降到 0.50：快扇时跟踪器会在半途丢手，玩家感受就是"手一动就不动了"。

教训：这类"画面不动"先确认数据链路（有没有 21 点、`side` 是什么），再怀疑绘制；也别凭直觉给第三方库的语义做反向映射，先旁听原始数据。

---

银橙AI出品，官网 https://yinchengai.cn/，反馈邮箱：yincheng@yinchengai.cn，微信公众号：银橙AI。
