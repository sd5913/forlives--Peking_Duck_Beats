# Peking Duck Beats / 节奏烤鸭

**[Play online / 在线试玩](https://sd5913.github.io/forlives--Peking_Duck_Beats/)** · [First order / 开始第一单](#start-your-first-order--开始第一单) · [Assessment evidence / 评分材料](#project-evidence--项目评阅)

Run a small Beijing roast-duck shop to the beat. Take an order, turn and slice the ducks, add the requested ingredients, then roll and serve the wrap. Your hands do the cooking: sweep to turn a duck, pinch to pick up a slice, and spread sauce along a sustained note.

在北京烤鸭小店里，跟着节拍做一份鸭卷。接下顾客的订单后，用手势烤鸭片鸭、放料、抹酱，再把饼卷好交付。我们想把做饭时熟悉的动作放进音游里，让喜欢短局料理游戏的玩家试试用双手跟上音乐。

![The cooking station with a sauce HOLD note and ingredient cards](docs/images/guests/customer_2_cooking.png)

This [guest](docs/images/guests/customer_2_order.png) asked for cucumber and sweet bean sauce, no scallion. Keep spreading until the long note ends, then let the scallion pass.

[这位客人](docs/images/guests/customer_2_order.png)要黄瓜和甜面酱，特意说了不要葱。跟着长条把酱抹完，等葱丝滑过来时，记得忍住别接。

## Start your first order / 开始第一单

1. Open the play link on a device with a camera and a WebGL-capable browser. If you’re on a phone, turn it sideways. Let the Godot loading bar finish, then select **Start Game** and **Got it**.<br>
   用支持 WebGL 的浏览器打开试玩链接，设备需要有摄像头。手机先转成横屏。等 Godot 加载条走完，点 **Start Game**，读完说明后点 **Got it**。
2. At **Order Station**, wait for the first guest to arrive. Tap through the speech bubble on the right, then select **Confirm Order** below it. When the ticket appears on the left, open **Roasting Station** in the top bar.<br>
   在 **Order Station** 等第一位顾客到柜台。逐句点完右侧对话，再点下方的 **Confirm Order**。左侧出现小票后，点顶部的 **Roasting Station**。
3. Select the highlighted **Start Camera** near the top right, next to **All Tickets**, and allow access. Once the preview shows your hand, click **Start roast** below the ducks.<br>
   点右上方亮起的 **Start Camera**（在 **All Tickets** 旁边），并允许使用相机。预览里出现手部骨架后，点烤鸭下方的 **Start roast**。

Keep the camera on even when using the keyboard or mouse. You can play without an account or API key. Hand tracking is bundled with the game, and video stays on your device. If the camera won’t open inside a messaging app, open the play link in Safari or Chrome. Camera support varies by device and browser.

用键鼠操作也要保持相机开启。网页版不需要账号或 API 密钥，手部识别随游戏打包，画面在本机处理。如果聊天软件里打不开相机，可以用 Safari 或 Chrome 打开试玩链接。相机兼容情况因设备和浏览器而异。

If you are reviewing on a device without a camera, you can still open the [serving score screen](docs/images/guests/customer_2_result.png) and read the [test results](docs/assessment/FINAL-REVIEW-2026-12-06.md#validation--实际检查). For camera permissions, see the [browser playtest guide](docs/technical/WEB-PLAYTEST.md).

评阅设备没有摄像头时，可以直接看[交付评分画面](docs/images/guests/customer_2_result.png)和[测试结果](docs/assessment/FINAL-REVIEW-2026-12-06.md#validation--实际检查)。相机权限的设置见[网页试玩指南](docs/technical/WEB-PLAYTEST.md)。

## How to play / 操作与玩法

| Stage / 环节 | Gesture / 手势 | Keyboard or mouse / 键鼠操作 |
| --- | --- | --- |
| Order / 点单 | Read and confirm the ticket with the mouse / 用鼠标读单、确认 | Click dialogue, Confirm Order and ticket controls / 点击对话和小票 |
| Roast / 烤鸭 | Sweep either hand from right to left as the aura closes / 提示圈收拢时，任意一只手从右向左挥动 | Press 1, 2 or 3 when that duck is ready to turn or take off the heat / 哪只鸭子出现提示，就按对应的 1、2 或 3 翻面或取下 |
| Slice / 片鸭 | Chop downward on the ring cue / 圆环提示时向下切 | Press 1 to slice. After three cuts, the plate moves on automatically. / 按 1 切片，每只三刀，满盘自动送出 |
| Duck / 放鸭肉 | Open your thumb and index finger, then pinch once / 拇指与食指先张开，再捏合一次 | D or click the duck card / D 或点击鸭肉卡 |
| Sides / 配菜 | One finger for hawthorn, two for scallion, three for cucumber / 伸一根手指选山楂，两根选葱丝，三根选黄瓜 | Keys 1 / 2 / 3 or the matching card area / 对应按键或卡片区域 |
| Sauce / 抹酱 | Hold an imaginary spoon and keep spreading until the HOLD strip ends / 像握勺子一样滑抹，持续到长条结束 | Hold S or hold the sauce card with the mouse / 按住 S 或鼠标按住抹酱区域 |
| Roll / 卷饼 | Face both palms toward the camera, extend your fingers, then curl them down while keeping your palms in place / 双掌朝镜头，先伸指再向下弯指，手掌保持原位 | Space or click the roll card / 空格或点击卷饼卡 |
| Serve / 交付 | Serve the finished wrap / 卷好后交付 | Click Complete Order, read the scores, then return / 点击 Complete Order，查看评分后返回 |

Watch the ticket and catch its ingredients as they reach HIT TARGET. Let unwanted or duplicate food pass. Start spreading when the front of the sauce note reaches HIT TARGET. Keep moving for 0.6 seconds, until the strip ends and the sauce is added. If you miss an ingredient, you can catch it on a later cycle, though the mistake stays in your score.

看好小票，食材到达 HIT TARGET 时再接。小票上没点的、已经加过的，就让它过去。抹酱要在长条起点开始，持续 0.6 秒，到末尾才算完成。漏掉的食材可以等下一轮补上，失误仍会计入评分。

Each roast batch has three ducks. Cut each duck three times to prepare three plates; spare plates can supply later orders. A shift has five guests, each with their own recipe and a countdown. When you serve a wrap, you’ll see the order, roasting and preparation scores, the guest’s reaction, and how many coins you earned. Relaxed is the default scoring mode; Classic gives stricter grades. Your results stay in the shift history, with a summary after all five guests have been served or left.

每批烤三只鸭，每只切三刀，得到三盘备料，剩余备料可以接着用于后续订单。一轮营业接待五位顾客，各有配方和等待时间。交付后会显示点单、烤制和料理三项分数，以及顾客反馈和铜钱奖励。默认使用 Relaxed 评分，Classic 更严格。每单结果会留在营业记录里，等五位顾客都拿到鸭卷或离开后，再看这一轮的汇总。

Esc or Pause pauses the whole shift. M mutes the music while keeping the beat clock running. Switching stations or reading a ticket pauses the rhythm round, but the guest’s countdown keeps running. If you switch windows, the game releases any input you’re holding. Use Pause if you need a break.

Esc 或暂停按钮可以暂停整轮营业，M 静音后节拍照常继续。换站或查看小票时，当前音游会暂停，但顾客的倒计时还在走。切到其他窗口时，按住的操作会中断。要离开一会儿，记得先暂停。

## Designing the gestures / 手势设计

Our tutor asked us to use fewer gestures and connect them more closely to cooking. So we kept the motions you’d use in the kitchen: turning the duck, chopping, picking up food, spreading sauce and rolling the wrap. We kept 1, 2 and 3 for the side ingredients so players can quickly tell hawthorn, scallion and cucumber apart.

老师建议减少手势种类，让动作更贴近做饭。我们就从做鸭卷的动作里挑：翻鸭、切片、捏取食材、抹酱和卷饼。山楂、葱丝和黄瓜仍用 1、2、3 区分，方便玩家在节拍中快速选料。

The [feedback notes](docs/assessment/FEEDBACK-AND-CHANGES.md) follow these changes through development. Earlier gesture ideas are kept in the project history; the [gesture guide](docs/technical/COOKING-MOTION-INTEGRATION.md) describes the current actions and timing.

想知道这些动作为什么改，可以翻翻[反馈记录](docs/assessment/FEEDBACK-AND-CHANGES.md)。每个动作怎么做、什么时候算成功，见[手势说明](docs/technical/COOKING-MOTION-INTEGRATION.md)。

## Project evidence / 项目评阅

| [Course criterion / 课程评分项](https://github.com/sd5913/pfad/blob/2026/assignments/group-project.md#how-it-is-marked) | What we made / 做了什么 | Where to look / 去哪里看 |
| --- | --- | --- |
| Creative idea / 创意 · 25% | Cooking motions become rhythm inputs. / 把翻鸭、切片、抹酱做成跟拍动作。 | [Station designs / 工作区设计](docs/design/README.md) · [Tutor feedback and changes / 老师反馈与调整](docs/assessment/FEEDBACK-AND-CHANGES.md) |
| Code / 代码 · 50% | Each order carries its recipe, timing and scores from the counter to serving. / 每单从点单到交付都保留配方、时间和评分。 | [Shift controller / 营业流程代码](game/scenes/shift/shift_game.gd) · [Five-guest test / 五单流程测试](game/tests/test_roast_rhythm.gd) · [Test results / 测试结果](docs/assessment/FINAL-REVIEW-2026-12-06.md#validation--实际检查) |
| Execution / 执行 · 25% | After the November review, we linked the stations so they all use the same ticket, from the counter to the score screen. / 根据评阅建议，我们把各个工作区接了起来，从接单到结算都用同一张小票。 | [Weekly progress / 周进度与协作](docs/WEEKLY-PROGRESS.md) · [Playtest rounds / 多轮试玩](docs/assessment/PLAYTEST-RECORD.md) |

[Full project review / 完整评阅资料](docs/assessment/FINAL-REVIEW-2026-12-06.md) · [How the stations share an order / 各工作区怎样共用订单](docs/technical/SHIFT-FLOW.md)

The [project board](https://github.com/orgs/sd5913/projects/23) is private. You can read the [November review](https://github.com/sd5913/forlives--Peking_Duck_Beats/issues/8) and [our changes](https://github.com/sd5913/forlives--Peking_Duck_Beats/pull/10) without signing in.

[项目看板](https://github.com/orgs/sd5913/projects/23)需要访问权限。没登录 GitHub 也能直接看 [11 月的评阅意见](https://github.com/sd5913/forlives--Peking_Duck_Beats/issues/8)和[我们怎么改的](https://github.com/sd5913/forlives--Peking_Duck_Beats/pull/10)。

## Team and credits / 团队与致谢

| Contributor | Work / 负责内容 |
| --- | --- |
| JIN Minyi / IceyHikari | Order counter, shared flow, integration, input checks and documentation / 点单、公共流程、整合、输入检查及文档 |
| MiaJiao5 | Shared UI and roasting gestures / 公共 UI 与烤鸭手势 |
| Enmin Wu / deadlytomatovo | Cooking rhythm, roasting and slicing rhythm, sound / 料理音游、烤鸭片鸭节奏及声音 |
| ZHANGYan-Sybil | Serving, results, customer states, sauce and two-hand controls / 交付、结算、顾客状态、抹酱及双手操作 |

We built the game with Godot and MediaPipe hand tracking. The artwork and music came from the team, with AI assistance on some art and code. Asset sources, tools and acknowledgements are in [Credits](CREDITS.md).

游戏使用 Godot 开发，通过 MediaPipe 跟踪手部。美术和音乐由组内提供，部分美术与代码使用了 AI 辅助，具体来源和工具见致谢。

[Contribution guide / 贡献指南](CONTRIBUTING.md) · [Design archive / Figma 归档](docs/design/README.md)

## Development and playtesting / 开发与试玩

To run the source, install [Godot 4.7.2 Standard](https://godotengine.org/download/archive/4.7.2-stable/), clone the repository, import [game/project.godot](game/project.godot), and choose Run Project. For desktop camera input, install [the Python dependencies](tools/gesture-requirements.txt) and follow the [setup guide](docs/technical/SHIFT-FLOW.md).

本地运行时，安装 Godot 4.7.2 Standard，克隆仓库，导入 `game/project.godot` 后运行项目。使用桌面相机时，按运行指南安装 Python 依赖并连接相机。

The automated checks cover a full five-guest shift, each ticket's progress, scores and history, pause and recovery, rhythm timing, and camera input handling. We also checked music playback and simulated gestures. We held several playtest rounds during development. Every teammate played, and so did people outside the team. See the [playtest record](docs/assessment/PLAYTEST-RECORD.md) and [what changed after feedback](docs/assessment/FEEDBACK-AND-CHANGES.md). For camera compatibility, try the game on the device you plan to use.

自动检查覆盖五位顾客的完整流程、各单进度、评分记录、暂停恢复、节拍和相机输入，也检查了音乐播放与模拟手势。开发过程中做过多轮试玩，每位组员都玩过，也有组外参与者。想看看大家试玩时遇到了什么、我们后来改了哪里，可以翻翻试玩记录和反馈。相机兼容情况请在准备使用的设备上试一遍。

Run `python tools/check_repository.py` to check repository files, `python -m unittest discover -s tests -v` for the Python tests, and `python tools/run_game_checks.py --godot /path/to/Godot` for the game checks. Browser camera tests use `node --test web/camera.test.mjs web/cooking-camera-worker.test.mjs`. See [web setup](docs/technical/WEB-PLAYTEST.md) for browser build instructions and the [project review](docs/assessment/FINAL-REVIEW-2026-12-06.md) for test results.

This is our group project for [Programming for Artists and Designers](https://github.com/sd5913/pfad/blob/2026/assignments/group-project.md). / 这是我们在 Programming for Artists and Designers 课程里做的小组项目。
