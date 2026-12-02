# Roasting and slicing rhythm / 烤鸭与片鸭音游

The shared game uses Enmin Wu's [three-duck roasting handoff](https://github.com/sd5913/forlives--magic_kitchen/blob/feature/roasting-station-art/roasting_playtest_readme.md). The duck textures, carving atlas, radial plates, painted cleaver and approach rings come from that handoff. Navigation, camera, ticket-list and pause controls stay in their shared positions.

共享游戏使用恩敏交付的三鸭烤制与片鸭音游，保留烤鸭颜色变化、切面图集、扇形装盘、菜刀和接近圆环。公共导航、摄像头、订单列表及暂停的位置不变。

## Batch and orders / 三鸭批次与订单

A batch contains three ducks with separate turn, take-out and burning deadlines. All three must leave the oven before slicing begins. Each duck needs three separate cuts; sending all three full plates opens Cooking Station.

每批处理三只鸭，各自保存翻面、出炉提示和烤焦时限。三只全部出炉后进入片鸭，每只切三刀、装一盘，送满三盘才进入料理台。

The plates become kitchen stock. One plate is reserved for the accepted order; the remaining two are available to later accepted orders through **Use prepared plate** at Roasting Station. This connects the batch to the existing sequential guests without creating sample tickets or discarding two plates. Each order receives its plate's roasting score and quality. The five-order shift needs two batches; restart clears any remaining stock. An expired order loses its reserved plate, while unreserved stock remains available.

三盘肉作为厨房备料：当前已接订单领用一盘，另两盘供后续已接订单在烤炉台点击 **Use prepared plate** 领取。顾客仍按现有顺序到店，不额外生成示例订单，也不把其余两盘丢弃。每单使用对应肉盘的火候和烤制分。五单营业需烤两批，重新开始会清空剩余备料；订单超时清除该单已经领取的肉盘，尚未领取的备料保留。

## Controls / 操作

1. Accept the guest's order, then choose **Start roast**.
2. Use **1 / 2 / 3** for the matching duck: first cue turns it, second cue takes it out.
3. Once all three are out, use **1** when the rings meet. Three successful cuts fill one plate.
4. Use **2** to send the plate. Repeat for the remaining ducks; all three plates are required.
5. At Cooking Station, catch the order's ingredients, roll and serve. Later guests can use an existing prepared plate before starting their own cooking round.

数字手势、键盘和鼠标动作卡共用操作。片鸭阶段第三张卡只显示进度；旧按键 3 与旧的一秒切片计时不能绕过音游。未满盘不能送出，送盘过程中不能重复增加肉盘。

## Timing and scores / 判定与计分

The source windows remain: Perfect within 90 ms, Good within 180 ms, and other valid hits within 280 ms. Hits earn 100/70/40 raw points; misses subtract 20 and burning subtracts 100, with a floor of zero. Retry cues stay on the beat and do not move the original burning deadline. A duck burns after a further 3.6 seconds beyond its grace window.

保留原交付的判定窗口：90 毫秒内 Perfect，180 毫秒内 Good，其余 280 毫秒内命中计偏早或偏晚。有效命中分别加 100／70／40 原始分，失误减 20，烤焦减 100，最低为零。补拍仍落在节拍上，不重置原烤焦时限；宽限后再拖延 3.6 秒会烤焦。

For the existing three-station result, each plate's five hits (turn, take-out, three cuts) are converted to 0–100. A burnt plate scores zero. Cooking has its own score; the result keeps the existing three-station average. The music clock uses the team's current shared kitchen track for both rhythm stations.

每盘的翻面、出炉与三刀共五次判定，换算为结算所需的 0–100 分；烤焦盘记零分。料理独立计分，结算仍取三站平均值。两站沿用组员最新接入的公共节奏音乐。

Pause, ticket overlays and leaving the active work area freeze the music and chart. Muting keeps timing active. Gesture stability/release is 120 ms in both rhythm areas. Automated keyboard/mouse checks do not establish live-camera or human-playtest results.

暂停、查看小票及离开当前工作区会冻结谱面与音乐；静音继续计时。两处音游的手势稳定／释放窗口仍为 120 毫秒。自动键鼠检查不能代替真人摄像头和同学试玩。

## 2 December integration check / 12 月 2 日整合核对

Compared the Figma serving frames with the contributor's standalone scene. The standalone layout was correct; the host had fitted its 1440 × 900 canvas as 1536 × 1024 and overlaid an oversized text receipt. The host now uses the native canvas and the original illustrated ticket, with live order rows kept inside the paper. A status refresh also no longer discards an unconfirmed station guide.

已对照 Figma 结算画板和组员独立场景：原场景布局正常，主程序误按 1536 × 1024 适配其 1440 × 900 画布，并覆盖了过大的文字小票。现已修正适配方式，在原插画小票内显示实际订单；状态刷新也不再移除尚未确认的工作区引导。

Validation on macOS / Godot 4.7.2: 21 automated game suites and six Python input tests passed. A separate rendered run used the real audio clock with automatic inputs to complete all three ducks, nine cuts, cooking and serving; roasting and cooking each scored 100. This is an automated run, not a human or camera trial.

macOS／Godot 4.7.2 验证：21 组游戏自动检查、6 项 Python 输入检查通过。另以真实音乐时钟和自动输入跑完三鸭、九刀、料理及交付，烤制和料理均为 100 分。该记录属于自动运行，不是同学试玩或摄像头识别结果。

| Three-duck batch / 三鸭批次 | Serving / 结算 |
| --- | --- |
| ![Three ducks](../images/roast_three_ducks.png) | ![Restored serving layout](../images/serve_layout_restored.png) |
