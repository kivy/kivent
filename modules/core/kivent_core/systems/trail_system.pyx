# cython: embedsignature=True
# cython: cdivision=True
'''
Trails: a soft band that follows something fast, and fades.

What is inside:

- **TrailComponent**: The trail of one entity.
- **TrailSystem**: Remembers where the entities were, and draws the trails.
'''
from array import array

from cpython.mem cimport PyMem_Free, PyMem_Realloc
from kivent_core.entity import NoComponentActiveError
from kivent_core.managers.system_manager cimport SystemManager
from kivent_core.memory_handlers.zone cimport MemoryZone
from kivent_core.systems.position_systems cimport PositionStruct2D
from kivent_core.systems.staticmemgamesystem cimport (
    MemComponent, StaticMemGameSystem)
from kivy.factory import Factory
from kivy.graphics import Callback, Mesh, RenderContext
from kivy.graphics.cgl cimport (
    GL_ONE, GL_ONE_MINUS_SRC_ALPHA, GL_SRC_ALPHA, cgl)
from kivy.properties import (
    BooleanProperty, ListProperty, NumericProperty, ObjectProperty,
    StringProperty)
from libc.math cimport cosf, fabsf, sinf, sqrtf
from libc.string cimport memcpy, memset

cdef enum:
    # A corner of a trail, see TRAIL_FORMAT
    FLOATS = 7
    # Two for each place, and two that lead to the next trail
    MOST_FOR_ONE = 2 * PLACES + 2
    # The graphics card counts them with 16 bits
    MOST_CORNERS = 65535

TRAIL_FORMAT = [
    (b'vPosition', 2, 'float'),
    # From -1 on one side of the band to 1 on the other
    (b'vSide', 1, 'float'), (b'vColor', 4, 'float')]
# Kivy's own names for what goes from one shader to the other. It needs them
# while only one of the two is set.
TRAIL_VERTEX = '''
#ifdef GL_ES
    precision highp float;
#endif
attribute vec2 vPosition;
attribute float vSide;
attribute vec4 vColor;
uniform mat4 modelview_mat;
uniform mat4 projection_mat;
varying vec4 frag_color;
varying vec2 tex_coord0;
void main(void) {
    frag_color = vColor;
    tex_coord0 = vec2(vSide, 0.0);
    gl_Position = projection_mat * modelview_mat * vec4(vPosition, 0.0, 1.0);
}
'''
# Both sides are soft
TRAIL_FRAGMENT = '''
#ifdef GL_ES
    precision mediump float;
#endif
varying vec4 frag_color;
varying vec2 tex_coord0;
void main(void) {
    float soft = 1.0 - smoothstep(0.4, 1.0, abs(tex_coord0.x));
    gl_FragColor = vec4(frag_color.rgb, frag_color.a * soft);
}
'''


def _normal(instruction):
    cgl.glBlendFunc(GL_SRC_ALPHA, GL_ONE_MINUS_SRC_ALPHA)


cdef int set_trail(TrailStruct* data, args) except -1:
    '''Checks the values, and writes them'''
    unknown = set(args) - {'color', 'width', 'seconds', 'offset', 'blade'}
    if unknown:
        raise ValueError(f'A trail has no {sorted(unknown)}')
    if 'offset' in args and 'blade' in args:
        raise ValueError("A trail has an 'offset' or a 'blade', not both")
    set_color(data, args.get('color', (255, 255, 255, 255)))
    set_width(data, args.get('width', 10.))
    set_seconds(data, args.get('seconds', .3))
    if 'blade' in args:
        start, end = args['blade']
        set_blade(data, start, end)
        data.is_blade = True
    else:
        place = args.get('offset', (0., 0.))
        set_blade(data, place, place)
        data.is_blade = False
    return 0


cdef int set_color(TrailStruct* data, color) except -1:
    '''From 0 to 255, as in the ColorSystem'''
    cdef float red, green, blue, alpha
    red, green, blue, alpha = color
    data.color[0], data.color[1] = red / 255, green / 255
    data.color[2], data.color[3] = blue / 255, alpha / 255
    return 0


cdef int set_width(TrailStruct* data, float width) except -1:
    '''How wide a line is'''
    if width <= 0:
        raise ValueError('width has to be more than 0')
    data.width = width
    return 0


cdef int set_seconds(TrailStruct* data, float seconds) except -1:
    '''How long a place is seen'''
    if seconds <= 0:
        raise ValueError('seconds has to be more than 0')
    data.seconds = seconds
    return 0


cdef int set_blade(TrailStruct* data, start, end) except -1:
    '''Both ends, seen from the entity'''
    cdef float x0, y0, x1, y1
    x0, y0 = start
    x1, y1 = end
    data.blade[0], data.blade[1] = x0, y0
    data.blade[2], data.blade[3] = x1, y1
    return 0


cdef inline TrailPlace* place_of(TrailStruct* data, int k) noexcept:
    '''0 is where the entity is now, 1 is the place before it, and so on'''
    return &data.places[(data.newest - k + PLACES) % PLACES]


cdef void remember(TrailStruct* data, float x, float y, float turn,
                   float dt) noexcept:
    '''Makes the trail older, and adds where the entity is now'''
    cdef float c = 1, s = 0
    cdef TrailPlace* place
    get_older(data, dt)
    # A place stays only if the one before it is old enough, so that the trail
    # never needs more places than it has. Otherwise, the newest just moves.
    if (data.count < 2
            or place_of(data, 1).age >= data.seconds / (PLACES - 4)):
        data.newest = (data.newest + 1) % PLACES
        data.count = min(data.count + 1, PLACES)
    if turn != 0:
        c, s = cosf(turn), sinf(turn)
    place = &data.places[data.newest]
    place.x0 = x + c * data.blade[0] - s * data.blade[1]
    place.y0 = y + s * data.blade[0] + c * data.blade[1]
    place.x1 = x + c * data.blade[2] - s * data.blade[3]
    place.y1 = y + s * data.blade[2] + c * data.blade[3]
    place.age = 0


cdef void get_older(TrailStruct* data, float dt) noexcept:
    '''Forgets what can't be seen any more, except for the first such place:
    the end of the trail is between it and the next one'''
    cdef int k
    for k in range(data.count):
        place_of(data, k).age += dt
    while (data.count > 1
           and place_of(data, data.count - 2).age >= data.seconds):
        data.count -= 1


cdef float* write_corner(float* corner, float x, float y, float side,
                         float* color, float life) noexcept:
    '''One corner of the band'''
    corner[0], corner[1], corner[2] = x, y, side
    corner[3], corner[4], corner[5] = color[0], color[1], color[2]
    corner[6] = color[3] * life
    return corner + FLOATS


cdef unsigned int write_trail(float* corners, TrailStruct* data) noexcept:
    '''Writes the corners of one trail, and returns how many there are'''
    cdef TrailPlace places[PLACES]
    cdef TrailPlace* place
    cdef TrailPlace* other
    cdef int k, count = 0
    cdef float part, dx, dy, far, life, side_x = 0, side_y = 0
    cdef float last_x = 0, last_y = 0
    cdef float* corner = corners + FLOATS
    # Places that are too close together are skipped. Slow things shake a bit,
    # and a wide band would turn to all sides.
    cdef float close = .01 if data.is_blade else max(.5, data.width / 4)
    for k in range(data.count):
        place = &places[count]
        place[0] = place_of(data, k)[0]
        if place.age > data.seconds:
            if count == 0:
                return 0
            # The trail ends between these two
            other = &places[count - 1]
            part = (data.seconds - other.age) / (place.age - other.age)
            place.x0 = other.x0 + part * (place.x0 - other.x0)
            place.y0 = other.y0 + part * (place.y0 - other.y0)
            place.x1 = other.x1 + part * (place.x1 - other.x1)
            place.y1 = other.y1 + part * (place.y1 - other.y1)
            place.age = data.seconds
        if count:
            other = &places[count - 1]
            dx = fabsf(place.x0 - other.x0) + fabsf(place.y0 - other.y0)
            dy = fabsf(place.x1 - other.x1) + fabsf(place.y1 - other.y1)
            if dx + dy < close:
                continue
        count += 1
    if count < 2:
        return 0
    for k in range(count):
        place = &places[k]
        life = max(0., 1 - place.age / data.seconds)
        if not data.is_blade:
            # To the side of the way from the place before to the next one
            if k == 0:
                last_x, last_y = place.x0, place.y0
            other = &places[min(k + 1, count - 1)]
            dx, dy = last_x - other.x0, last_y - other.y0
            # The next lines move it to the side, so remember where it was
            last_x, last_y = place.x0, place.y0
            far = sqrtf(dx * dx + dy * dy)
            # Right after it has turned around, both can be the same
            if far > .001:
                side_x, side_y = -dy / far, dx / far
            part = data.width * life / 2
            place.x1 = place.x0 + side_x * part
            place.y1 = place.y0 + side_y * part
            place.x0 -= side_x * part
            place.y0 -= side_y * part
        corner = write_corner(
            corner, place.x0, place.y0, -1, data.color, life)
        corner = write_corner(corner, place.x1, place.y1, 1, data.color, life)
    # All trails are one long strip. The first and the last corner are there
    # twice, and so nothing is seen between two trails.
    memcpy(corners, corners + FLOATS, FLOATS * sizeof(float))
    memcpy(corner, corner - FLOATS, FLOATS * sizeof(float))
    return 2 * count + 2


cdef class TrailComponent(MemComponent):
    '''
    The trail of one entity. Its values can be changed at any time.
    '''

    @property
    def entity_id(self):
        '''
        unsigned int: The entity this component belongs to, or <unsigned int>-1
        if it is not in use.
        '''
        return (<TrailStruct*>self.pointer).entity_id

    @property
    def color(self):
        '''tuple: Red, green, blue and alpha, from 0 to 255.'''
        cdef TrailStruct* data = <TrailStruct*>self.pointer
        return tuple([round(data.color[i] * 255) for i in range(4)])

    @color.setter
    def color(self, value):
        set_color(<TrailStruct*>self.pointer, value)

    @property
    def width(self):
        '''float: How wide the trail is where it begins. A blade doesn't use
        it.'''
        return (<TrailStruct*>self.pointer).width

    @width.setter
    def width(self, float value):
        set_width(<TrailStruct*>self.pointer, value)

    @property
    def seconds(self):
        '''float: After this time, the trail has faded.'''
        return (<TrailStruct*>self.pointer).seconds

    @seconds.setter
    def seconds(self, float value):
        set_seconds(<TrailStruct*>self.pointer, value)

    @property
    def offset(self):
        '''
        tuple: Where the trail begins, seen from the middle of the entity. For
        a blade, this is its first end. Set it to get a line.
        '''
        cdef TrailStruct* data = <TrailStruct*>self.pointer
        return (data.blade[0], data.blade[1])

    @offset.setter
    def offset(self, value):
        cdef TrailStruct* data = <TrailStruct*>self.pointer
        set_blade(data, value, value)
        data.is_blade = False

    @property
    def blade(self):
        '''
        tuple: Both ends of the blade, seen from the middle of the entity, or
        None if the trail is a line.
        '''
        cdef TrailStruct* data = <TrailStruct*>self.pointer
        if data.is_blade:
            return ((data.blade[0], data.blade[1]),
                    (data.blade[2], data.blade[3]))

    @blade.setter
    def blade(self, value):
        cdef TrailStruct* data = <TrailStruct*>self.pointer
        start, end = value
        set_blade(data, start, end)
        data.is_blade = True

    def clear(self):
        '''
        Forgets where the entity was. Call it when you put the entity somewhere
        else, or there is a line from the old place to the new one.
        '''
        (<TrailStruct*>self.pointer).count = 0


cdef class TrailSystem(StaticMemGameSystem):
    '''
    Processing Depends On: TrailSystem, PositionSystem2D

    Draws a soft band behind its entities. It gets thinner and fades. When an
    entity is removed, its trail stays until it has faded.
    '''

    system_id = StringProperty('trail')
    '''
    Name of this system. It is used in GameWorld.init_gameworld, as the key in
    GameWorld.init_entity, and as the attribute of the entity that returns the
    component.
    '''

    updateable = BooleanProperty(True)
    '''If True, the GameWorld calls update for this system.'''

    processor = BooleanProperty(True)
    '''
    If True, this system processes components of several systems together,
    which are listed in system_names.
    '''

    type_size = NumericProperty(sizeof(TrailStruct))
    '''Size in bytes of the C struct that holds the data of one component.'''

    component_type = ObjectProperty(TrailComponent)
    '''Class of the Python objects that wrap the components.'''

    system_names = ListProperty(['trail', 'position'])
    '''
    List of the system_id of every system whose components are used in update.
    The order has to be kept: the first is this system itself.
    '''

    rotate_system = StringProperty('rotate')
    '''
    The system_id of the system that knows how entities are turned. It is used
    for 'offset' and 'blade', and only if the entity has this component.
    '''

    glow = BooleanProperty(False)
    '''
    If True, trails make what is behind them brighter, like light. Good for
    lasers and magic.
    '''

    def __cinit__(self, **kwargs):
        self.lost = NULL
        self.lost_count = self.lost_space = 0

    def __init__(self, **kwargs):
        self.meshes = []
        self.corners = []
        self.numbers = array('H')
        self.canvas = RenderContext(use_parent_projection=True)
        self.canvas.shader.vs = TRAIL_VERTEX
        self.canvas.shader.fs = TRAIL_FRAGMENT
        if not self.canvas.shader.success:
            raise RuntimeError('The shader for the trails does not work here')
        super().__init__(**kwargs)
        with self.canvas.before:
            Callback(self.mix_colors)
        with self.canvas.after:
            Callback(_normal)

    def __dealloc__(self):
        PyMem_Free(self.lost)

    def mix_colors(self, instruction):
        '''Used while drawing: how the trail is mixed with what is behind.'''
        cgl.glBlendFunc(
            GL_SRC_ALPHA, GL_ONE if self.glow else GL_ONE_MINUS_SRC_ALPHA)

    def init_component(self, unsigned int component_index,
                       unsigned int entity_id, str zone, args):
        '''
        Args:
            args (dict): All of them are optional:

            'color' (tuple): Red, green, blue and alpha, from 0 to 255.
            Defaults to white.

            'width' (float): How wide the trail is where it begins. Defaults
            to 10.

            'seconds' (float): After this time, it has faded. Defaults to .3.

            'offset' (tuple): Where it begins, seen from the middle of the
            entity. It turns with the entity. Defaults to (0, 0).

            'blade' (tuple): Two places instead of one **offset**, such as the
            handle and the tip of a sword. Then the trail is as wide as the
            blade.
        '''
        cdef MemoryZone memory_zone = self.imz_components.memory_zone
        cdef TrailStruct* data = <TrailStruct*>(
            memory_zone.get_pointer(component_index))
        set_trail(data, args)
        data.newest = data.count = 0
        data.entity_id = entity_id
        return self.entity_components.add_entity(entity_id, zone)

    def clear_component(self, unsigned int component_index):
        '''
        Resets the component at **component_index** to its default values, so
        that it can be used by the next entity.

        Args:
            component_index (unsigned int): Index of the component to be
            cleared.
        '''
        cdef MemoryZone memory_zone = self.imz_components.memory_zone
        cdef TrailStruct* data = <TrailStruct*>(
            memory_zone.get_pointer(component_index))
        memset(data, 0, sizeof(TrailStruct))
        data.entity_id = -1

    def remove_component(self, unsigned int component_index):
        '''
        Removes the component from the aggregator of this system before it is
        cleared and its slot is made available again. The trail stays until it
        has faded.

        Args:
            component_index (unsigned int): Index of the component to be
            removed.
        '''
        cdef TrailComponent component = self.components[component_index]
        cdef TrailStruct* data = <TrailStruct*>component.pointer
        if data.count > 1:
            self.keep(data)
        self.entity_components.remove_entity(data.entity_id)
        super().remove_component(component_index)

    cdef int keep(self, TrailStruct* trail) except -1:
        '''Copies a trail whose entity is removed'''
        cdef TrailStruct* lost
        cdef unsigned int space
        if self.lost_count == self.lost_space:
            space = max(16, 2 * self.lost_space)
            lost = <TrailStruct*>PyMem_Realloc(
                self.lost, space * sizeof(TrailStruct))
            if lost == NULL:
                raise MemoryError()
            self.lost, self.lost_space = lost, space
        self.lost[self.lost_count] = trail[0]
        self.lost_count += 1
        return 0

    def clear(self):
        '''
        Forgets all trails, also those whose entities are removed. Call it when
        a new level begins.
        '''
        cdef void** data = <void**>self.entity_components.memory_block.data
        cdef unsigned int width = self.entity_components.count
        cdef unsigned int i
        for i in range(self.entity_components.memory_block.count):
            if data[i * width] != NULL:
                (<TrailStruct*>data[i * width]).count = 0
        self.lost_count = 0
        self.show_nothing(0)

    def show_nothing(self, int first):
        '''Empties the meshes from this one on. Used by **update**.'''
        for mesh in self.meshes[first:]:
            if mesh.indices:
                mesh.indices = []
                mesh.vertices = []

    cdef int show(self, int sheet, unsigned int count) except -1:
        '''Gives some corners to the graphics card'''
        if sheet == len(self.meshes):
            with self.canvas:
                self.meshes.append(
                    Mesh(fmt=TRAIL_FORMAT, mode='triangle_strip'))
        if len(self.numbers) < count:
            self.numbers = array('H', range(min(MOST_CORNERS, 2 * count)))
        mesh = self.meshes[sheet]
        mesh.vertices = memoryview(self.corners[sheet])[:count * FLOATS]
        mesh.indices = memoryview(self.numbers)[:count]
        return 0

    def update(self, dt):
        '''
        Remembers where every entity is now, and draws the trails.

        Args:
            dt (float): Time since the last update in seconds.
        '''
        cdef void** data = <void**>self.entity_components.memory_block.data
        cdef unsigned int width = self.entity_components.count
        cdef unsigned int count = self.entity_components.memory_block.count
        cdef unsigned int i, used = 0, space = 0
        cdef int sheet = -1
        cdef TrailStruct* trail
        cdef PositionStruct2D* position
        cdef float[::1] corners
        cdef float turn
        cdef SystemManager systems = self.gameworld.system_manager
        cdef bint turns = self.rotate_system in systems.system_index
        entities = self.gameworld.entities
        for i in range(count + self.lost_count):
            if i < count:
                trail = <TrailStruct*>data[i * width]
                if trail == NULL:
                    continue
                position = <PositionStruct2D*>data[i * width + 1]
                turn = 0
                if turns and (trail.blade[0] or trail.blade[1]
                              or trail.blade[2] or trail.blade[3]):
                    try:
                        turn = getattr(entities[trail.entity_id],
                                       self.rotate_system).r
                    except NoComponentActiveError:
                        pass
                remember(trail, position.x, position.y, turn, dt)
            else:
                trail = &self.lost[i - count]
                get_older(trail, dt)
            if used + MOST_FOR_ONE > space:
                # It's full, so take more space, or the next mesh
                if sheet >= 0 and 2 * space > MOST_CORNERS:
                    self.show(sheet, used)
                    space = used = 0
                if space == 0:
                    sheet += 1
                    if sheet == len(self.corners):
                        self.corners.append(
                            array('f', bytes(4 * FLOATS * 1024)))
                    space = len(self.corners[sheet]) // FLOATS
                else:
                    # A new one, because the mesh still uses the old one
                    space *= 2
                    self.corners[sheet] = self.corners[sheet] + array(
                        'f', bytes(4 * FLOATS * (space // 2)))
                corners = self.corners[sheet]
            used += write_trail(&corners[used * FLOATS], trail)
        # Forget the lost trails that have faded
        i = 0
        while i < self.lost_count:
            trail = &self.lost[i]
            if trail.places[trail.newest].age >= trail.seconds:
                self.lost_count -= 1
                trail[0] = self.lost[self.lost_count]
            else:
                i += 1
        if used:
            self.show(sheet, used)
            sheet += 1
        self.show_nothing(max(0, sheet))


Factory.register('TrailSystem', cls=TrailSystem)
