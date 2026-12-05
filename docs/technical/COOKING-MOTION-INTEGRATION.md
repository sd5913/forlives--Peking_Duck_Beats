# Cooking Station motion integration — 5 December 2026

This review branch starts from main `90eb00d` and ports Miami's backup fix
`0e1df31` (either-hand roasting, centred skeleton, responsive opening guide).
It retains the current web adapter and the earlier partial-stroke reset fix.
It does not replace main or change the published game automatically.

## Actions and completion points

| Action | Player movement | Completion point |
| --- | --- | --- |
| Place solid food | Either hand pinches thumb and index, lowers toward the pancake, releases | Thumb/index gap starts below 0.36 palm lengths; the palm lowers at least 0.40 lengths; gap opens above 0.62; at least 0.15 seconds |
| Spread sauce | Either hand grips an imaginary spoon and makes a small circle | At least 10 samples and 315 degrees of coherent rotation; radius 0.22–1.5 palm lengths; closes within 0.5 lengths; 0.35–2.8 seconds |
| Roll wrap | Both hands pinch the edges, fold inward, push down together | Initial separation at least 0.8 palm lengths; each hand moves inward at least 0.2 lengths, then each moves down at least 0.5; 0.25–2.8 seconds |

A palm length is landmark 0 (wrist) to 9 (middle knuckle). The palm centre is
landmarks 0, 5, 9, 13 and 17 averaged. Pinch uses landmarks 4 and 8.
X coordinates use the actual camera aspect ratio before measuring distances.
The apparent forward roll is measured as downward movement in the 2D image;
this implementation does not claim depth sensing.

A completed motion blocks further actions until hands open and 0.45 seconds
pass. Missing hands, ambiguous identity, a gap over 0.22 seconds, abrupt movement
over 1.8 palm lengths per sample, navigation, pause and modal interruptions
cancel partial recognition. Cooking actions use fresh samples only; the older
roasting preview may still hold its last pose briefly to avoid flicker.

## Existing game rules retained

- Roasting keeps the teammate's slap/chop implementation, three ducks, three cuts
  per duck and three automatically sent plates. No lift or turn replacement.
- Solid-food placement chooses the nearest unfinished chart note, including an
  unwanted ingredient. It never chooses from the recipe's missing ingredients.
- Sauce always sends action 5; rolling sends action 0. The original rhythm
  judge owns timing windows, wrong actions, exclusions, duplicates and incomplete
  wraps. The chart, music, score calculation and penalties are unchanged.
- Numeric camera poses no longer play Cooking Station. Keyboard 1–5 and Space,
  plus the six original invisible food/roll hit targets, remain available.
- Order Station remains mouse driven and does not request camera gestures.
- Webcam inference now supports two hands in both native and web workers. Only
  landmarks leave a worker; frames stay on the player's device.

## UI and assets

The contributor's original three card frames, titles, text positions and six
invisible mouse hit targets are retained. Only their gesture illustrations and
motion wording are replaced. The temporary added small buttons and new card
layout have been removed. The original Cooking Station ticket scene, ticket
adapter, roasting ticket and recipe/scoring code remain unchanged.

The motion illustrations come from the AI-assisted, team-tested independent
motion lab. Opening guides retain the teammate's centring fix. Web SystemFont
fallbacks try the existing bundled Bree Serif before symbol/math faces, so
missing desktop Georgia/Arial cannot turn ordinary English into math-font text.
No new font family or new artwork is added in this correction.

## Validation and remaining check

Automated game regressions cover original order/roast/cook/serve flow, both-hand
roasting, motion completion/reset and original penalties. Browser checks cover
two fresh hands, frame aspect, timestamps, camera lifecycle and stale-frame
rejection. Visual review covers cooking cards and centred opening guides at
1440×900, 960×540 and 800×900 windows.

These checks do not measure real webcam recognition accuracy. Teammates should
try the integrated cooking actions with each hand, confirm sauce/roll timing,
and report lighting/camera/frame-rate issues before mainline approval. The
independent motion-lab website remains a separate experiment.
