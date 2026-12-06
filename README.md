# Peking Duck Beats / 节奏烤鸭

**[Play online / 在线试玩](https://sd5913.github.io/forlives--Peking_Duck_Beats/)** · [Source / 源码](https://github.com/sd5913/forlives--Peking_Duck_Beats) · [Final review / 最终核对](docs/assessment/FINAL-REVIEW-2026-12-06.md)

A gesture-controlled cooking rhythm game set in a Beijing roast-duck shop. Read a guest's ticket, turn and slice three ducks, catch the requested ingredients in time with the music, curl your fingers to roll the wrap, and serve it for a rating.

在北京烤鸭小店里接单、烤鸭片鸭、按音乐节拍放料，再弯曲手指卷饼并交付。面向喜欢短局料理游戏、愿意尝试身体动作输入的玩家。动作与音乐结合是主要体验；订单要求和漏接／多加的后果给操作提供目标。

![Current cooking station: sustained sauce note and ingredient controls](docs/images/final-review/cooking-hold.png)

Actual native rendering during a scripted HOLD check; this image is not a human camera trial. / 当前原生程序的抹酱长条检查截图，使用模拟输入，不作为真人相机试玩。

## Play the current version / 运行当前版本

Open the HTTPS play link on a computer with a camera and WebGL-capable browser. Click **Start Game**, read the guide and confirm the arriving guest's ticket. At **Roasting Station**, click **Start Camera**, allow video access and wait for the live hand preview before starting the roast. The default roasting entry requires a live camera feed; keyboard/mouse action fallbacks do **not** remove that gate. No account or API key is required.

电脑浏览器打开上方链接，进入游戏并读完说明、确认订单。到烤炉台先开启摄像头，允许视频权限，等手部预览正常后开始。**默认烤炉入口需要相机已连接**；有键鼠备用动作，但当前版本不是完全免相机的通关模式。游戏无需账号、麦克风或 API 密钥。

Use landscape mode on phones. Phone-specific camera/WebGL behavior and each browser's permissions still need checking on the actual demonstration device. If a messaging app's embedded browser cannot open the camera, use Safari or Chrome directly. Video is processed locally on the player's device; the game sends no camera recording to a server.

手机使用横屏；具体机型及浏览器仍需在演示设备上确认。聊天软件内置浏览器不能开相机时，请用 Safari／Chrome 直接打开。视频和手部识别在本机处理，不上传摄像头录像。

For source: install [Godot 4.7.2 Standard](https://godotengine.org/download/archive/4.7.2-stable/), clone this repository, import [game/project.godot](game/project.godot), then **Run Project**. The desktop camera worker additionally needs Python dependencies from [tools/gesture-requirements.txt](tools/gesture-requirements.txt); see [camera and flow setup](docs/technical/SHIFT-FLOW.md). The browser build bundles its camera dependencies.

源码运行：安装 Godot 4.7.2 Standard，导入 `game/project.godot` 并运行项目。桌面相机需要另装上述 Python 依赖；网页版已经打包相机依赖。平台与当前验证范围见[最终核对](docs/assessment/FINAL-REVIEW-2026-12-06.md)。

## Controls / 当前操作

| Stage / 环节 | Camera action / 摄像头动作 | Keyboard / mouse fallback / 备用输入 |
| --- | --- | --- |
| Order / 点单 | No camera action; read and confirm the ticket / 鼠标读单、确认 | Click dialogue, Confirm Order and ticket controls / 点击对话和小票 |
| Roast / 烤鸭 | Either hand sweeps right to left as the aura closes / 左右手均可，从右向左挥动 | 1 / 2 / 3 selects the matching duck at its turn/removal cue / 对应鸭子的翻转与出炉提示 |
| Slice / 片鸭 | Downward chopping motion on the ring cue / 圆环提示时向下切 | 1 cuts; three cuts per duck; full plates leave automatically / 每只三刀，满盘自动送出 |
| Duck / 放鸭肉 | Open then pinch thumb/index once / 拇指与食指捏合一次 | D or click the duck card / D 或点击鸭肉卡 |
| Sides / 配菜 | 1 = hawthorn; 2 = scallion; 3 = cucumber / 1 山楂、2 葱丝、3 黄瓜 | Keys 1 / 2 / 3 or the matching card area / 对应按键或卡片区域 |
| Sauce / 抹酱 | Hold an imaginary spoon; slide to start and keep spreading through the HOLD strip / 握勺姿势滑抹，持续到长条结束 | Hold S or hold the sauce card with the mouse / 按住 S 或鼠标按住抹酱区域 |
| Roll / 卷饼 | Both palms face the camera; start with fingers extended, then curl the fingers down. Keep the palms in place / 双掌朝镜头，先伸指再弯指，手掌不必移动 | Space or click the roll card / 空格或点击卷饼卡 |
| Serve / 交付 | Complete Order after the wrap is ready / 卷好后交付 | Click Complete Order; read the scores and return / 查看评分后返回 |

Catch only the ticket's ingredients when they reach **HIT TARGET**; let unwanted and duplicate food pass. Sauce is a **0.6-second HOLD** after accepted input, not a single hit. Missed ingredients return in later chart cycles; mistakes remain in the score. The three ducks, three cuts each and three prepared plates are preserved. Spare prepared plates can supply later accepted orders.

只接小票所需材料，不需要或重复的食材放过。抹酱接受输入后需持续 **0.6 秒**，长条完成才加酱和计分。漏料可等下一轮补，失误不会清零。保留三只鸭、每只三刀、三盘备料；余下备料可供后续已接订单使用。

Default play receives five guests in sequence. The same ticket carries its recipe, food, timing and character profile through all stations. Results show the actual order/wait, roast and preparation scores, customer reaction and a visual coin reward. **Relaxed** is the default score profile; **Classic** is stricter. Returning preserves the shift history; five served or expired orders lead to the summary.

默认顺序接待五单；配方、食物、时间及顾客身份随同一张订单流转。结算依次展示真实三站分数、顾客反馈和铜钱视觉奖励。默认 Relaxed，Classic 更严格；返回保留记录，五单交付或超时后汇总。

**Esc / Pause** pauses the whole shift; **M** mutes without moving the rhythm clock. Switching stations or reading tickets suspends that rhythm round while kitchen patience continues. Changing browser focus clears held inputs but does not automatically pause the game.

Esc／暂停按钮暂停整轮，M 静音且保留节拍。换站或看订单时当前音游暂停、耐心继续；切到别的窗口不会自动暂停。

## Teacher feedback and iteration / 教师反馈与迭代

The latest tutor comments supplied by the team asked for fewer gestures that relate to cooking, rather than unrelated number choices. We kept 1–3 only for distinguishing side ingredients, and use sweep/chop, duck pinch, sustained sauce spreading and two-hand finger curls for the cooking actions. These are deliberate input abstractions; camera comfort and clarity must be checked with players, not inferred from test counts.

根据组内提供的最新老师反馈，手势要少、与做饭有关。1–3 仅用于区分配菜，其余采用挥动／切、捏取、持续抹酱、双手弯指。早期的“增加复杂手势”提案保留在历史记录中，不再当作当前方向。真实试玩与自动检查分开记录。

- [Final review: requirements, evidence and remaining gaps / 要求、证据与缺项](docs/assessment/FINAL-REVIEW-2026-12-06.md)
- [Feedback and changes / 反馈与修改](docs/assessment/FEEDBACK-AND-CHANGES.md)
- [Playtest record / 真人试玩记录](docs/assessment/PLAYTEST-RECORD.md)
- [Current gesture contract / 当前手势与判定说明](docs/technical/COOKING-MOTION-INTEGRATION.md)

## Team work and sources / 协作与来源

[Shared project board](https://github.com/orgs/sd5913/projects/23) · [Weekly progress](docs/WEEKLY-PROGRESS.md) · [Contribution process](CONTRIBUTING.md) · [Credits and AI disclosure](CREDITS.md) · [Design archive / Figma](docs/design/README.md)

| Contributor | Traceable work / 可追溯成果 |
| --- | --- |
| JIN Minyi / IceyHikari | Order counter, shared flow and integration, input checks and delivery documentation / 点单、整合、检查及交付文档 |
| MiaJiao5 | Shared UI and roasting gesture refinements / 公共 UI 与烤鸭手势调整 |
| Enmin Wu / deadlytomatovo | Cooking rhythm components, roasting/slicing rhythm and sound / 音游组件、烤鸭片鸭及声音 |
| ZHANGYan-Sybil | Serving/results, customer states, sauce and two-hand playability refinements / 结算、顾客状态、抹酱及双手调整 |

The project uses team artwork, AI-assisted art/code and fixed-tempo music, with sources and tools described in Credits. The camera uses MediaPipe hand tracking; the game does not generate music or extract arbitrary songs' beats during play. Contribution history includes design and integration as well as code.

项目素材、AI 辅助及音频来源见致谢。摄像头使用 MediaPipe 手部跟踪；运行时不生成音乐，也不自动分析任意歌曲。设计、整合和测试均按实际成果记录。

## Verification and limits / 验证与限制

Automated checks cover the five-guest loop, per-ticket state, score/history, pause, errors/recovery, chart timing, camera message handling and simulated gestures. Actual music-player checks are separate from silent simulations. JIN Minyi confirmed another group member completed an order on their own computer; device, exact build and input method were not supplied. This is not a measured recognition-accuracy or all-device certification.

自动检查覆盖完整订单、计分记录、异常恢复、节拍和模拟手势；实际音乐播放检查另行记录。JIN Minyi 已确认有组员在自己的电脑完成一单，具体设备、版本和输入方式未说明，不据此声称已测得识别率或所有设备兼容。

Run checks with `python tools/check_repository.py`, `python -m unittest discover -s tests -v`, and `python tools/run_game_checks.py --godot /path/to/Godot`. Browser checks use `node --test web/camera.test.mjs web/cooking-camera-worker.test.mjs`. See [web setup](docs/technical/WEB-PLAYTEST.md) and the final review for the exact validation scope.

Course submission uses this same public **sd5913-owned repository URL**, not only the play link. The [course brief](https://github.com/sd5913/pfad/blob/2026/assignments/group-project.md) sets the deadline at **6 December 2026, 23:59 Hong Kong time**; follow the actual Canvas settings and retain the receipt.
