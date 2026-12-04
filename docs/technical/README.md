# Technical module

Current playable entry: `game/scenes/shift/shift_game.tscn`. See the [shared shift guide](SHIFT-FLOW.md) and [approved order UI integration](ORDER-UI-INTEGRATION.md). The workbench discussion below records the earlier foundation and is not the current launch guide.

当前可玩入口为 `game/scenes/shift/shift_game.tscn`，见[统一营业说明](SHIFT-FLOW.md)和[定稿点单接入](ORDER-UI-INTEGRATION.md)。下文工作台内容保留早期基础架构记录，运行请使用当前入口。


**14 November update:** GDD v1.0 now specifies Peking duck rolls. NEKO / JIN Minyi confirmed responsibility for ordering. The earlier ownership table below was a proposal for the herbal-workbench scaffold; it does not override this confirmed module assignment. See [order-station implementation and interface](ORDER-STATION.md). The original workbench geometry and other contributors' subscenes are preserved.

I chose **Godot 4.7.2 Standard, GDScript and Compatibility rendering** for the Windows and macOS versions of Peking Duck Beats. Godot is the engine; GDScript is the game scripting language. Go is not part of the stack. The [engine decision](../ENGINE-DECISION.md) records the pinned version and links to the official download.

## Why Godot for this game?

I started with the smallest playable version: one 2D workbench, one prescription, a few visible ingredient states, and feedback when an action starts, stops or finishes. The difficult part is making the order state and the player's next action readable while they work. I want us to adjust the layout, animations and feedback in an editor while keeping order rules in code. Godot's [dedicated 2D workflow](https://docs.godotengine.org/en/stable/tutorials/2d/index.html) fits that job, and the Standard build lets us use GDScript without adding a separate .NET setup.

Unity has a capable [2D workflow](https://docs.unity.com/en-us/engine/6000.6/manual/unity2d) and its [Input System](https://docs.unity3d.com/Packages/com.unity.inputsystem@1.11/manual/Actions.html) also separates actions from controls. I would prefer Unity if the team already had a usable Unity prototype, could build appreciably faster in C#, or needed a specific package that we had verified on both target platforms. I have not verified any of those advantages for this project. Starting both engines would split our limited time across two projects, so I chose one and pinned the version.

Pygame was a reasonable starting point when we were thinking in Python. I am keeping Python for isolated input experiments and tests. For the actual game, I prefer an editor where a teammate can adjust a workbench layout or animation without making the same change in Python code. This is a workflow decision; I did not benchmark the engines against each other.

## What the engine does and what the game owns

| Area | Where I put it |
| --- | --- |
| Workbench layout, pointer and keyboard bindings, animation and audio | Godot scenes, UI and [InputMap](https://docs.godotengine.org/en/stable/classes/class_inputmap.html) |
| Which order is active, whether an action is allowed, and what changes when it completes | GDScript game rules that consume named actions |
| Optional camera or other gesture input | An adapter that reports the same actions; any recognition, calibration and tracking-loss handling belong at that boundary |

For example, holding a key and a future gesture can both mean “start preparation.” The order logic needs to know that preparation started; it does not need the keycode or camera frames. The [input contract](../INPUT-ARCHITECTURE.md) describes how overlapping sources and interruptions behave. A gesture is not required to finish the first playable loop.

## Implementation and evidence

I verified the workbench on macOS with Godot 4.7.2 Standard. The project opened in a normal window with Compatibility rendering, and simulated mouse and keyboard events switched the mortar status. Windows launch and a desktop export are still to be checked. The [development notes](../DEVELOPMENT.md) cover the repository checks.

## Workbench layout and ownership

Import [game/project.godot](../../game/project.godot) in Godot 4.7.2 Standard and run the project. Click **Test input** or press **Tab** then **Enter** or **Space** to switch the mortar status.

The baseline uses a 960 × 540 reference viewport. Ingredients sit on the left, preparation in the centre, and orders above delivery on the right. This is a starting layout for integration and can change after review.

| Proposed owner | Files | First responsibility |
| --- | --- | --- |
| JIN Minyi | [workbench.tscn](../../game/scenes/workbench.tscn), [project.godot](../../game/project.godot) | Maintain the main scene, zone placement and shared project settings. Integrate subscenes and check the full workbench. |
| JIN Minyi / NEKO (confirmed 14 November) | [order_panel.tscn](../../game/scenes/order_panel.tscn), [order module](../../game/scenes/orders/order_station.tscn) | Own the GDD ordering module and its interface; preserve other scene boundaries. |
| ZHANGYan-Sybil | [ingredient_storage.tscn](../../game/scenes/ingredient_storage.tscn), [delivery_counter.tscn](../../game/scenes/delivery_counter.tscn) | Build ingredient and delivery interfaces inside their respective zones. |
| deadlytomatovo | [mortar.tscn](../../game/scenes/mortar.tscn), [mortar.gd](../../game/scenes/mortar.gd) | Build preparation feedback and keep the keyboard and mouse check working. |

I propose these assignments for the team to confirm. Contributors edit their subscenes in separate branches. I adjust instance positions in the workbench. Changes to a zone's footprint or to shared project settings go through the workbench owner.

## Serve and score integration / 出餐评分整合

See the [scoring integration notes](SERVE-SCORE-INTEGRATION.md) for Sybil's scoring design, the current program mapping, contribution attribution and unresolved demo differences.

[评分整合说明](SERVE-SCORE-INTEGRATION.md)记录 Sybil 的评分设计、当前程序对应关系、协作分工与待对齐的演示差异。

## Engineering standards

Use the [engineering standards](ENGINEERING-STANDARDS.md) for directory layout, naming, Godot metadata, Git and verification.
