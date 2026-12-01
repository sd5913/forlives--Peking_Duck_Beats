# Rhythm gameplay playtest — not final

An experimental rhythm cooking mode for trying a new gameplay direction. This is a playtest, not the final version.

Download [the Godot playtest package](rhythm_cooking_playtest_not_final.zip), extract it, and import `rhythm_cooking_playtest/project.godot` in Godot 4.7.2 Standard. Press F5.

Click **Start playtest** to play, or **Watch demo** to preview automatic play. Follow the order ticket, catch required ingredients at the golden hit circle, skip unwanted ingredients, then roll on the fist cue. Use keys **1–5**, **Space** to roll, or click the gesture cards. **P** pauses; **R** restarts.

Includes three fixed orders, original 100 BPM test music, timing feedback, combo and results. Camera input setup is optional and is explained inside the package; actual camera hardware remains untested.

The component update adds a wood-and-brass rhythm track, a separate glowing hit target, neutral circular food notes, hit sparkles, ingredient flight, Perfect/Good and combo animation, quiet feedback sounds, and three single-whole-wrap results. Existing team navigation, tickets and three gesture cards are reused. Incoming notes have no correct/incorrect badges. Reusable scenes are in `components/`.

The existing shared game remains unchanged. This package is for testing the new gameplay only.
