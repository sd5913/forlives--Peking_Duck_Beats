# Peking Duck Beats / 节奏烤鸭

[Play online / 在线试玩](https://sd5913.github.io/forlives--Peking_Duck_Beats/) · [Source / 源码](https://github.com/sd5913/forlives--Peking_Duck_Beats) · [Project review / 项目回顾](docs/assessment/FINAL-REVIEW-2026-12-06.md)

Run a small Beijing roast-duck shop to the beat. Take an order, turn and slice the ducks, add the requested ingredients, then roll and serve the wrap. Your hands do the cooking: sweep to turn a duck, pinch to pick up a slice, and spread sauce along a sustained note.

在北京烤鸭小店里，跟着节拍做一份鸭卷。接下顾客的订单后，用手势烤鸭片鸭、放料、抹酱，再把饼卷好交付。我们想把做饭时熟悉的动作放进音游里，让喜欢短局料理游戏的玩家试试用双手跟上音乐。

![Current cooking station: sustained sauce note and ingredient controls](docs/images/final-review/cooking-hold.png)

The cooking station during an automated sauce-hold test. / 自动测试中的料理台，正在完成抹酱长条。

## Getting started / 开始游戏

Open the play link on a computer with a camera and a browser that supports WebGL. Click Start Game, read the guide, and confirm the first guest's ticket. At Roasting Station, click Start Camera and allow camera access. Once your hand appears in the preview, you can start roasting. Keep the camera connected while using the keyboard or mouse controls too.

用带摄像头的电脑打开试玩链接，浏览器需要支持 WebGL。点击 Start Game，读完说明后确认第一位顾客的订单。进入 Roasting Station，点击 Start Camera 并允许相机权限，等预览里出现手部骨架后开始烤鸭。使用键鼠操作时，也需要保持相机连接。

You can play directly in the browser without an account or API key. The browser version includes the hand-tracking dependencies, and video stays on your device. On a phone, use landscape mode; camera support varies by device and browser. If the camera will not open inside a messaging app, try the link in Safari or Chrome.

网页版打开即可玩，无需账号或 API 密钥，手部识别所需依赖已随游戏打包，摄像头画面留在本机处理。手机请横屏使用，相机兼容情况因设备和浏览器而异；如果在聊天软件里打不开相机，可以将链接复制到 Safari 或 Chrome。

To run the source, install [Godot 4.7.2 Standard](https://godotengine.org/download/archive/4.7.2-stable/), clone the repository, import [game/project.godot](game/project.godot), and choose Run Project. For desktop camera input, install the Python dependencies in [tools/gesture-requirements.txt](tools/gesture-requirements.txt). The [setup guide](docs/technical/SHIFT-FLOW.md) covers the camera connection and game flow.

源码运行需要 Godot 4.7.2 Standard。克隆仓库后导入 `game/project.godot`，运行项目即可。桌面版相机还需安装上述 Python 依赖，连接步骤见运行指南。

## How to play / 操作与玩法

| Stage / 环节 | Gesture / 手势 | Keyboard or mouse / 键鼠操作 |
| --- | --- | --- |
| Order / 点单 | Read and confirm the ticket with the mouse / 用鼠标读单、确认 | Click dialogue, Confirm Order and ticket controls / 点击对话和小票 |
| Roast / 烤鸭 | Sweep either hand from right to left as the aura closes / 提示圈收拢时，任意一只手从右向左挥动 | 1 / 2 / 3 for the matching duck's turn or removal cue / 按对应数字翻转或取下鸭子 |
| Slice / 片鸭 | Chop downward on the ring cue / 圆环提示时向下切 | 1 cuts; three cuts per duck, then the plate leaves automatically / 按 1 切片，每只三刀，满盘自动送出 |
| Duck / 放鸭肉 | Open your thumb and index finger, then pinch once / 拇指与食指先张开，再捏合一次 | D or click the duck card / D 或点击鸭肉卡 |
| Sides / 配菜 | 1 = hawthorn; 2 = scallion; 3 = cucumber / 1 山楂、2 葱丝、3 黄瓜 | Keys 1 / 2 / 3 or the matching card area / 对应按键或卡片区域 |
| Sauce / 抹酱 | Hold an imaginary spoon and keep spreading until the HOLD strip ends / 像握勺子一样滑抹，持续到长条结束 | Hold S or hold the sauce card with the mouse / 按住 S 或鼠标按住抹酱区域 |
| Roll / 卷饼 | Face both palms toward the camera, extend your fingers, then curl them down while keeping your palms in place / 双掌朝镜头，先伸指再向下弯指，手掌保持原位 | Space or click the roll card / 空格或点击卷饼卡 |
| Serve / 交付 | Serve the finished wrap / 卷好后交付 | Click Complete Order, read the scores, then return / 点击 Complete Order，查看评分后返回 |

Watch the ticket and catch its ingredients as they reach HIT TARGET. Let unwanted or duplicate food pass. For sauce, start the smear on the note's head and continue for 0.6 seconds; the sauce is added when the strip finishes. If you miss an ingredient, you can catch it on a later cycle, though the mistake stays in your score.

看好小票，在食材到达 HIT TARGET 时接取，需要排除或已经加过的食材就放过。抹酱要在长条起点开始，持续 0.6 秒，到末尾才算完成。漏掉的食材可以等下一轮补上，失误仍会计入评分。

Each roast batch has three ducks. Cut each duck three times to prepare three plates; spare plates can supply later orders. A shift has five guests, each with their own recipe and patience timer. Serving shows the order, roasting and preparation scores, the guest's reaction, and a coin reward. Relaxed is the default scoring mode; Classic gives stricter grades. Your results stay in the shift history, with a summary after all five guests have been served or left.

每批烤三只鸭，每只切三刀，得到三盘备料，剩余备料可以接着用于后续订单。一轮营业接待五位顾客，各有配方和等待时间。交付后会显示点单、烤制和料理三项分数，以及顾客反馈和铜钱奖励。默认使用 Relaxed 评分，Classic 更严格。每单结果会留在营业记录里，五位顾客全部交付或离开后显示汇总。

Esc or Pause pauses the whole shift. M mutes the music while keeping the beat clock running. Switching stations or reading tickets pauses the current rhythm round while the guest keeps waiting. Switching to another window clears held inputs; use Pause if you need a break.

Esc 或暂停按钮可以暂停整轮营业，M 静音后节拍照常继续。换站或查看订单时，当前音游暂停，顾客的等待时间仍会减少。切到其他窗口会清空持续输入，需要离开时记得先暂停。

## Designing the gestures / 手势设计

Our tutor asked us to use fewer gestures and connect them more closely to cooking. We chose actions players might already associate with making a duck wrap: turning, chopping, picking up food, spreading sauce and curling a wrap closed. We kept 1, 2 and 3 for the side ingredients so players can quickly tell hawthorn, scallion and cucumber apart.

老师建议减少手势种类，让动作更贴近做饭。我们据此选择翻转、切片、捏取、抹酱和卷饼这些容易联想到实际操作的动作。山楂、葱丝和黄瓜仍用 1、2、3 区分，方便玩家在节拍中快速选料。

The [feedback notes](docs/assessment/FEEDBACK-AND-CHANGES.md) follow these changes through development. Earlier gesture ideas are kept in the project history; the [gesture guide](docs/technical/COOKING-MOTION-INTEGRATION.md) describes the current actions and timing.

反馈记录里可以看到这些动作如何逐步调整，早期方案保留在项目历史中，当前操作和判定方式见手势说明。

## Team and credits / 团队与致谢

| Contributor | Work / 负责内容 |
| --- | --- |
| JIN Minyi / IceyHikari | Order counter, shared flow, integration, input checks and documentation / 点单、公共流程、整合、输入检查及文档 |
| MiaJiao5 | Shared UI and roasting gestures / 公共 UI 与烤鸭手势 |
| Enmin Wu / deadlytomatovo | Cooking rhythm, roasting and slicing rhythm, sound / 料理音游、烤鸭片鸭节奏及声音 |
| ZHANGYan-Sybil | Serving, results, customer states, sauce and two-hand controls / 交付、结算、顾客状态、抹酱及双手操作 |

We built the game with Godot and MediaPipe hand tracking. The artwork and music came from the team, with AI assistance on some art and code. Asset sources, tools and acknowledgements are in [Credits](CREDITS.md).

游戏使用 Godot 开发，通过 MediaPipe 跟踪手部。美术和音乐由组内提供，部分美术与代码使用了 AI 辅助，具体来源和工具见致谢。

[Project board](https://github.com/orgs/sd5913/projects/23) · [Weekly progress](docs/WEEKLY-PROGRESS.md) · [Contribution guide](CONTRIBUTING.md) · [Design archive / Figma](docs/design/README.md)

## Development and playtesting / 开发与试玩

The automated checks cover a full five-guest shift, each ticket's progress, scores and history, pause and recovery, rhythm timing, and camera input handling. We also checked music playback and simulated gestures. A group member has completed an order on their own computer; the [playtest record](docs/assessment/PLAYTEST-RECORD.md) has the available session details. For camera compatibility, try the game on the device you plan to use.

自动检查覆盖五位顾客的完整流程、各单进度、评分记录、暂停恢复、节拍和相机输入，也检查了音乐播放与模拟手势。已有组员在自己的电脑完成订单，现有试玩信息见记录。相机兼容情况请在准备使用的设备上试一遍。

Run `python tools/check_repository.py` to check repository files, `python -m unittest discover -s tests -v` for the Python tests, and `python tools/run_game_checks.py --godot /path/to/Godot` for the game checks. Browser camera tests use `node --test web/camera.test.mjs web/cooking-camera-worker.test.mjs`. See [web setup](docs/technical/WEB-PLAYTEST.md) for browser build instructions and the [project review](docs/assessment/FINAL-REVIEW-2026-12-06.md) for test results.

This is a group project for [Programming for Artists and Designers](https://github.com/sd5913/pfad/blob/2026/assignments/group-project.md). The course submission deadline was 6 December 2026, 23:59 Hong Kong time, using the shared sd5913 repository linked above.

本项目为 Programming for Artists and Designers 小组作业，课程提交截止时间为香港时间 2026 年 12 月 6 日 23:59，提交链接为上方 sd5913 组织下的共享仓库。
