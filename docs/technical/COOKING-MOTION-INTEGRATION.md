# Cooking input integration — 5 December 2026

## Final mapping agreed with the team

| Chart item | Camera input | Trigger | Keyboard fallback |
| --- | --- | --- | --- |
| Duck | Thumb/index pinch | Two consecutive closed-pinch samples after an open hand; no dragging or release step | D |
| Hawthorn | One finger | Fresh stable pose for 0.06 seconds | 1 |
| Scallion | Two fingers | Fresh stable pose for 0.06 seconds | 2 |
| Cucumber | Three fingers | Fresh stable pose for 0.06 seconds | 3 |
| Sauce | Grip an imaginary spoon and keep spreading | A short straight slide starts the head; continue moving to the 0.6-second tail. Early stop breaks the hold; sauce and score are awarded only at the tail | Hold S |
| Roll | Keep both palms in view; curl the fingers downward | Both hands first show at least three extended fingers, then at least two fingers bend on each hand for two fresh frames. No palm movement, pinch, or downward push. Hands merely appearing or moving toward each other do not trigger it | Space |

The original six invisible click targets still add the same ingredients; the sauce target now uses mouse down/up as a true hold. Chart
notes and existing card art now show the same mapping above. The live hand
preview uses tracked landmarks and its status line describes the current input;
it no longer announces old 1–5/fist cooking controls. Roasting retains Miami's
either-hand slap/chop, three ducks, nine cuts and three automatic plates.

## Recognition, chart and score

Ingredient IDs inside the existing recipe/chart remain unchanged. A side pose
is explicitly mapped: camera 1→hawthorn ID 2, camera 2→scallion ID 3, camera
3→cucumber ID 4. Duck pinch always means duck ID 1; spoon means sauce ID 5;
two-hand finger curl means roll ID 0. These never select a missing recipe ingredient for the
player. Wrong side poses, unwanted ingredients, missing food, and off-beat input
still go through the original judge and penalties.

The upcoming chart cue arms its input type. Side finger poses cannot accidentally
trigger duck, sauce or roll; a single fist cannot roll. Fresh capture timestamps,
not replayed preview frames, drive motion recognition and side-pose stability.
A >0.22 second tracking gap cancels partial input. Holding a completed gesture
does not repeat it. A short release/rest rearms it. Pause, navigation and modal
boundaries reset partial input.

At 15/30/60 FPS, the synthetic full camera-to-chart test exercises duck pinch,
1/3/2 side poses on the 100 BPM chart, a sustained sauce HOLD and a two-hand finger curl.
It completes with no misses and the original score. Additional 0.15 second
simulated delivery delay cases still complete, with the original Good/Perfect
rules. This measures algorithmic timing, not webcam hardware latency or human
recognition accuracy. A real team webcam playtest remains necessary.

The former trial's lower/release and fold-then-push rules
were not suitable as immediate rhythm inputs. They are not the formal game's current point controls. Sauce deliberately uses a sustained long note, not a point; its head uses the team’s wider motion window and its tail requires continuous input. The separate six-action lab remains an earlier experiment.

## UI scope and web delivery

The original Cooking Station card frames, titles, positions and invisible hit
targets are retained. Added small visible buttons and replacement card layouts
were removed. The original ticket positions and roasting ticket code are retained; the sauce name uses two lines to clear its checkbox. Only gesture images, input wording, cue badges and the existing camera
feedback are updated. No new layout or font family is introduced.

Notices and generic controls use bundled Bree Serif directly. Web symbol fallbacks are isolated to labels that need them. The web export versions both the Godot pack and camera adapter,
and the adapter versions its worker URL. This prevents a cached old one-hand
worker, which sends only finger counts, from being mixed with the new input
receiver. Restart Camera is required after updating an already-running native
camera process. Frames stay on the player's device.

Simulation geometry: the two-hand input uses a palm-facing mirrored left/right pair (thumbs point inward in selfie view), rather than two copies of one hand. The preview regression checks opposite palm chirality and thumb direction. The camera-to-chart test also reverses the entire input horizontally to verify the finger-curl judge is invariant to mirroring. This validates synthetic geometry, not real-camera palm orientation accuracy.

Final audit (6 December): ingredient and roll cues, HOLD tails and repeated cycles use the 100 BPM beat grid. Every accepted sauce input sustains a full 0.6 seconds from its actual start, including early/late heads; visible shrink and sauce progress use the same start time. The gesture windows and ingredient pattern remain the team’s values.
