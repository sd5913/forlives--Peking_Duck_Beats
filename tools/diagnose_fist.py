"""Diagnostic: print the exact finger count the camera worker sees, frame by frame.

Run with the same Python that starts the game camera (see gesture-requirements.txt):

    python tools/diagnose_fist.py

Then:
  - Hold an OPEN hand -> expect "5"
  - Make a FIST      -> expect "0"
  - Hide your hand   -> expect "-1"

If a fist prints -1 (no hand), the gaming camera's detection threshold is too
strict for a closed fist. If it prints 0 here but the game still says
"show your hand", the problem is in the game-side networking, not recognition.
Press Ctrl+C to stop.
"""
import os
import sys
import time

import cv2
import mediapipe as mp
from gesture_geometry import finger_count


def main():
    index = int(os.environ.get("MAGIC_KITCHEN_CAMERA_INDEX", "0"))
    cap = cv2.VideoCapture(index, cv2.CAP_DSHOW if sys.platform == "win32" else cv2.CAP_ANY)
    if not cap.isOpened():
        print("Camera unavailable. Close other camera apps and try again.")
        return 1

    # Same detection settings as tools/shift_camera.py so results are comparable.
    detector = mp.solutions.hands.Hands(
        max_num_hands=1,
        model_complexity=0,
        min_detection_confidence=0.65,
        min_tracking_confidence=0.65,
    )
    print("Watching camera. Open hand=5, fist=0, no hand=-1. Ctrl+C to stop.")

    last_report = 0.0
    counts = {}
    try:
        while True:
            ok, frame = cap.read()
            if not ok:
                print("Frame read failed")
                break
            if frame.shape[1] > 480:
                h = max(1, round(frame.shape[0] * 480 / frame.shape[1]))
                frame = cv2.resize(frame, (480, h), interpolation=cv2.INTER_AREA)
            result = detector.process(cv2.cvtColor(frame, cv2.COLOR_BGR2RGB))
            number = -1
            detected = 0
            if result.multi_hand_landmarks:
                detected = len(result.multi_hand_landmarks)
                number = finger_count(result.multi_hand_landmarks[0].landmark)
            counts[number] = counts.get(number, 0) + 1
            if time.monotonic() - last_report >= 0.2:
                label = "FIST" if number == 0 else ("NO HAND" if number < 0 else str(number))
                print(f"  number={number:<3} {label:<8} hands_detected={detected}")
                last_report = time.monotonic()
    except KeyboardInterrupt:
        pass
    finally:
        detector.close()
        cap.release()
        print("\nCount distribution (number -> frames):", counts)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
