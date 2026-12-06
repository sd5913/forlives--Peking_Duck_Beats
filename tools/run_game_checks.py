"""Run gameplay regressions with an explicitly installed Godot executable."""
import argparse
from pathlib import Path
import shutil
import subprocess
import sys

SCRIPTS = [
    'tests/test_order_manager.gd',
    'tests/test_order_station.gd',
    'tests/test_playable_shift.gd',
    'scenes/cooking_station/test_cooking_station.gd',
    'tests/test_shift_flow.gd',
    'tests/test_shift_udp.gd',
    'tests/test_shift_ui.gd',
    'tests/test_approved_order_ui.gd',
    'tests/test_preparation_handoff.gd',
    'tests/test_demo_feedback.gd',
    'tests/test_roasting_station.gd',
    'tests/test_shared_serving.gd',
    'tests/test_editable_layouts.gd',
    'tests/test_shift_audio.gd',
    'tests/test_title_screen.gd',
    'tests/test_guest_lifecycle.gd',
    'tests/test_main_header.gd',
    'tests/test_main_title_flow.gd',
    'tests/test_rhythm_integration.gd',
    'tests/test_roast_rhythm.gd',
    'tests/test_roast_auto_send.gd',
    'tests/test_hand_stroke.gd',
    'tests/test_cooking_motion.gd',
    'tests/test_cooking_motion_timing.gd',
    'tests/test_sauce_hold.gd',
    'tests/test_sauce_hold_ui.gd',
    'tests/test_motion_typography.gd',
    'tests/test_notice_typography.gd',
    'tests/test_right_hand_sample.gd',
    'tests/test_station_demo.gd',
    'tests/test_station_guide.gd',
    'tests/test_station_hint.gd',
    'tests/test_cooking_autostart.gd',
    'tests/test_camera_gate.gd',
    'tests/test_hand_proximity.gd',
    'tests/test_hand_preview_hold.gd',
    'tests/test_expired_notice.gd',
    'tests/test_scoring_modes.gd',
]


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--godot', default=shutil.which('godot') or shutil.which('Godot'))
    args = parser.parse_args()
    if not args.godot:
        parser.error('Provide --godot with the Godot 4.7.2 executable path.')
    root = Path(__file__).resolve().parents[1]
    for script in SCRIPTS:
        try:
            result = subprocess.run([args.godot, '--headless', '--max-fps', '60', '--path', str(root / 'game'),
                                     '--script', 'res://' + script],
                                    capture_output=True, text=True, timeout=90)
        except subprocess.TimeoutExpired as error:
            print('Timed out: ' + script)
            for captured in (error.stdout, error.stderr):
                if captured:
                    print(captured.decode('utf-8', errors='replace') if isinstance(captured, bytes) else captured)
            return 1
        output = result.stdout + result.stderr
        print(output.strip())
        if result.returncode or any(marker in output for marker in
                                    ('SCRIPT ERROR:', 'ERROR:', 'FAIL:', 'Assertion failed')):
            return 1
    python_checks = [root / 'tests' / 'test_shift_camera_side.py']
    for check in python_checks:
        if not check.exists():
            continue
        result = subprocess.run([sys.executable, str(check)], capture_output=True, text=True, timeout=60)
        print((result.stdout + result.stderr).strip())
        if result.returncode:
            return 1
    print('All {} Godot suites passed. This does not validate camera hardware or a human playtest.'.format(len(SCRIPTS)))
    return 0


if __name__ == '__main__':
    sys.exit(main())
