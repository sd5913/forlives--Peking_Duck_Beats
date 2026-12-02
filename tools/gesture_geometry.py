"""Hand-relative 2D finger counting for the shared camera worker."""
import math


def finger_count(points, handedness=None):
    # Project onto the wrist-to-middle-knuckle axis, independent of camera roll.
    wrist, middle = points[0], points[9]
    ax, ay = middle.x - wrist.x, middle.y - wrist.y
    palm = math.hypot(ax, ay)
    if palm < 1e-5:
        return -1
    ax, ay = ax / palm, ay / palm

    def distance(a, b):
        return math.hypot(points[a].x - points[b].x, points[a].y - points[b].y)

    extended = 0
    for tip, pip, mcp in ((8, 6, 5), (12, 10, 9), (16, 14, 13), (20, 18, 17)):
        projection = (points[tip].x - points[pip].x) * ax + (points[tip].y - points[pip].y) * ay
        if projection > palm * 0.12 and distance(tip, 0) > distance(pip, 0) + palm * 0.08 and distance(tip, mcp) > distance(pip, mcp) + palm * 0.12:
            extended += 1

    # Thumb extends away from the palm, not necessarily upwards or leftwards.
    tip_to_little = distance(4, 17)
    joint_to_little = distance(3, 17)
    tip_to_index = distance(4, 5)
    # The game depicts 1–4 using index through little finger. An untucked
    # thumb must not turn a one-finger gesture into two; count it only when
    # all four other fingers are raised for the open-hand gesture 5.
    if extended == 4 and tip_to_little > joint_to_little + palm * 0.12 and tip_to_index > palm * 0.48:
        extended = 5
    return extended
