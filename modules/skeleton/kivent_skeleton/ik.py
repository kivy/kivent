"""Where the bones of a Rigby2D character are at a time of a move.

With IK, a bone reaches for a target: you move the target of a foot, and the
leg follows. KivEnt only knows bones that turn. So we work out how far every
bone is turned, and KivEnt gets the finished angles.

The rules of IK are those of Rigby2D (src/core/pose.js), so that a leg bends in
the same way.
"""
# The license of Rigby2D (https://github.com/jaisurya-dev-art/rigby2d):
#
# MIT License
#
# Copyright (c) 2026 jaisurya-dev-art
#
# Permission is hereby granted, free of charge, to any person obtaining a copy
# of this software and associated documentation files (the "Software"), to deal
# in the Software without restriction, including without limitation the rights
# to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
# copies of the Software, and to permit persons to whom the Software is
# furnished to do so, subject to the following conditions:
#
# The above copyright notice and this permission notice shall be included in all
# copies or substantial portions of the Software.
#
# THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
# IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
# FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
# AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
# LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
# OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
# SOFTWARE.
import math

IK = dict(mix=1, softness=0, bendPositive=True)


def curve(times, values, handles, t):
    """A value between two keys. Without handles, it is a straight line."""
    (t1, t2), (v1, v2) = times, values
    if not handles:
        return v1 + (v2 - v1) * (t - t1) / (t2 - t1)
    x1, y1, x2, y2 = handles

    def bezier(s, a, b, c, d):
        r = 1 - s
        return (r * r * r * a + 3 * r * r * s * b + 3 * r * s * s * c
                + s * s * s * d)

    low, high = 0, 1
    for _ in range(30):
        s = (low + high) / 2
        if bezier(s, t1, x1, x2, t2) < t:
            low = s
        else:
            high = s
    return bezier(s, v1, y1, y2, v2)


def value_at(keys, field, t, index=0):
    """The value of a timeline. Before the first key, nothing is changed."""
    if not keys or t < keys[0].get('time', 0):
        return 0
    for a, b in zip(keys, keys[1:]):
        t1, t2 = a.get('time', 0), b.get('time', 0)
        if t1 <= t < t2:
            how = a.get('curve')
            if how == 'stepped':
                return a.get(field, 0)
            handles = how[4 * index:4 * index + 4] if how else None
            return curve((t1, t2), (a.get(field, 0), b.get(field, 0)),
                         handles, t)
    return keys[-1].get(field, 0)


def ik_at(ik, keys, t):
    """Mix, softness and bend of an IK at a time"""
    if not keys or t < keys[0].get('time', 0):
        return {**IK, **{key: ik[key] for key in IK if key in ik}}
    i = max(i for i, key in enumerate(keys) if key.get('time', 0) <= t)
    now = {**IK, **{key: keys[i][key] for key in IK if key in keys[i]}}
    if i + 1 < len(keys):
        # Rigby2D (0.6.2) only has straight lines here. It leaves out curves,
        # and also 'stepped'.
        after = {**IK, **keys[i + 1]}
        t1, t2 = keys[i].get('time', 0), after['time']
        for key in 'mix', 'softness':
            now[key] += (after[key] - now[key]) * (t - t1) / (t2 - t1)
    return now


def shortest(angle):
    """The same angle, between -180 and 180"""
    return 180 - (180 - angle) % 360


def direction(a, b):
    """The angle of the line from a to b"""
    return math.degrees(math.atan2(b[1] - a[1], b[0] - a[0]))


class Bones:
    """The bones of a character, and their IK"""

    def __init__(self, bones, iks):
        self.bones = {bone['name']: bone for bone in bones}
        self.iks = sorted(iks, key=lambda ik: ik.get('order', 0))
        # These bones can't leave their place in KivEnt
        self.fixed = set()

    def parents(self, name):
        """The bone, its parent, and so on"""
        while name is not None:
            yield name
            name = self.bones[name].get('parent')

    def pose(self, t=0, animation=None):
        """For every bone: x, y and angle, seen from its parent. The second
        dict is the same, seen from the ground."""
        animation = animation or {}
        timelines = animation.get('bones', {})
        local = {}
        for name, bone in self.bones.items():
            lines = timelines.get(name, {})
            x, y = bone.get('x', 0), bone.get('y', 0)
            if name not in self.fixed:
                x += (value_at(lines.get('translate'), 'x', t)
                      + value_at(lines.get('translatex'), 'value', t))
                y += (value_at(lines.get('translate'), 'y', t, 1)
                      + value_at(lines.get('translatey'), 'value', t))
            local[name] = [x, y, bone.get('rotation', 0)
                           + value_at(lines.get('rotate'), 'value', t)]
        world = {}
        self.place(local, world)
        for ik in self.iks:
            now = ik_at(ik, animation.get('ik', {}).get(ik['name']), t)
            if now['mix'] > 0:
                self.reach(ik, now, local, world)
        return local, world

    def place(self, local, world):
        """Parents always come before their children"""
        for name, bone in self.bones.items():
            x, y, angle = local[name]
            if bone.get('parent') is not None:
                x, y, angle = self.point(world[bone['parent']], x, y, angle)
            world[name] = x, y, angle

    @staticmethod
    def point(spot, x, y=0, angle=0):
        left, bottom, turned = spot
        c, s = math.cos(math.radians(turned)), math.sin(math.radians(turned))
        return left + c * x - s * y, bottom + s * x + c * y, turned + angle

    def reach(self, ik, now, local, world):
        """Turns one bone, or two like a leg, so that the end is at the
        target"""
        target, mix = world[ik['target']], now['mix']

        def aim(name, end):
            """Turns a bone, so that a point of it looks at the target"""
            spot = world[name]
            local[name][2] += mix * shortest(
                direction(spot, target) - direction(spot, end))
            self.place(local, world)

        first, second = ik['bones'][0], ik['bones'][-1]
        if first == second:
            aim(first, self.point(world[first], 1))
            return
        start, knee = world[first], world[second]
        long = self.bones[second].get('length', 0)
        a = math.dist(start[:2], knee[:2])
        if a < 1e-4 or long < 1e-4:
            aim(first, knee if a else self.point(start, 1))
            return
        far, soft, most = math.dist(start[:2], target[:2]), now['softness'], a + long
        if soft > 0 and far > most - soft:
            # The leg gets straight slowly, and not with a jerk
            far = most - soft * math.exp(-(far - most + soft) / soft)
        far = min(max(far, abs(a - long) + 1e-6), most - 1e-6)
        # Three sides of a triangle are known: this is the angle at the hip
        bend = math.degrees(math.acos(min(1, max(-1, (
            a * a + far * far - long * long) / (2 * a * far)))))
        if not now['bendPositive']:
            bend = -bend
        local[first][2] += mix * shortest(
            direction(start, target) - bend - direction(start, knee))
        self.place(local, world)
        aim(second, self.point(world[second], long))
