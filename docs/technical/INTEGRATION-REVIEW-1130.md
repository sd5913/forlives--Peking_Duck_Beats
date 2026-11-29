# Shared demo integration review / 共享 Demo 整合复查

## Integrated work / 已接入

I updated the shared demo from the latest main branch, keeping the approved counter, the integrated preparation view and the new roasting artwork. I connected the supplied serving scene to the existing shift result rather than its standalone sample values. The original module scenes remain available for their authors to edit.

我在最新主线基础上保留定稿点单台、整合料理台与新烤炉美术，把组员结算场景接入已有营业结果，替代独立演示的固定分数。原模块场景继续供各自维护。

| Check / 检查 | Behavior / 行为 |
| --- | --- |
| Real ticket / 真实小票 | Served order ID, recipe and quantities / 本次订单编号、配方与数量 |
| Scores / 评分 | Shared three-stage scores and recorded total; no second calculation / 共享三项分数及已记录总分，不重复计算 |
| Feedback / 反馈 | Observe first; recorded reaction selects customer, comment and coins / 先观察，再按结果切换表情、评价与铜钱 |
| Pause / 暂停 | Button and Esc freeze the same reveal clock / 按键与 Esc 冻结同一展示时钟 |
| Return / 返回 | Keeps results and remaining orders; returns to the counter / 保留成绩与剩余订单，返回点单台 |
| Standalone isolation / 演示隔离 | No sample 96 points, independent timers, expression shortcuts or scene reload in the shared shift / 共享营业不运行固定 96 分、独立计时器、表情快捷键或场景重载 |

## Team feedback / 组员反馈

The [original cooking-branch contribution](https://github.com/sd5913/forlives--magic_kitchen/commit/4dd26dc9cff66f1ff572298452b561bdb9da13fe) includes a [29 November recommendation document](../playtest/Magic_Kitchen_Playtest_Recommendations_EN.pdf). I preserved that PDF without copying the branch's deployment caches or replacing the newer main-branch scenes. It reports that scoring was not reached and the camera appeared unreliable. The serving integration addresses the missing connection; it does not establish that live recognition is fixed.

料理分支新增的[11 月 29 日建议原件](../playtest/Magic_Kitchen_Playtest_Recommendations_EN.pdf)已保留。没有把该分支部署缓存或较旧场景覆盖到主线。文档反馈试玩未到达评分、相机表现不稳定；本轮补上结算衔接，但不因此声称真人识别问题已解决。

## Remaining handoff / 待对接

- Confirm five-order shared play versus the single-order checklist, and counter versus preparation return. Current rules remain unchanged.
- Retest one full order with mouse, then camera, recording the first failed action and the actual device.
- Confirm title-screen behavior, customer arrivals and difficulty before implementing the proposed expansion.
- Supply approved, licensed music and reaction sounds; provide additional customer art and Chinese comment assets if required.

- 统一五单营业与单单验收、返回点单或料理的口径；当前规则保留。
- 先鼠标完整一单，再相机重复，记录首个卡点与真实设备。
- 定稿标题页、顾客入场与难度后再实施建议中的扩展。
- 对接已确认且可用的音乐／反馈音效，以及所需新增顾客和中文评价素材。

These are integration checks and a source-backed handoff, not new player or tutor feedback.

这里记录程序整合检查和原文对接，不作为新增真人试玩或教师评价。

## Verification / 本轮验证

All twelve Godot suites passed on macOS with Godot 4.7.2. The new serving test executes acceptance, roasting, slicing, preparation, rolling, actual serving, score reveal, pause/resume and return. It also checks duplicate rejection, frozen kitchen time and all three reaction asset mappings. Four result-state screenshots were saved and inspected. The roasting regression is now included in the common test runner.

macOS、Godot 4.7.2 十二组检查全部通过。新增结算检查执行接单、烤制、片鸭、配料、卷制、真实交付、逐项展示、暂停／继续和返回，同时核对重复交付拦截、厨房计时冻结与三档素材映射。四张结果状态截图已保存自查；烤炉回归已纳入统一检查入口。

![Integrated serving result](../images/shift_rating.png)
