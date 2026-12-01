# Roasting and slicing rhythm playtest — not final

This version divides the roasting station into two connected phases: **roasting** and **slicing**, with rhythm gameplay elements.

## Open the playtest

Download **all three** [part 1](roasting_playtest_part1.zip), [part 2](roasting_playtest_part2.zip) and [part 3](roasting_playtest_part3.zip). Extract all three into the **same folder**, combining their `roasting_rhythm_playtest` contents. These are ordinary ZIP archives containing complementary files. Import `roasting_rhythm_playtest/project.godot` in Godot 4.7.2 Standard and press F5.

Click **Start playtest** to play or **Watch demo** for a complete automatic demonstration: roasting → slicing → the existing ingredient rhythm playtest.

## Controls and changes

- **Roasting:** keys/gestures 1, 2 and 3 select the corresponding duck. The first cue turns it; the next cue removes it. Skin changes smoothly from light to golden and becomes burnt if left too long. Overcooking affects the score.
- **Slicing:** show/press **1** when the shrinking outer ring meets the fixed inner ring. Three cuts fill one round plate in successive radial thirds; **2** sends the full plate. The next duck and empty plate arrive automatically. Three plates lead into ingredient preparation.
- Separate carved-duck states show exposed meat cross-sections; a painted cleaver performs each cut. The cutting board is distinct from the table.
- Glowing approach rings, alignment flashes, expanding hit rings and small gold sparks provide timing feedback. Perfect, good, early, late and missed inputs receive different scores.
- Roasting and slicing share the selected 100 BPM music. Sample-accurate looping and playback-clock timing keep cues on the beat.
- Click the action cards or use number keys. **P** pauses, **R** restarts manually, **D** restarts automatic play. Camera input remains optional; camera dependencies/hardware are not verified on this computer.

The existing team navigation, tickets and card skins are reused. This is a separate experimental package; the shared game entry point is unchanged.

Validated locally: stage transitions, input locks, three cuts per plate, three-plate handoff, overcooking, timing grades, music looping and pause. Art generation and coding assistance were used for this prototype; see the included source credits.
