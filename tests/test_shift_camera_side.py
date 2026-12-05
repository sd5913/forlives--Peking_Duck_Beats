"""The camera worker must forward MediaPipe's handedness unchanged."""
import os
import sys
import unittest

sys.path.insert(0, os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "tools"))

from shift_camera import SideLatch, player_side, tracked_hand  # noqa: E402


class _Classification:
    def __init__(self, label):
        self.label = label


class _Handedness:
    def __init__(self, label):
        self.classification = [_Classification(label)] if label else []


class _Result:
    def __init__(self, hands, labels):
        self.multi_hand_landmarks = hands
        self.multi_handedness = [_Handedness(label) for label in labels]


class PlayerSideTests(unittest.TestCase):
    def test_label_is_already_the_players_side(self):
        # MediaPipe documents that handedness assumes a mirrored selfie frame, and
        # the worker flips every frame before inference. Swapping the label here
        # made the player's right hand arrive as "Left" and get rejected.
        self.assertEqual(player_side("Right"), "Right")
        self.assertEqual(player_side("Left"), "Left")

    def test_unknown_label_is_dropped(self):
        self.assertEqual(player_side(""), "")
        self.assertEqual(player_side("Something"), "")


class TrackedHandTests(unittest.TestCase):
    def test_no_hand(self):
        hand, label = tracked_hand(_Result([], []))
        self.assertIsNone(hand)
        self.assertEqual(label, "")

    def test_single_hand_keeps_its_label(self):
        marker = object()
        hand, label = tracked_hand(_Result([marker], ["Right"]))
        self.assertIs(hand, marker)
        self.assertEqual(label, "Right")

    def test_missing_handedness_still_yields_the_hand(self):
        marker = object()
        hand, label = tracked_hand(_Result([marker], []))
        self.assertIs(hand, marker)
        self.assertEqual(label, "")


class SideLatchTests(unittest.TestCase):
    def test_first_label_is_adopted_at_once(self):
        latch = SideLatch()
        self.assertEqual(latch.update("Right"), "Right")

    def test_single_flipped_frame_is_ignored(self):
        latch = SideLatch(hold=3)
        latch.update("Right")
        self.assertEqual(latch.update("Left"), "Right")
        self.assertEqual(latch.update("Right"), "Right")

    def test_a_real_switch_is_adopted_after_the_hold(self):
        latch = SideLatch(hold=3)
        latch.update("Right")
        self.assertEqual(latch.update("Left"), "Right")
        self.assertEqual(latch.update("Left"), "Right")
        self.assertEqual(latch.update("Left"), "Left")

    def test_missing_label_keeps_the_last_side(self):
        latch = SideLatch()
        latch.update("Right")
        self.assertEqual(latch.update(""), "Right")

    def test_reset_makes_the_next_label_authoritative(self):
        latch = SideLatch()
        latch.update("Right")
        latch.reset()
        self.assertEqual(latch.update("Left"), "Left")


if __name__ == "__main__":
    unittest.main()
