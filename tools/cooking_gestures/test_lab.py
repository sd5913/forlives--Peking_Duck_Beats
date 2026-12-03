import time
import unittest
from lab import Lab, FLOW

class LabControls(unittest.TestCase):
    def test_switch_cancels_attempt_without_claiming_detection(self):
        lab=Lab(0)
        lab.attempt={'expected':'place','started':time.monotonic(),'source':'camera'}
        lab.control({'command':'select','action':'chop'})
        self.assertEqual(lab.results[-1]['outcome'],'cancelled')
        self.assertIsNone(lab.attempt)
        self.assertEqual(lab.snapshot()['events'],[])
    def test_no_trial_without_camera_frames(self):
        lab=Lab(0)
        with self.assertRaises(ValueError):lab.control({'command':'attempt'})
    def test_timeout_is_not_detection(self):
        lab=Lab(0)
        lab.attempt={'expected':'place','started':time.monotonic()-6,'source':'camera'}
        state=lab.snapshot()
        self.assertEqual(state['results'][-1]['outcome'],'no_detection')
        self.assertFalse(state['human_accuracy_verified'])
    def test_full_flow_does_not_skip_ducks_or_cuts(self):
        lab=Lab(0);lab.control({'command':'flow'})
        self.assertEqual(len(FLOW),24)
        self.assertEqual(sum(a=='chop' for a,_ in FLOW),9)
        for _ in range(len(FLOW)+3):lab.control({'command':'next'})
        self.assertEqual(lab.flow_step,len(FLOW)-1)
        self.assertEqual(lab.motion.action,'roll')
    def test_invalid_action_keeps_existing_selection(self):
        lab=Lab(0)
        with self.assertRaises(ValueError):lab.control({'command':'select','action':'999'})
        self.assertEqual(lab.motion.action,'place')
    def test_false_trigger_label_only_once(self):
        lab=Lab(0);lab.history=[{'action':'chop','source':'camera'}]
        lab.control({'command':'false_trigger'});lab.control({'command':'false_trigger'})
        self.assertEqual(len(lab.results),1)
        self.assertEqual(lab.results[0]['outcome'],'user_marked_false_trigger')

if __name__=='__main__':unittest.main()
