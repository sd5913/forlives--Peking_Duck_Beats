# Roasting and slicing rhythm / 烤鸭与片鸭音游

The shared game now reuses Enmin Wu's [completed roasting handoff](https://github.com/sd5913/forlives--magic_kitchen/blob/feature/roasting-station-art/roasting_playtest_readme.md): duck colour changes, carving atlas, radial plate states, painted cleaver, approach rings and the 100 BPM roasting music. Existing navigation, camera, ticket-list and pause controls remain in their fixed positions.

共享游戏接入恩敏[补齐的烤制交接](https://github.com/sd5913/forlives--magic_kitchen/blob/feature/roasting-station-art/roasting_playtest_readme.md)：烤鸭颜色变化、切面图集、扇形装盘、绘制菜刀、接近圆环和 100 BPM 烤制音乐。公共导航、摄像头、订单列表与暂停仍在固定位置。

## One actual ticket, one duck / 一张实际订单对应一只鸭

The standalone prototype processes three fixed ducks and plates. The shared game binds one round and one plate to each accepted guest ticket instead. It does not create extra sample orders. Switching tickets preserves each duck's own cues, cuts, heat and score; the existing two-oven capacity applies. A full plate enters the same ticket's ingredient rhythm round, then the existing serving/result flow.

独立试玩固定处理三只鸭和三盘肉；共享游戏改为每张已接顾客订单绑定一轮、一只鸭和一盘肉，不额外生成示例订单。切换订单时各自保存提示、刀数、火候与分数，仍受双炉位容量限制。满盘送入同一小票的配料音游，随后进入原交付和结算流程。

## Controls / 操作

1. Accept the customer's order and choose **Start roast** at Roasting Station.
2. Use **1** on the first aura cue to turn the selected ticket's duck. Use **1** on the next cue to remove it.
3. In slicing, use **1** when the shrinking ring meets the fixed ring. Three separate successful cuts fill the plate.
4. Use **2** to send the full plate. The game opens Cooking Station for that same order.
5. Choose **Start rhythm**, catch required ingredients and roll on cue, then deliver the wrap.

1. 接收顾客订单，到烤炉台点击 **Start roast**。
2. 第一次光圈提示时用 **1 翻面**，下一次提示时再用 **1 出炉**，均对应当前小票的鸭子。
3. 片鸭时，在收缩圆环与固定圆环重合时用 **1**，三次有效切片装满一盘。
4. 用 **2** 送出满盘，进入同一订单的料理台。
5. 点击 **Start rhythm**，按小票接配料、按提示卷饼，再交付。

Numbered hand gestures, keyboard keys and mouse cards share these actions. The third card is information rather than another slicing action. The old key-3 shortcut and one-second slicing timer cannot bypass the rhythm. Early sends, repeated cuts on one cue and unaccepted tickets are rejected.

数字手势、键盘和鼠标动作卡共用操作。第三张卡仅显示信息，不作为额外片鸭动作。旧按键 3 和一秒切片计时不能绕过音游，未满盘送出、同拍重复切片与未接单操作均被拒绝。

## Timing and state / 判定与状态

The source windows are retained: Perfect within 90 ms, Good within 180 ms, and early/late hits within 280 ms. Valid grades earn 100/70/40 points; misses add penalties. A missed aura returns on the musical grid, but the original cooking deadline remains: waiting an additional 3.6 seconds beyond its grace window burns the duck. Burnt roast scores zero. Roast timing contributes to the real roasting score; cooking timing separately contributes to preparation, and the original three-station average is retained.

保留来源判定：90 毫秒内 Perfect、180 毫秒内 Good、280 毫秒内的其他有效命中记为偏早／偏晚，分别获得 100／70／40 点，失误另计惩罚。漏拍后提示按节拍重来，但不重置原出炉时限；宽限后再拖延 3.6 秒会烤焦，烤制分为零。烤制与切片表现计入实际烤制分，配料节奏单独计入料理分，最终仍取原三站平均值。

The roasting stream loops at 38.4 seconds, matching 16 bars at 100 BPM. The shared playback clock switches to the ingredient track on handoff. Pause, ticket overlays and leaving the active work area freeze its chart, music and heat; kitchen patience continues unless explicitly paused. Muting does not stop timing. Expiry and restart clear the corresponding rounds. Gesture stability/release use 120 ms in both rhythm work areas; the actual camera still needs hardware validation.

烤制曲按 38.4 秒循环，恰为 100 BPM 的 16 小节；共用播放时钟在送盘后切换配料曲。暂停、查看小票或离开当前工作区时，该轮谱面、音乐和火候冻结；除非明确暂停，厨房耐心继续计时。静音不停止判定，过期和重开清除相应回合。两个音游工作区的手势稳定／释放均为 120 毫秒，实际相机仍需实机验证。

## Checks / 检查

The full-chain suite completes five actual guest orders through both rhythm stations and scoring. It covers acceptance, turn/remove, missed-cue recovery, overcooking, three cuts, full-plate handoff, input locks, pause/overlays/station return, two independent tickets, expiry and restart. Legacy free-roast/layout checks remain separate. A native graphical run uses real audio and automatic input across both tracks, pauses and visits tickets/another station, then reaches real serving with 100 roasting and 100 preparation points. This is not a new human or live-camera playtest.

全链路检查完成五位实际顾客的两段音游与评分，覆盖接单、翻面／出炉、漏拍恢复、烤焦、三刀切片、满盘送出、输入锁、暂停／弹窗／换站、双订单隔离、过期与重开。旧自由烤制和布局检查单独保留。原生图形检查实际播放两段音乐，以自动输入中途暂停、查看小票并换站后，到达真实交付，烤制与料理各得 100 分；这不作为新增真人或相机试玩。
