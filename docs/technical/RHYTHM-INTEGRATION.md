# Rhythm cooking / 音游料理

Enmin Wu's [component update](https://github.com/sd5913/forlives--magic_kitchen/commit/ca9e70ec6d0874c978e62cb376ba89356f9c530d) supplies the wood-and-brass track, target, neutral food notes, feedback effects, single-wrap art and 100 BPM music. The shared game reuses those components and the existing cooking scene; it does not launch another project.

恩敏的[组件更新](https://github.com/sd5913/forlives--magic_kitchen/commit/ca9e70ec6d0874c978e62cb376ba89356f9c530d)提供木框轨道、判定圈、中性配料提示、反馈效果、单卷美术与 100 BPM 音乐。共享游戏复用这些组件和现有料理场景，不跳转到另一个工程。

## Flow / 流程

Accept the real customer's ticket, roast and slice the duck, then start the rhythm round at Cooking Station. Required ingredients come from that ticket, including exclusions; the prototype's three fixed orders are not used. Keys/gestures are 1 duck, 2 hawthorn, 3 scallion, 4 cucumber, 5 sauce, and Space/fist to roll. Mouse cards send the same intents. Incoming notes do not reveal whether they should be caught.

接收实际顾客订单，烤鸭并片鸭后，在料理台开始节奏回合。所需配料与忌口读取当前小票，不沿用独立试玩的三张固定订单。按键／手势为 1 鸭肉、2 山楂、3 葱、4 黄瓜、5 酱、空格／握拳卷制；鼠标卡片提交相同操作。移动中的配料不提前标注正误。

The original timing windows are retained: Perfect within 140 ms and Good within 320 ms. Needed food is collected once; unwanted or duplicate food must pass. Roll on its cue after collecting every requested ingredient. Misses start another cycle with collected food and penalties preserved, so a missed item does not deadlock the order. Off-beat/wrong actions cannot add food, undo judgments or restart for a clean score. Recipe accuracy and the 0–100 timing score determine preparation points; the existing three-station average remains.

保留原判定范围：140 毫秒内 Perfect、320 毫秒内 Good。所需配料各接一次，不需要和重复的配料放过；配齐后在卷制提示点握拳。漏接后进入下一轮，已接配料和失误保留，避免订单卡死。错拍／错手势不能加料，不能通过撤销或重新开始清空判定。料理分同时取决于配方与 0–100 节奏表现，最终仍按原三站平均分计算。

## Shared state / 共用状态

- `rhythm_round.gd`: one round per real ticket, independent of rebuilt UI nodes.
- `shared_rhythm.gd`: the team's editable cooking chrome and imported rhythm components.
- `rhythm_clock.gd`: persistent music playback clock, pause/seek/resume, mute and cues.
- `shift_session.gd`: acceptance, roast prerequisites, ingredients, scoring, expiry and restart.

每张小票独立保存回合；刷新界面不会重置音乐。换工作区或查看订单时，节拍与音乐冻结，返回时对齐恢复，厨房耐心仍继续运行。Esc 暂停全部计时。静音只改变音量，不停止谱面。过期订单清除回合，重新营业清空全部回合。运行版默认启用音游；`rhythm_cooking_enabled = false` 只保留旧自由料理的回归检查与编辑兼容，不增加游戏内切换按钮。

Station changes and ticket overlays freeze the chart and music while kitchen patience continues; returning seeks to the frozen beat. Esc pauses all timing. Muting changes volume rather than the chart clock. Expiry clears the corresponding round; restarting clears all rounds. Rhythm is enabled by default. The exported `rhythm_cooking_enabled = false` option preserves legacy preparation regression/editing compatibility, without adding an in-game mode picker.

## Verification / 验证

The integration suite completes five actual guest orders with different recipes and checks prerequisites, real scoring, pause, ticket overlays, station return, duplicate serving and restart. It also checks missed/incorrect actions and a lower result score after an off-beat input. Native graphical checking uses real music playback and automatic inputs, with a pause, ticket overlay and station excursion before completing the chart. Camera hardware and a new human playtest remain unverified.

整合检查完成五位实际顾客的不同配方，覆盖烤制前置、实际评分、暂停、订单弹窗、换站返回、重复交付与重开；同时检查漏接／错手势与错拍后料理分降低。原生图形检查实际播放音乐，以自动输入完成谱面，中途暂停、查看订单并切换工作区。真人摄像头和新增玩家试玩仍待验证。

The first visual run exposed an oversized plate caused by TextureRect's native minimum size. Ignoring that minimum before setting the layout size fixes it; the regression now asserts a 290 × 275 plate. Legacy plate nodes are hidden after each display refresh to avoid duplicate plates. Finished flight tweens are removed before pause/resume handling.

首轮渲染发现盘子受 TextureRect 原图最小尺寸影响而放大；已先忽略原图最小尺寸再设置布局尺寸，回归检查断言盘子为 290 × 275。每次显示刷新后隐藏旧盘子，避免重复叠加；完成的飞行动画从暂停／恢复列表移除。
