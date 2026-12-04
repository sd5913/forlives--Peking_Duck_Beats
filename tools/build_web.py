"""Export the existing Godot game and bundle browser-only camera dependencies."""
import argparse
from pathlib import Path
import shutil
import subprocess
import urllib.request

ROOT = Path(__file__).resolve().parents[1]
VISION = 'https://cdn.jsdelivr.net/npm/@mediapipe/tasks-vision@0.10.21/'
MODEL = 'https://storage.googleapis.com/mediapipe-models/hand_landmarker/hand_landmarker/float16/1/hand_landmarker.task'


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--godot', required=True)
    args = parser.parse_args()
    output = ROOT / 'build/web'
    output.mkdir(parents=True, exist_ok=True)
    subprocess.run([args.godot, '--headless', '--path', str(ROOT / 'game'), '--editor', '--import', '--quit'], check=True)
    subprocess.run([args.godot, '--headless', '--path', str(ROOT / 'game'), '--export-release', 'Web', str(output / 'index.html')], check=True)
    for name in ('camera.js', 'camera-worker.mjs', 'gesture-math.mjs', 'mobile.css'):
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
