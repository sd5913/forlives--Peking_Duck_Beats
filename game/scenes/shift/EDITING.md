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
