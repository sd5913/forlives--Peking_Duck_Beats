# Editing station layouts in Godot

The ordering and roasting pages now contain real saved TextureRect, Label and Button nodes. Switch to the **2D** workspace to see them without running the game.

| Page | Scene to edit |
| --- | --- |
| Ordering | `res://scenes/shift/order_station.tscn` |
| Roasting | `res://scenes/roasting/roasting_station.tscn` |
| Preparation | `res://scenes/preparation_handoff/preparation_station.tscn` |
| Serving | `res://scenes/serve_station/serve_station.tscn` |

The shared `shift_game.tscn` and the three `*_station_preview.tscn` entry scenes also show their initial page in the editor. Edit the source scene listed above rather than making local overrides inside an entry scene's `EditorLayout` instance. **F5** runs the full shared game. **F6** on a `*_station_preview.tscn` entry runs that station with the shared session. The saved source pages show example tickets/food; runtime content comes from the real session.

For ordering and roasting, move/resize the saved nodes and save the scene. The runtime adapter retains those geometry changes, rotation, scale and explicit label font-size changes while replacing sample text, food states and callbacks with live data. Images, text and invisible Button hit areas are separate controls in some parts of the original design: select the matching controls together when moving a complete card. Changing sample order text, visibility or sample duck colour does not change game rules. The live heat pointer uses the edited heat track bounds.

The existing preparation and serving scenes already contain editable controls and retain their existing adapters. This change does not redesign them or replace teammate artwork. The root canvas size and shared proportional fitting remain unchanged at runtime.

`res://tools/bake_station_layouts.gd` exports the baseline controls from the approved builders. It is a maintenance tool, not needed for normal editing or play. Back up scene changes before using it, since it rewrites both baseline scenes. `layout_key` and `layout_rect` metadata bind saved geometry to live controls; keep them when renaming nodes.

Verified on Windows with Godot 4.7.2 Standard: both saved source scenes contain editable controls before initialization; a moved node survives PackedScene serialization and live initialization; no duplicate editor preview remains during play; action callbacks and existing gameplay regressions pass. This is not a camera hardware or human playtest claim.

## 1 December integration check / 12 月 1 日整合检查

The shared header follows MiaJiao5's latest English-only UI. Change its navigation, camera, ticket-list and pause controls in `shift_game.gd`; the host hides the source scenes' duplicate controls. Navigation and ticket-list bounds are identical across ordering, roasting and cooking. Ordering has no camera action: its input is customer dialogue and mouse confirmation. Roasting and cooking share the camera slot; omitting that slot never shifts the ticket or pause buttons. Results expose pause and return only, so scoring cannot be interrupted by a station change. The cover retains its own start/help flow.

公共页头以 MiaJiao5 最新英文 UI 为准。导航、摄像头、订单列表和暂停控件在 `shift_game.gd` 统一调整；整合时隐藏源场景的重复控件。点单、烤炉、料理的导航和订单按钮使用相同坐标与尺寸。点单通过顾客对话与点击确认，不显示摄像头；烤炉和料理共用摄像头固定位置，省略它时订单和暂停按钮不移位。结算只提供暂停与返回，避免评分中途换站；封面保留自己的开始与帮助流程。

The updated header check sends mouse events to the ordering ticket-list and navigation buttons, checks that the ticket overlay blocks background navigation, and compares common control bounds across the three work areas. A separate serving check uses the shared pause button and verifies that the result timer stops and a pause window appears. These are automated checks, not a new human or camera test.

本轮页头检查通过鼠标事件打开点单订单列表、切换工作区，并验证弹窗阻止背景导航，以及三个工作区的公共控件尺寸和坐标相同。结算检查使用公共暂停按钮，验证评分计时停止且显示暂停弹窗。以上为自动检查，不作为新增真人试玩或相机验证。

On macOS / Godot 4.7.2, all thirteen game suites passed after integration. In the actual game window, I used mouse controls to accept and expand a ticket, switch stations, load/remove/slice the duck, add duck/scallion/cucumber/sauce, roll, complete the order and return. The result was 79 (ordering 38, roasting 100, preparation 100); other waiting tickets remained after returning. Pause/resume and the roasting ticket list were also clicked. The runtime log contained no script errors. This was assistant-operated checking, not another person's playtest or live-camera validation.

在 macOS／Godot 4.7.2 下，整合后十三组游戏检查通过。我在实际运行窗口用鼠标完成接单、展开展示、换站、放鸭／取鸭／片鸭、加入鸭肉／葱／黄瓜／酱、卷制、交付和返回，得分 79（点单 38、烤炉 100、料理 100），返回后仍保留其他待接订单。也实际点击暂停／继续及烤炉订单列表；运行日志无脚本错误。这是助手操作检查，不代替其他人试玩或真人摄像头验证。

编辑入口：点单 `res://scenes/shift/order_station.tscn`，烤炉 `res://scenes/roasting/roasting_station.tscn`。在入口场景中看到的 `EditorLayout` 是预览实例；调整源场景，不在入口中单独覆盖。移动整张卡时应一同选择图像、文字和对应按钮点击区。保留 `layout_key`、`layout_rect` 元数据；示例文字与示例食物不改变真实规则。
