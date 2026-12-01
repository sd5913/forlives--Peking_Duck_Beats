# Guest integration / 顾客整合

## Profile presets / 人物预设

I use `game/data/guest_library.json` to bind each guest's stable ID, display name, dialogue, recipe, enabled flag, appearance condition and five texture states. These are presentation and order presets; scores come from the player's actual actions. The fourth guest uses the existing all-fillings recipe. Provisional labels are kept where final names are missing.

我通过 `game/data/guest_library.json` 绑定人物编号、称呼、对话、配方、启用条件与五态素材。这些是人物和订单预设，分数依然由玩家操作产生。第四位使用已有全配方，未定名的角色保留通用称呼。

| Guest | Order / 点单 | Result / 结果 |
| --- | --- | --- |
| `guest_001` | Existing girl / 原女孩 | Existing observe, happy, normal, angry / 原四态 |
| `guest_002` | Supplied customer2 / 新青年 | Same customer2 four result states / 同人四态 |
| `guest_003` | Supplied customer3 / 新长者 | Same customer3 four result states / 同人四态 |
| `guest_004` | Supplied customer4 / 新红衣顾客 | Same customer4 four result states / 同人四态 |

The original files named `*_oder.png` are mapped to the `order` state; their filenames and bytes remain unchanged. Atlas regions omit transparent padding at runtime and keep people aligned to the counter; they do not redraw or retouch the source art.

原 `*_oder.png` 文件映射为 `order` 状态，不改原文件名或内容。运行时以图集边界避开透明留白，并把人物底部对齐柜台，没有重画或修图。

## Lifecycle / 流程

A ticket stores a copy of its guest profile. Ordering reads that profile; the served result stores the same ticket, and observation plus high/middle/low reactions load the same person's textures. Recipe, actual food and score do not change when expressions change.

订单保存人物资料副本，点单读取该资料，结果保存同一订单，观察及高中低分反馈均加载同一个人的素材。换表情不改配方、实际成品或分数。

The latest main branch defaults to sequential service. I completed the missing continuation: returning after serving, or continuing after expiry, introduces the next guest. Four profiles become eligible in order; the fifth order repeats the existing roster. Five served/expired tickets finish the shift. Explicit timed mode remains available and is tested separately.

最新主线默认顺序接待；我补齐交付返回及超时后的下一位入场。四套人物按顺序开放，第五单复用已有顾客，交付或过期累计五单结束。显式开启的定时模式保留，另行验证。

## Scope and verification / 范围与验证

- The fifteen supplied PNGs match the latest main assets exactly.
- The regression completes five actual orders, checks all five states per guest, verifies identity through rating and tests expiry continuation and summary.
- Rendered ordering/results confirm the new portraits fit the existing controls. Camera hardware and a new human trial are not claimed.
- The current build follows MiaJiao5's English-only cover and header update; the language switch has been removed.

- 收到的十五张 PNG 与主线原件完全一致。
- 回归实际完成五单，检查五态映射、点单到结算同人、超时接续及汇总。
- 点单／结算实际渲染检查人物与控件关系，不作为真人摄像头或新增同学试玩。
- 当前版本跟随 MiaJiao5 的英文封面与页头更新，已移除语言切换。

| Ordering / 点单 | Same guest at serving / 同人结算 |
| --- | --- |
| ![New guest ordering](../images/guests/customer_2_order.png) | ![Same guest result](../images/guests/customer_2_result.png) |

## Rhythm prototype / 节奏实验

Update: the newer component handoff is now integrated into the shared cooking station. It reads the guest's actual ingredients instead of the playtest's fixed recipes. The [integration notes](RHYTHM-INTEGRATION.md) cover the current rules and checks. The paragraph below records the earlier standalone evaluation.

更新：新版组件交接已接入共享料理台，按顾客实际配料运行，不使用独立试玩的固定配方。当前规则与检查见[整合说明](RHYTHM-INTEGRATION.md)，下段保留此前独立试玩的检查记录。

The roasting branch's [non-final rhythm package](https://github.com/sd5913/forlives--magic_kitchen/blob/feature/roasting-station-art/rhythm_playtest_readme.md) remains a separate Godot project. Its `make_beat.py` synthesizes a 100 BPM groove and its cue chart uses the same clock; it does not automatically extract beats from arbitrary music. I ran the rule and input checks and the graphical automatic demonstration: 3/3 wraps, 11 catches, 13 correct skips, no mistakes. That automatic result is not a human or camera test. The headless input check reported an audio-resource cleanup error; the graphical automatic demonstration completed. The prototype was not substituted for the shared desktop demo.

烤炉分支的[非最终节奏包](https://github.com/sd5913/forlives--magic_kitchen/blob/feature/roasting-station-art/rhythm_playtest_readme.md)仍是独立 Godot 工程，`make_beat.py` 合成 100 BPM 测试音乐，谱面共用时钟，不是自动提取任意音乐节拍。我执行规则与输入检查，并运行图形自动演示：完成 3/3 卷、11 次接取、13 次正确跳过、零失误。这是自动结果，不是真人或摄像头测试；无窗口输入检查有音频回收报错，图形自动演示完成。本轮没有用它替换共享桌面 Demo。
