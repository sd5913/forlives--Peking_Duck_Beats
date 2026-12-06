# Browser playtest

The Web preset exports the same game, with browser camera input replacing the
desktop Python/UDP worker. The desktop camera path remains unchanged.

Open the published HTTPS link in Safari or Chrome. On a phone, rotate to landscape.
Tap Start Game, accept an order, then tap Start Camera and allow camera access.
Use touch for menus and the existing gestures for roasting and cooking. If a
messaging app's embedded browser cannot open the camera, open the link in Safari
or Chrome instead. A denied permission can be changed in that browser's site settings.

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
