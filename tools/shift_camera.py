"""Send finger counts and landmarks to the shared shift; the game owns action mapping.

Reuses the cooking contributor's landmark interpretation, not their station-specific
2/4 ingredient mapping. Coordinates stay on this computer and drive a skeleton preview.
"""
import json
import os
import socket
import sys
import time


def player_side(label):
    """Return the player's real side for MediaPipe's handedness label.

    MediaPipe already assumes a mirrored, selfie-style image when it labels
    handedness, and the worker flips every frame before inference. So the label
    is ALREADY the player's own side and must be forwarded unchanged. Swapping it
    here made the player's right hand arrive as "Left", which the roasting board
    (right-hand only) then threw away - the skeleton froze on its placeholder and
    no slap or chop could fire.
    """
    return label if label in ("Left", "Right") else ""


def tracked_hand(result):
    """Keep the first detected hand as the legacy roasting-preview sample.

    Both fresh hands are sent separately for Cooking Station's two-hand roll.
    Handedness is descriptive; either hand can drive the roasting board.
    """
    hands = result.multi_hand_landmarks or []
    if not hands:
        return None, ""
    label = ""
    groups = result.multi_handedness or []
    if groups and groups[0].classification:
        label = groups[0].classification[0].label
    return hands[0], label


class SideLatch:
    """Debounce the handedness label.

    A moving hand makes MediaPipe flip "Left"/"Right" for the odd frame. The game
    treats a disagreeing label as "no hand", so an unsmoothed flip blanks the
    skeleton mid-sweep. Hold the last confident label until a new one repeats.
    """

    def __init__(self, hold=3):
        self.hold = hold
        self._stable = ""
        self._pending = ""
        self._count = 0

    def update(self, label):
        if not label:
            return self._stable
        if label == self._pending:
            self._count += 1
        else:
            self._pending = label
            self._count = 1
        if not self._stable or self._count >= self.hold:
            self._stable = label
        return self._stable

    def reset(self):
        self._stable = ""
        self._pending = ""
        self._count = 0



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
        # A deep driver buffer keeps replaying stale frames after a stall, which the
        # player sees as the skeleton freezing and then jumping. Keep one in flight
        # and ask for 30 fps; both calls are hints and may be ignored by a backend.
        try:
            camera.set(cv2.CAP_PROP_BUFFERSIZE, 1)
            camera.set(cv2.CAP_PROP_FPS, 30)
        except Exception:
            pass
        send({"type": "status", "message": "Camera connected · show a stable gesture; lower hand between actions"})
        last_seen_at = 0.0
        last_sample = None
        side_latch = SideLatch()
        cv2.setNumThreads(2)
        # The skeleton has to follow the hand continuously, so both confidences sit
        # below MediaPipe's defaults: a fast slap sweeps the palm across the frame
        # and at 0.65/0.5 the tracker dropped it mid-stroke - which the player sees
        # as "it stops as soon as I move". Tunable on site, because a dim room needs
        # lower values than a bright one.
        detection_confidence = float(os.environ.get("MAGIC_KITCHEN_HAND_DETECT", "0.55"))
        tracking_confidence = float(os.environ.get("MAGIC_KITCHEN_HAND_TRACK", "0.45"))
        with mp.solutions.hands.Hands(max_num_hands=2, model_complexity=0,
                                      min_detection_confidence=detection_confidence,
                                      min_tracking_confidence=tracking_confidence) as hands:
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
                motion_hands = []
                for i, detected in enumerate(result.multi_hand_landmarks or []):
                    groups = result.multi_handedness or []
                    label_i = groups[i].classification[0].label if i < len(groups) and groups[i].classification else ""
                    motion_hands.append({"side": player_side(label_i), "points": [[round(p.x, 5), round(p.y, 5)] for p in detected.landmark]})
                number = -1
                points = []
                side = ""
                hand, label = tracked_hand(result)
                if hand is not None:
                    side = player_side(side_latch.update(label))
                    # finger_count is handedness-agnostic; it is handed the
                    # label only to match the preview orientation.
                    raw_count = finger_count(hand.landmark, label)
                    # Godot already applies a stability gate; avoid a second
                    # three-frame filter that delays rhythm actions.
                    number = raw_count
                    points = [[round(p.x, 5), round(p.y, 5)] for p in hand.landmark]
                    last_seen_at = time.monotonic()
                    last_sample = (number, points, side)
                elif last_sample is not None and time.monotonic() - last_seen_at < 0.22:
                    # Bridge brief tracking dropouts instead of blanking the skeleton.
                    # 0.22s only covers a few frames, so a real hand release still
                    # clears the preview (Godot holds its own 0.35s on top, fading).
                    number, points, side = last_sample
                else:
                    last_sample = None
                    side_latch.reset()
                send({"type": "sample", "number": number, "hand": points, "side": side, "hands": motion_hands, "aspect": frame.shape[1] / frame.shape[0], "timestamp": time.monotonic()})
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
