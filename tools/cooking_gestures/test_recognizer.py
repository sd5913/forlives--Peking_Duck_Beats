"""Synthetic trajectories exercise rules, not human recognition accuracy."""
import math
import unittest
from recognizer import Hand, Recognizer, extract

def hand(x=0,y=0,pinch=.2,grip=True,angle=0,side='Left',size=1):
    return Hand(side,x,y,size,pinch,grip,angle)

class Motions(unittest.TestCase):
    def trajectory(self,action,frames):
        r=Recognizer();r.select(action)
        events=[]
        for i,hands in enumerate(frames):
            e=r.update(hands,i*.04)
            if e: events.append(e)
        return r,events
    def test_place_requires_release_after_downward_transport(self):
        frames=[[hand(y=i*.05)] for i in range(12)]+[[hand(y=.55,pinch=.8)]]*10
        r,e=self.trajectory('place',frames)
        self.assertEqual(len(e),1);self.assertEqual(e[0]['action'],'place')
    def test_no_placement_for_static_number_or_early_release(self):
        for frames in ([[hand(pinch=.8,grip=False)]]*30,[[hand()]]*5+[[hand(pinch=.8)]]*15):
            self.assertEqual(self.trajectory('place',frames)[1],[])
    def test_lift_requires_upward_closed_pinch(self):
        self.assertEqual(len(self.trajectory('lift',[[hand(y=-i*.06)] for i in range(20)])[1]),1)
        self.assertEqual(self.trajectory('lift',[[hand(y=i*.06)] for i in range(20)])[1],[])
    def test_chop_down_not_up_and_repeated_hold_not_counted(self):
        frames=[[hand(y=i*.06)] for i in range(14)]+[[hand(y=.8)]]*15
        r,e=self.trajectory('chop',frames);self.assertEqual(len(e),1)
        self.assertEqual(self.trajectory('chop',[[hand(y=-i*.06)] for i in range(25)])[1],[])
    def test_turn_grip_rotation_not_translation(self):
        self.assertEqual(len(self.trajectory('turn',[[hand(angle=i*.08)] for i in range(18)])[1]),1)
        self.assertEqual(self.trajectory('turn',[[hand(x=i*.03)] for i in range(18)])[1],[])
    def test_spoon_circle_not_a_line(self):
        frames=[[hand(x=.5*math.cos(i*2*math.pi/35),y=.5*math.sin(i*2*math.pi/35))] for i in range(38)]
        self.assertEqual(len(self.trajectory('spread',frames)[1]),1)
        self.assertEqual(self.trajectory('spread',[[hand(x=i*.04)] for i in range(38)])[1],[])
    def test_roll_needs_two_hands_fold_then_push(self):
        frames=[]
        for i in range(30):
            inward=min(i*.025,.28);down=max(0,(i-12)*.045)
            frames.append([hand(x=-1+inward,y=down,side='Left'),hand(x=1-inward,y=down,side='Right')])
        self.assertEqual(len(self.trajectory('roll',frames)[1]),1)
        self.assertEqual(self.trajectory('roll',[[hand()]]*40)[1],[])
        straight=[[hand(x=-1,y=i*.04),hand(x=1,y=i*.04,side='Right')] for i in range(30)]
        self.assertEqual(self.trajectory('roll',straight)[1],[])
    def test_one_moving_hand_cannot_roll_for_both(self):
        frames=[[hand(x=-1+min(i*.05,.7),y=i*.04),hand(x=1,side='Right')] for i in range(30)]
        self.assertEqual(self.trajectory('roll',frames)[1],[])
    def test_tracking_loss_and_identity_switch_cancel(self):
        r=Recognizer();r.select('place');r.update([hand()],0);r.update([], .04)
        self.assertIsNone(r.update([hand(y=.8,pinch=.8)],.08))
        r.select('lift');r.update([hand()],1)
        self.assertIsNone(r.update([hand(y=-.8,side='Right')],1.16))
    def test_stale_frames_and_jumps_do_not_complete(self):
        r=Recognizer();r.select('lift');r.update([hand()],0)
        self.assertIsNone(r.update([hand(y=-1)],.6))
        r.select('lift');r.update([hand()],1)
        self.assertIsNone(r.update([hand(y=-3)],1.04))
    def test_context_change_clears_partial_motion(self):
        r=Recognizer();r.select('place');r.update([hand()],0)
        r.select('lift');self.assertIsNone(r.update([hand(y=.8,pinch=.8)],.2))
    def test_geometry_rejects_invalid_landmarks(self):
        self.assertIsNone(extract([], 'Left'))
        self.assertIsNone(extract([[0,0,0]]*21,'Left'))
        self.assertIsNone(extract([[float('nan'),0,0]]*21,'Left'))
    def test_no_idle_false_positive_in_any_context(self):
        for action in ('turn','chop','spread','place','lift'):
            self.assertEqual(self.trajectory(action,[[hand()]]*75)[1],[],action)

if __name__=='__main__': unittest.main()
