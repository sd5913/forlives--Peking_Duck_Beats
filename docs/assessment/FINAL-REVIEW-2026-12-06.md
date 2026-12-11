# Final review / 最终核对 — 6 December 2026

[Play online / 在线试玩](https://sd5913.github.io/forlives--Peking_Duck_Beats/) · [First order / 开始第一单](../../README.md#start-your-first-order--开始第一单) · [Serving score screen / 交付评分画面](../images/rating_station_scores.png)

The [group-project brief](https://github.com/sd5913/pfad/blob/2026/assignments/group-project.md#how-it-is-marked) sets the three criteria below. See the [teamwork guidance](https://github.com/sd5913/pfad/blob/2026/week08/teamwork.md) for the weekly evidence the course asks for.

下表对应课程的三项评分标准。每项都附了可以直接查看的原始材料。

## Requirements and evidence / 要求与证据

| Area | Current evidence | Limit |
| --- | --- | --- |
| Creative 25% | Beijing duck-shop rhythm loop; guest-specific recipes; themed sweep, chop, pinch, sauce and finger-curl actions; synchronized audio and visual feedback. [Station designs / 工作区设计](../design/README.md) · [Feedback and changes / 反馈与调整](FEEDBACK-AND-CHANGES.md) | Numeric 1–3 sides remain a deliberate transition; comfort and learnability need player observation |
| Code 50% | Integrated order → three ducks → three cuts per duck → three plates → cooking → serving; per-ticket recipes, scores and history; pause, expiry and recovery checks. [Shift code / 流程代码](../../game/scenes/shift/shift_game.gd) · [Full-shift tests / 全流程测试](../../game/tests/test_shift_flow.gd) · [Results / 测试结果](#validation--实际检查) | Automated and synthetic gesture tests do not measure camera recognition across devices |
| Execution 25% | Same public sd5913-owned repository and traceable four-member contributions; dated weekly progress; feedback/change record; source and AI credits; online build and setup instructions. [Weekly progress / 周进度](../WEEKLY-PROGRESS.md) · [Project board / 看板](https://github.com/orgs/sd5913/projects/23) · [Credits / 致谢](../../CREDITS.md) | Commit counts alone do not prove teamwork. Historical meetings or tutor deliveries were not invented or retrospectively certified |
| Playtesting / 试玩 | We held several playtest rounds during development, with every teammate and people outside the team taking part. / 开发中做过多轮试玩，每位组员都玩过，也有组外成员参与。 | [Playtest record / 试玩记录](PLAYTEST-RECORD.md) · [Feedback and changes / 反馈与调整](FEEDBACK-AND-CHANGES.md) |
| Delivery | [Public source](https://github.com/sd5913/forlives--Peking_Duck_Beats), [online game](https://sd5913.github.io/forlives--Peking_Duck_Beats/), [README](../../README.md), [credits](../../CREDITS.md) | Current Canvas settings and receipt were not accessed in this review |

## Corrections found in this review / 本次发现与修复

1. **Music grid:** decimal spacing put some cues and repeat cycles off the 100 BPM grid. Cue times now use integer 0.6-second beats, with an 18-second repeat. The ingredient pattern and the team's recognition windows remain unchanged.
2. **Sauce duration:** an accepted late input could finish immediately, while an early one took longer. Every accepted head now starts its own 0.6-second hold; the visible strip and sauce progress use that same clock. Tests cover early and late inputs, interruption and completion.
3. **Notice typography:** generic notice labels/buttons and all-ticket content used a system font while other panels used Bree Serif. They now explicitly use the bundled serif. Six live notice types are checked for font consistency and vertical text overflow: camera reminder, roasting guide, cooking guide, all tickets, pause, order expiry. The first-visit camera hint is hidden while the required-camera reminder is visible, avoiding overlapping text.
4. **Delivery description:** removed outdated controls and the claim of completely camera-free play. Default roasting requires a live camera feed even when keyboard actions are used. Current README describes audience, controls, requirements, privacy, feedback, sources and limitations.

Shared station positions, three ducks, three cuts per duck, three prepared plates, approved ingredient icons and existing gesture thresholds were retained. Historical progress entries remain dated history.

## Validation / 实际检查

- 38 Godot suites passed, including full shift, order isolation/history, scoring, expiry/restart, sauce duration, mirrored two-hand simulations and notice typography. Run: `python tools/run_game_checks.py --godot /path/to/Godot`.
- Native music-player check passed: playback clock, pause/resume and complete chart with automatic input, zero misses and 100 timing score. This checks audio synchronization, not human performance.
- Graphical sauce check passed: incoming long note, live shrink, mouse sustain and actual ingredient added at the tail. [Runtime capture](../images/final-review/cooking-hold.png).
- Six real notice screens rendered and checked; screenshots were inspected for typography and bounds. [Order expiry capture](../images/final-review/order-expired.png).
- Python interaction/camera contract tests: 16 passed. Browser camera tests: 6 passed. These are message/geometry contracts, not physical-camera accuracy measurements.

Source checks also validate local documentation links, UTF-8, syntax and conflict markers. Cross-platform repository CI and web publication are checked on the resulting commit before reporting the online update complete.

## Submission and remaining limits / 提交与边界

The brief specifies **6 December 2026, 23:59 Hong Kong time**. Submit the shared source repository URL through the actual Canvas assignment, retain the receipt and confirm it opens publicly. The brief does not require an additional final slide deck, report or video.

现场演示时，用准备好的设备打开正式试玩链接并允许使用相机。相机兼容性因设备和浏览器而异。组内外的多轮试玩及反馈见[试玩记录](PLAYTEST-RECORD.md)和[反馈与调整](FEEDBACK-AND-CHANGES.md)。
