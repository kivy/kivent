# cython: embedsignature=True
# cython: cdivision=True
"""
Night and lights.

- **LightSystem**: Makes the game dark, and every light brightens the place
  around it.
- **LightComponent**: The light of one entity, for example a torch.
- **BlockerSystem**: Knows what stops light, for example a tree or a wall.
- **BlockerComponent**: The shape of one entity that stops light.

How it works: all lights are drawn into a small hidden picture that is filled
with the color of the night. This picture is laid over the game, and the colors
of both are multiplied. So a white place in it leaves the game as it is, and a
dark place makes it dark.

A light without shadows is a square. A light with shadows is cut into
triangles, like a cake: each of them ends at the first thing that is in the way.
"""
from array import array

from cpython.mem cimport PyMem_Free, PyMem_Realloc
from kivy.core.window import Window
from kivy.factory import Factory
from kivy.graphics import (
    Callback, ClearBuffers, ClearColor, Fbo, Mesh, Rectangle, RenderContext)
from kivy.graphics.opengl import (
    GL_DST_COLOR, GL_ONE, GL_ONE_MINUS_SRC_ALPHA, GL_SRC_ALPHA, GL_ZERO,
    glBlendFunc)
from kivy.graphics.transformation import Matrix
from kivy.properties import (
    BooleanProperty, ListProperty, NumericProperty, ObjectProperty,
    StringProperty)
from libc.math cimport atan2, cos, fabs, sin, sinf
from libc.stdlib cimport qsort
from libc.string cimport memset

from kivent_core.memory_handlers.zone cimport MemoryZone
from kivent_core.systems.position_systems cimport PositionStruct2D
from kivent_core.systems.staticmemgamesystem cimport (
    MemComponent, StaticMemGameSystem)

# x, y, the place in the light from -1 to 1, and the color
cdef enum:
    FLOATS = 7
    CORNERS = 4
    # The graphics card counts the corners with 16 bits
    MOST_LIGHTS = 16383
    MOST_TRIANGLES = 21845
    # What one light can look at
    MOST_EDGES = 512
    MOST_ANGLES = 2048

LIGHT_FORMAT = [
    (b'vPosition', 2, 'float'), (b'vPlace', 2, 'float'),
    (b'vColor', 3, 'float')]

# Kivy's own names for what goes from one shader to the other. It needs them
# while only one of the two is set.
LIGHT_VERTEX = '''
#ifdef GL_ES
    precision highp float;
#endif
attribute vec2 vPosition;
attribute vec2 vPlace;
attribute vec3 vColor;
uniform mat4 projection_mat;
varying vec2 tex_coord0;
varying vec4 frag_color;
void main(void) {
    tex_coord0 = vPlace;
    frag_color = vec4(vColor, 1.0);
    gl_Position = projection_mat * vec4(vPosition, 0.0, 1.0);
}
'''
# Bright in the middle, and it fades to nothing without an edge
LIGHT_FRAGMENT = '''
#ifdef GL_ES
    precision mediump float;
#endif
varying vec2 tex_coord0;
varying vec4 frag_color;
void main(void) {
    float light = max(0.0, 1.0 - dot(tex_coord0, tex_coord0));
    gl_FragColor = vec4(frag_color.rgb * light * light, 1.0);
}
'''


def _add(instruction):
    glBlendFunc(GL_ONE, GL_ONE)


def _multiply(instruction):
    glBlendFunc(GL_DST_COLOR, GL_ZERO)


def _normal(instruction):
    glBlendFunc(GL_SRC_ALPHA, GL_ONE_MINUS_SRC_ALPHA)


def _light_context():
    """What draws lights: a mesh, and where they are on the screen"""
    context = RenderContext(use_parent_projection=False,
                            use_parent_modelview=False)
    context.shader.vs = LIGHT_VERTEX
    context.shader.fs = LIGHT_FRAGMENT
    if not context.shader.success:
        raise RuntimeError('The shader for the lights does not work here')
    with context:
        Callback(_add)
        mesh = Mesh(fmt=LIGHT_FORMAT, mode='triangles')
        shadow_mesh = Mesh(fmt=LIGHT_FORMAT, mode='triangles')
        Callback(_normal)
    return context, mesh, shadow_mesh


cdef float unsteady(float time, unsigned int entity_id) noexcept nogil:
    """Between 0 and 1, like the flame of a candle. Every entity is different"""
    cdef float t = time + entity_id * 7.31
    return .5 + (sinf(t * 9.7) + sinf(t * 14.3 + 1.7) + sinf(t * 23.9 + .6)) / 6


cdef class LightComponent(MemComponent):
    """The light of one entity. You can change everything while it is on."""

    @property
    def entity_id(self):
        """unsigned int: The entity, or <unsigned int>-1 if not in use."""
        return (<LightStruct*>self.pointer).entity_id

    @property
    def radius(self):
        """float: How far the light reaches."""
        return (<LightStruct*>self.pointer).radius

    @radius.setter
    def radius(self, float value):
        (<LightStruct*>self.pointer).radius = value

    @property
    def color(self):
        """tuple: Red, green and blue, from 0 to 255."""
        cdef LightStruct* data = <LightStruct*>self.pointer
        return tuple([round(data.color[i] * 255) for i in range(3)])

    @color.setter
    def color(self, value):
        cdef LightStruct* data = <LightStruct*>self.pointer
        cdef float red = value[0], green = value[1], blue = value[2]
        data.color[0] = red / 255.
        data.color[1] = green / 255.
        data.color[2] = blue / 255.

    @property
    def strength(self):
        """float: How bright it is. 1 is normal, 0 is no light."""
        return (<LightStruct*>self.pointer).strength

    @strength.setter
    def strength(self, float value):
        (<LightStruct*>self.pointer).strength = value

    @property
    def glow(self):
        """float: How much the air around it shines, from 0 to 1. Without it, a
        light only shows the pictures as they are. It fades by day."""
        return (<LightStruct*>self.pointer).glow

    @glow.setter
    def glow(self, float value):
        (<LightStruct*>self.pointer).glow = value

    @property
    def flicker(self):
        """float: How unsteady it is. 0 is a lamp, 0.2 is a torch."""
        return (<LightStruct*>self.pointer).flicker

    @flicker.setter
    def flicker(self, float value):
        (<LightStruct*>self.pointer).flicker = value

    @property
    def offset(self):
        """tuple: Moves the light away from the position of the entity."""
        cdef LightStruct* data = <LightStruct*>self.pointer
        return (data.x, data.y)

    @offset.setter
    def offset(self, value):
        cdef LightStruct* data = <LightStruct*>self.pointer
        data.x, data.y = value

    @property
    def on(self):
        """bool: False turns the light off."""
        return bool((<LightStruct*>self.pointer).on)

    @on.setter
    def on(self, value):
        (<LightStruct*>self.pointer).on = bool(value)


    @property
    def shadows(self):
        """bool: True if things with a blocker stop this light."""
        return bool((<LightStruct*>self.pointer).shadows)

    @shadows.setter
    def shadows(self, value):
        (<LightStruct*>self.pointer).shadows = bool(value)


cdef class BlockerComponent(MemComponent):
    """What stops light at one entity."""

    @property
    def entity_id(self):
        """unsigned int: The entity, or <unsigned int>-1 if not in use."""
        return (<BlockerStruct*>self.pointer).entity_id

    @property
    def points(self):
        """list: The corners, seen from the position of the entity. You can
        set new ones, for example when a door opens."""
        cdef BlockerStruct* data = <BlockerStruct*>self.pointer
        return [(data.points[2 * i], data.points[2 * i + 1])
                for i in range(data.count)]

    @points.setter
    def points(self, value):
        write_points(<BlockerStruct*>self.pointer, value)

    @property
    def on(self):
        """bool: False lets the light through."""
        return bool((<BlockerStruct*>self.pointer).on)

    @on.setter
    def on(self, value):
        (<BlockerStruct*>self.pointer).on = bool(value)


cdef int write_points(BlockerStruct* data, points) except -1:
    """Saves the corners, always against the clock"""
    points = [(float(x), float(y)) for x, y in points]
    if not 3 <= len(points) <= MOST_POINTS:
        raise ValueError(f'A blocker has 3 to {MOST_POINTS} corners, '
                         f'not {len(points)}')
    # Twice the area. It is negative if they go around with the clock.
    if sum(points[i - 1][0] * y - x * points[i - 1][1]
           for i, (x, y) in enumerate(points)) < 0:
        points.reverse()
    cdef int i
    data.count = len(points)
    data.reach = max((x * x + y * y) ** .5 for x, y in points)
    for i in range(data.count):
        data.points[2 * i], data.points[2 * i + 1] = points[i]
    return 0


cdef class BlockerSystem(StaticMemGameSystem):
    """
    Processing Depends On: BlockerSystem, PositionSystem2D

    Knows what stops light. It draws nothing. LightSystem asks it for every
    light that has shadows.
    """
    system_id = StringProperty('blocker')
    """The name of this system."""
    processor = BooleanProperty(True)
    """It keeps its own list of components, together with the positions."""
    system_names = ListProperty(['blocker', 'position'])
    """The components it works with. Keep this order."""
    type_size = NumericProperty(sizeof(BlockerStruct))
    """Bytes for each component."""
    component_type = ObjectProperty(BlockerComponent)
    """The class of the components."""

    def init_component(self, unsigned int component_index,
                       unsigned int entity_id, str zone, args):
        """
        Args:
            args (dict): The shape: 'width' and 'height' for a box, 'radius'
            for a circle, or 'points' for your own corners. 'offset' and 'on'
            are optional.
        """
        cdef BlockerStruct* data = <BlockerStruct*>(
            self.imz_components.memory_zone.get_pointer(component_index))
        shape = set(args) - {'offset', 'on'}
        x, y = args.get('offset', (0, 0))
        if shape == {'width', 'height'}:
            w, h = args['width'] / 2, args['height'] / 2
            points = [(-w, -h), (w, -h), (w, h), (-w, h)]
        elif shape == {'radius'}:
            points = [(args['radius'] * cos(turn * .5235987755982988),
                       args['radius'] * sin(turn * .5235987755982988))
                      for turn in range(12)]
        elif shape == {'points'}:
            points = args['points']
        else:
            raise ValueError("A blocker needs 'width' and 'height', or "
                             f"'radius', or 'points', not {sorted(shape)}")
        write_points(data, [(px + x, py + y) for px, py in points])
        data.on = bool(args.get('on', True))
        data.entity_id = entity_id
        self.entity_components.add_entity(entity_id, zone)

    def remove_component(self, unsigned int component_index):
        """Removes the blocker of an entity."""
        cdef BlockerStruct* data = <BlockerStruct*>(
            self.imz_components.memory_zone.get_pointer(component_index))
        self.entity_components.remove_entity(data.entity_id)
        super().remove_component(component_index)

    def clear_component(self, unsigned int component_index):
        """Resets the component, so that the next entity can use it."""
        cdef BlockerStruct* data = <BlockerStruct*>(
            self.imz_components.memory_zone.get_pointer(component_index))
        memset(data, 0, sizeof(BlockerStruct))
        data.entity_id = -1


cdef class LightSystem(StaticMemGameSystem):
    """
    Processing Depends On: LightSystem, PositionSystem2D

    Makes the game dark, and shows it where a light is. Everything that is
    drawn before this system gets dark, so add it after all renderers. What
    comes later, such as a health bar, stays bright.
    """
    system_id = StringProperty('light')
    """The name of this system."""
    updateable = BooleanProperty(True)
    """It draws the lights again in every frame."""
    processor = BooleanProperty(True)
    """It keeps its own list of components, together with the positions."""
    system_names = ListProperty(['light', 'position'])
    """The components it works with. Keep this order."""
    type_size = NumericProperty(sizeof(LightStruct))
    """Bytes for each component."""
    component_type = ObjectProperty(LightComponent)
    """The class of the components."""
    darkness = ListProperty([.1, .1, .25])
    """The color where no light is: red, green and blue from 0 to 1.
    (1, 1, 1) is a bright day."""
    detail = NumericProperty(.5)
    """Size of the hidden picture, where 1 is as big as the window. Lights are
    soft, so a small one looks the same and is faster."""
    blocker_system = StringProperty('blocker')
    """The name of the BlockerSystem. Only lights with shadows need it."""
    visible_lights = NumericProperty(0)
    """How many lights were on the screen in the last frame."""

    def __cinit__(self, **kwargs):
        self.light_data = self.glow_data = NULL
        self.shadow_data = self.shadow_glow_data = NULL
        self.space = self.shadow_space = 0

    def __init__(self, **kwargs):
        self.projection = None
        # The corners are given as they are on the screen, from -1 to 1
        self.canvas = RenderContext(use_parent_projection=False,
                                    use_parent_modelview=False)
        self.canvas['projection_mat'] = Matrix()
        self.canvas['modelview_mat'] = Matrix()
        self.lights, self.light_mesh, self.shadow_mesh = _light_context()
        self.glows, self.glow_mesh, self.shadow_glow_mesh = _light_context()
        super().__init__(**kwargs)
        with self.canvas:
            # The camera can still move after our update
            Callback(self._follow_camera)
            self.fbo = Fbo(size=self._picture_size())
            Callback(_multiply)
            self.overlay = Rectangle(pos=(-1, -1), size=(2, 2),
                                     texture=self.fbo.texture)
            Callback(_normal)
        self.canvas.add(self.glows)
        with self.fbo:
            self.clear_color = ClearColor(*self.darkness[:3], 1)
            ClearBuffers()
        self.fbo.add(self.lights)
        Window.bind(size=self._resize)
        self.bind(detail=self._resize)

    def __dealloc__(self):
        PyMem_Free(self.light_data)
        PyMem_Free(self.glow_data)
        PyMem_Free(self.shadow_data)
        PyMem_Free(self.shadow_glow_data)

    def _picture_size(self):
        return [max(1, round(side * self.detail)) for side in Window.size]

    def _resize(self, *args):
        self.fbo.size = self._picture_size()
        self.overlay.texture = self.fbo.texture

    def on_darkness(self, instance, value):
        """Changes the color of the night."""
        if self.clear_color is not None:
            self.clear_color.rgba = (*value[:3], 1)

    def _camera(self):
        """The matrix that turns places in the game into places on the
        screen"""
        if self.gameview is None:
            return Window.render_context['projection_mat']
        return self.gameworld.system_manager[
            self.gameview].canvas['projection_mat']

    def _follow_camera(self, instruction):
        projection = self._camera()
        if (self.projection is None
                or projection.get() != self.projection.get()):
            self.projection = projection
            self.lights['projection_mat'] = projection
            self.glows['projection_mat'] = projection

    def init_component(self, unsigned int component_index,
                       unsigned int entity_id, str zone, args):
        """
        Args:
            args (dict): 'radius' is needed. 'color', 'strength', 'glow',
            'flicker', 'offset', 'on' and 'shadows' are optional, see
            LightComponent.
        """
        cdef LightStruct* data = <LightStruct*>(
            self.imz_components.memory_zone.get_pointer(component_index))
        unknown = set(args) - {'radius', 'color', 'strength', 'glow',
                               'flicker', 'offset', 'on', 'shadows'}
        if unknown:
            raise ValueError(f'A light has no {sorted(unknown)}')
        if args.get('shadows') and self._blockers() is None:
            raise ValueError(
                "A light with shadows needs a BlockerSystem with the name "
                f"'{self.blocker_system}'")
        cdef float radius = args['radius'], strength = args.get('strength', 1.)
        cdef float glow = args.get('glow', 0.), flicker = args.get('flicker', 0.)
        cdef float x, y, red, green, blue
        x, y = args.get('offset', (0., 0.))
        red, green, blue = args.get('color', (255, 255, 255))[:3]
        data.radius = radius
        data.strength = strength
        data.glow = glow
        data.flicker = flicker
        data.x = x
        data.y = y
        data.color[0] = red / 255.
        data.color[1] = green / 255.
        data.color[2] = blue / 255.
        data.on = bool(args.get('on', True))
        data.shadows = bool(args.get('shadows', False))
        data.entity_id = entity_id
        self.entity_components.add_entity(entity_id, zone)

    def _blockers(self):
        """The BlockerSystem, or None"""
        manager = self.gameworld.system_manager
        try:
            return manager[self.blocker_system]
        except (KeyError, IndexError):
            return None

    def remove_component(self, unsigned int component_index):
        """Removes the light of an entity."""
        cdef LightStruct* data = <LightStruct*>(
            self.imz_components.memory_zone.get_pointer(component_index))
        self.entity_components.remove_entity(data.entity_id)
        super().remove_component(component_index)

    def clear_component(self, unsigned int component_index):
        """Resets the component, so that the next entity can use it."""
        cdef LightStruct* data = <LightStruct*>(
            self.imz_components.memory_zone.get_pointer(component_index))
        memset(data, 0, sizeof(LightStruct))
        data.entity_id = -1

    cdef int make_space(self, int count) except -1:
        """Makes sure that this many lights can be drawn"""
        if count <= self.space:
            return 0
        cdef size_t size = count * CORNERS * FLOATS * sizeof(float)
        cdef float* data = <float*>PyMem_Realloc(self.light_data, size)
        if data == NULL:
            raise MemoryError()
        self.light_data = data
        data = <float*>PyMem_Realloc(self.glow_data, size)
        if data == NULL:
            raise MemoryError()
        self.glow_data = data
        self.space = count
        return 0

    cdef int make_shadow_space(self, int triangles) except -1:
        """Makes sure that this many triangles can be drawn"""
        if triangles <= self.shadow_space:
            return 0
        triangles = max(triangles, 2 * self.shadow_space)
        cdef size_t size = triangles * 3 * FLOATS * sizeof(float)
        cdef float* data = <float*>PyMem_Realloc(self.shadow_data, size)
        if data == NULL:
            raise MemoryError()
        self.shadow_data = data
        data = <float*>PyMem_Realloc(self.shadow_glow_data, size)
        if data == NULL:
            raise MemoryError()
        self.shadow_glow_data = data
        self.shadow_space = triangles
        return 0

    def _update(self, dt):
        # Once in every frame is enough, like the renderers do it
        self.update(dt)

    def update(self, float dt):
        """
        Draws all lights that can be seen.

        Args:
            dt (float): Time since the last update in seconds.
        """
        cdef void** component_data = <void**>(
            self.entity_components.memory_block.data)
        cdef unsigned int width = self.entity_components.count
        cdef unsigned int count = self.entity_components.memory_block.count
        cdef unsigned int i
        cdef LightStruct* data
        cdef PositionStruct2D* position
        cdef int lights = 0, glows = 0, shadow_lights = 0
        cdef int triangles = 0, glow_triangles = 0, edges, angles, added
        cdef Edge[MOST_EDGES] edge
        cdef double[MOST_ANGLES] angle
        cdef void** blocker_data = NULL
        cdef unsigned int blocker_width = 0, blocker_count = 0
        cdef BlockerSystem blockers = self._blockers()
        if blockers is not None:
            blocker_data = <void**>blockers.entity_components.memory_block.data
            blocker_width = blockers.entity_components.count
            blocker_count = blockers.entity_components.memory_block.count
        cdef float x, y, radius, strength, wild
        cdef float left, bottom, right, top
        # By day, nobody sees the air shine
        cdef float night = 1. - max(self.darkness[:3])
        night = min(1., max(0., night))
        self.time += dt
        self.make_space(min(MOST_LIGHTS, self.get_active_component_count()))
        left, bottom, right, top = self._seen()
        for i in range(count):
            data = <LightStruct*>component_data[i * width]
            if data == NULL or not data.on:
                continue
            position = <PositionStruct2D*>component_data[i * width + 1]
            x = position.x + data.x
            y = position.y + data.y
            radius = data.radius
            strength = data.strength
            if data.flicker > 0:
                wild = 1. - data.flicker * unsteady(self.time, data.entity_id)
                wild = max(0., wild)
                strength *= wild
                radius *= .5 + .5 * wild
            if (radius <= 0 or strength <= 0 or x + radius < left
                    or x - radius > right or y + radius < bottom
                    or y - radius > top):
                continue
            if data.shadows and blocker_data != NULL:
                edges = find_edges(blocker_data, blocker_width, blocker_count,
                                   x, y, radius, edge)
                # Without anything near, it is a light like all others
                if edges > 0:
                    angles = find_angles(edge, &edges, angle)
                    if triangles + angles <= MOST_TRIANGLES:
                        self.make_shadow_space(triangles + angles)
                        added = write_cake(
                            self.shadow_data + triangles * 3 * FLOATS, edge,
                            edges, angle, angles, x, y, radius, strength,
                            data.color)
                        triangles += added
                        shadow_lights += 1
                        if data.glow > 0 and night > 0:
                            write_cake(
                                self.shadow_glow_data
                                + glow_triangles * 3 * FLOATS, edge, edges,
                                angle, angles, x, y, radius,
                                strength * data.glow * night, data.color)
                            glow_triangles += added
                        continue
            if lights == self.space:
                break
            write_light(self.light_data + lights * CORNERS * FLOATS, x, y,
                        radius, strength, data.color)
            lights += 1
            if data.glow > 0 and night > 0:
                write_light(self.glow_data + glows * CORNERS * FLOATS, x, y,
                            radius, strength * data.glow * night, data.color)
                glows += 1
        show(self.light_mesh, self.light_data, lights)
        show(self.glow_mesh, self.glow_data, glows)
        show_triangles(self.shadow_mesh, self.shadow_data, triangles)
        show_triangles(self.shadow_glow_mesh, self.shadow_glow_data,
                       glow_triangles)
        self.visible_lights = lights + shadow_lights

    def _seen(self):
        """The part of the game that is on the screen: left, bottom, right,
        top"""
        cdef float x, y
        inverse = self._camera().inverse()
        corners = [inverse.transform_point(x, y, 0)
                   for x in (-1, 1) for y in (-1, 1)]
        across = [corner[0] for corner in corners]
        up = [corner[1] for corner in corners]
        # The camera can still move a bit in this frame
        x = (max(across) - min(across)) * .1
        y = (max(up) - min(up)) * .1
        return (min(across) - x, min(up) - y, max(across) + x, max(up) + y)


cdef void write_light(float* corner, float x, float y, float radius,
                      float strength, float* color) noexcept nogil:
    """A square that is as big as the light"""
    cdef int i
    cdef float across, up
    for i in range(CORNERS):
        across = 1. if i in (1, 2) else -1.
        up = 1. if i > 1 else -1.
        corner[0] = x + across * radius
        corner[1] = y + up * radius
        corner[2] = across
        corner[3] = up
        corner[4] = color[0] * strength
        corner[5] = color[1] * strength
        corner[6] = color[2] * strength
        corner += FLOATS


# One side of a blocker. All places are seen from the light, and 1 is as far as
# it reaches.
ctypedef struct Edge:
    double ax
    double ay
    double bx
    double by


cdef bint is_inside(BlockerStruct* data, float x, float y) noexcept nogil:
    """If the light is in the middle of the blocker"""
    cdef int i, j = data.count - 1
    cdef float ax, ay, bx, by
    cdef bint inside = False
    for i in range(data.count):
        ax, ay = data.points[2 * i], data.points[2 * i + 1]
        bx, by = data.points[2 * j], data.points[2 * j + 1]
        if (ay > y) != (by > y) and x < (bx - ax) * (y - ay) / (by - ay) + ax:
            inside = not inside
        j = i
    return inside


cdef bint cut(Edge* edge) noexcept nogil:
    """Cuts off what is outside the square of the light. False if nothing is
    left"""
    cdef double dx = edge.bx - edge.ax, dy = edge.by - edge.ay
    cdef double start = 0, end = 1, step, room, part
    cdef int side
    for side in range(4):
        if side == 0:
            step, room = -dx, edge.ax + 1
        elif side == 1:
            step, room = dx, 1 - edge.ax
        elif side == 2:
            step, room = -dy, edge.ay + 1
        else:
            step, room = dy, 1 - edge.ay
        if step == 0:
            if room < 0:
                return False
            continue
        part = room / step
        if step < 0:
            start = max(start, part)
        else:
            end = min(end, part)
    if start >= end:
        return False
    edge.bx, edge.by = edge.ax + dx * end, edge.ay + dy * end
    edge.ax, edge.ay = edge.ax + dx * start, edge.ay + dy * start
    return True


cdef int find_edges(void** components, unsigned int width, unsigned int count,
                    float x, float y, float radius, Edge* edges) noexcept nogil:
    """The sides that stop this light. Only the sides at the back count, so a
    thing itself is bright, and its shadow starts behind it. A light that is
    inside a blocker, such as a lamp in its post, is not stopped by it."""
    cdef unsigned int i
    cdef int side, after, found = 0
    cdef BlockerStruct* data
    cdef PositionStruct2D* position
    cdef float far_x, far_y, reach
    cdef Edge* edge
    for i in range(count):
        data = <BlockerStruct*>components[i * width]
        if data == NULL or not data.on:
            continue
        position = <PositionStruct2D*>components[i * width + 1]
        far_x, far_y = position.x - x, position.y - y
        reach = radius + data.reach
        if (fabs(far_x) > reach or fabs(far_y) > reach
                or is_inside(data, -far_x, -far_y)):
            continue
        for side in range(data.count):
            # Four places stay free for the border
            if found == MOST_EDGES - 4:
                return found
            after = side + 1 if side + 1 < data.count else 0
            edge = edges + found
            edge.ax = (far_x + data.points[2 * side]) / radius
            edge.ay = (far_y + data.points[2 * side + 1]) / radius
            edge.bx = (far_x + data.points[2 * after]) / radius
            edge.by = (far_y + data.points[2 * after + 1]) / radius
            # The light sees the inner side of it
            if edge.ax * edge.by - edge.ay * edge.bx > 1e-9 and cut(edge):
                found += 1
    return found


cdef int smaller(const void* a, const void* b) noexcept nogil:
    cdef double first = (<double*>a)[0], second = (<double*>b)[0]
    return (first > second) - (first < second)


cdef int find_angles(Edge* edges, int* count, double* angles) noexcept nogil:
    """The directions in which something begins, ends or crosses, in order. It
    adds the border of the light to the sides."""
    cdef int i, j, found = 0, blocking = count[0]
    cdef double ex, ey, fx, fy, across, s, t
    cdef Edge* a
    cdef Edge* b
    cdef double* corner = [-1, -1, 1, -1, 1, 1, -1, 1, -1, -1]
    for i in range(4):
        a = edges + blocking + i
        a.ax, a.ay = corner[2 * i], corner[2 * i + 1]
        a.bx, a.by = corner[2 * i + 2], corner[2 * i + 3]
        angles[found] = atan2(a.ay, a.ax)
        found += 1
    for i in range(blocking):
        a = edges + i
        angles[found] = atan2(a.ay, a.ax)
        angles[found + 1] = atan2(a.by, a.bx)
        found += 2
    # Two things can stand in each other
    for i in range(blocking):
        a = edges + i
        ex, ey = a.bx - a.ax, a.by - a.ay
        for j in range(i + 1, blocking):
            b = edges + j
            fx, fy = b.bx - b.ax, b.by - b.ay
            across = ex * fy - ey * fx
            if across == 0:
                continue
            s = ((b.ax - a.ax) * fy - (b.ay - a.ay) * fx) / across
            t = ((b.ax - a.ax) * ey - (b.ay - a.ay) * ex) / across
            if 0 < s < 1 and 0 < t < 1 and found < MOST_ANGLES:
                angles[found] = atan2(a.ay + s * ey, a.ax + s * ex)
                found += 1
    qsort(angles, found, sizeof(double), smaller)
    count[0] = blocking + 4
    return found


cdef void place_on(Edge* edge, double turn, double* x, double* y) noexcept nogil:
    """Where a ray meets this side"""
    cdef double dx = cos(turn), dy = sin(turn)
    cdef double ex = edge.bx - edge.ax, ey = edge.by - edge.ay
    cdef double across = dx * ey - dy * ex, part = 0
    if across != 0:
        part = min(1., max(0., (edge.ax * dy - edge.ay * dx) / across))
    x[0], y[0] = edge.ax + part * ex, edge.ay + part * ey


cdef int write_cake(float* corner, Edge* edges, int count, double* angles,
                    int angle_count, float x, float y, float radius,
                    float strength, float* color) noexcept nogil:
    """Between two directions, the nearest side is always the same. So each
    piece is a triangle. Returns how many there are."""
    cdef int i, j, k, nearest, written = 0
    cdef double start, end, dx, dy, ex, ey, across, part, far, best
    cdef double[6] places
    cdef Edge* edge
    for i in range(angle_count):
        start = angles[i]
        end = (angles[i + 1] if i + 1 < angle_count
               else angles[0] + 6.283185307179586)
        if end - start < 1e-7:
            continue
        dx, dy = cos((start + end) / 2), sin((start + end) / 2)
        nearest, best = -1, 1e9
        for j in range(count):
            edge = edges + j
            ex, ey = edge.bx - edge.ax, edge.by - edge.ay
            across = dx * ey - dy * ex
            if across == 0:
                continue
            part = (edge.ax * dy - edge.ay * dx) / across
            far = (edge.ax * ey - edge.ay * ex) / across
            if -1e-9 <= part <= 1 + 1e-9 and 0 < far < best:
                nearest, best = j, far
        if nearest < 0:
            continue
        places[0] = places[1] = 0
        place_on(edges + nearest, start, &places[2], &places[3])
        place_on(edges + nearest, end, &places[4], &places[5])
        for k in range(3):
            corner[0] = x + places[2 * k] * radius
            corner[1] = y + places[2 * k + 1] * radius
            corner[2] = places[2 * k]
            corner[3] = places[2 * k + 1]
            corner[4] = color[0] * strength
            corner[5] = color[1] * strength
            corner[6] = color[2] * strength
            corner += FLOATS
        written += 1
    return written


cdef show_triangles(mesh, float* data, int count):
    """Gives the triangles to the graphics card"""
    if count == 0:
        if mesh.indices:
            mesh.indices = []
            mesh.vertices = []
        return
    mesh.vertices = <float[:count * 3 * FLOATS]>data
    if len(mesh.indices) != count * 3:
        mesh.indices = array('H', range(count * 3))


cdef show(mesh, float* data, int count):
    """Gives the corners to the graphics card"""
    if count == 0:
        if mesh.indices:
            mesh.indices = []
            mesh.vertices = []
        return
    mesh.vertices = <float[:count * CORNERS * FLOATS]>data
    if len(mesh.indices) != count * 6:
        mesh.indices = array('H', [
            4 * i + corner for i in range(count)
            for corner in (0, 1, 2, 2, 3, 0)])


Factory.register('LightSystem', cls=LightSystem)
Factory.register('BlockerSystem', cls=BlockerSystem)
