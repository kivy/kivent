"""
Reads a character that was exported from Rigby2D. Use it with
SkeletonSystem.load_rig.

In Rigby2D, use File > Export > JSON + atlas.
"""
from bisect import bisect_right

from kivent_skeleton.ik import Bones, shortest
from kivent_skeleton.skeleton import Move

SMALL = .5          # Nobody sees so many degrees or pixels
STEP = 1 / 120      # Poses are never closer together than two of these
MOST_BONES, MOST_PARTS = 32, 48


def read_atlas(file, prefix):
    """Turns the .atlas of Rigby2D into the kind that Kivy uses"""
    lines = [line.strip() for line in file.read_text('utf-8').splitlines()
             if line.strip()]
    if sum(line.startswith('size:') for line in lines) != 1 or not lines:
        raise ValueError(f'{file.name}: all pictures have to be in one image. '
                         'Make "Max width" bigger in the atlas options.')
    page, high, name, places = lines[0], None, None, {}
    for line in lines[1:]:
        if ':' not in line:
            name = line
            continue
        key, text = (part.strip() for part in line.split(':', 1))
        if name is None:
            if key == 'size':
                high = int(text.split(',')[1])
            elif key == 'pma' and text == 'true':
                raise ValueError(f'{file.name}: turn off "Premultiplied alpha" '
                                 'in the atlas options.')
        elif key == 'bounds':
            x, y, w, h = (int(number) for number in text.split(','))
            # Rigby2D counts from the top, and Kivy from the bottom
            places[prefix + name] = [x, high - y - h, w, h]
        elif key == 'rotate' and text not in ('0', 'false'):
            raise ValueError(f'{file.name}: turn off "Rotation" in the atlas '
                             'options.')
        elif key in ('offsets', 'orig', 'xy'):
            raise ValueError(
                f'{file.name}: turn off "Strip empty columns" and "rows" in '
                'the atlas options, and export as JSON 4.2 or 4.3.')
    return {page: places}


class Rigby2D:
    """
    A character from Rigby2D.

    skeleton, atlas: what KivEnt needs
    moves: a dict for every animation
    skins: names of the clothes
    notes: what can't be shown
    """
    program = 'Rigby2D'

    @staticmethod
    def knows(data):
        """If this file is from Rigby2D"""
        return 'bones' in data and 'slots' in data

    def __init__(self, file, name, data):
        self.file, self.name = file, name
        self.notes = []
        self.atlas = read_atlas(self.file.with_suffix('.atlas'),
                                f'{self.name}/')
        self.slots = data['slots']
        self.pieces = {}        # Name of a part: its slot, skin and picture
        self.skins = [skin['name'] for skin in data.get('skins', [])
                      if skin['name'] != 'default']
        self.rig = Bones(data['bones'], self.read_iks(data))
        self.bones = self.read_bones(data)
        self.skeleton = {'bones': self.bones,
                         'parts': self.read_parts(data.get('skins', []))}
        for what, most in ('bones', MOST_BONES), ('parts', MOST_PARTS):
            if len(self.skeleton[what]) > most:
                raise ValueError(
                    f'{self.file.name}: it has {len(self.skeleton[what])} '
                    f'{what}, and only {most} are possible. A picture that is '
                    'turned on its bone needs one more bone.')
        self.index = {bone['name']: i for i, bone in enumerate(self.bones)}
        self.pictures = {}      # For every move: which picture a slot shows
        self.looks = {}         # For every move and skin: see seen
        self.moves = {}
        for name, animation in data.get('animations', {}).items():
            self.moves[name] = self.read_move(name, animation)
        # A character always needs something to do
        if not self.moves:
            self.moves['rest'] = {'poses': [self.pose(0)]}

    def note(self, what, where):
        text = f'{where}: {what}' if where else what
        if text not in self.notes:
            self.notes.append(text)

    def read_iks(self, data):
        """The IKs. In JSON 4.3, all helpers are in one list."""
        iks = [{'order': i, **ik} for i, ik in enumerate(data.get('ik', []))]
        for i, helper in enumerate(data.get('constraints', [])):
            if helper['type'] == 'ik':
                iks.append({'order': i, **helper})
            else:
                self.note(f'{helper["type"]} does not work',
                          f'helper {helper.get("name", "")}')
        for kind in 'transform', 'path', 'physics':
            for helper in data.get(kind, []):
                self.note(f'{kind} does not work',
                          f'helper {helper.get("name", "")}')
        for ik in iks[:]:
            if ik.get('skin'):
                self.note('IK for only some clothes does not work',
                          f'helper {ik["name"]}')
                iks.remove(ik)
            elif ik.get('stretch') or ik.get('compress'):
                self.note('bones do not get longer or shorter',
                          f'helper {ik["name"]}')
        return iks

    def read_bones(self, data):
        """
        The bones for KivEnt. In KivEnt, only the first one can move. So this
        has to be the body, the bone that carries all the pictures, and not a
        bone below it. Targets of IK are left out: they have done their work
        before KivEnt sees the pose.
        """
        rig, slots = self.rig, {slot['bone'] for slot in data['slots']}
        carry = {name for bone in slots for name in rig.parents(bone)}
        targets = {ik['target'] for ik in rig.iks} - carry
        # The parents that all pictures have in common
        common = [name for name in rig.bones if all(
            name in rig.parents(bone) for bone in slots)]
        self.body = common[-1] if common else next(iter(rig.bones))
        used = [name for name in rig.bones
                if self.body in rig.parents(name)
                and not targets & set(rig.parents(name))]
        if len(used) > MOST_BONES:
            used = [name for name in used if name in carry]
        rig.fixed = set(used) - {self.body}
        # Which bones are turned by IK. Their angles can jump by a whole turn.
        self.solved = {bone for ik in rig.iks for bone in ik['bones']}
        if self.solved & set(rig.parents(self.body)):
            self.solved.add(self.body)
        for name in {*used, *rig.parents(self.body)}:
            for key, normal in (('scaleX', 1), ('scaleY', 1), ('shearX', 0),
                                ('shearY', 0), ('inherit', 'normal')):
                if rig.bones[name].get(key, normal) != normal:
                    self.note(key, f'bone {name}')

        spots = {}
        for name, bone in rig.bones.items():    # Without IK
            spot = (bone.get('x', 0), bone.get('y', 0), bone.get('rotation', 0))
            spots[name] = (rig.point(spots[bone['parent']], *spot)
                           if bone.get('parent') else spot)
        self.start = spots[self.body]
        bones = [dict(zip(('name', 'parent', 'x', 'y', 'angle'),
                          (self.body, None, *self.start)))]
        for name in used:
            if name != self.body:
                bone = rig.bones[name]
                bones.append({'name': name, 'parent': bone['parent'],
                              'x': bone.get('x', 0), 'y': bone.get('y', 0),
                              'angle': bone.get('rotation', 0)})
        return bones

    def pose(self, t, animation=None):
        """The pose for KivEnt: how it is different from the start"""
        local, world = self.rig.pose(t, animation)
        x, y, angle = world[self.body]
        angles = {name: local[name][2]
                  - self.rig.bones[name].get('rotation', 0)
                  for name in self.rig.fixed}
        angles[self.body] = angle - self.start[2]
        return {'time': t, 'x': x - self.start[0], 'y': y - self.start[1],
                'angles': angles}

    def read_parts(self, skins):
        parts, places = [], next(iter(self.atlas.values()))
        for slot in self.slots:
            for skin in skins:
                pictures = skin.get('attachments', {}).get(slot['name'], {})
                for key, picture in pictures.items():
                    kind = picture.get('type', 'region')
                    if kind != 'region':
                        if kind in ('mesh', 'linkedmesh', 'clipping'):
                            self.note(f'{kind} is not drawn', f'picture {key}')
                        continue
                    image = f'{self.name}/{picture.get("path", key)}'
                    if image not in places:
                        raise ValueError(f'The picture {image} is not in the '
                                         'atlas')
                    name = f'{slot["name"]}/{skin["name"]}/{key}'
                    part = {
                        'name': name, 'bone': slot['bone'], 'image': image,
                        'x': picture.get('x', 0), 'y': picture.get('y', 0),
                        'width': picture['width'] * picture.get('scaleX', 1),
                        'height': picture['height'] * picture.get('scaleY', 1)}
                    if abs(picture.get('rotation', 0)) > .01:
                        # Our pictures lie straight on their bone. So this one
                        # gets a small bone of its own, that is turned.
                        self.bones.append({
                            'name': name, 'parent': slot['bone'],
                            'x': part['x'], 'y': part['y'],
                            'angle': picture['rotation']})
                        part.update(bone=name, x=0, y=0)
                    self.pieces[name] = slot['name'], skin['name'], key
                    parts.append(part)
        first = self.shown()
        for part in parts:
            part['hidden'] = part['name'] not in first
        return parts

    def read_move(self, name, animation):
        lines = animation.get('bones', {})
        for bone, timelines in lines.items():
            if bone not in self.rig.fixed and (
                    bone not in self.rig.parents(self.body)):
                continue        # It isn't seen
            for what in timelines:
                if what != 'rotate' and not (what.startswith('translate')
                                             and bone not in self.rig.fixed):
                    self.note(f'{what} of bone {bone}', f'move {name}')
        for what in animation:
            if what not in ('bones', 'slots', 'events', 'ik'):
                self.note(what, f'move {name}')
        slots = animation.get('slots', {})
        for slot, timelines in slots.items():
            for what in timelines:
                if what != 'attachment':
                    self.note(f'{what} of {slot}', f'move {name}')
        self.pictures[name] = {slot: timelines['attachment']
                               for slot, timelines in slots.items()
                               if 'attachment' in timelines}
        keys = [key for group in (lines, slots) for timelines in group.values()
                for keys in timelines.values() for key in keys]
        keys += [key for keys in animation.get('ik', {}).values()
                 for key in keys]
        times = {0.} | {round(key.get('time', 0), 4) for key in keys}
        length = max(times)
        poses = {t: self.pose(t, animation) for t in times}
        if not length:
            return {'poses': [poses[0]]}
        turned = [bone for bone in poses[0]['angles'] if bone in self.solved]

        def far(a, b, whole=False):
            """The biggest difference between two poses. A whole turn more is
            the same for a bone with IK, but not for the others."""
            most = max(abs(a['x'] - b['x']), abs(a['y'] - b['y']))
            for bone, angle in a['angles'].items():
                angle -= b['angles'][bone]
                if bone in self.solved and not whole:
                    angle = shortest(angle)
                most = max(most, abs(angle))
            return most

        def unwind():
            """With IK, an angle can go from 180 to -180. This is no turn."""
            times = sorted(poses)
            for a, b in zip(times, times[1:]):
                a, b = poses[a]['angles'], poses[b]['angles']
                for bone in turned:
                    b[bone] = a[bone] + shortest(b[bone] - a[bone])

        unwind()
        # It is a loop if it ends as it begins
        # KivEnt makes its own curves between the poses. Where they are
        # different from those of Rigby2D, there have to be more poses.
        between = {}
        while True:
            times = sorted(poses)
            loop = far(poses[0], poses[length], whole=True) < SMALL
            move = {'loop': loop, 'poses': [poses[t] for t in times]}
            if loop:
                move['length'] = length
                move['poses'].pop()
            ours, more = Move(name, self.index, move), set()
            for a, b in zip(times, times[1:]):
                if b - a <= 2 * STEP:
                    continue
                for part in .25, .5, .75:
                    t = a + (b - a) * part
                    if t not in between:
                        between[t] = self.pose(t, animation)
                    want, got = between[t], ours.pose_at(t)
                    shown = {'x': got[0], 'y': got[1], 'angles': {
                        bone: got[3 + self.index[bone]]
                        for bone in want['angles']}}
                    if far(want, shown) > SMALL:
                        more.add((a + b) / 2)
            if not more:
                return move
            poses.update((t, self.pose(t, animation)) for t in more)
            unwind()

    def shown(self, move=None, time=0, skin=None):
        """Names of the parts that are seen at a time of a move"""
        found = set()
        keys = self.pictures.get(move, {}) if move else {}
        for slot in self.slots:
            picture = slot.get('attachment')
            if slot.get('color', 'ffffffff')[6:] == '00':
                continue        # It can't be seen at all
            for key in keys.get(slot['name'], ()):
                if key.get('time', 0) <= time:
                    picture = key.get('name')
            # The clothes come first, and then what is always there
            for look in skin, 'default':
                name = f'{slot["name"]}/{look}/{picture}'
                if name in self.pieces:
                    found.add(name)
                    break
        return found

    def seen(self, move, time, skin):
        """As shown, but it only looks it up. It gives the same set again
        until a picture changes."""
        if (move, skin) not in self.looks:
            times = sorted({0.}.union(
                key.get('time', 0) for keys in self.pictures.get(
                    move, {}).values() for key in keys))
            self.looks[move, skin] = times, [
                self.shown(move, t, skin) for t in times]
        times, looks = self.looks[move, skin]
        return looks[max(bisect_right(times, time) - 1, 0)]
