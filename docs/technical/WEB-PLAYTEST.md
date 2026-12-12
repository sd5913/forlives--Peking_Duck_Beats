# Browser playtest

The Web preset exports the same game, with browser camera input replacing the
desktop Python/UDP worker. The desktop camera path remains unchanged.

Open the [online game](https://sd5913.github.io/forlives--Peking_Duck_Beats/) in Safari or Chrome. On a phone, rotate to landscape. The [first-order walkthrough](../../README.md#start-your-first-order--开始第一单) follows the on-screen buttons from the title screen to **Start roast**. Keep the camera on for roasting, including when using keyboard controls.

If a messaging app’s embedded browser cannot open the camera, open the link in Safari or Chrome. If you denied camera access, change the permission in the browser’s site settings and return to **Start Camera**. To review without a camera, open the [serving score screen](../images/guests/customer_2_result.png) and [test results](../assessment/FINAL-REVIEW-2026-12-06.md#validation--实际检查).

Video and hand recognition stay on the player's device. The site requests video
only, never microphone access, and closes camera tracks when the page exits. The
model and pinned MediaPipe runtime are downloaded during build and served alongside
the game, rather than loaded from third-party CDNs during play.

## Build and publish

Use Godot 4.7.2 with its official Web export templates, then run:

```sh
python tools/build_web.py --godot /path/to/godot
python -m http.server 8000 --directory build/web
```

Localhost allows camera access on the same computer. A phone needs the public
HTTPS deployment, not an HTTP LAN address. In repository Settings > Pages select
GitHub Actions. The Publish web playtest workflow builds and deploys the site.
Web exports use a single thread so hosting does not need cross-origin-isolation
headers. Camera inference runs in a separate Web Worker to avoid blocking rhythm input.

## Validation limits

Automated game tests cannot validate a person's gestures or every phone's camera
and WebGL support. Before presenting, test the final public URL on the actual
phones, including permission refusal/retry, either-hand slap/chop,
duck pinch, 1–3 sides, sustained sauce, two-hand finger curls, audio timing, and returning from another browser tab.

## Dependencies

Browser recognition uses Google's MediaPipe Tasks Vision 0.10.21 (Apache 2.0)
and Hand Landmarker model v1, alongside the existing Godot game and credited art.
