# cython: embedsignature=True
# cython: cdivision=True
"""
Night and lights.

- **LightSystem**: Makes the game dark, and every light brightens the place
  around it.
- **LightComponent**: The light of one entity, for example a torch.
- **ShadowSystem**: Lays shadows on the ground. Each has the shape of its thing.
- **ShadowComponent**: The shadow of one entity.
- **BlockerSystem**: Knows what stops light, for example a wall.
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
from libc.math cimport atan2, cos, fabs, sin, sinf, sqrtf
from libc.stdlib cimport qsort
from libc.string cimport memset

from kivent_core.managers.resource_managers import texture_manager
from kivent_core.memory_handlers.zone cimport MemoryZone
from kivent_core.rendering.model cimport VertexModel
from kivent_core.systems.position_systems cimport PositionStruct2D
from kivent_core.systems.renderers cimport RenderStruct
from kivent_core.systems.staticmemgamesystem cimport (
    MemComponent, StaticMemGameSystem)

# x, y, the place in the light from -1 to 1, the color, and a rest for rounding
cdef enum:
    FLOATS = 8
    CORNERS = 4
    # The graphics card counts the corners with 16 bits
    MOST_LIGHTS = 16383
    MOST_TRIANGLES = 21845
    # What one light can look at
    MOST_EDGES = 512
    # A soft shadow is the mean of this many sharp ones
    SOFT_STEPS = 16
    MOST_ANGLES = 2048
    # A corner of a shadow, see SHADOW_FORMAT
    SHADOW_FLOATS = 20

LIGHT_FORMAT = [
    (b'vPosition', 2, 'float'), (b'vPlace', 2, 'float'),
    (b'vColor', 3, 'float'), (b'vRest', 1, 'float')]

# Kivy's own names for what goes from one shader to the other. It needs them
# while only one of the two is set.
LIGHT_VERTEX = '''
#ifdef GL_ES
    precision highp float;
#endif
attribute vec2 vPosition;
attribute vec2 vPlace;
attribute vec3 vColor;
attribute float vRest;
uniform mat4 projection_mat;
varying vec2 tex_coord0;
varying vec4 frag_color;
void main(void) {
    tex_coord0 = vPlace;
    frag_color = vec4(vColor, vRest);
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
    gl_FragColor = vec4(
        frag_color.rgb * light * light + frag_color.a / 255.0, 1.0);
}
'''


SHADOW_FORMAT = [
    (b'vPosition', 2, 'float'),
    # The place in the picture, and the borders of the picture
    (b'vPicture', 2, 'float'), (b'vBorders', 4, 'float'),
    # The place in the light, and its color
    (b'vPlace', 2, 'float'), (b'vColor', 3, 'float'),
    # How bright the other lights are here
    (b'vOthers', 3, 'float'),
    # How far from the foot, from 0 to 1, and how dark
    (b'vFar', 1, 'float'), (b'vDepth', 1, 'float'),
    # How far from the middle, from -1 to 1, and how wide it is on the ground
    (b'vMiddle', 1, 'float'), (b'vBase', 1, 'float')]

SHADOW_VERTEX = '''
#ifdef GL_ES
    precision highp float;
#endif
attribute vec2 vPosition;
attribute vec2 vPicture;
attribute vec4 vBorders;
attribute vec2 vPlace;
attribute vec3 vColor;
attribute vec3 vOthers;
attribute float vFar;
attribute float vDepth;
attribute float vMiddle;
attribute float vBase;
uniform mat4 projection_mat;
varying vec2 tex_coord0;
varying vec4 frag_color;
varying vec4 borders;
varying vec4 others;
varying vec3 place;
varying vec2 middle;
void main(void) {
    tex_coord0 = vPicture;
    frag_color = vec4(vColor, vDepth);
    borders = vBorders;
    others = vec4(vOthers, 1.0);
    place = vec3(vPlace, vFar);
    middle = vec2(vMiddle, vBase);
    gl_Position = projection_mat * vec4(vPosition, 0.0, 1.0);
}
'''
# The shadow takes away only what its own light gives. So it fades with the
# light, other lights brighten it, and by day it is gone. The farther from the
# foot, the softer it is.
SHADOW_FRAGMENT = '''
#ifdef GL_ES
    #ifdef GL_FRAGMENT_PRECISION_HIGH
        precision highp float;
    #else
        precision mediump float;
    #endif
#endif
varying vec2 tex_coord0;
varying vec4 frag_color;
varying vec4 borders;
varying vec4 others;
varying vec3 place;
varying vec2 middle;
uniform sampler2D texture0;
uniform vec3 night;
uniform float blur;

float shape(vec2 move) {
    vec2 at = tex_coord0 + move;
    vec2 inside = step(borders.xy, at) * step(at, borders.zw);
    return texture2D(texture0, at).a * inside.x * inside.y;
}

void main(void) {
    vec2 far = (borders.zw - borders.xy) * blur * (0.15 + place.z);
    vec2 near = far * 0.5;
    vec2 wide_ring = far * 1.3;
    float dark = 4.0 * shape(vec2(0.0));
    dark += 2.0 * (shape(vec2(near.x, 0.0)) + shape(vec2(-near.x, 0.0))
                   + shape(vec2(0.0, near.y)) + shape(vec2(0.0, -near.y)));
    dark += shape(far * 0.7) + shape(far * -0.7)
            + shape(vec2(far.x, -far.y) * 0.7)
            + shape(vec2(-far.x, far.y) * 0.7);
    dark += shape(vec2(wide_ring.x, 0.0)) + shape(vec2(-wide_ring.x, 0.0))
            + shape(vec2(0.0, wide_ring.y)) + shape(vec2(0.0, -wide_ring.y));
    // The sky reaches the far end better than the foot
    dark = dark / 20.0 * frag_color.a * (1.0 - 0.35 * place.z);
    // Like a tree: narrow on the ground, and soon as wide as the picture
    float wide = middle.y + place.z * 5.0;
    dark *= 1.0 - smoothstep(wide - 0.1, wide + 0.1, abs(middle.x));
    float light = max(0.0, 1.0 - dot(place.xy, place.xy));
    vec3 without = max(vec3(0.0), night + others.rgb);
    vec3 full = min(vec3(1.0), without + frag_color.rgb * light * light);
    vec3 left = min(vec3(1.0), without) / max(full, vec3(0.004));
    gl_FragColor = vec4(mix(vec3(1.0), min(vec3(1.0), left), dark), 1.0);
}
'''

# Lays the hidden picture over the game, a bit blurred, so that nobody sees the
# steps of a soft shadow
SOFT_FRAGMENT = '''
#ifdef GL_ES
    precision mediump float;
#endif
varying vec4 frag_color;
varying vec2 tex_coord0;
uniform sampler2D texture0;
uniform vec2 spread;

vec3 ring(vec2 a, vec2 b) {
    return texture2D(texture0, tex_coord0 + a).rgb
           + texture2D(texture0, tex_coord0 - a).rgb
           + texture2D(texture0, tex_coord0 + b).rgb
           + texture2D(texture0, tex_coord0 - b).rgb;
}

void main(void) {
    vec3 light = 4.0 * texture2D(texture0, tex_coord0).rgb;
    light += 2.0 * ring(spread * vec2(0.5, 0.0), spread * vec2(0.0, 0.5));
    light += ring(spread * vec2(0.7, 0.7), spread * vec2(0.7, -0.7));
    light += ring(spread * vec2(1.0, 0.0), spread * vec2(0.0, 1.0));
    gl_FragColor = vec4(light / 20.0, 1.0);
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

    @property
    def height(self):
        """float: How high above the ground it is. A low light makes long
        shadows."""
        return (<LightStruct*>self.pointer).height

    @height.setter
    def height(self, float value):
        (<LightStruct*>self.pointer).height = value


cdef class ShadowComponent(MemComponent):
    """The shadow of one entity. It has the shape of its picture."""

    @property
    def entity_id(self):
        """unsigned int: The entity, or <unsigned int>-1 if not in use."""
        return (<ShadowStruct*>self.pointer).entity_id

    @property
    def foot(self):
        """float: How far the ground is above the position of the entity. It
        is negative if the position is in the middle of the picture. None is
        the lower border of the picture."""
        cdef ShadowStruct* data = <ShadowStruct*>self.pointer
        return data.foot if data.knows_foot else None

    @foot.setter
    def foot(self, value):
        cdef ShadowStruct* data = <ShadowStruct*>self.pointer
        data.foot = 0 if value is None else value
        data.knows_foot = value is not None

    @property
    def base(self):
        """float: How wide the thing is on the ground, where 1 is as wide as
        its picture. A tree has a thin trunk, so it needs a small number."""
        return (<ShadowStruct*>self.pointer).base

    @base.setter
    def base(self, float value):
        (<ShadowStruct*>self.pointer).base = value

    @property
    def on(self):
        """bool: False takes the shadow away."""
        return bool((<ShadowStruct*>self.pointer).on)

    @on.setter
    def on(self, value):
        (<ShadowStruct*>self.pointer).on = bool(value)


cdef class ShadowSystem(StaticMemGameSystem):
    """
    Processing Depends On: ShadowSystem, PositionSystem2D, Renderer

    Lays the picture of a thing on the ground, black and turned away from the
    light. It is short if the light is near, and long if it is far away.

    Draw it after the ground and before the things. It is only drawn for lights
    that have shadows.
    """
    system_id = StringProperty('shadow')
    """The name of this system."""
    updateable = BooleanProperty(False)
    """LightSystem calls it, after it knows which lights can be seen."""
    processor = BooleanProperty(True)
    """It keeps its own list of components, together with the positions and
    the pictures."""
    system_names = ListProperty(['shadow', 'position', 'renderer'])
    """The components it works with. If your renderer has another name, change
    the last one. Keep this order."""
    type_size = NumericProperty(sizeof(ShadowStruct))
    """Bytes for each component."""
    component_type = ObjectProperty(ShadowComponent)
    """The class of the components."""
    depth = NumericProperty(.8)
    """How dark shadows are. 1 takes all light of the lamp away."""
    blur = NumericProperty(.16)
    """How soft the far end of a shadow is. 0 is as sharp as the picture."""
    longest = NumericProperty(2.5)
    """A shadow is at most this many times as long as the thing is high."""
    sun = ListProperty([])
    """Which way the shadows of the sun fall, for example (-1, -.5) for left
    and a bit down. Without it, there is no sun."""
    sun_length = NumericProperty(1.)
    """How long the shadows of the sun are. 1 is as long as the thing is high.
    In the evening they are long, and at noon they are short."""
    sun_depth = NumericProperty(.45)
    """How much of the daylight comes from the sun, from 0 to 1. This is what
    its shadows take away. When it gets dark, they fade."""
    visible_shadows = NumericProperty(0)
    """How many shadows were drawn in the last frame."""

    def __cinit__(self, **kwargs):
        self.data = NULL
        self.space = 0

    def __init__(self, **kwargs):
        self.meshes = {}
        self.sheets = {}
        self.canvas = RenderContext(use_parent_projection=True)
        self.canvas.shader.vs = SHADOW_VERTEX
        self.canvas.shader.fs = SHADOW_FRAGMENT
        if not self.canvas.shader.success:
            raise RuntimeError('The shader for the shadows does not work here')
        super().__init__(**kwargs)
        with self.canvas.before:
            Callback(_multiply)
        with self.canvas.after:
            Callback(_normal)

    def __dealloc__(self):
        PyMem_Free(self.data)

    def init_component(self, unsigned int component_index,
                       unsigned int entity_id, str zone, args):
        """
        Args:
            args (dict): 'foot', 'base' and 'on' are optional, see
            ShadowComponent.
        """
        cdef ShadowStruct* data = <ShadowStruct*>(
            self.imz_components.memory_zone.get_pointer(component_index))
        unknown = set(args) - {'foot', 'base', 'on'}
        if unknown:
            raise ValueError(f'A shadow has no {sorted(unknown)}')
        foot = args.get('foot')
        data.foot = 0 if foot is None else foot
        data.knows_foot = foot is not None
        data.base = args.get('base', 1.)
        data.on = bool(args.get('on', True))
        data.entity_id = entity_id
        self.entity_components.add_entity(entity_id, zone)

    def remove_component(self, unsigned int component_index):
        """Removes the shadow of an entity."""
        cdef ShadowStruct* data = <ShadowStruct*>(
            self.imz_components.memory_zone.get_pointer(component_index))
        self.entity_components.remove_entity(data.entity_id)
        super().remove_component(component_index)

    def clear_component(self, unsigned int component_index):
        """Resets the component, so that the next entity can use it."""
        cdef ShadowStruct* data = <ShadowStruct*>(
            self.imz_components.memory_zone.get_pointer(component_index))
        memset(data, 0, sizeof(ShadowStruct))
        data.entity_id = -1

    cdef int make_space(self, int count) except -1:
        """Makes sure that this many shadows can be drawn"""
        if count <= self.space:
            return 0
        count = max(count, 2 * self.space)
        cdef float* data = <float*>PyMem_Realloc(
            self.data, count * CORNERS * SHADOW_FLOATS * sizeof(float))
        if data == NULL:
            raise MemoryError()
        self.data = data
        self.space = count
        return 0

    cdef object sheet_of(self, unsigned int texkey):
        """The number of the texture that this picture is a part of"""
        sheet = self.sheets.get(texkey)
        if sheet is None:
            sheet = self.sheets[texkey] = (
                texture_manager.get_groupkey_from_texkey(texkey))
        return sheet

    cdef int draw(self, Shine* shines, int count, night, void** walls,
                  unsigned int wall_width, unsigned int wall_count,
                  seen) except -1:
        """Draws the shadows of all things that are near a light"""
        cdef void** components = <void**>(
            self.entity_components.memory_block.data)
        cdef unsigned int width = self.entity_components.count
        cdef unsigned int things = self.entity_components.memory_block.count
        cdef unsigned int i
        cdef int j, k, drawn = 0
        cdef ShadowStruct* data
        cdef PositionStruct2D* position
        cdef RenderStruct* render
        cdef VertexModel model
        cdef Shine* shine
        cdef float[CORNERS][4] corner
        cdef float[4] borders
        cdef float[3] total
        cdef float foot, top, x, y, dx, dy, far, part, stretch, depth, high
        cdef float light_x, light_y, wide, longest = self.longest
        cdef float darkest = self.depth
        cdef bint is_wall
        # Where the feet of someone with a light are
        cdef dict feet = {}
        cdef dict places = {}
        cdef set walled = set()
        cdef float[3] sunlight
        cdef float[3] lamps
        cdef float dark = min(1., max(0., 1. - max(night)))
        cdef float sun_x = 0, sun_y = 0, sun_length = self.sun_length, room
        cdef float left, bottom, right, up
        cdef float daylight
        cdef bint has_sun = False
        left, bottom, right, up = seen
        if self.sun:
            sun_x, sun_y = self.sun
            far = sqrtf(sun_x * sun_x + sun_y * sun_y)
            # It goes down while it gets dark
            daylight = min(1., max(0., 2 * max(night) - .5))
            for k in range(3):
                sunlight[k] = (min(1., max(0., night[k]))
                               * self.sun_depth * daylight)
            if far > 0 and sun_length > 0 and daylight > 0:
                has_sun = True
                sun_x, sun_y = sun_x / far, sun_y / far
        for i in range(wall_count):
            if walls[i * wall_width] != NULL:
                walled.add((<BlockerStruct*>walls[i * wall_width]).entity_id)
        for j in range(count):
            if shines[j].shadows:
                feet[shines[j].entity_id] = None
        for i in range(things if feet else 0):
            data = <ShadowStruct*>components[i * width]
            if data == NULL or data.entity_id not in feet:
                continue
            position = <PositionStruct2D*>components[i * width + 1]
            render = <RenderStruct*>components[i * width + 2]
            if render.model != NULL:
                feet[data.entity_id] = (position.x, position.y + (
                    data.foot if data.knows_foot
                    else lowest(<VertexModel>render.model)))
        if feet or has_sun:
            for i in range(things):
                data = <ShadowStruct*>components[i * width]
                if data == NULL or not data.on:
                    continue
                render = <RenderStruct*>components[i * width + 2]
                if not render.render or render.model == NULL:
                    continue
                position = <PositionStruct2D*>components[i * width + 1]
                model = <VertexModel>render.model
                # Only pictures, no other shapes
                if model._vertex_count != CORNERS:
                    continue
                read_corners(model, corner, borders, &foot, &top)
                if data.knows_foot:
                    foot = data.foot
                    cut_off(corner, foot, top)
                wide = max(1., max(fabs(corner[0][0]), fabs(corner[2][0])))
                high = max(1., top - foot)
                x, y = position.x, position.y + foot
                total[0] = total[1] = total[2] = 0
                for j in range(count):
                    part = brightness(shines + j, x, y)
                    # Behind a wall, there is nothing to throw a shadow
                    if (part > 0 and shines[j].shadows and walls != NULL
                            and is_hidden(walls, wall_width, wall_count,
                                          shines[j].x, shines[j].y, x, y)):
                        part = 0
                    shines[j].here = part
                    for k in range(3):
                        total[k] += part * shines[j].color[k]
                is_wall = data.entity_id in walled
                room = high * max(1., sun_length) + wide
                if (has_sun and x + room > left and x - room < right
                        and y + room > bottom and y - room < up):
                    self.make_space(drawn + 1)
                    # By day, a lamp is nothing against the sun
                    for k in range(3):
                        lamps[k] = total[k] * dark
                    write_shadow(
                        self.data + drawn * CORNERS * SHADOW_FLOATS, corner,
                        borders, foot, high, wide, x, y, sun_x, sun_y,
                        sun_length, is_wall, 1., data.base, NULL, sunlight,
                        lamps, 1.)
                    places.setdefault(self.sheet_of(render.texkey),
                                      []).append(drawn)
                    drawn += 1
                # Its blocker already stops the lamps
                if is_wall:
                    continue
                for j in range(count):
                    shine = shines + j
                    if not shine.shadows or shine.entity_id == data.entity_id:
                        continue
                    part = shine.here
                    if part <= 0:
                        continue
                    light_x, light_y = shine.x, shine.y
                    if feet[shine.entity_id] is not None:
                        light_x, light_y = feet[shine.entity_id]
                    dx, dy = x - light_x, y - light_y
                    far = sqrtf(dx * dx + dy * dy)
                    if far < 1:
                        continue
                    dx, dy = dx / far, dy / far
                    stretch = min(longest, far / max(1., shine.height))
                    # Right above it, a light makes no shadow
                    depth = darkest * min(1., far / (.3 * high))
                    self.make_space(drawn + 1)
                    write_shadow(
                        self.data + drawn * CORNERS * SHADOW_FLOATS, corner,
                        borders, foot, high, wide, x, y, dx, dy, stretch,
                        False, depth, data.base, shine, shine.color, total,
                        part)
                    places.setdefault(self.sheet_of(render.texkey),
                                      []).append(drawn)
                    drawn += 1
        self.show(places, night)
        self.visible_shadows = drawn
        return 0

    def _update(self, dt):
        pass

    def show(self, places, night):
        """Gives the shadows to the graphics card, one mesh for each texture.

        Args:
            places (dict): The numbers of the shadows for each texture.

            night (list): The color of the night.
        """
        cdef int number, size = CORNERS * SHADOW_FLOATS
        self.canvas['night'] = [min(1., max(0., part)) for part in night]
        self.canvas['blur'] = float(self.blur)
        for sheet in places:
            if sheet not in self.meshes:
                with self.canvas:
                    self.meshes[sheet] = Mesh(
                        fmt=SHADOW_FORMAT, mode='triangles',
                        texture=texture_manager.get_texture(sheet))
        for sheet, mesh in self.meshes.items():
            numbers = places.get(sheet, [])[:MOST_LIGHTS]
            if not numbers:
                if mesh.indices:
                    mesh.indices = []
                    mesh.vertices = []
                continue
            if len(places) == 1:
                mesh.vertices = <float[:len(numbers) * size]>self.data
            else:
                vertices = array('f')
                for number in numbers:
                    vertices.extend(<float[:size]>(self.data + number * size))
                mesh.vertices = vertices
            if len(mesh.indices) != len(numbers) * 6:
                mesh.indices = array('H', [
                    4 * i + corner for i in range(len(numbers))
                    for corner in (0, 1, 2, 2, 3, 0)])


cdef void write_shadow(float* out, float[4]* corner, float* borders, float foot,
                       float high, float wide, float x, float y, float dx,
                       float dy, float stretch, bint stays, float depth,
                       float base, Shine* shine, float* color, float* total,
                       float part) noexcept nogil:
    """Lays a picture on the ground, away from the light. Something thin turns
    with the light. The foot of a wall stays where it is. Without a shine, the
    light is the sun, which is the same everywhere."""
    cdef int k, m
    cdef float up
    for k in range(CORNERS):
        up = (corner[k][1] - foot) * stretch
        out[0] = x + corner[k][0] * (1. if stays else dy) + up * dx
        out[1] = y - corner[k][0] * (0. if stays else dx) + up * dy
        out[2], out[3] = corner[k][2], corner[k][3]
        for m in range(4):
            out[4 + m] = borders[m]
        out[8] = out[9] = 0
        if shine != NULL:
            out[8] = (out[0] - shine.x) / shine.radius
            out[9] = (out[1] - shine.y) / shine.radius
        for m in range(3):
            out[10 + m] = color[m]
            # The sun is a part of the daylight, so it can be below 0
            out[13 + m] = total[m] - part * color[m]
        out[16] = (corner[k][1] - foot) / high
        out[17] = depth
        out[18] = corner[k][0] / wide
        # At 1, nothing is cut off at the sides
        out[19] = base * 1.2
        out += SHADOW_FLOATS


cdef float lowest(VertexModel model):
    """The lower border of a picture"""
    cdef unsigned int i
    cdef float low = 0
    cdef float* place
    for i in range(model._vertex_count):
        place = <float*>model.vertices_block.get_pointer(i)
        low = place[1] if i == 0 else min(low, place[1])
    return low


cdef void read_corners(VertexModel model, float[4]* corner, float* borders,
                       float* low, float* top):
    """The corners of a picture: x, y, and the place in the texture. All
    vertex formats with a texture begin with these."""
    cdef int i, k
    cdef float* place
    for i in range(CORNERS):
        place = <float*>model.vertices_block.get_pointer(i)
        for k in range(4):
            corner[i][k] = place[k]
        if i == 0:
            low[0] = top[0] = place[1]
            borders[0] = borders[2] = place[2]
            borders[1] = borders[3] = place[3]
        low[0] = min(low[0], place[1])
        top[0] = max(top[0], place[1])
        borders[0] = min(borders[0], place[2])
        borders[1] = min(borders[1], place[3])
        borders[2] = max(borders[2], place[2])
        borders[3] = max(borders[3], place[3])


cdef void cut_off(float[4]* corner, float foot, float top) noexcept nogil:
    """Leaves out what is below the foot. It would lie on the wrong side."""
    cdef int i, j
    cdef float part
    for i in range(CORNERS):
        if corner[i][1] >= foot:
            continue
        for j in range(CORNERS):
            # The corner right above it
            if corner[j][0] == corner[i][0] and corner[j][1] == top > foot:
                part = (foot - corner[i][1]) / (top - corner[i][1])
                corner[i][2] += (corner[j][2] - corner[i][2]) * part
                corner[i][3] += (corner[j][3] - corner[i][3]) * part
                corner[i][1] = foot
                break


cdef float brightness(Shine* shine, float x, float y) noexcept nogil:
    """How bright a light is at this place, like in LIGHT_FRAGMENT"""
    cdef float dx = (x - shine.x) / shine.radius
    cdef float dy = (y - shine.y) / shine.radius
    cdef float light = 1 - dx * dx - dy * dy
    return light * light if light > 0 else 0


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
    softness = NumericProperty(0.)
    """How soft the shadows of walls are, from 0 to 1. The farther from the
    wall, the softer they get. 0 is sharp and fast. Everything else needs
    sixteen times the work for each light near a wall."""
    blocker_system = StringProperty('blocker')
    """The name of the BlockerSystem. Only walls need it."""
    shadow_system = StringProperty('shadow')
    """The name of the ShadowSystem. Only lights with shadows need it."""
    visible_lights = NumericProperty(0)
    """How many lights were on the screen in the last frame."""

    def __cinit__(self, **kwargs):
        self.light_data = self.glow_data = NULL
        self.shadow_data = self.shadow_glow_data = NULL
        self.shines = NULL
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
        self.sharp = self.canvas.shader.fs
        self.on_softness(self, self.softness)

    def __dealloc__(self):
        PyMem_Free(self.light_data)
        PyMem_Free(self.glow_data)
        PyMem_Free(self.shadow_data)
        PyMem_Free(self.shines)
        PyMem_Free(self.shadow_glow_data)

    def _picture_size(self):
        return [max(1, round(side * self.detail)) for side in Window.size]

    def _resize(self, *args):
        self.fbo.size = self._picture_size()
        self.overlay.texture = self.fbo.texture
        self._spread()

    def on_darkness(self, instance, value):
        """Changes the color of the night."""
        if self.clear_color is not None:
            self.clear_color.rgba = (*value[:3], 1)

    def on_softness(self, instance, value):
        """Changes how the hidden picture is laid over the game."""
        if self.sharp is None:
            return
        self.canvas.shader.fs = SOFT_FRAGMENT if value > 0 else self.sharp
        if not self.canvas.shader.success:
            raise RuntimeError('The shader for soft walls does not work here')
        self._spread()

    def _spread(self):
        """How far the blur goes: a part of the height of the window"""
        if self.softness > 0:
            far = .014 * min(1, self.softness)
            self.canvas['spread'] = [
                far * Window.height / max(1, Window.width), far]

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
            'flicker', 'offset', 'on', 'shadows' and 'height' are optional, see
            LightComponent.
        """
        cdef LightStruct* data = <LightStruct*>(
            self.imz_components.memory_zone.get_pointer(component_index))
        unknown = set(args) - {'radius', 'color', 'strength', 'glow',
                               'flicker', 'offset', 'on', 'shadows',
                               'height'}
        if unknown:
            raise ValueError(f'A light has no {sorted(unknown)}')
        if (args.get('shadows') and self._system(self.blocker_system) is None
                and self._system(self.shadow_system) is None):
            raise ValueError('A light with shadows needs a ShadowSystem or a '
                             'BlockerSystem')
        cdef float radius = args['radius'], strength = args.get('strength', 1.)
        cdef float height = args.get('height', radius * .5)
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
        data.height = height
        data.entity_id = entity_id
        self.entity_components.add_entity(entity_id, zone)

    def _system(self, name):
        """The system with this name, or None"""
        try:
            return self.gameworld.system_manager[name]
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
        cdef Shine* shines = <Shine*>PyMem_Realloc(
            self.shines, count * sizeof(Shine))
        if shines == NULL:
            raise MemoryError()
        self.shines = shines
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
        cdef int step, first, first_glow, attempt
        cdef int steps = SOFT_STEPS if self.softness > 0 else 1
        cdef bint fits
        cdef float lamp_x, lamp_y, reach, part, rest
        # How big the lamp is, where 1 is as far as it reaches
        cdef float size = .25 * min(1., max(0., self.softness))
        cdef Edge[MOST_EDGES] edge
        cdef double[MOST_ANGLES] angle
        cdef void** blocker_data = NULL
        cdef unsigned int blocker_width = 0, blocker_count = 0
        cdef BlockerSystem blockers = self._system(self.blocker_system)
        cdef ShadowSystem shadows = self._system(self.shadow_system)
        cdef Shine* shine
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
            if lights + shadow_lights < self.space:
                shine = self.shines + lights + shadow_lights
                shine.entity_id = data.entity_id
                shine.x, shine.y, shine.radius = x, y, radius
                shine.height, shine.shadows = data.height, data.shadows
                shine.color[0] = data.color[0] * strength
                shine.color[1] = data.color[1] * strength
                shine.color[2] = data.color[2] * strength
            if data.shadows and blocker_data != NULL:
                # Without anything near, it is a light like all others
                edges = find_edges(blocker_data, blocker_width, blocker_count,
                                   x, y, radius * (1 + size), x, y, edge)
                first, first_glow, fits = triangles, glow_triangles, edges > 0
                for step in range(steps if fits else 0):
                    lamp_x, lamp_y, reach = x, y, radius
                    # The picture only knows whole numbers. So each step is
                    # rounded at another place, and the sum is right.
                    rest = (step + .5) / steps - .5
                    if steps > 1:
                        # A place on the lamp, but not behind a wall
                        reach = radius * (1 + size)
                        # The golden angle spreads them evenly, like the
                        # seeds of a sunflower
                        part = size * radius * sqrtf((step + .5) / steps)
                        lamp_x = x + part * cos(step * 2.399963229728653)
                        lamp_y = y + part * sin(step * 2.399963229728653)
                        for attempt in range(4):
                            if not is_hidden(blocker_data, blocker_width,
                                             blocker_count, x, y, lamp_x,
                                             lamp_y):
                                break
                            lamp_x = (lamp_x + x) / 2
                            lamp_y = (lamp_y + y) / 2
                        else:
                            lamp_x, lamp_y = x, y
                        edges = find_edges(
                            blocker_data, blocker_width, blocker_count, lamp_x,
                            lamp_y, reach, x, y, edge)
                    angles = find_angles(edge, &edges, angle)
                    if triangles + angles > MOST_TRIANGLES:
                        fits = False
                        break
                    self.make_shadow_space(triangles + angles)
                    added = write_cake(
                        self.shadow_data + triangles * 3 * FLOATS, edge, edges,
                        angle, angles, lamp_x, lamp_y, reach, x, y, radius,
                        strength / steps, data.color, rest)
                    triangles += added
                    if data.glow > 0 and night > 0:
                        write_cake(
                            self.shadow_glow_data
                            + glow_triangles * 3 * FLOATS, edge, edges, angle,
                            angles, lamp_x, lamp_y, reach, x, y, radius,
                            strength * data.glow * night / steps, data.color,
                            rest)
                        glow_triangles += added
                if fits:
                    shadow_lights += 1
                    continue
                triangles, glow_triangles = first, first_glow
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
        if shadows is not None:
            shadows.draw(self.shines, min(self.space, lights + shadow_lights),
                         self.darkness[:3], blocker_data, blocker_width,
                         blocker_count, (left, bottom, right, top))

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
        corner[7] = 0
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


cdef bint is_hidden(void** components, unsigned int width, unsigned int count,
                    float x, float y, float to_x, float to_y) noexcept nogil:
    """If a blocker stops the light between x, y and to_x, to_y. It follows
    the same rules as find_edges."""
    cdef unsigned int i
    cdef int side, after
    cdef BlockerStruct* data
    cdef PositionStruct2D* position
    cdef float left = min(x, to_x), right = max(x, to_x)
    cdef float bottom = min(y, to_y), top = max(y, to_y)
    cdef float ax, ay, bx, by, dx = to_x - x, dy = to_y - y, across, part, far
    for i in range(count):
        data = <BlockerStruct*>components[i * width]
        if data == NULL or not data.on:
            continue
        position = <PositionStruct2D*>components[i * width + 1]
        if (position.x + data.reach < left or position.x - data.reach > right
                or position.y + data.reach < bottom
                or position.y - data.reach > top
                or is_inside(data, x - position.x, y - position.y)):
            continue
        for side in range(data.count):
            after = side + 1 if side + 1 < data.count else 0
            ax = position.x + data.points[2 * side] - x
            ay = position.y + data.points[2 * side + 1] - y
            bx = position.x + data.points[2 * after] - x
            by = position.y + data.points[2 * after + 1] - y
            # Only the sides at the back stop the light
            if ax * by - ay * bx <= 0:
                continue
            across = dx * (by - ay) - dy * (bx - ax)
            if across == 0:
                continue
            part = (ax * dy - ay * dx) / across
            far = (ax * (by - ay) - ay * (bx - ax)) / across
            if 0 <= part <= 1 and 0 < far < 1:
                return True
    return False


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
                    float x, float y, float radius, float middle_x, float middle_y,
                    Edge* edges) noexcept nogil:
    """The sides that stop this light. Only the sides at the back count, so a
    thing itself is bright, and its shadow starts behind it. A light that is
    inside a blocker, such as a lamp in its post, is not stopped by it. The
    middle is where the lamp is, also for a soft shadow."""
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
                or is_inside(data, middle_x - position.x,
                             middle_y - position.y)):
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
                    int angle_count, float x, float y, float reach,
                    float middle_x, float middle_y, float radius,
                    float strength, float* color, float rest) noexcept nogil:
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
            corner[0] = x + places[2 * k] * reach
            corner[1] = y + places[2 * k + 1] * reach
            corner[2] = (corner[0] - middle_x) / radius
            corner[3] = (corner[1] - middle_y) / radius
            corner[4] = color[0] * strength
            corner[5] = color[1] * strength
            corner[6] = color[2] * strength
            corner[7] = rest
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
Factory.register('ShadowSystem', cls=ShadowSystem)
Factory.register('BlockerSystem', cls=BlockerSystem)
