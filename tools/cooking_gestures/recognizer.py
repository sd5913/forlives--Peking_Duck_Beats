"""Experimental cooking motions. No game imports and no camera dependency.

Thresholds are trial values, not measured recognition accuracy. A task context
is mandatory: classify a motion, never guess an ingredient from finger count.
"""
from collections import deque
from dataclasses import dataclass
import math

ACTIONS = ('turn', 'lift', 'chop', 'place', 'spread', 'roll')

@dataclass(frozen=True)
class Hand:
    side: str
    x: float
    y: float
    size: float
    pinch: float
    grip: bool
    angle: float

def extract(points, side, aspect=1.0):
    if len(points) != 21 or not all(len(p) >= 2 and all(math.isfinite(v) for v in p) for p in points):
        return None
    p = [(v[0] * aspect, v[1]) for v in points]
    dist = lambda a, b: math.dist(p[a], p[b])
    size = dist(0, 9)
    if not .025 <= size <= .8:
        return None
    center = tuple(sum(p[i][d] for i in (0, 5, 9, 13, 17)) / 5 for d in (0, 1))
    folded = sum(dist(tip, 0) < dist(pip, 0) * 1.12 for tip, pip in ((8,6),(12,10),(16,14),(20,18)))
    return Hand(side, *center, size, dist(4,8)/size, folded >= 3,
                math.atan2(p[17][1]-p[5][1], p[17][0]-p[5][0]))

class Recognizer:
    def __init__(self):
        self.action = 'place'
        self.reset()

    def reset(self):
        self.path = deque(maxlen=150)
        self.anchor = None
        self.previous = None
        self.pinched = False
        self.folded = False
        self.locked = False
        self.rest = 0.0
        self.last_time = None
        self.last_emit = -100.0
        self.home = None
        self.identity = None
        self.hand_origins = None
        self.progress = 0.0
        self.status = 'Show your hand and hold still briefly'

    def select(self, action):
        if action not in ACTIONS:
            raise ValueError('Unknown cooking motion')
        self.action = action
        self.reset()

    def _cancel(self, message):
        self.reset()
        self.status = message
        return None

    def update(self, hands, now):
        if not math.isfinite(now):
            return self._cancel('Invalid timestamp; reset')
        if self.last_time is not None and (now <= self.last_time or now-self.last_time > .22):
            return self._cancel('Tracking gap; start a fresh motion')
        dt = min(.1, now-self.last_time) if self.last_time is not None else 0
        self.last_time = now
        if len(hands) != (2 if self.action == 'roll' else 1):
            return self._cancel('Show both hands' if self.action == 'roll' else 'Show one hand')
        if any(h.size <= 0 or not all(math.isfinite(v) for v in (h.x,h.y,h.size,h.pinch,h.angle)) for h in hands):
            return self._cancel('Invalid hand geometry')
        hands = sorted(hands, key=lambda h:h.x)
        identity = tuple(h.side for h in hands)
        if len(set(identity)) != len(identity):
            return self._cancel('Hand identity ambiguous; separate your hands')
        if self.identity is not None and identity != self.identity:
            return self._cancel('Hand changed; start again')
        self.identity = identity
        h = hands[0]
        center = (sum(v.x for v in hands)/len(hands), sum(v.y for v in hands)/len(hands))
        size = sum(v.size for v in hands)/len(hands)
        if self.previous is not None:
            travel = math.dist(center,self.previous)/size
            if travel > 1.8:
                return self._cancel('Tracking jumped; start again')
            self.rest = self.rest+dt if travel < .10 else 0
        self.previous = center
        closed = all(v.pinch < .36 for v in hands)
        opened = all(v.pinch > .62 for v in hands)
        if self.locked:
            release = opened if self.action in ('lift','place','roll') else self.rest >= .22
            if self.action == 'chop':
                release = self.home is not None and center[1] < self.home + .18*size
            if now-self.last_emit > .45 and release:
                self.reset()
                self.status = 'Ready for a new motion'
            else:
                self.status = 'Completed; release / return before repeating'
            return None
        if self.anchor is None:
            if self.action in ('place','lift','roll') and not closed:
                self.status = 'Pinch thumb and index finger' if self.action != 'roll' else 'Pinch both wrap edges'
                return None
            if self.action in ('turn','chop','spread') and not (h.grip or closed):
                self.status = 'Loosely grip the imaginary handle'
                return None
            self.anchor = (center, size, now, h.angle, abs(hands[-1].x-hands[0].x))
            self.pinched = closed
            self.hand_origins = [(v.x, v.y) for v in hands]
            self.status = 'Grip detected; begin the cooking motion'
            return None
        origin, scale, begin, angle, gap = self.anchor
        elapsed = now-begin
        if elapsed > 3.0:
            return self._cancel('Motion timed out; try one clear motion')
        dx, dy = (center[0]-origin[0])/scale, (center[1]-origin[1])/scale
        self.path.append((now, center[0],center[1],h.angle))
        done = False
        if self.action == 'place':
            self.progress = min(1.0,max(0,dy)/.40)
            self.status = 'Move down toward the pancake, then release'
            done = opened and dy >= .40 and elapsed >= .15
            if opened and not done:
                return self._cancel('Released before moving down; try again')
        elif self.action == 'lift':
            self.progress = min(1,max(0,-dy)/.65)
            self.status = 'Keep pinching and lift upward'
            done = closed and -dy >= .65 and elapsed >= .15
            if opened:
                return self._cancel('Grip released before lifting')
        elif self.action == 'chop':
            self.progress = min(1,max(0,dy)/.65)
            self.status = 'Short downward cut; raise back after each cut'
            done = h.grip and dy >= .65 and abs(dx) < .65 and .12 <= elapsed <= 1.2
        elif self.action == 'turn':
            angles = [angle]+[v[3] for v in self.path]
            turn = sum(math.atan2(math.sin(b-a),math.cos(b-a)) for a,b in zip(angles,angles[1:]))
            self.progress = min(1,abs(turn)/math.radians(55))
            self.status = 'Twist the imaginary duck hook; keep wrist in view'
            done = (h.grip or closed) and abs(turn) >= math.radians(55) and .18 <= elapsed <= 1.8 and math.hypot(dx,dy) < 1.3
        elif self.action == 'spread':
            if not (h.grip or closed):
                return self._cancel('Keep holding the imaginary spoon')
            pts = [(v[1],v[2]) for v in self.path]
            if len(pts) >= 10:
                cx=(max(p[0] for p in pts)+min(p[0] for p in pts))/2
                cy=(max(p[1] for p in pts)+min(p[1] for p in pts))/2
                radii=[math.hypot(x-cx,y-cy)/scale for x,y in pts]
                angles=[math.atan2(y-cy,x-cx) for x,y in pts]
                steps=[math.atan2(math.sin(b-a),math.cos(b-a)) for a,b in zip(angles,angles[1:])]
                sweep=abs(sum(steps))
                coherence=sweep/max(1e-6,sum(abs(v) for v in steps))
                self.progress=min(1,sweep/(math.pi*1.75))
                done = (.35 <= elapsed <= 2.8 and .22 < sum(radii)/len(radii) < 1.5
                        and min(radii) > .10 and max(radii)/max(.01,min(radii)) < 3
                        and sweep > math.pi*1.75 and coherence > .82
                        and math.dist(pts[0],pts[-1])/scale < .5)
            self.status = 'Draw one small circle with the spoon hand'
        elif self.action == 'roll':
            if not closed:
                return self._cancel('Keep both edges pinched until the push finishes')
            if gap < .8*scale:
                return self._cancel('Begin with hands separated at the wrap edges')
            left_in = (hands[0].x-self.hand_origins[0][0])/scale
            right_in = (self.hand_origins[1][0]-hands[1].x)/scale
            inward = 2*min(left_in,right_in)
            push = min((v.y-origin[1])/scale for v,origin in zip(hands,self.hand_origins))
            self.folded = self.folded or inward >= .40
            self.progress = .5*min(1,max(0,inward)/.40)+(.5*min(1,max(0,push)/.50) if self.folded else 0)
            self.status = 'Fold edges inward' if not self.folded else 'Edges folded; push forward and slightly down together'
            done = self.folded and push >= .50 and .25 <= elapsed <= 2.8
        if done:
            self.locked = True
            self.last_emit = now
            self.home = origin[1]
            self.progress = 1.0
            self.status = 'Motion complete'
            return {'action': self.action, 'timestamp':now, 'duration':round(elapsed,3)}
        return None
