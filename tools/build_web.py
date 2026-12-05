"""Export the existing Godot game and bundle browser-only camera dependencies."""
import argparse
from contextlib import contextmanager
import hashlib
import os
from pathlib import Path
import re
import shutil
import subprocess
import urllib.request

ROOT = Path(__file__).resolve().parents[1]
VISION = 'https://cdn.jsdelivr.net/npm/@mediapipe/tasks-vision@0.10.21/'
MODEL = 'https://storage.googleapis.com/mediapipe-models/hand_landmarker/hand_landmarker/float16/1/hand_landmarker.task'


@contextmanager
def web_texture_settings():
    """Compress GPU textures for phones without changing source art or atlas coordinates."""
    originals = {}
    project = ROOT / 'game/project.godot'
    originals[project] = project.read_bytes()
    settings = project.read_text(encoding='utf-8')
    settings = settings.replace('[rendering]', '[rendering]\ntextures/vram_compression/import_s3tc_bptc=true\ntextures/vram_compression/import_etc2_astc=true', 1)
    settings += '\n[autoload]\nWebFontCompat="*res://scenes/web_support/font_compat.gd"\n'
    project.write_text(settings, encoding='utf-8')
    # Text presentation selectors are not separate visible symbols. Some mobile
    # font shapers otherwise show FE0E as a second missing-glyph box.
    for path in (ROOT / 'game/scenes').rglob('*'):
        if path.suffix not in ('.gd', '.tscn', '.tres'):
            continue
        text = path.read_text(encoding='utf-8')
        if '\ufe0e' in text or '\ufe0f' in text:
            originals[path] = path.read_bytes()
            path.write_text(text.replace('\ufe0e', '').replace('\ufe0f', ''), encoding='utf-8')
    for path in (ROOT / 'game/assets').rglob('*.import'):
        text = path.read_text(encoding='utf-8')
        if 'importer="texture"' not in text:
            continue
        originals[path] = path.read_bytes()
        text = re.sub(r'^compress/mode=\d+', 'compress/mode=2', text, flags=re.M)
        path.write_text(text, encoding='utf-8')
    try:
        yield
    finally:
        for path, content in originals.items():
            path.write_bytes(content)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--godot', required=True)
    parser.add_argument('--debug', action='store_true', help='Keep assertions for local browser audits')
    args = parser.parse_args()
    output = ROOT / 'build/web'
    output.mkdir(parents=True, exist_ok=True)
    revision = os.environ.get('GITHUB_SHA') or hashlib.sha256(Path(__file__).read_bytes()).hexdigest()
    exported_html = output / ('play-' + revision[:10] + '.html')
    with web_texture_settings():
        subprocess.run([args.godot, '--headless', '--path', str(ROOT / 'game'), '--editor', '--import', '--quit'], check=True)
        export_mode = '--export-debug' if args.debug else '--export-release'
        subprocess.run([args.godot, '--headless', '--path', str(ROOT / 'game'), export_mode, 'Web', str(exported_html)], check=True)
    if not exported_html.is_file():
        raise RuntimeError('Godot did not produce a Web build')
    # Version the adapter as well as the Godot pack. A cached one-hand worker
    # has no fresh `hands` field and cannot drive the new cooking recogniser.
    camera_name = 'camera-' + revision[:10] + '.js'
    html = exported_html.read_text(encoding='utf-8').replace('camera.js', camera_name)
    exported_html.write_text(html, encoding='utf-8')
    (output / 'index.html').write_text(html, encoding='utf-8')
    camera = (ROOT / 'web/camera.js').read_text(encoding='utf-8').replace('__MK_BUILD_REVISION__', revision[:10])
    (output / camera_name).write_text(camera, encoding='utf-8')
    for name in ('camera-worker.mjs', 'gesture-math.mjs', 'mobile.css'):
        shutil.copyfile(ROOT / 'web' / name, output / name)
    vendor = output / 'vendor'
    (vendor / 'wasm').mkdir(parents=True, exist_ok=True)
    files = ['vision_bundle.cjs', 'wasm/vision_wasm_internal.js', 'wasm/vision_wasm_internal.wasm',
             'wasm/vision_wasm_nosimd_internal.js', 'wasm/vision_wasm_nosimd_internal.wasm']
    for name in files:
        destination = vendor / ('vision_bundle.js' if name == 'vision_bundle.cjs' else name)
        if not destination.exists():
            urllib.request.urlretrieve(VISION + name, destination)
    if not (vendor / 'hand_landmarker.task').exists():
        urllib.request.urlretrieve(MODEL, vendor / 'hand_landmarker.task')
    (output / '.nojekyll').touch()
    print('Web build ready:', output)


if __name__ == '__main__':
    main()


