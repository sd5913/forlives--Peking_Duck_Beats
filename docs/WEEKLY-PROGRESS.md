# Weekly progress and tutor deliveries

## How the stations came together / 我们怎么把各站连起来的

The [November review](https://github.com/sd5913/forlives--Peking_Duck_Beats/issues/8) asked whether the player could leave the counter, prepare a wrap and serve it on the same ticket. We built the first playable order, then refined the scoring, music and gestures. You can follow the work below without signing in.

离开点单台，做好鸭卷再回来，手里还是刚才那张小票吗？这是 [11 月的评阅意见](https://github.com/sd5913/forlives--Peking_Duck_Beats/issues/8)里提到的问题。我们先让一张小票走完全程，再一步步调整评分、音乐和手势。下面的记录不用登录就能看。

| 2026 (HKT) | What changed / 这一步做了什么 | Review and changes / 相关记录 |
| --- | --- | --- |
| 15–23 Nov | The stations began sharing one ticket and one clock. / 从接单到交付，各站共用同一张小票和同一个计时器。 | [Review / 评阅 #8](https://github.com/sd5913/forlives--Peking_Duck_Beats/issues/8) → [Integration / 整合 #10](https://github.com/sd5913/forlives--Peking_Duck_Beats/pull/10) · [Pause and expiry / 暂停与超时](../game/tests/test_shift_flow.gd) |
| 25–30 Nov | We connected Sybil’s results screen to the live order. The score determines how the guest reacts and how many coins the player earns. / 接入 Sybil 设计的结算页后，顾客的反应和铜钱奖励都取决于这一单的得分。 | [Scoring / 评分设计 #14](https://github.com/sd5913/forlives--Peking_Duck_Beats/pull/14) → [Serving / 交付结算 #20](https://github.com/sd5913/forlives--Peking_Duck_Beats/pull/20) · [Score screen / 结算画面](images/rating_station_scores.png) |
| 1 Dec | Enmin’s rhythm tracks now guide roasting, slicing and adding the ingredients on the ticket. / 接入恩敏的音游后，翻鸭、切片和照单放料都要跟着节拍。 | [Cooking / 料理 #26](https://github.com/sd5913/forlives--Peking_Duck_Beats/pull/26) · [Roasting and slicing / 烤鸭与片鸭 #27](https://github.com/sd5913/forlives--Peking_Duck_Beats/pull/27) · [Five-guest test / 五单流程测试](../game/tests/test_roast_rhythm.gd) |
| 4–5 Dec | MiaJiao5’s roasting controls let players turn and slice the duck with either hand. / 最初要用右手翻鸭、切片，接入 MiaJiao5 的后续调整后，左右手都可以用。 | [Sweep and chop / 挥手与下切 #30](https://github.com/sd5913/forlives--Peking_Duck_Beats/pull/30) → [Either hand / 左右手均可 #34](https://github.com/sd5913/forlives--Peking_Duck_Beats/pull/34) |
| 6 Dec | Players keep their palms still and curl their fingers to roll. Spreading sauce takes one beat at 100 BPM. / 卷饼时双掌不动，弯下手指。抹酱要跟着音乐抹满一拍，也就是 0.6 秒。 | [Playtest feedback / 试玩反馈](assessment/FEEDBACK-AND-CHANGES.md) · [Roll / 卷饼 #42](https://github.com/sd5913/forlives--Peking_Duck_Beats/pull/42) · [Sauce / 抹酱 #44](https://github.com/sd5913/forlives--Peking_Duck_Beats/pull/44) |

[Playtest rounds / 多轮试玩](assessment/PLAYTEST-RECORD.md) · [Current controls / 现行操作](../README.md#how-to-play--操作与玩法) · [Project board (private) / 项目看板（需权限）](https://github.com/orgs/sd5913/projects/23)

---

**Original entries / 各阶段的记录**

The notes below describe each build as it was at the time. Some class weeks only include the original plan. See the [6 December review](assessment/FINAL-REVIEW-2026-12-06.md) for the checks we ran on the finished game.

以下记录保留了各阶段的操作方式，部分周次只记下了当时的计划。想看成品做过哪些检查，可以直接翻到 [12 月 6 日的核对记录](assessment/FINAL-REVIEW-2026-12-06.md)。

## 11 December 2026: playtest record update / 试玩记录补充

We held several playtest rounds during development. Everyone on the team played, and people outside the team also took part. See the [playtest record](assessment/PLAYTEST-RECORD.md) and [feedback notes](assessment/FEEDBACK-AND-CHANGES.md).

小组补充确认，开发过程中做过多轮试玩，每位组员都玩过，也有组外成员参与。见[试玩记录](assessment/PLAYTEST-RECORD.md)和[反馈与调整](assessment/FEEDBACK-AND-CHANGES.md)。

## 6 December 2026: final integration and assessment review

Goal: preserve the approved three-duck batch and shared layouts while completing the cooking gesture contract and reviewing delivery against the course brief. The team's latest feedback asked for cooking-related gestures, quick recognition, sauce as a sustained note, and two stationary palms with fingers curling down. Number gestures remain only for the three side ingredients. Sybil's sauce and two-hand refinements were retained; PRs 42–43 document the finger-curl integration and corrected mirrored simulation.

目标：保留三鸭、每只三刀和三盘及既定布局，完成料理手势衔接并核对交付。依照最新反馈保留三种配菜数字手势，其余对应做饭动作；抹酱为持续长条，卷饼为双掌不移动、手指弯下。沿用 Sybil 的抹酱和双手改进，PR 42–43 记录弯指与镜像模拟修正。

The final audit found cues drifting off the fixed 100 BPM grid, inconsistent sauce duration after early/late accepted input, and system-font use in notices. Cues now use integer beats; every accepted sauce input needs 0.6 seconds; six notice types use the bundled serif. Camera-required and first-visit hints no longer overlap. Integration checks cover the five-guest flow, state/history, actual music playback and simulated input. See the [dated evidence and limits](assessment/FINAL-REVIEW-2026-12-06.md).

最终检查修复了节拍偏移、提前／延后抹酱持续时长不一致及弹窗字体混用，也避免两个相机提示重叠。检查覆盖五位顾客、状态记录、真实音乐播放和模拟输入。JIN Minyi 确认已有组员在自己的电脑完成订单；设备、版本及输入方式未提供，故没有补写真人识别率或反馈。下一步是按演示设备复核相机，并核对 Canvas 仓库链接与提交回执；此记录不是新增或补造历史课堂交付。

## 4 December 2026: roasting motion controls

Integrated Miami's complete roasting update from `Backup-roasting-area-change-gesture`. A right-hand sweep from right to left turns the duck whose cue is closing; a downward chop cuts on the beat. The three-duck batch and three cuts per duck remain, and each full plate now leaves automatically. The roasting handoff starts the cooking round after its first-use guide. Numeric keyboard controls remain available.

从 Miami 的备份分支整合完整烤鸭更新：右手从右向左挥动，翻转提示圈对应的鸭子；向下切的动作按节拍切鸭。保留三只鸭、每只三刀，满盘自动送出，随后衔接料理回合及首次操作说明，键盘操作仍可使用。

Review found that pausing, opening a popup or changing stations cleared the numeric input but retained a partial motion. The integration now clears both channels at those boundaries, with a regression proving that a short movement after returning cannot finish the earlier stroke. Existing gesture thresholds, artwork and timing windows are unchanged.

检查发现暂停、弹窗或换站时旧的部分动作轨迹仍会保留；现已同步清空，并补充返回后不能接着旧动作触发的回归检查。沿用组员的手势阈值、画面与节奏判定窗口。

Verification covers the game suites, the Python input/camera-side tests, and native rendering of the three ducks and full plates. This verifies program rules and layout, not a new human camera trial. The team's supplied video remains the reference for the intended motion flow; live-camera accuracy on each teammate's machine still needs their own playtest.

已检查游戏流程、Python 输入及左右手识别约定，并实际渲染三鸭和满盘状态。程序与画面检查不作为新增真人相机试玩；动作流程按组员视频核对，各机器的真实识别效果仍需组员试做。

## 1 December 2026: roasting and slicing rhythm integration

Pulled all three completed roasting handoff parts from Enmin Wu's branch. The shared shift now binds turn/remove cues, three timed cuts and a full plate to the actual selected ticket, then continues into ingredient rhythm and the original serving flow. Imported carving states, radial plate states, cleaver art and roasting music; shared navigation and header positions stay fixed.

拉取恩敏分支补齐的三份烤制交接。共享营业将翻面／出炉提示、三次节奏切片和满盘绑定实际选中小票，随后继续配料音游与原交付流程。接入切面、扇形装盘、菜刀和烤制音乐，公共导航与页头坐标保持一致。

The new full-chain suite covers five guest orders, timing grades and penalties, overcooking without deadline reset, no old slicing-timer bypass, input locks, pause/ticket/station return, two independent orders, expiry and restart. A native music run also goes through both rhythm tracks and reaches actual serving, with automatic input earning 100 roasting and 100 preparation points after pause and navigation. These checks do not establish live-camera accuracy or a new human trial. Retaining the animated roast view exposed a stale first-camera hint; that hint is now explicitly removed when the camera action is used. See [controls and verification](technical/ROAST-RHYTHM-INTEGRATION.md).

新增全链路检查覆盖五位顾客、判定与惩罚、不重置烤焦时限、禁止旧切片计时绕过、输入锁、暂停／小票／换站返回、双订单隔离、过期与重开。原生音乐运行也完成两段音游后进入实际交付，在中途暂停和换站后，自动输入获得烤制 100、料理 100；不作为真人相机准确率或新增玩家试玩。保持烤制动画节点后发现首次摄像头提示未撤下，已在使用摄像头动作时明确移除，详见[操作与验证](technical/ROAST-RHYTHM-INTEGRATION.md)。

## 1 December 2026: rhythm cooking integration

Integrated Enmin Wu's latest rhythm components into the shared desktop game. Each round uses its actual guest's recipe, keeps the existing roasting prerequisites and feeds timing judgments into the preparation score. Camera input remains confined to gesture work areas. The fixed English header, guest identity and serving flow are retained.

将恩敏最新音游组件接入共享桌面游戏。每轮读取实际顾客配方，保留烤制前置，节拍判定计入料理评分；摄像头输入仍只用于手势工作区，沿用固定英文页头、顾客身份和交付流程。

The first graphical run exposed an oversized native plate texture and a legacy plate reappearing after refresh. Both were fixed and a plate-size regression added. Finished flight animations are removed before resume handling. Nineteen game suites cover the integrated five-order flow and legacy regressions; a separate native music run completes a chart with automatic inputs, pausing and visiting tickets/another station before resuming. The original standalone package remains available on the contributor's branch. See [implementation and verification](technical/RHYTHM-INTEGRATION.md).

首轮图形检查发现原图最小尺寸导致盘子放大，以及刷新后旧盘子重新出现；均已修复并补上尺寸检查。完成的飞行动画不再重复恢复。十九组游戏检查覆盖整合后五单流程及旧功能回归；另在实际音乐播放中，以自动输入完成一张谱面，中途暂停、查看订单并换站返回。组员原独立包仍留在来源分支，详见[实现与验证](technical/RHYTHM-INTEGRATION.md)。

Next team check: play the new cooking round manually, confirm difficulty and feedback volume, and test live-camera timing on the presentation machine. Automated input is not a substitute for that human/camera check.

下一项组内核对：手动试玩新料理回合，确认难度与提示音量，并在展示机器上验证真实摄像头时序。自动输入不能替代该真人／相机检查。

Final Canvas deadline: **6 December 2026, 23:59 HKT**. The dates below are Thursday class weeks; the tutor confirms the exact meeting time. There is no extra Canvas upload for these weekly records.

## 29 October 2026: repository setup

- Verified: the repository is public and owned by sd5913; IceyHikari has Admin access.
- Existing product state: only the initial README was present when setup began. No runnable project or playtest evidence yet.
- Work prepared: collaboration guidance, proposed Definition of Done, scope/access backlog and this dated delivery record, using the official project brief and Week 8 teamwork guide.
- Board: use MiaJiao5's existing [#23](https://github.com/orgs/sd5913/projects/23), with its template iterations/views and existing delivery cards preserved. The repository is linked. Issues #1–#3 track scope, access and the first interaction.
- Access: IceyHikari, MiaJiao5 and deadlytomatovo have repository Admin access. ZHANGYan-Sybil has a pending repository invitation. IceyHikari can edit board #23; other teammates' actual board access and organization base-access setting still need verification. A temporary duplicate board was consolidated into the existing board at the user's request.
- Blockers: audience, platform, scope and tutor slot are not recorded yet; pending invitation/access checks remain open.
- Next: confirm access and scope, then implement the first small interaction. No tutor feedback has been received in this setup record.

## Class week of 5 November 2026: first working interaction

Goal: someone can try one input and see the intended response. Agree the next small goal with the tutor.

- Task owners: to agree
- Usable delivery / run link: pending
- Issues, PRs and tests: pending
- User or teammate observations: not yet recorded
- Tutor feedback: not recorded here; confirm with attendees rather than assuming no review took place
- Blocker or question: to prepare
- Next goal, owners and acceptance checks: to agree after review

## 6 November 2026: proposal and interaction review

- Completed documentation work: compared the current proposal with the course brief, screened the introductions of 36 supplied example repositories and inspected selected source excerpts from eight related projects. Added [design refinement](DESIGN-REFINEMENT.md) and [interaction references](INTERACTION-REFERENCES.md); updated README and the proposed team plan.
- Kept: the fantasy pharmacy setting and the original two-hand preparation idea. The original proposal remains unchanged.
- Changed: prioritise a small two-hand grinding prototype; explain the proposed relationship between gesture, material state and order scheduling instead of presenting camera use alone as the distinguishing feature. Keep a non-camera fallback and test tracking loss and comfort.
- Evidence boundary: no example projects were run, no new game code was produced and no user/tutor trial is claimed. The shared main branch contained documentation only at the start of this update; teammates may have work elsewhere.
- Open: share existing local work, confirm the actual 5 November review, agree prototype ownership and verify the current runtime and access. Do not close implementation tasks based on this document update.
- Assistance: Codex conducted the repository reading and drafted this refinement at IceyHikari's request. Team decisions and actual observations still need confirmation.

## Class week of 12 November 2026: integrated core experience

Goal: demonstrate the main game loop, app flow or installation interaction working together.

- Owners / usable delivery / evidence: pending
- Tutor feedback and blockers: not yet recorded
- Next goal with owners: pending review

## Class week of 19 November 2026: playtest and feedback

### 16 November: PR #7 Linux CI setup correction

- Diagnosis: PR head `2a4c26e` failed during setup-python, because the Ubuntu 26.04 runner had no Python 3.9 build. The project checks had not started; the Windows and macOS jobs passed.
- Change: select Python 3.13 on the existing three-platform matrix, using the official actions/python-versions manifest to confirm an Ubuntu 26.04 x64 build. No tests were disabled and no gameplay files changed. Run outcomes remain inspectable on PR #7.

### 14 November: NEKO ordering implementation prepared for review

- Design input: user supplied GDD v1.0 for Peking duck rolls and confirmed NEKO / JIN Minyi owns ordering. The user rejected the first flat-vector visual draft and supplied a warm, faceted low-poly kitchen reference; that draft was replaced before any push.
- Implemented on `feature/order-station`: isolated order manager, data-driven ingredient requests, customer arrival and selection, guarded acceptance/capacity, waiting and expiry, English/Chinese UI, pause and restart confirmation. Added a station overlay to the existing order panel; other zones and shared project settings were left unchanged.
- Art: generated background, customer sheet, food-icon sheet and panel textures to follow the supplied reference. UI text, order state and buttons remain live Godot controls. Existing remote branches contained no matching art; Figma access was denied, so this is not a verified Figma reproduction.
- Verification on Windows / Godot 4.7.2 / Compatibility renderer: 38 manager checks and 31 rendered UI checks passed, along with six existing Python router tests. Fixed oversized texture borders and verified local art imports, alpha, small-window layout, capacity, expiry, mouse/keyboard input and open/close behaviour. Screenshots and reproduction commands are linked in the [module guide](technical/ORDER-STATION.md).
- Pending: review by the team's visual owner, real teammate trial and integration of oven/prep/delivery/scoring. No player or tutor feedback was invented. This is a usable ordering increment, not the completed cooking game.

### 15 November: bilingual alignment follow-up

- User feedback: English and Chinese appeared misaligned; use English by default for presentation and retain a Chinese toggle.
- Changed: explicit vertical centring and text rectangles, language-specific heading fonts, queue subtitle/time heights, centred ingredient captions and customer nameplates. Some short text boxes were smaller than the system font's minimum height and Godot expanded them; the layout check now catches that condition.
- Evidence: the rendered UI/layout run passes 385 assertions, including same-ticket bilingual screenshots, label bounds and button-geometry comparisons. The checks use simulated input; this is user-directed iteration, not an invented classmate trial. Final visual-owner review and fresh-machine/export checks remain pending.
- Reproduction: a fresh local clone of code commit `141e96c`, without cached imports, passed asset import, 38 state checks, 385 UI/layout assertions and the repository checker on this Windows machine. A second physical machine and exported build have not been tested.

### 16 November: macOS order station improvement

- A clean export of [PR #7](https://github.com/sd5913/forlives--magic_kitchen/pull/7) exposed font-loading errors and 18 UI layout failures on macOS. I changed the macOS font selection and enlarged the title, ingredient quantities and customer name boxes.
- Verification on this Mac with Godot 4.7.2 Standard: 38 order state checks and 385 rendered UI assertions passed. [Reproduction steps](technical/ORDER-STATION.md#macos-verification)
- For the tutor review, ask someone to open the order station, find an ingredient requirement, accept a ticket and locate its waiting indicator. Record where they hesitate, then choose one change based on what they did. The cooking stations are still the integration blocker. Human observations and tutor feedback are pending.

### 17 November: integrated playtest

- Connected the same ticket from acceptance to timed roasting, ingredient matching and delivery. The workbench owns the manager and clock. A wrong recipe can be cleared and retried, and expiry clears food in progress.
- Automated verification on macOS with Godot 4.7.2 Standard passed 38 order manager checks, 385 rendered order-station assertions and the integrated path from acceptance to delivery. The integration check also covers rejected recipes, pause, expiry and duplicate delivery.
- Before the tutor review, have another person try a complete order with no initial walkthrough. Watch whether they find the ticket requirements, know where to roast and can recover from a recipe mismatch. Record one observation and the change it motivates. Human observations and tutor feedback are pending.

### 18 November: full shift regression

- Automated regression on macOS with Godot 4.7.2 Standard covers acceptance, roasting, recipe correction, delivery, expiry and repeated delivery. Added checks for two-ticket switching, a busy oven, isolated ingredient selections, focus loss and restart confirmation/cancellation.
- Fixed the restart confirmation: both the shared clock and guest arrivals now pause while it is open. Cancellation restores controls and preserves food; confirmation clears food and old tickets, resets timers and keeps an existing pause.
- Verification: 38 order-manager checks, 27 shift checks, 385 rendered UI assertions, six Python interaction tests and the repository checker passed. A rendered shift run also saves ready/served screenshots and checks both files. These are automated observations, not human playtest feedback.
- Remaining evidence for the 19 November review: another person tries a complete order before receiving instructions; record observed hesitation, choose one improvement and record tutor feedback. Exported-build and fresh-machine checks remain pending.

Goal: bring observations from another person trying the experience and choose an improvement.

- Owners / usable delivery / evidence: pending
- Actual playtest observations: not yet recorded
- Tutor feedback and next improvement with owner: pending review

### 19 November: low-fidelity flow and shared UI Kit

- I confirmed the low-fidelity flow as completed. I use the team's selected cooking-station image as the shared visual reference. The [design handoff](design/UI-KIT.md) links the flow, reference, controls and decoration boards in the same Figma file.
- I organised shared headers/navigation, action and icon buttons, main/mini order-ticket shells and checkboxes. The decoration pass adds resizable parchment and inset panels, wood frames, corners and edges, hanging rope/clips, dividers, material samples, numbered markers and small nameplates. Station-specific food, recipes and gesture instructions are excluded from the kit.
- Verification during the Figma work: inspected rendered specimens and corrected text remnants and wrapping; confirmed reusable instances and identical station-header geometry. A 484 × 213 panel resized to 720 × 280 retained four 24 × 24 corners. Other teammates' low-fidelity screens were not individually re-audited in this pass.
- Runtime boundary: this is a design delivery. Final-kit export, Godot theme/control integration, aspect-ratio reconciliation and in-game visual checks are pending. No new human playtest or tutor feedback is claimed.
- Remote implementation snapshot: `main` was `1c81f21`; [PR #7](https://github.com/sd5913/forlives--magic_kitchen/pull/7) (order station) and [PR #9](https://github.com/sd5913/forlives--magic_kitchen/pull/9) (shared playable shift, based on #7's branch) were open. This update does not merge their game code or claim their reported checks were rerun.
- Next: I coordinate the shared Godot UI handoff and viewport decision; station owners connect their content after ownership is agreed. Record asset provenance and export permissions, then check the integrated result with another player.

本次完成低保真进度同步、公共组件及装饰层交接；Figma 成果与 Godot 实现分开记录。后续由我统筹公共 UI 接入与视口尺寸，组员接入各自内容；真人试玩与 tutor 反馈保留为待记录。

### 19 November: design exports archived for review

- Archived four original-size low-fidelity PNGs from the Order, Roasting, Preparation and Scoring areas. I visually checked each export; source layouts were not edited or resized.
- Added two UI Kit board PNGs, seven individual component PNGs and five SVG icons. A [visual review page](design/README.md) embeds the deliverables; the [manifest](design/exports/manifest.json) records source nodes, dimensions, checksums and border margins.
- The selected low-fidelity screens retain their differing historical header layouts. Final common-header geometry belongs to the shared kit. This export pass does not assert that every old screen has been updated.
- PNG/SVG files do not replace editable Figma components or prototype connections. No Godot scenes changed and no human trial was performed for this archive.

本次把实际成果文件一并归档，不再只有文字与外链；四张低保真、两张组件展示、七张独立组件导出和五个 SVG 可直接在 GitHub 审查。原始尺寸与历史布局差异如实保留。

### 21 November: order-counter high fidelity and UI Kit gaps

- I completed the [order-counter high-fidelity design](design/ORDER-STATION.md) using the existing shared header, ticket shells, frames and controls. Selected orders expand on the left; other tickets remain compact. The design includes acceptance, three order details, all-order views and pause/resume.
- I addressed the component-page annotations with order, clock and three hand-shape icons, three recognition-strip states and a typography specimen. Teammate pages were not modified.
- Archived eleven screen/overlay PNGs, the UI Kit supplement, a separate generated counter illustration, five editable SVG icons and the prototype connection record. The earlier native Figma backup remains dated 19 November.
- Checked rendered layouts, Bree Serif consistency, button clearance and 44 configured prototype connections with valid destinations. No human trial or new tutor review was performed. Sample times are fixed; this does not implement camera input or update Godot scenes.
- Next: bring the agreed visual assets into the game, check the integrated order flow and collect an uncoached player trial.

本次归档了点单区高保真与组件补充的实际文件。原型可查看、展开和确认订单，公共顶部保持一致；Figma 设计、Godot 实现与真人试玩继续分别记录。

### 22 November: food icons, numbered hands and hawthorn correction

- I clarified the annotations: the missing order icons are food illustrations, and the requested hand set shows numbers 1–5 plus a fist. Added six food components, six hand components and `MK/GestureHint` with replaceable food/gesture instances and editable labels.
- Confirmed mapping: 1 duck, 2 cucumber, 3 scallions, 4 hawthorn strips, 5 sweet bean sauce; fist rolls the wrap. The old generated reference’s green garnish and “Pickled Radish” are incorrect. Added a visible correction beside that reference without editing teammate pages.
- Reused the food components in the order-page recipe rows, including a red hawthorn example in Order 03. Archived twelve native transparent 256 × 256 PNGs, the component board, two source atlases and refreshed affected page previews.
- Inspected the rendered hand counts, ingredient colours, component swaps, readable layout and alpha channels. A preview-download export initially flattened transparency; native content-only exports preserve it. No camera or Godot implementation was changed, and no human trial is claimed.

本次纠正“订单图标”和“手势”的理解，完成实际食物插画、数字手势、透明素材与可替换提示卡。第 4 项统一为红色山楂条；设计原型和运行时实现继续分开记录。

### 22 November: food and hand visual revision

- I redrew the six food icons and six hand illustrations after feedback that their first rendering looked too realistic. The current set uses warm colour blocks, clear pixel contours, rounded silhouettes and simplified shading.
- Replaced the illustration fills inside the existing main components. Their IDs, hint-card properties, ingredient mapping and prototype connections stay in place, so existing instances update together.
- Refreshed the twelve transparent 256 × 256 PNGs, both source atlases, the component board and four affected order-page previews. Checked assembled layouts, hand counts, alpha channels and export records. This updates Figma assets only; no runtime or player trial was performed.

本次按反馈调整食物与手势画风，减少写实纹理，统一为像素游戏插画。红色山楂条、数字对应关系和组件结构保持一致，已有实例同步更新。

## Class week of 26 November 2026: delivery candidate

Goal: test a runnable build, deployment or installation setup on the chosen platform.

- Candidate: keyboard/mouse shared shift and approved order counter; PR #10–#12 integrated. Local project pack requires Godot 4.7.2. See [delivery check](assessment/READINESS-2026-11-25.md); fresh-machine reproduction and final asset rights are pending.
- Tutor feedback, remaining blockers and next goal: pending review

## Class week of 3 December 2026: final tutor delivery review

Goal: rehearse the experience, check setup/access/credits and identify final fixes.

- Owners / demonstration / final run evidence: pending
- Tutor feedback and final fixes with owners: pending review

## 6 December 2026: final submission

This is the final Canvas deadline, not a tutor meeting.

- Final repository and README access: not yet checked for submission
- Source-import route and local project pack exist; final release/platform reproduction and asset rights remain pending.
- Credits, weekly evidence and team contributions: keep updated
- Canvas group submission: receipt checked on 25 November; correct repository URL submitted at 07:57 as displayed by Canvas. Final grading is pending.

Record actual results after each review. Plans, template cards and automated checks must not be presented as completed user trials or tutor feedback.


## 23 November 2026 / 2026 年 11 月 23 日

We integrated the six-part flow supplied by the team: timed arrivals, four tickets, two independent oven slots, take-out and slicing, five-ingredient preparation, scored serving and a five-order summary. The latest flow changes the input mapping to 2 hawthorn / 4 cucumber. Trial values remain configurable pending planning confirmation.

我们按组内提供的六部分流程接通到达、四张订单、双炉位、取出片鸭、五种配料、交付评分和五单汇总。新稿映射为 2 山楂 / 4 黄瓜，试运行数值集中配置，等待策划确认。

Resolved archive/start-scene conflicts while preserving the order, cooking, serving and roasting-design contributions. Fixed a malformed old cooking scene. The [handoff](technical/INTEGRATION-HANDOFF.md) lists the rule, final-art and validation work still needed from each module.

整合保留点单、料理、交付及烘烤策划贡献，解决归档和启动入口冲突，并修复旧料理场景损坏。[对接清单](technical/INTEGRATION-HANDOFF.md)列出各部分仍需补齐的规则、美术和验证。

Actual macOS/Godot 4.7.2 checks: seven game suites passed; new flow 67 and UDP 9 checks; existing order manager 38, order UI 378 and legacy shift 27 checks, plus cooking regression. Seven integrated screens were rendered and inspected. Six Python input tests and repository checks passed. The camera environment initialized its model and processed a blank frame. A project pack exported and launched. No human playtest, live-camera gesture result, Windows gameplay or tutor feedback is claimed.

实际验证平台为 macOS、Godot 4.7.2：七组游戏检查通过；新流程 67 项、UDP 9 项；原管理器 38 项、点单界面 378 项、旧试玩 27 项及料理回归通过。七种整合画面已渲染检查，Python 六项输入测试和仓库检查通过。相机环境完成模型初始化和空白帧处理；资源包已导出启动。未据此声称真人试玩、摄像头手势效果、Windows 玩法或教师审查通过。

## 24 November 2026 / 2026 年 11 月 24 日

I connected our approved green-clothed customer counter to the shared shift, replacing the temporary integration layout for ordering. The original illustration, font, frames and icons are reused. Accepting, compact tickets, expanded recipes, all orders and pause now operate on the existing shared session. Roasting and preparation keep their current layouts.

我把定稿的绿衣顾客点单台接入统一营业，替换点单环节的临时整合排版。复用原插画、字体、边框与图标，接单、紧凑订单、展开展示、全部订单和暂停均连接已有共享状态；烤炉和料理保留当前布局。

I fixed two issues found during the integration run: opening a ticket must not steal window focus and pause the shift; preparation progress must count the selected recipe's requirements instead of always showing five ingredients. Overlays now block background keyboard and gesture actions.

我修复了整合试玩中发现的两处问题：查看订单不应因弹窗抢焦点而暂停营业；配料进度应按当前配方计算，不能固定显示五种。弹层打开时也会阻止底层键盘与手势操作。

On macOS / Godot 4.7.2, all eight game suites passed. Eight counter states were rendered, with 28 assertions including saved images. I also used the running window to accept an order, open its details and the order list, switch to roasting and return, then pause. These are assistant-operated checks, not another person's playtest. Windows gameplay, live-camera recognition and tutor review are still pending.

在 macOS / Godot 4.7.2 下，八组游戏检查通过。点单八种状态实际渲染，包含图片保存共 28 项断言通过；也在运行窗口实际点击接单、查看小票和列表、切到烤炉再返回并暂停。这些是助手操作检查，不是其他同学试玩；Windows 玩法、真人摄像头识别和教师审查仍待完成。

### Navigation follow-up / 跳转复查

I ran one order through acceptance, roasting, slicing, preparation, rolling, scoring and return in the actual macOS game window. Switching to the counter and back preserved the recipe progress. This run returned a score of 48 (ordering 45, burnt roast 0, preparation 100); it verifies the flow, not a high-score claim. Returning currently opens the counter, which differs from the new serving demo's preparation/test-entry return requirement and remains a planning decision.

我在 macOS 实际游戏窗口完成了一单接单、烤制、片鸭、配料、卷制、评分与返回。制作中切到点单再回来，配料进度保留。本次得分 48（点单 45、烤焦 0、料理 100），用于检查流程。当前返回点单台，与新交付 Demo 要求的料理台／测试入口存在差异，留待策划统一。

The run exposed a layout defect in the generic ticket overlay: the detail branch inferred an incompatible typed array and stopped before adding its content. I fixed the array type, added explicit content space and deferred centering, plus checks for visible recipe content, the close button and viewport bounds in both detail and list overlays.

本次发现通用小票详情分支的数组类型不匹配，导致内容生成中断。已修正类型、补内容空间并在布局后居中，同时检查详情和列表的内容、关闭按钮及窗口边界。

## 25 November 2026 / 2026 年 11 月 25 日

I checked the course brief and Week 8 guide against the repository. All four teammates have Admin permission; repository and board permissions remain separate. PR #12's checks passed and its ticket-detail fix is now on main. I made the README audience explicit, separated current progress from older snapshots, and prepared the [delivery checklist](assessment/READINESS-2026-11-25.md).

我对照课程要求和 Week 8 说明核对仓库，四位成员均有 Admin；看板权限另核。PR #12 检查通过，小票详情修复已合入主线。README 补明确受众，旧快照与现状分开，并整理[交付核对](assessment/READINESS-2026-11-25.md)。

I supplied my recollection of a classmate's cross-screen gesture feedback and the interaction revision, plus two tutor showings (low-fi and playable). The low-fi advice was to continue; the playable-review comments and original dates are not reliably recalled. The [feedback record](assessment/FEEDBACK-AND-CHANGES.md) labels the account and the later code evidence separately. This records prior events today; it does not assign them today's event date. At the time of that account the Canvas URL was reported pending; a later screenshot confirms submission at 07:57 on 25 November.

我补充了同学提出跨界面手势冲突、随后修改隔离，以及两次 tutor 展示（低保真、试玩）的回忆。低保真建议继续，试玩评价和原日期记不清。[反馈记录](assessment/FEEDBACK-AND-CHANGES.md)区分转述经历与后来的代码证据。今天补录不代表事件发生在今天。当时报告 Canvas 待交；后续截图确认已于 11 月 25 日 07:57 提交。

For the next review, I want to check whether players understand gesture meaning after a station switch, then confirm one agreed rule set. This is a proposed review question, not a fabricated past tutor comment. Live-camera retesting, original meeting notes, final module visuals, reference-art permissions and instructor board access remain open.

下一次 review 拟检查换站后手势含义是否可预判，再统一规则；这是待讨论问题，不是补写旧评价。真人相机复测、原会议记录、最终模块视觉、参考图许可与老师看板可见性仍需补齐。

### Submission receipt and clean-source delivery / 提交回执与干净源码交付

The supplied Canvas receipt confirms the correct repository URL submitted by JIN Minyi at 07:57 on 25 November as displayed. The score is still pending. I updated the current status and supporting pack; the earlier pending-submission account is superseded.

用户提供的 Canvas 回执确认 JIN Minyi 于 11 月 25 日 07:57（页面显示）提交正确仓库链接，尚未评分。已更新当前状态及材料包，此前待交记录以新回执为准。

I reproduced the README source-import path in a new public clone on the same Mac. Godot 4.7.2 imported the project and all eight game suites passed. I added and exercised `tools/package_review.py`: imports, exports, checks pack startup, preserves the font license, includes run instructions/logs and verifies the ZIP. This is development tooling and delivery verification, not a new game feature or a human test. Final visual modules, planning choices, asset rights and live-camera re-trial remain open.

我在同一台 Mac 的全新公开克隆副本复现 README 导入方法，Godot 4.7.2 导入及八组游戏检查通过。新增并实际执行 `tools/package_review.py`，完成导入、导出、资源包启动，保留字体许可、运行方法和日志，并检查 ZIP。这是交付工具和验证，不是新玩法或真人试玩；最终模块视觉、策划口径、素材许可及真人相机复测继续待办。

The team also confirmed on 25 November that the selected wood/parchment reference was co-created with AIGC. I updated the current credits and packaging disclosure to reflect that origin. The original generator/model remains unrecorded; no external image author or license was invented.

11 月 25 日，组内补充确认木框／羊皮纸公共参考图由小组与 AIGC 协作生成。已更新当前致谢与随包来源说明；最初工具／模型仍未记录，不编造外部作者或授权。

## 26 November 2026 / 2026 年 11 月 26 日

I retained the team's new cooking asset ZIP and both native handoff documents, checked the 48 PNGs against its manifest, and connected the supplied cooking scene to the shared shift. Food layers, per-order progress, actual queue selection, numbered input highlights and ready artwork now follow the existing session. Complete Order reaches actual scoring. The new package's 2 hawthorn / 4 cucumber mapping matches main; the older PDF remains archived as an earlier handoff.

我保留组员新料理 ZIP 和两份原生交接文档，按清单校验 48 张 PNG，并将原料理场景接入统一营业。食物叠层、分单进度、真实小票、数字手势反馈与成品均跟随共享状态，完成按钮进入真实评分。新包 2 山楂／4 黄瓜与主线一致，旧 PDF 按历史交付保留。

The shared imperfect-recipe policy, post-roll lock, five-order flow and counter return are unchanged pending planning agreement. I verified the rendered scene and fixed long ingredient text, correction-row spacing and the camera/feedback overlap. On macOS / Godot 4.7.2 all nine game suites passed; the new source-scene suite passed 25 checks, or 31 including six saved screenshots. No new player or live-camera trial is claimed.

共享失误餐点计分、卷制后锁定、五单与回点单流程继续待策划统一，本轮不自行改口径。渲染自查修正了长食材名、修正行间距及相机／反馈重叠；macOS／Godot 4.7.2 九组游戏检查通过，新增料理场景 25 项，含六张截图保存共 31 项。不作为新增真人／相机试玩。

### Integrated demo feedback polish / 整合 Demo 反馈优化

I fixed the compact ticket so a full five-ingredient order does not lose its last side behind the five-row limit: the wrap icon represents the duck wrap, leaving four rows for sides. Preparation now explains acceptance, roasting/slicing prerequisites, missing ingredients, extra ingredients and the roll input. Side progress is recipe-specific and disabled controls provide a reason.

我修正满配小票五行限制可能漏掉配菜的问题：鸭卷图标代表主餐，另外四行显示配菜。料理反馈明确待接单、烤制／片鸭前置、缺料、误加和卷制输入；配菜进度按当前配方计算，禁用控件附原因。

I connected sequential station-score presentation to the existing three-second rating period. Total, reaction and return appear last; scoring arithmetic and lifecycle rules are unchanged. On macOS / Godot 4.7.2 all ten game suites passed, including 17 new feedback checks (20 with three rendered screenshots). No new artwork or human/live-camera validation is claimed.

我把逐项评分接到原有三秒展示中，总分、档位和返回最后出现，计分及状态规则保持不变。macOS／Godot 4.7.2 十组游戏检查通过，新增反馈 17 项（含三张渲染截图共 20 项）。本轮没有新增美术，不作为真人或相机验证。

## 30 November 2026 / 2026 年 11 月 30 日

I reviewed the latest team submissions and connected the supplied serving artwork to the shared shift. The existing counter, preparation and new roasting view stay intact. The result screen now uses the actual served ticket and scores, reveals the recorded reaction and coin tier, pauses with the shared clock, and returns without resetting outstanding orders. The standalone serving demo remains editable.

我核对组员最新提交，把已交付的结算美术接入共享营业，保留点单、料理及新烤炉界面。结算显示实际交付小票和分数，按结果显示表情、评价和铜钱，暂停沿用共享时钟，返回不会清空其他订单。独立结算演示继续保留。

On macOS / Godot 4.7.2, all twelve game suites passed in a serial run, including the previously unlisted roasting suite and the new shared-serving suite. Four serving states were rendered and inspected. I preserved the cooking branch's new recommendation PDF and separated its proposed features from implemented behavior in the [integration review](technical/INTEGRATION-REVIEW-1130.md). This is assistant-operated verification; current camera accuracy, Windows gameplay and a new human trial are not established.

macOS／Godot 4.7.2 下，顺序运行的十二组游戏检查全部通过，纳入此前未列入统一入口的烤炉检查及新增共享结算检查；四种结算状态实际渲染并自查。料理分支新增建议 PDF 保留原件，建议与实现分开写入[整合复查](technical/INTEGRATION-REVIEW-1130.md)。本轮属于助手操作验证，不代表当前相机准确率、Windows 实机或新增真人试玩。

## 1 December 2026 / 2026 年 12 月 1 日

I integrated Enmin Wu's editable station layout branch while preserving its original commits. Ordering and roasting now have saved scene controls, and live session binding retains editor geometry. All thirteen game suites passed on macOS / Godot 4.7.2. I also clicked through one complete order in the running window, including ticket details, station navigation, roasting, preparation, serving and return; the result was 79 and waiting orders were preserved. Pause/resume and the roasting ticket list worked. The log showed no script errors.

我保留恩敏原提交记录，将可编辑工作区布局分支整合进现有 Demo。点单和烤炉拥有已保存的场景控件，接入真实状态时保留编辑器几何调整。macOS／Godot 4.7.2 十三组检查通过；另在实际窗口点击完成一单，涵盖小票详情、换站、烤制、料理、交付和返回，得分 79，其他订单保留。暂停／继续和烤炉列表可用，日志无脚本错误。

The [editing guide](../game/scenes/shift/EDITING.md) identifies source scenes, preview entries and layout boundaries. Current desktop gameplay and artwork remain shared; no web version was added. This is assistant-operated verification, not a new classmate or camera trial.

[编辑说明](../game/scenes/shift/EDITING.md)列明源场景、预览入口与调整边界，继续使用同一桌面游戏和原美术，没有新增网页版。本轮为助手验证，不作为新增同学或相机试玩。

### Shared audio / 公共音频

I connected the seven team-supplied audio files to the shared desktop demo. One persistent controller carries music across station redraws; successful ingredient additions, sauce, new arrivals and the final score use separate cues. Fire ambience follows active roasting on that station. Pause suspends playback and M toggles mute. I retained the native RAR and mapped the converted filenames.

我把组员提供的七段音频接入同一桌面 Demo。独立公共控制器保持跨站音乐，成功加料、涂酱、新订单与最终评分各有提示，炉火声随烤炉台的实际烤制状态播放。暂停停止播放，M 切换静音。原 RAR 留档，转换后的文件名有映射。

All fourteen Godot suites passed on macOS / Godot 4.7.2. Headless checks verify decoding and routing without opening an audio output; a separate graphical test verifies actual player states. These checks do not establish subjective volume balance, camera accuracy or a teammate's acceptance. The scrolling-ingredient and rhythm-roasting screenshots remain discussion material, not implemented rules.

macOS／Godot 4.7.2 十四组检查通过。无窗口检查验证解码和触发而不开启音频输出；另用图形模式验证实际播放状态，不作为主观音量平衡、相机准确率或组员验收。滚动配料和节奏烤制截图仍属讨论材料，没有改成现有规则。

### Guest profiles and latest team handoff / 顾客资料与最新交接

I pulled the new cover, guest arrival, header and character assets from main, and checked the separate non-final rhythm package on the roasting branch. The supplied 15 customer PNGs match the committed originals. I mapped four characters' ordering and result states, stored each profile on its ticket, and connected the next guest after serving or expiry. The five-order shift reuses the existing roster on its fifth order. Scores still come from actual actions.

我拉取主线的新封面、顾客入场、页头与人物素材，并检查烤炉分支的独立非最终节奏包。收到的 15 张人物 PNG 与仓库原件一致。四位顾客的点单与结算状态按资料绑定，资料随订单保存，交付或超时后接续下一位；五单流程的第五单复用已有顾客，分数仍来自实际操作。

All eighteen Godot suites passed on macOS / Godot 4.7.2, including five-order guest identity, expiry continuation, title flow and header tests. Ten ordering/result states were rendered for review. I fixed orphaned layout/English-caption nodes found by the checks and changed the language label to EN / ZH to avoid a missing glyph. Existing language switching remains available. Camera hardware and new human feedback are not established. The [guest notes](technical/GUEST-INTEGRATION.md) separate shared-game verification from the independent rhythm demonstration.

macOS／Godot 4.7.2 十八组检查通过，覆盖五单同人、超时接续、封面与页头；十张点单／结算状态实际渲染自查。修复检查发现的布局／英文标题孤立节点，语言按钮改为 EN / ZH 避免缺字，保留原有切换。没有新增真人相机或玩家评价。[顾客说明](technical/GUEST-INTEGRATION.md)区分共享游戏检查与独立节奏演示。
