# cython: embedsignature=True
# cython: boundscheck=False
# cython: cdivision=True
"""
Characters made of bones.

- **Skeleton**: The bones and the pictures on them. All characters of one kind
  share it.
- **Move**: A few key poses with times, such as a walk or a jump.
- **SkeletonSystem**: Plays the moves. It calculates the poses in between, and
  puts the corners of the pictures there. A renderer draws them.
- **SkeletonComponent**: What one entity is doing now.

Lengths are in pixels, angles in degrees against the clock, times in seconds.
"""
import json
from math import cos as pcos, sin as psin, degrees, pi, radians

from cpython.mem cimport PyMem_Free, PyMem_Malloc
from kivy.factory import Factory
from kivy.logger import Logger
from kivy.properties import (
    BooleanProperty, ListProperty, NumericProperty, ObjectProperty,
    StringProperty)
from libc.math cimport cosf, fmodf, sinf
from libc.string cimport memset

from kivent_core.managers.resource_managers import texture_manager
from kivent_core.memory_handlers.block cimport MemoryBlock
from kivent_core.memory_handlers.zone cimport MemoryZone
from kivent_core.rendering.model cimport VertexModel
from kivent_core.rendering.vertex_formats cimport VertexFormat4F
from kivent_core.systems.position_systems cimport PositionStruct2D
from kivent_core.systems.staticmemgamesystem cimport (
    MemComponent, StaticMemGameSystem)

cdef float PI = 3.14159265358979
cdef float TWO_PI = 6.28318530717959
# A loose bone is never further away from its place than this: 45 degrees
cdef float MOST_BEHIND = .785


cdef inline float shortest(float angle) noexcept nogil:
    """The same angle, between minus and plus half a turn"""
    angle = fmodf(angle, TWO_PI)
    if angle > PI:
        return angle - TWO_PI
    if angle < -PI:
        return angle + TWO_PI
    return angle


cdef inline float to_line(float x, float y, float* line) noexcept nogil:
    """How far a point is away from a line, squared"""
    cdef float dx = line[2] - line[0], dy = line[3] - line[1]
    cdef float long = dx * dx + dy * dy, s = 0.
    if long > 0:
        s = ((x - line[0]) * dx + (y - line[1]) * dy) / long
        s = 0. if s < 0 else 1. if s > 1 else s
    dx = line[0] + s * dx - x
    dy = line[1] + s * dy - y
    return dx * dx + dy * dy


cdef float between(float* a, float* b) noexcept nogil:
    """How far two lines are away from each other, squared"""
    cdef float s1, s2, s3, s4, best, other
    s1 = (b[2] - b[0]) * (a[1] - b[1]) - (b[3] - b[1]) * (a[0] - b[0])
    s2 = (b[2] - b[0]) * (a[3] - b[1]) - (b[3] - b[1]) * (a[2] - b[0])
    s3 = (a[2] - a[0]) * (b[1] - a[1]) - (a[3] - a[1]) * (b[0] - a[0])
    s4 = (a[2] - a[0]) * (b[3] - a[1]) - (a[3] - a[1]) * (b[2] - a[0])
    if s1 * s2 < 0 and s3 * s4 < 0:
        return 0.
    best = to_line(a[0], a[1], b)
    other = to_line(a[2], a[3], b)
    best = other if other < best else best
    other = to_line(b[0], b[1], a)
    best = other if other < best else best
    other = to_line(b[2], b[3], a)
    return other if other < best else best


cdef class Move:
    """
    A few key poses with times.

    Args:
        name (str): Name of the move.

        bones (dict): Index of every bone by name, see Skeleton.

        data (dict): What is in the file of a move:

        'loop' (bool): If it starts again at the end.

        'length' (float): Seconds until it starts again. Only for loops.

        'start' (float): The time where it begins when it follows another
        move, for example where the feet fit best.

        'travel' (float): Pixels per second that the character moves forward.

        'poses' (list): A dict for every key pose, with 'time', 'x' and 'y' for
        the first bone, and 'angles' with the degrees each bone is turned away
        from its place in the skeleton. A bone that is left out isn't turned.
        Optionally 'show', a dict with names of parts and True or False: from
        this pose to the next one, these pictures can be seen or not. So a
        hand can open, or a sword can appear. All other pictures, and all
        pictures in other moves, stay as SkeletonSystem.show has left them.

        parts (list): Names of the parts, see Skeleton. If it is given, there
        is an error for a name in 'show' that doesn't exist.
    """

    def __cinit__(self):
        self.times = self.values = self.slopes = NULL
        self.pictures = NULL

    def __init__(self, str name, dict bones, dict data, list parts=None):
        poses = data['poses']
        self.name = name
        self.loop = data.get('loop', False)
        times = [float(pose['time']) for pose in poses]
        if not times or times[0] != 0 or any(
                b <= a for a, b in zip(times, times[1:])):
            raise ValueError(f'{name}: the first pose needs the time 0, and '
                             'every other one a later time')
        rows = []
        for pose in poses:
            row = [0.] * (FIRST_BONE + len(bones))
            row[ROOT_X] = pose.get('x', 0.)
            row[ROOT_Y] = pose.get('y', 0.)
            row[TRAVEL] = pose.get('travel', data.get('travel', 0.))
            for bone, angle in pose.get('angles', {}).items():
                if bone not in bones:
                    raise ValueError(f'{name}: there is no bone {bone!r}')
                row[FIRST_BONE + bones[bone]] = radians(angle)
            rows.append(row)
        self.shows = [dict(pose.get('show') or {}) for pose in poses]
        if parts is not None:
            for show in self.shows:
                for part in show:
                    if part not in parts:
                        raise ValueError(f'{name}: there is no part {part!r}')
        if self.loop:
            # At the end, it is back in the first pose
            length = float(data['length'])
            if length <= times[-1]:
                raise ValueError(f'{name}: the length has to be longer than '
                                 'the time of the last pose')
            times.append(length)
            rows.append(list(rows[0]))
            self.shows.append(self.shows[0])
        self.length = times[-1]
        self.start = data.get('start', 0.)
        # Turn the short way round
        for before, row in zip(rows, rows[1:]):
            for c in range(FIRST_BONE, len(row)):
                row[c] = before[c] + shortest(row[c] - before[c])

        cdef int i, c_, count = len(rows), channels = len(rows[0])
        self.key_count = count
        self.channel_count = channels
        self.times = <float*>PyMem_Malloc(count * sizeof(float))
        self.values = <float*>PyMem_Malloc(count * channels * sizeof(float))
        self.slopes = <float*>PyMem_Malloc(count * channels * sizeof(float))
        if not (self.times and self.values and self.slopes):
            raise MemoryError()
        for i in range(count):
            self.times[i] = times[i]
            for c_ in range(channels):
                self.values[i * channels + c_] = rows[i][c_]
                self.slopes[i * channels + c_] = self._slope(
                    times, [row[c_] for row in rows], i)
        cdef int p
        if parts is None or not any(self.shows):
            return
        self.pictures = <signed char*>PyMem_Malloc(count * MAX_PARTS)
        if not self.pictures:
            raise MemoryError()
        for i in range(count):
            for p in range(MAX_PARTS):
                show = self.shows[i].get(parts[p]) if p < len(parts) else None
                self.pictures[i * MAX_PARTS + p] = (
                    -1 if show is None else bool(show))

    def _slope(self, list times, list values, int i):
        """How fast a value changes at a key. It is 0 where the value turns
        back, so that nothing swings further than the key poses say."""
        last = len(times) - 1

        def speed(k):
            return (values[k + 1] - values[k]) / (times[k + 1] - times[k])
        if last == 0:
            return 0.
        if 0 < i < last:
            before, after = i - 1, i
        elif self.loop:
            before, after = last - 1, 0
        else:
            return 0.
        a, b = speed(before), speed(after)
        if a * b <= 0:
            return 0.
        wide_a = times[before + 1] - times[before]
        wide_b = times[after + 1] - times[after]
        return 3 * (wide_a + wide_b) / (
            (2 * wide_b + wide_a) / a + (wide_b + 2 * wide_a) / b)

    def __dealloc__(self):
        PyMem_Free(self.times)
        PyMem_Free(self.values)
        PyMem_Free(self.slopes)
        PyMem_Free(self.pictures)

    cdef int key_at(self, float time) noexcept nogil:
        """Index of the last key pose until this time"""
        cdef int k = 0, last = self.key_count - 1
        if self.loop:
            time = fmodf(time, self.length)
            if time < 0:
                time += self.length
        while k < last and self.times[k + 1] <= time:
            k += 1
        return k

    def show_at(self, float time):
        """
        The pictures that this move shows or hides at this time.

        Return:
            dict: True or False by the name of the part.
        """
        return dict(self.shows[self.key_at(time)])

    cdef void sample(self, float time, float* pose) noexcept nogil:
        """Writes the pose at this time"""
        cdef int c, k = 0, last = self.key_count - 1
        cdef int channels = self.channel_count
        cdef float width, s, s2, s3, h00, h10, h01, h11
        cdef float *a, *b, *slope_a, *slope_b
        if self.loop:
            time = fmodf(time, self.length)
            if time < 0:
                time += self.length
        if time <= 0 or last == 0:
            for c in range(channels):
                pose[c] = self.values[c]
            return
        if time >= self.length:
            a = self.values + last * channels
            for c in range(channels):
                pose[c] = a[c]
            return
        while self.times[k + 1] <= time:
            k += 1
        width = self.times[k + 1] - self.times[k]
        s = (time - self.times[k]) / width
        s2 = s * s
        s3 = s2 * s
        h00 = 2 * s3 - 3 * s2 + 1
        h01 = 1 - h00
        h10 = (s3 - 2 * s2 + s) * width
        h11 = (s3 - s2) * width
        a = self.values + k * channels
        b = a + channels
        slope_a = self.slopes + k * channels
        slope_b = slope_a + channels
        for c in range(channels):
            pose[c] = (h00 * a[c] + h01 * b[c]
                       + h10 * slope_a[c] + h11 * slope_b[c])

    def pose_at(self, float time):
        """
        The pose at this time.

        Return:
            list: x and y of the first bone, the speed forward, and the angle
            of every bone in degrees.
        """
        cdef float[CHANNELS] pose
        self.sample(time, pose)
        return [pose[c] if c < FIRST_BONE else degrees(pose[c])
                for c in range(self.channel_count)]


cdef class Skeleton:
    """
    The bones, and the pictures on them.

    Args:
        name (str): Name of the skeleton.

        data (dict): What is in the file of a skeleton:

        'bones' (list): A dict for every bone, with 'name', 'parent', 'x', 'y'
        and 'angle'. They are seen from the parent, which has to come first.
        With 'follow', a bone is loose: it swings a bit behind the move. 3 is
        very loose, 9 is stiff. 'calm' is from 0, which swings for a long time,
        to 1, which doesn't swing back at all. The default is 0.6.

        'parts' (list): A dict for every picture, with 'bone', 'image', and its
        middle 'x', 'y' and size 'width', 'height', seen from the bone. The
        first one is drawn first. With 'hidden', it can't be seen until
        SkeletonSystem.show shows it, for example a hat.

        'areas' (list): Optional. A dict for every touch area, with 'name',
        'bone', 'start' and 'end', which are its x seen from the bone,
        'radius', and optionally 'y'. See SkeletonSystem.touch.

        'moves' (dict): Optional. The moves by their names, see Move. You can
        add more with add_move and load_move.
    """

    def __init__(self, str name, dict data):
        cdef int i, b, corner
        bones, parts = data['bones'], data['parts']
        if not 0 < len(bones) <= MAX_BONES or len(parts) > MAX_PARTS:
            raise ValueError(f'{name}: only {MAX_BONES} bones and '
                             f'{MAX_PARTS} parts are possible')
        self.name = name
        self.bones = {}
        self.moves = {}
        self.old_moves = []
        self.rig = None
        self.skins, self.notes = [], []
        self.bone_count = len(bones)
        self.part_count = len(parts)
        for i, bone in enumerate(bones):
            parent = bone.get('parent')
            if parent is not None and parent not in self.bones:
                raise ValueError(f'{name}: the parent of {bone["name"]!r} has '
                                 'to come before it')
            self.parent[i] = -1 if parent is None else self.bones[parent]
            self.bones[bone['name']] = i
            self.x[i] = bone.get('x', 0.)
            self.y[i] = bone.get('y', 0.)
            self.angle[i] = radians(bone.get('angle', 0.))
            follow = 2 * pi * min(bone.get('follow', 0.), 10.)
            self.pull[i] = follow ** 2
            self.brake[i] = 2 * bone.get('calm', .6) * follow
        self.parts = {}
        self.part_names = []
        for i, part in enumerate(parts):
            self.part_bone[i] = self.bones[part['bone']]
            self.hidden[i] = part.get('hidden', False)
            self.parts[i] = part['image']
            self.part_names.append(part.get('name', part['bone']))
            half_w, half_h = part['width'] / 2, part['height'] / 2
            for corner, (x, y) in enumerate(
                    ((-1, -1), (-1, 1), (1, 1), (1, -1))):
                self.corners[i][corner][0] = part.get('x', 0.) + x * half_w
                self.corners[i][corner][1] = part.get('y', 0.) + y * half_h

        areas = data.get('areas', [])
        if len(areas) > MAX_AREAS:
            raise ValueError(f'{name}: only {MAX_AREAS} areas are possible')
        self.areas = {}
        self.area_names = [area['name'] for area in areas]
        self.area_count = len(areas)
        for i, area in enumerate(areas):
            self.areas[area['name']] = i
            self.area_bone[i] = self.bones[area['bone']]
            self.area_start[i] = area['start']
            self.area_end[i] = area['end']
            self.area_y[i] = area.get('y', 0.)
            self.area_radius[i] = area['radius']

        for move_name, move in data.get('moves', {}).items():
            self.add_move(move_name, move)

    def add_move(self, str name, dict data):
        """
        Adds a move, see Move. If there is one with this name, characters that
        play it now finish the old one.
        """
        if name in self.moves:
            self.old_moves.append(self.moves[name])
        self.moves[name] = Move(name, self.bones, data, self.part_names)

    def load_move(self, path, str name=None):
        """Adds the move from a file. Its name is the name of the file."""
        from pathlib import Path
        path = Path(path)
        self.add_move(name or path.stem, json.loads(path.read_text('utf-8')))


cdef class SkeletonComponent(MemComponent):
    """What one entity is doing now."""

    @property
    def entity_id(self):
        """unsigned int: The entity, or <unsigned int>-1 if not in use."""
        return (<SkeletonStruct*>self.pointer).entity_id

    @property
    def skeleton(self):
        """Skeleton: Its bones."""
        cdef SkeletonStruct* data = <SkeletonStruct*>self.pointer
        return <Skeleton>data.skeleton if data.skeleton != NULL else None

    @property
    def move(self):
        """str: Name of the move that it plays."""
        cdef SkeletonStruct* data = <SkeletonStruct*>self.pointer
        return (<Move>data.move).name if data.move != NULL else None

    @property
    def time(self):
        """float: How long it plays this move, in seconds."""
        return (<SkeletonStruct*>self.pointer).time

    @property
    def ended(self):
        """bool: If a move that is no loop is over."""
        return bool((<SkeletonStruct*>self.pointer).ended)

    @property
    def rate(self):
        """float: 1 is normal, 2 twice as fast, -1 backwards."""
        return (<SkeletonStruct*>self.pointer).rate

    @rate.setter
    def rate(self, float value):
        (<SkeletonStruct*>self.pointer).rate = value

    @property
    def facing(self):
        """int: 1 looks to the right, -1 to the left."""
        return int((<SkeletonStruct*>self.pointer).facing)

    @facing.setter
    def facing(self, value):
        (<SkeletonStruct*>self.pointer).facing = -1. if value < 0 else 1.

    @property
    def scale(self):
        """float: Size, 1 is normal."""
        return (<SkeletonStruct*>self.pointer).scale

    @scale.setter
    def scale(self, float value):
        (<SkeletonStruct*>self.pointer).scale = value

    @property
    def pose(self):
        """list: x and y of the first bone, the speed forward, and the angle of
        every bone in degrees, as they are now."""
        cdef SkeletonStruct* data = <SkeletonStruct*>self.pointer
        cdef Skeleton skeleton = <Skeleton>data.skeleton
        return [data.pose[c] if c < FIRST_BONE else degrees(data.pose[c])
                for c in range(FIRST_BONE + skeleton.bone_count)]

    def point_on(self, str bone, float x=0., float y=0.):
        """
        Where a point on a bone is, seen from the position of the entity. Use
        it for hands and feet, or for something in the hand.
        """
        cdef SkeletonStruct* data = <SkeletonStruct*>self.pointer
        cdef Skeleton skeleton = <Skeleton>data.skeleton
        cdef int b = skeleton.bones[bone]
        return (
            data.scale * data.facing * (
                data.bone_x[b] + data.bone_cos[b] * x - data.bone_sin[b] * y),
            data.scale * (
                data.bone_y[b] + data.bone_sin[b] * x + data.bone_cos[b] * y))


cdef class SkeletonSystem(StaticMemGameSystem):
    """
    Processing Depends On: SkeletonSystem, PositionSystem2D

    Plays the moves of characters made of bones. Every character is one entity
    with its own model, and the renderer draws it. Put this system before the
    renderer, or the picture is one frame late.

    The position of the entity is the point on the ground between its feet.
    """
    system_id = StringProperty('skeleton')
    """The name of this system."""
    updateable = BooleanProperty(True)
    """It moves the bones in every update."""
    processor = BooleanProperty(True)
    """It keeps its own list of components, together with the positions."""
    system_names = ListProperty(['skeleton', 'position'])
    """The components it works with. Keep this order."""
    type_size = NumericProperty(sizeof(SkeletonStruct))
    """Bytes for each component."""
    component_type = ObjectProperty(SkeletonComponent)
    """The class of the components."""
    size_of_component_block = NumericProperty(64)
    """Size of the blocks of memory for the components, in KiB."""
    renderer_id = StringProperty('renderer')
    """The system_id of the renderer that **add_character** uses."""
    move_end_callback = ObjectProperty(None, allownone=True)
    """Called with the entity_id and the name of a move that is over. A loop is
    never over."""
    update_callback = ObjectProperty(None, allownone=True)
    """Called with dt after every update. This is the place to use **touch**,
    because there can be several updates in one picture."""

    def __init__(self, **kwargs):
        self.skeletons = {}
        self.outfits = {}
        super().__init__(**kwargs)

    def load_skeleton(self, str name, data):
        """
        Adds a skeleton. Its pictures have to be loaded, and be in one atlas.

        Args:
            name (str): Name of the skeleton.

            data (dict or path): See Skeleton, or the path of a JSON file.

        Return:
            Skeleton: Add moves to it.
        """
        if name in self.skeletons:
            raise ValueError(f'There already is a skeleton {name!r}')
        if not isinstance(data, dict):
            with open(data, encoding='utf-8') as file:
                data = json.load(file)
        skeleton = Skeleton(name, data)
        if not skeleton.parts:
            raise ValueError(f'{name}: a skeleton needs a part to draw')
        if len({texture_manager.get_groupkey_from_texkey(
                texture_manager.get_texkey_from_name(image))
                for image in skeleton.parts.values()}) > 1:
            raise ValueError(f'{name}: all parts have to be in one atlas')
        vertices, indices = {}, []
        for i, image in skeleton.parts.items():
            texkey = texture_manager.get_texkey_from_name(image)
            left, bottom, right, top = texture_manager.get_uvs(texkey)
            for k, uvs in enumerate(((left, bottom), (left, top),
                                     (right, top), (right, bottom))):
                vertices[4 * i + k] = {'pos': (0., 0.), 'uvs': uvs}
            indices += [4 * i + k for k in (0, 1, 2, 2, 3, 0)]
        self.gameworld.model_manager.load_model(
            'vertex_format_4f', len(vertices), len(indices),
            f'skeleton_{name}', indices=indices, vertices=vertices)
        self.skeletons[name] = skeleton
        return skeleton

    def load_rig(self, str name, file):
        """
        Adds a character that was made in another program, together with its
        pictures and all its moves. It finds out by itself which program the
        file is from. Now it knows Rigby2D.

        Pictures that change during a move, such as a sword, change by
        themselves.

        Args:
            name (str): Name of the skeleton.

            file (path): The exported JSON file. For Rigby2D, the .atlas has to
            be next to it, with the same name.

        Return:
            Skeleton: Its 'moves' and 'skins' tell what you can use, and its
            'notes' what KivEnt can't show.
        """
        from kivent_skeleton.rigs import read_rig
        if name in self.skeletons:
            raise ValueError(f'There already is a skeleton {name!r}')
        rig = read_rig(file, name)
        for page in rig.atlas:
            if page in texture_manager.loaded_textures:
                raise ValueError(f'{name}: there already is a picture {page}. '
                                 'Export it with another name.')
        texture_manager.load_atlas(rig.atlas, 'dict', str(rig.file.parent))
        cdef Skeleton skeleton = self.load_skeleton(
            name, {**rig.skeleton, 'moves': rig.moves})
        skeleton.rig = rig
        skeleton.skins = ['default', *rig.skins]
        skeleton.notes = rig.notes
        if rig.notes:
            Logger.warning('KivEnt: %s: this can not be shown: %s', name,
                           '; '.join(rig.notes))
        return skeleton

    def wear(self, unsigned int entity_id, str skin='default'):
        """
        Puts other clothes on a character from **load_rig**.

        Args:
            entity_id (unsigned int): The character.

            skin (str): One of the 'skins' of its skeleton.
        """
        cdef SkeletonStruct* data = self.find(entity_id)
        cdef Skeleton skeleton = <Skeleton>data.skeleton
        if skin not in skeleton.skins:
            raise ValueError(f'{skeleton.name}: there is no skin {skin!r}, '
                             f'only {skeleton.skins}')
        self.outfits[entity_id][0] = skin
        self.dress(data)
        self.place_bones(data, 0.)

    cdef object dress(self, SkeletonStruct* data):
        """Shows the pictures that belong to this moment of the move"""
        cdef Skeleton skeleton = <Skeleton>data.skeleton
        cdef list outfit = self.outfits[data.entity_id]
        cdef Move move = <Move>data.move
        cdef float time = data.time
        cdef int p
        if move.loop and time < 0:      # It plays backwards
            time += move.length
        now = skeleton.rig.seen(move.name, time, outfit[0])
        if now is outfit[1]:
            return
        # Only what changes, so what show has done stays
        for p in range(skeleton.part_count):
            part = skeleton.part_names[p]
            if (part in now) != (part in outfit[1]):
                data.hidden[p] = part not in now
        outfit[1] = now

    def add_character(self, str skeleton, position, str move, facing=1,
                      scale=1., zone='general'):
        """
        Makes an entity with a position, this system and the renderer.

        Return:
            unsigned int: The entity_id.
        """
        model = self.gameworld.model_manager.copy_model(
            f'skeleton_{skeleton}')
        return self.gameworld.init_entity({
            'position': position,
            self.system_id: {
                'skeleton': skeleton, 'model_key': model, 'move': move,
                'facing': facing, 'scale': scale},
            self.renderer_id: {
                'model_key': model,
                'texture': self.skeletons[skeleton].parts[0]},
        }, ['position', self.system_id, self.renderer_id], zone=zone)

    def init_component(self, unsigned int component_index,
                       unsigned int entity_id, str zone, args):
        """
        Args:
            args (dict): 'skeleton' and 'move' are names, 'model_key' is an own
            copy of the model of the skeleton. 'facing' and 'scale' are
            optional. **add_character** does all this for you.
        """
        cdef MemoryZone memory_zone = self.imz_components.memory_zone
        cdef SkeletonStruct* data = <SkeletonStruct*>(
            memory_zone.get_pointer(component_index))
        cdef Skeleton skeleton = self.skeletons[args['skeleton']]
        cdef Move move = skeleton.moves[args['move']]
        cdef VertexModel model = self.gameworld.model_manager.models[
            args['model_key']]
        cdef int p
        memset(data, 0, sizeof(SkeletonStruct))
        data.entity_id = entity_id
        data.skeleton = <void*>skeleton
        data.model = <void*>model
        data.facing = -1. if args.get('facing', 1) < 0 else 1.
        data.scale = args.get('scale', 1.)
        data.rate = 1.
        data.move = <void*>move
        for p in range(skeleton.part_count):
            data.hidden[p] = skeleton.hidden[p]
        if skeleton.rig is not None:
            self.outfits[entity_id] = ['default', skeleton.rig.shown()]
            self.dress(data)
        move.sample(0., data.pose)
        self.place_bones(data, 0.)
        self.entity_components.add_entity(entity_id, zone)

    def clear_component(self, unsigned int component_index):
        """Resets the component, so that the next entity can use it."""
        cdef MemoryZone memory_zone = self.imz_components.memory_zone
        cdef SkeletonStruct* data = <SkeletonStruct*>(
            memory_zone.get_pointer(component_index))
        memset(data, 0, sizeof(SkeletonStruct))
        data.entity_id = <unsigned int>-1

    def remove_component(self, unsigned int component_index):
        """Removes the component, and its model."""
        cdef MemoryZone memory_zone = self.imz_components.memory_zone
        cdef SkeletonStruct* data = <SkeletonStruct*>(
            memory_zone.get_pointer(component_index))
        cdef str model = (<VertexModel>data.model)._name
        self.outfits.pop(data.entity_id, None)
        self.entity_components.remove_entity(data.entity_id)
        super().remove_component(component_index)
        self.gameworld.model_manager.unload_model(model)

    def play(self, unsigned int entity_id, str move, float blend=.15,
             float rate=1., str then=None, bint restart=False):
        """
        Lets a character do something else. It goes over to the new move
        smoothly, from any pose and any speed.

        Args:
            entity_id (unsigned int): The character.

            move (str): Name of the move.

            blend (float): Seconds until it is completely in the new move.

            rate (float): 1 is normal, 2 twice as fast, -1 backwards.

            then (str): Name of the move that follows, if this is no loop.

            restart (bool): If it already plays this move, start again.
        """
        cdef SkeletonStruct* data = self.find(entity_id)
        cdef Skeleton skeleton = <Skeleton>data.skeleton
        cdef Move new = skeleton.moves[move]
        cdef Move following = None if then is None else skeleton.moves[then]
        data.then = NULL if following is None else <void*>following
        # The other way round is like a new move, or it would jerk
        if (data.move == <void*>new and not restart and not data.ended
                and rate * data.rate > 0):
            data.rate = rate
            return
        self.start(data, new, blend, rate)

    cdef SkeletonStruct* find(self, unsigned int entity_id) except NULL:
        """The data of a character"""
        cdef SkeletonComponent component = getattr(
            self.gameworld.entities[entity_id], self.system_id)
        return <SkeletonStruct*>component.pointer

    def touch(self, unsigned int entity_id, areas, unsigned int other_id,
              other_areas):
        """
        Looks if touch areas of one character touch those of another one, also on
        their way since the last update. So a fast hand doesn't jump over a
        ball.

        Args:
            entity_id (unsigned int): For example, the one who catches.

            areas (list): Names of its areas, such as its hands.

            other_id (unsigned int): For example, the one who is caught.

            other_areas (list): Names of the areas that can be touched.

        Return:
            None, or a tuple: name of the area, name of the area of the other
            one, and x and y of the place. If it touches several, it is the one
            that was first, or else the one that is the deepest inside.
        """
        cdef SkeletonStruct* a = self.find(entity_id)
        cdef SkeletonStruct* b = self.find(other_id)
        cdef Skeleton skeleton_a = <Skeleton>a.skeleton
        cdef Skeleton skeleton_b = <Skeleton>b.skeleton
        cdef float[4] line_a, line_b
        cdef float s, wide, inside, deepest = 0., x_a, y_a, x_b, y_b
        cdef int step, i, j, k, best_i = -1, best_j = -1
        cdef list indices_a = [skeleton_a.areas[name] for name in areas]
        cdef list indices_b = [skeleton_b.areas[name] for name in other_areas]
        x_a, y_a = self.gameworld.entities[entity_id].position.pos
        x_b, y_b = self.gameworld.entities[other_id].position.pos
        for step in range(1, 5):
            s = step / 4.
            for i in indices_a:
                for k in range(4):
                    line_a[k] = (x_a if k % 2 == 0 else y_a) + (
                        a.area_before[i][k]
                        + s * (a.area_now[i][k] - a.area_before[i][k]))
                for j in indices_b:
                    for k in range(4):
                        line_b[k] = (x_b if k % 2 == 0 else y_b) + (
                            b.area_before[j][k]
                            + s * (b.area_now[j][k] - b.area_before[j][k]))
                    wide = (skeleton_a.area_radius[i] * a.scale
                            + skeleton_b.area_radius[j] * b.scale)
                    inside = wide - between(line_a, line_b) ** .5
                    if inside > deepest:
                        deepest, best_i, best_j = inside, i, j
                        place = ((line_a[0] + line_a[2]) / 2,
                                 (line_a[1] + line_a[3]) / 2)
            if best_i >= 0:
                return (skeleton_a.area_names[best_i],
                        skeleton_b.area_names[best_j], *place)
        return None

    def show(self, unsigned int entity_id, str name, bint visible=True):
        """
        Shows or hides pictures, for example a hat or a tool. The bones
        still move, and their touch areas still work.

        Args:
            entity_id (unsigned int): The character.

            name (str): The 'name' of the parts. A part without one has the
            name of its bone.

            visible (bool): False hides them.
        """
        cdef SkeletonStruct* data = self.find(entity_id)
        cdef Skeleton skeleton = <Skeleton>data.skeleton
        cdef int p
        if name not in skeleton.part_names:
            raise KeyError(name)
        for p in range(skeleton.part_count):
            if skeleton.part_names[p] == name:
                data.hidden[p] = not visible
        self.place_bones(data, 0.)

    def hold(self, unsigned int entity_id, float x, float y, dict angles):
        """
        Puts a character in a pose, for example one from a physics engine. The
        move stands still until **play** starts one again. It goes over to it
        smoothly from this pose.

        Args:
            entity_id (unsigned int): The character.

            x (float): Place of the first bone, as in a pose of a move.

            y (float): As x.

            angles (dict): The angle in degrees of every bone, by its name. A
            bone that is left out isn't turned.
        """
        cdef SkeletonStruct* data = self.find(entity_id)
        cdef Skeleton skeleton = <Skeleton>data.skeleton
        cdef int c
        for c in range(CHANNELS):
            data.pose[c] = data.pose_speed[c] = 0.
        for name, angle in angles.items():
            data.pose[FIRST_BONE + skeleton.bones[name]] = radians(angle)
        data.pose[ROOT_X] = x
        data.pose[ROOT_Y] = y
        data.held = True
        self.place_bones(data, 0.)

    def jolt(self, unsigned int entity_id, str bone, float speed):
        """
        Pushes a loose bone, for example the head when a ball bounces on it.

        Args:
            entity_id (unsigned int): The character.

            bone (str): Name of the bone. Nothing happens if it isn't loose.

            speed (float): In degrees per second. More than 0 turns it back.
        """
        cdef SkeletonStruct* data = self.find(entity_id)
        data.loose_speed[(<Skeleton>data.skeleton).bones[bone]] += radians(
            speed)

    cdef void start(self, SkeletonStruct* data, Move move, float blend,
                    float rate) noexcept:
        """Starts a move, and remembers how far away the body is from it"""
        cdef float[CHANNELS] first, second
        cdef float step = .004, difference
        cdef float begin = move.start
        cdef int c
        if rate < 0 and not move.loop:
            begin = move.length
        move.sample(begin, first)
        move.sample(begin + step * (-1 if rate < 0 else 1), second)
        for c in range(move.channel_count):
            difference = data.pose[c] - first[c]
            if c >= FIRST_BONE:
                difference = shortest(difference)
            data.offset[c] = difference
            data.offset_speed[c] = data.pose_speed[c] - (
                second[c] - first[c]) / step * (-rate if rate < 0 else rate)
        # Backwards, the way goes backwards too
        data.offset[TRAVEL] = data.pose[TRAVEL] - first[TRAVEL] * rate
        data.offset_speed[TRAVEL] = 0.
        data.blend_time = 0.
        data.blend_length = blend
        data.move = <void*>move
        data.time = begin
        data.rate = rate
        data.ended = data.held = False

    cdef void place_bones(self, SkeletonStruct* data, float dt) noexcept:
        """Calculates where every bone is, and moves the corners there. If dt
        is 0, loose bones don't swing."""
        cdef Skeleton skeleton = <Skeleton>data.skeleton
        cdef VertexModel model = <VertexModel>data.model
        cdef VertexFormat4F* vertices = <VertexFormat4F*>(
            model.vertices_block.data)
        cdef float[MAX_BONES] angles
        cdef float x, y, angle, turn_cos, turn_sin, behind
        cdef float wide = data.scale * data.facing, high = data.scale
        cdef int b, p, k, parent
        cdef Move move = <Move>data.move
        cdef signed char* pictures = NULL
        cdef bint hidden
        if move.pictures != NULL:
            pictures = move.pictures + move.key_at(data.time) * MAX_PARTS
        for b in range(skeleton.bone_count):
            parent = skeleton.parent[b]
            x = skeleton.x[b]
            y = skeleton.y[b]
            angle = skeleton.angle[b] + data.pose[FIRST_BONE + b]
            if parent < 0:
                x += data.pose[ROOT_X]
                y += data.pose[ROOT_Y]
                data.bone_x[b] = x
                data.bone_y[b] = y
            else:
                turn_cos = data.bone_cos[parent]
                turn_sin = data.bone_sin[parent]
                data.bone_x[b] = (
                    data.bone_x[parent] + turn_cos * x - turn_sin * y)
                data.bone_y[b] = (
                    data.bone_y[parent] + turn_sin * x + turn_cos * y)
                angle += angles[parent]
            if skeleton.pull[b] > 0 and dt > 0:
                # It is drawn to its place like by a spring. It feels every
                # turn of the bones before it, so it always comes a bit later.
                behind = shortest(angle - data.loose[b])
                data.loose_speed[b] += dt * (
                    skeleton.pull[b] * behind
                    - skeleton.brake[b] * data.loose_speed[b])
                behind -= dt * data.loose_speed[b]
                if behind > MOST_BEHIND:
                    behind = MOST_BEHIND
                elif behind < -MOST_BEHIND:
                    behind = -MOST_BEHIND
                angle -= behind
            data.loose[b] = angle
            angles[b] = angle
            data.bone_cos[b] = cosf(angle)
            data.bone_sin[b] = sinf(angle)
        for p in range(skeleton.area_count):
            b = skeleton.area_bone[p]
            for k in range(4):
                data.area_before[p][k] = data.area_now[p][k]
            for k in range(2):
                x = skeleton.area_end[p] if k else skeleton.area_start[p]
                y = skeleton.area_y[p]
                data.area_now[p][2 * k] = wide * (
                    data.bone_x[b] + data.bone_cos[b] * x
                    - data.bone_sin[b] * y)
                data.area_now[p][2 * k + 1] = high * (
                    data.bone_y[b] + data.bone_sin[b] * x
                    + data.bone_cos[b] * y)
                if dt <= 0:
                    data.area_before[p][2 * k] = data.area_now[p][2 * k]
                    data.area_before[p][2 * k + 1] = (
                        data.area_now[p][2 * k + 1])
        for p in range(skeleton.part_count):
            b = skeleton.part_bone[p]
            turn_cos = data.bone_cos[b]
            turn_sin = data.bone_sin[b]
            hidden = data.hidden[p]
            if pictures != NULL and pictures[p] >= 0:
                hidden = pictures[p] == 0       # The move knows better
            if hidden:
                # All corners are in one point, so nothing is drawn
                for k in range(4):
                    vertices[4 * p + k].pos[0] = wide * data.bone_x[b]
                    vertices[4 * p + k].pos[1] = high * data.bone_y[b]
                continue
            for k in range(4):
                x = skeleton.corners[p][k][0]
                y = skeleton.corners[p][k][1]
                vertices[4 * p + k].pos[0] = wide * (
                    data.bone_x[b] + turn_cos * x - turn_sin * y)
                vertices[4 * p + k].pos[1] = high * (
                    data.bone_y[b] + turn_sin * x + turn_cos * y)

    def update(self, float dt):
        """
        Moves every character on. When a move that is no loop is over, the move
        that was given as **then** follows, and **move_end_callback** is
        called.

        Args:
            dt (float): Time since the last update in seconds.
        """
        cdef void** component_data = <void**>(
            self.entity_components.memory_block.data)
        cdef unsigned int component_count = self.entity_components.count
        cdef unsigned int count = self.entity_components.memory_block.count
        cdef unsigned int i, real_index
        cdef SkeletonStruct* data
        cdef PositionStruct2D* position
        cdef Move move
        cdef float[CHANNELS] pose
        cdef float s, fade, fade_speed, value
        cdef int c
        cdef list ended = []
        if dt <= 0:
            return
        for i in range(count):
            real_index = i * component_count
            if component_data[real_index] == NULL:
                continue
            data = <SkeletonStruct*>component_data[real_index]
            if data.held:
                continue
            position = <PositionStruct2D*>component_data[real_index + 1]
            move = <Move>data.move
            data.time += dt * data.rate
            if not move.loop and not data.ended and (
                    data.time >= move.length if data.rate >= 0
                    else data.time <= 0):
                data.ended = True
                ended.append((data.entity_id, move.name))
                if data.then != NULL:
                    self.start(data, <Move>data.then, .15, 1.)
                    data.then = NULL
                    move = <Move>data.move
            elif move.loop:
                data.time = fmodf(data.time, move.length)
            if (<Skeleton>data.skeleton).rig is not None:
                self.dress(data)
            move.sample(data.time, pose)
            pose[TRAVEL] *= data.rate
            data.blend_time += dt
            if data.blend_time < data.blend_length:
                s = data.blend_time / data.blend_length
                fade = (2 * s - 3) * s * s + 1
                fade_speed = ((s - 2) * s + 1) * s * data.blend_length
                for c in range(move.channel_count):
                    pose[c] += (fade * data.offset[c]
                                + fade_speed * data.offset_speed[c])
            for c in range(move.channel_count):
                value = pose[c] - data.pose[c]
                if c >= FIRST_BONE:
                    value = shortest(value)
                data.pose_speed[c] = value / dt
                data.pose[c] = pose[c]
            position.x += pose[TRAVEL] * data.facing * data.scale * dt
            self.place_bones(data, dt)
        if self.move_end_callback is not None:
            for entity_id, name in ended:
                self.move_end_callback(entity_id, name)
        if self.update_callback is not None:
            self.update_callback(dt)


Factory.register('SkeletonSystem', cls=SkeletonSystem)
