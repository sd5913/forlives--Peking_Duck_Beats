"""Send finger counts and landmarks to the shared shift; the game owns action mapping.

Reuses the cooking contributor's landmark interpretation, not their station-specific
2/4 ingredient mapping. Coordinates stay on this computer and drive a skeleton preview.
"""
import json
import os
import socket
import sys
import time


def select_left_hand(result):
    """Pick the player's left hand in MediaPipe's mirrored-camera convention."""
    for hand, handedness in zip(result.multi_hand_landmarks or [], result.multi_handedness or []):
        if handedness.classification and handedness.classification[0].label == "Left":
            return hand
    return None


def main():
    sock = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)

    def send(payload):
        sock.sendto(json.dumps(payload).encode("utf-8"), ("127.0.0.1", 4243))

    camera = None
    try:
        import cv2
        import mediapipe as mp
        from gesture_geometry import finger_count
        if not hasattr(mp, "solutions"):
            raise RuntimeError("Use the pinned MediaPipe version in gesture-requirements.txt")
        index = int(os.environ.get("MAGIC_KITCHEN_CAMERA_INDEX", "0"))
        backends = [cv2.CAP_DSHOW, cv2.CAP_MSMF] if sys.platform == "win32" else [cv2.CAP_ANY]
        first_frame = None
        for backend in backends:
            camera = cv2.VideoCapture(index, backend)
            if camera.isOpened():
                ok, first_frame = camera.read()
                if ok:
                    break
            camera.release()
            first_frame = None
        if first_frame is None:
            raise RuntimeError("Camera unavailable: close other camera apps and allow desktop camera access in Windows Settings")
        send({"type": "status", "message": "Camera connected · show a stable gesture; lower hand between actions"})
        last_seen_at = 0.0
        last_sample = None
        cv2.setNumThreads(2)
        with mp.solutions.hands.Hands(max_num_hands=1, model_complexity=0,
                                      min_detection_confidence=0.65,
                                      min_tracking_confidence=0.65) as hands:
            while True:
                if first_frame is not None:
                    ok, frame = True, first_frame
                    first_frame = None
                else:
                    ok, frame = camera.read()
                if not ok:
                    raise RuntimeError("Camera frame unavailable; use mouse/keyboard")
                frame = cv2.flip(frame, 1)
                # Limit inference size; preview uses normalized landmarks.
                if frame.shape[1] > 480:
                    height = max(1, round(frame.shape[0] * 480 / frame.shape[1]))
                    frame = cv2.resize(frame, (480, height), interpolation=cv2.INTER_AREA)
                result = hands.process(cv2.cvtColor(frame, cv2.COLOR_BGR2RGB))
                number = -1
                points = []
                side = ""
                hand = select_left_hand(result)
                if hand is not None:
                    side = "Left"
                    raw_count = finger_count(hand.landmark, side)
                    # Godot already applies a stability gate; avoid a second
                    # three-frame filter that delays rhythm actions.
                    number = raw_count
                    points = [[round(p.x, 5), round(p.y, 5)] for p in hand.landmark]
                    last_seen_at = time.monotonic()
                    last_sample = (number, points, side)
                elif last_sample is not None and time.monotonic() - last_seen_at < 0.08:
                    # Suppress brief tracking dropouts without masking a real hand release.
                    number, points, side = last_sample
                else:
                    last_sample = None
                send({"type": "sample", "number": number, "hand": points, "side": side})
        return 0
    except Exception as error:
        send({"type": "status", "message": str(error)})
        print(error, file=sys.stderr)
        return 1
    finally:
        send({"type": "sample", "number": -1})
        if camera is not None:
            camera.release()
        if "cv2" in locals():
            cv2.destroyAllWindows()
        sock.close()


if __name__ == "__main__":
    raise SystemExit(main())
