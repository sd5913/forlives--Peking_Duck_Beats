# Feedback and changes / 反馈与调整

## Review and response / 评阅建议与调整

The [15 November review](https://github.com/sd5913/forlives--Peking_Duck_Beats/issues/8) asked us to follow one ticket across the whole kitchen. We [connected the stations](https://github.com/sd5913/forlives--Peking_Duck_Beats/pull/10) so the order and its timer travel with the player. The [flow tests](../../game/tests/test_shift_flow.gd) check what happens when a player pauses, an order expires or someone tries to serve the same ticket twice.

[11 月 15 日的评阅意见](https://github.com/sd5913/forlives--Peking_Duck_Beats/issues/8)建议我们先把一单从头做到尾。我们把[各个工作区接起来](https://github.com/sd5913/forlives--Peking_Duck_Beats/pull/10)，换站时沿用同一张小票，顾客的倒计时也接着走。暂停、订单超时和重复交付这几种情况，都写进了[流程测试](../../game/tests/test_shift_flow.gd)。

Our tutor suggested using fewer gestures and making them feel more like cooking. We kept the numbers 1, 2 and 3 for hawthorn, scallion and cucumber. For the rest, players turn the duck, chop, pinch, spread and roll. See the [current controls](../../README.md#how-to-play--操作与玩法).

老师建议把手势精简一些，让动作更像做饭。我们只给山楂、葱丝和黄瓜保留了 1、2、3，其他动作就照着翻鸭、切片、捏取、抹酱和卷饼来做。具体操作见[玩法表](../../README.md#how-to-play--操作与玩法)。

## From feedback to changes / 试玩后改了什么

| Feedback / 试玩反馈 | What changed / 做了什么 | Where to verify / 去哪里看 |
| --- | --- | --- |
| A gesture could trigger an action from another station. / 换站后，手势可能触发别处的操作。 | Changing context clears the old input. The player releases the pose before making the next gesture. / 换站时清掉旧输入，松开手势后再接收新动作。 | [Station rules / 工作区规则](../technical/SHIFT-FLOW.md#rules-and-state--规则与状态) · [Input test / 输入测试](../../game/tests/test_shift_udp.gd) |
| Players had trouble timing sauce with the music. / 抹酱难触发，动作也不好跟上音乐。 | Spread the sauce in a straight line for one beat at 100 BPM (0.6 seconds). / 跟着音乐沿直线抹满一拍（0.6 秒），酱就加上了。 | [Timing change / 节拍调整](https://github.com/sd5913/forlives--Peking_Duck_Beats/pull/44) · [Hold test / 长条测试](../../game/tests/test_sauce_hold.gd) |
| Players wanted clearer feedback when using both hands. / 双手操作时反馈不够清楚。 | The preview shows both hands. To roll the wrap, keep both palms in place and curl your fingers. / 预览里显示双手，卷饼时保持双掌原位，再把手指弯下来。 | [Roll change / 卷饼改动](https://github.com/sd5913/forlives--Peking_Duck_Beats/pull/42) · [Mirrored input check / 镜像检查](https://github.com/sd5913/forlives--Peking_Duck_Beats/pull/43) · [Timing test / 动作时序测试](../../game/tests/test_cooking_motion_timing.gd) |

## What we recorded / 记录说明

On 25 November and 6 December, we wrote down what JIN Minyi recalled about playtesting and tutor feedback. We don’t have a date and build number for every session. The [playtest record](PLAYTEST-RECORD.md) describes who took part. The [6 December review](FINAL-REVIEW-2026-12-06.md) covers the timing fixes, interface changes and automated checks. We used Codex to help check the code and organise these notes.

我们在 11 月 25 日和 12 月 6 日根据 JIN Minyi 的回忆，整理了试玩情况和老师的建议。这两个日期是记录时间。部分场次的试玩日期和版本还有待确认。参与情况见[试玩记录](PLAYTEST-RECORD.md)，节拍和界面的改动以及自动检查结果见 [12 月 6 日的核对记录](FINAL-REVIEW-2026-12-06.md)。我们用 Codex 辅助检查代码、整理记录。

ZHANGYan-Sybil simplified the sauce motion, added a two-hand preview and gave players more time to make the gestures. We later adjusted the roll so players could keep their palms still and curl their fingers. The [gesture guide](../technical/COOKING-MOTION-INTEGRATION.md) shows how the game recognises each motion.

ZHANGYan-Sybil 把抹酱简化成直线滑动，加上了双手预览，也放宽了动作的判定时间。后来我们又调整了卷饼的手势，双掌保持原位，弯下手指就可以卷饼。各个动作怎么判定，见[手势说明](../technical/COOKING-MOTION-INTEGRATION.md)。

<details>
<summary>November planning notes and submission receipt / 11 月的讨论提纲与提交记录</summary>

The questions and open decisions below reflect the November prototype. The numbers 2 and 4 refer to that version’s ingredient controls. The current game uses 1–3 for sides.

下面的讨论保留了 11 月原型当时的用法和待定事项。2 和 4 是旧版的食材编号，现在选配菜用 1、2、3。

## Teammate trial / 同学试玩

A classmate found that gestures could trigger effects belonging to different screens. We revised the gesture interaction, isolated it between screens, and changed poses to make them more distinguishable. That is the reported feedback-to-design change; the exact previous and revised pose set should be linked from the original meeting record before claiming a specific mapping was validated.

同学试玩时发现手势会唤起不同界面的效果。我们随后修改手势交互、做界面之间的隔离，并使用更有辨识度的手势。这是已转述的反馈与调整；具体旧版／新版姿势应补上原会议记录，不能据此声称某套编号已经通过真人验证。

| Evidence stage / 环节 | What is supported / 已有依据 | Still missing / 尚缺 |
| --- | --- | --- |
| Observation / 问题 | Classmate reported cross-screen gesture effects / 同学发现跨界面手势触发 | Original date, tested version and record link / 日期、版本及记录链接 |
| Decision / 调整 | Revise interaction, isolate screens, improve pose distinguishability / 修改交互、隔离工作区、增强区分 | The handoff notes disagreed on gestures 2 and 4. / 当时的交接记录对手势 2 和 4 的定义有分歧。 |
| November code / 11 月的实现 | `shift_game.gd` invalidates input after navigation/selection/pause; `shift_session.gd` maps actions by active station and stage; `gesture_gate.gd` requires neutral release / 切站切单暂停重置输入，按当前站和阶段处理，需释放再触发 | Actual live-camera re-trial of the current integrated build / 当前整合版的真人相机复测 |
| Automated evidence / 自动验证 | Flow and UDP suites cover held-pose suppression and neutral release after context change / 流程与 UDP 检查覆盖持续手势和切换后的释放 | These are simulated inputs, not measured camera recognition or player comfort / 模拟输入不能证明识别率或舒适度 |

## November tutor notes / 11 月的评阅笔记

JIN Minyi shared the tutor’s comments and planned responses. The [README’s gesture design section](../../README.md#designing-the-gestures--手势设计) explains the current choices. The review date and exact build/version shown still need confirmation. The proposed improvements are plans, not evidence that they have been implemented; this record does not imply approval of the latest scope or final submission.

JIN Minyi 补充了老师的意见和当时计划的改进。[README 的手势设计](../../README.md#designing-the-gestures--手势设计)说明了现在的做法。审阅日期及当时展示的具体版本仍待确认。改进内容属于计划，并不代表已经实现；本记录也不表示老师已认可当前全部范围或最终提交。

## Question for the 26 November review / 11 月 26 日拟提问

Our design question is whether players can predict what a gesture will do after switching stations. Please try switching from roasting to preparation while keeping the same pose: does the active-station cue and release requirement make the next action understandable, or does it feel unresponsive? Observe unintended actions, hesitation and any need for explanation. Record counts/times only if measured.

拟请 tutor 检查：玩家换工作区后，能否预判同一手势接下来会做什么？可以保持手势从烤炉切到料理台，观察当前工作区提示与释放后再触发是否清楚，还是会觉得操作失灵。记录误触发、犹豫和需要解释之处；只有实测才写次数与耗时。

This is our proposed professional review angle, not a remembered tutor comment. Scope questions (one-order demo versus five-order shift, return destination, recipe-error policy and gesture 2/4) also need a single planning decision.

以上是我们这次拟讨论的设计问题，不是补写老师以前说过的话。一单演示／五单营业、返回位置、配方失误和手势 2/4 仍需总策划统一。

## Submission status / 提交状态

The later Canvas submission-details screenshot confirms that JIN Minyi submitted the correct group repository URL on 25 November at 07:57 (the time displayed by Canvas). The URL is https://github.com/sd5913/forlives--magic_kitchen. This supersedes the earlier same-day report that submission was pending. The displayed score is “-/40”, so no grade or final assessment result is established.

随后提供的 Canvas 提交详情截图确认：JIN Minyi 于 11 月 25 日 07:57（Canvas 显示时间）提交了正确的小组仓库 URL：https://github.com/sd5913/forlives--magic_kitchen。此前同日“待提交”的状态已被新回执更新。页面评分为“-/40”，尚不能据此认定已评分或通过最终审查。

</details>
