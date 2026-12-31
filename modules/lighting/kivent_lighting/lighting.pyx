# cython: embedsignature=True
# cython: cdivision=True
"""
Night and lights.

- **LightSystem**: Makes the game dark, and every light brightens the place
  around it.
- **LightComponent**: The light of one entity, for example a torch.
- **LitSystem**: Makes a thing bright or dark as a whole.
- **LitComponent**: How one entity takes the light.
- **ShadowSystem**: Lays shadows on the ground. Each has the shape of its thing.
- **ShadowComponent**: The shadow of one entity.
- **BlockerSystem**: Knows what stops light, for example a wall.
- **BlockerComponent**: The shape of one entity that stops light.

How it works: all lights are drawn into a small hidden picture that is filled
with the color of the night. This picture is laid over the game, and the colors
of both are multiplied. So a white place in it leaves the game as it is, and a
dark place makes it dark.

Shadows of walls are drawn into the same picture. Before a light is added, each
side of a wall near it is drawn into the fourth color of the picture, which
nobody sees. It says how much of the lamp is covered. This idea is from Scott
Lembcke's "Super Fast Soft Shadows".
"""
from array import array

from cpython.mem cimport PyMem_Free, PyMem_Malloc, PyMem_Realloc
from kivy.core.window import Window
from kivy.factory import Factory
from kivy.graphics import (
    Callback, ClearBuffers, ClearColor, Fbo, Mesh, Rectangle, RenderContext)
from kivy.graphics.cgl cimport (
    GL_ONE_MINUS_DST_ALPHA, GL_TRIANGLES, cgl)
from kivy.graphics.cgl cimport (
    GL_DST_COLOR, GL_ONE, GL_ONE_MINUS_SRC_ALPHA, GL_SRC_ALPHA, GL_ZERO)
from kivy.graphics.instructions cimport Instruction
from kivy.graphics.vbo cimport VBO
from kivy.graphics.vertex cimport VertexFormat
from kivy.graphics.transformation import Matrix
from kivy.properties import (
    BooleanProperty, ListProperty, NumericProperty, ObjectProperty,
    StringProperty)
from libc.math cimport cos, fabs, sin, sinf, sqrtf
from libc.string cimport memcpy, memset

from kivent_core.managers.resource_managers import texture_manager
from kivent_core.managers.system_manager cimport SystemManager
from kivent_core.memory_handlers.zone cimport MemoryZone
from kivent_core.rendering.model cimport VertexModel
from kivent_core.systems.color_systems cimport ColorStruct
from kivent_core.systems.position_systems cimport PositionStruct2D
from kivent_core.systems.renderers cimport (
    Renderer, RenderStruct, stands_at)
from kivent_core.systems.staticmemgamesystem cimport (
    MemComponent, StaticMemGameSystem)

cdef enum:
    # The corners of a picture
    CORNERS = 4
    # A corner of a light or of a side of a wall, see LIGHT_FORMAT
    FLOATS = 9
    # The graphics card counts them with 16 bits
    MOST_CORNERS = 65535
    LIGHT_CORNERS = 6
    SIDE_CORNERS = 9
    MOST_PICTURES = 16383
    # A corner of a shadow, see SHADOW_FORMAT
    SHADOW_FLOATS = 25

# A piece of a shadow that is on no wall
cdef unsigned int GROUND = <unsigned int>-1

LIGHT_FORMAT = [
    # On the screen, and seen from the light, where 1 is as far as it reaches
    (b'vPosition', 2, 'float'), (b'vPlace', 2, 'float'),
    # The color of a light, or both ends of a side of a wall
    (b'vData', 4, 'float'),
    # How big the lamp is. A light has -1 here.
    (b'vLamp', 1, 'float')]

# Kivy's own names for what goes from one shader to the other. It needs them
# while only one of the two is set.
LIGHT_VERTEX = '''
#ifdef GL_ES
    precision highp float;
#endif
attribute vec2 vPosition;
attribute vec2 vPlace;
attribute vec4 vData;
attribute float vLamp;
uniform mat4 projection_mat;
varying vec2 tex_coord0;
varying vec4 frag_color;
varying float lamp;
void main(void) {
    tex_coord0 = vPlace;
    frag_color = vData;
    lamp = vLamp;
    gl_Position = projection_mat * vec4(vPosition, 0.0, 1.0);
}
'''
# A light is bright in the middle, and it fades to nothing without an edge.
# For a side of a wall, it looks from this place to the lamp: the lamp goes from
# -1 to 1, and the part of it between both ends of the side is covered. Sides
# next to each other share an end, so their parts fit together exactly.
LIGHT_FRAGMENT = '''
#ifdef GL_ES
    #ifdef GL_FRAGMENT_PRECISION_HIGH
        precision highp float;
    #else
        precision mediump float;
    #endif
#endif
varying vec2 tex_coord0;
varying vec4 frag_color;
varying float lamp;

float part(vec2 end, vec2 to_lamp, float far, float beside) {
    vec2 way = end - tex_coord0;
    float ahead = dot(way, to_lamp);
    float side = dot(way, vec2(-to_lamp.y, to_lamp.x));
    float at = ahead > 0.0001 ? side / ahead * far / lamp : beside;
    return smoothstep(-1.0, 1.0, at);
}

void main(void) {
    float square = dot(tex_coord0, tex_coord0);
    float light = max(0.0, 1.0 - square);
    if (lamp < 0.0) {
        gl_FragColor = vec4(frag_color.rgb * light * light, 0.0);
    } else {
        vec2 a = frag_color.xy;
        vec2 b = frag_color.zw;
        vec2 wall = b - a;
        vec2 here = tex_coord0 - a;
        float far = max(sqrt(square), 0.0001);
        vec2 to_lamp = -tex_coord0 / far;
        float covered = part(a, to_lamp, far, 2.0)
                        - part(b, to_lamp, far, -2.0);
        // Not in front of the wall, not outside the light, and not if the
        // whole wall is behind this place
        covered *= step(wall.x * here.y - wall.y * here.x, 0.0);
        covered *= step(0.00001, light);
        covered *= step(0.0001, max(dot(a - tex_coord0, to_lamp),
                                    dot(b - tex_coord0, to_lamp)));
        gl_FragColor = vec4(0.0, 0.0, 0.0, max(0.0, covered));
    }
}
'''

SHADOW_FORMAT = [
    # On the screen, and seen from the middle of the feet, where 1 is half as
    # wide as the picture
    (b'vPosition', 4, 'float'),
    # Turns a place on the thing into one in the picture file
    (b'vPicture', 4, 'float'),
    # The left and right border, how long the shadow is, and its base
    (b'vSize', 4, 'float'),
    # Where it falls, how thick the thing is, and how dark
    (b'vWay', 4, 'float'),
    # The place in the light, and its color
    (b'vPlace', 2, 'float'), (b'vColor', 3, 'float'),
    # How bright the other lights are here
    (b'vOthers', 4, 'float')]

SHADOW_VERTEX = '''
#ifdef GL_ES
    precision highp float;
#endif
attribute vec4 vPosition;
attribute vec4 vPicture;
attribute vec4 vSize;
attribute vec4 vWay;
attribute vec2 vPlace;
attribute vec3 vColor;
attribute vec4 vOthers;
uniform mat4 projection_mat;
varying vec2 tex_coord0;
varying vec4 frag_color;
varying vec4 picture;
varying vec4 size;
varying vec3 way;
varying vec2 place;
varying vec4 others;
void main(void) {
    tex_coord0 = vPosition.zw;
    frag_color = vec4(vColor, vWay.w);
    picture = vPicture;
    size = vSize;
    way = vWay.xyz;
    place = vPlace;
    others = vOthers;
    gl_Position = projection_mat * vec4(vPosition.xy, 0.0, 1.0);
}
'''
# The feet stay where they are, so the shadow starts at both of them. Farther
# up, the picture turns with the light. So someone looks like someone, also if
# the light is at the side.
#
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
varying vec4 picture;
varying vec4 size;
varying vec3 way;
varying vec2 place;
varying vec4 others;
uniform sampler2D texture0;
uniform vec3 night;
uniform float blur;

vec2 spot;

float shape(vec2 at) {
    vec2 inside = step(vec2(size.x, 0.0), at) * step(at, vec2(size.y, 1.0));
    return inside.x * inside.y
           * texture2D(texture0, picture.xy + picture.zw * at).a;
}

// Which place on the thing is between here and the light? The first number is
// from -1 at the left to 1 at the right, the second from 0 at the feet to 1.
vec2 find(float side) {
    float ahead = dot(spot, way.xy);
    float beside = side * (spot.x * way.y - spot.y * way.x);
    float straight = max(abs(way.y), 0.05 + 0.25 * way.z);
    vec2 at = vec2(0.0, clamp(ahead / size.z, 0.0, 1.0));
    for (int i = 0; i < 2; i++) {
        float turned = smoothstep(0.0, 0.6, at.y) * way.z;
        at.x = clamp(beside / mix(straight, 1.0, turned), -1.5, 1.5);
        at.y = (ahead - at.x * way.x * (1.0 - turned)) / size.z;
    }
    return at;
}

float softly(vec2 at) {
    // Most of the box is empty
    if (abs(at.x) > 1.4 || at.y < -0.1 || at.y > 1.25) return 0.0;
    float ring = blur * (0.15 + clamp(at.y, 0.0, 1.0));
    vec2 one = vec2(1.7, 0.2) * ring;
    vec2 two = vec2(0.35, 0.55) * ring;
    vec2 three = vec2(-1.0, 0.6) * ring;
    // Narrow on the ground, and soon as wide as the picture
    float wide = size.w + at.y * 5.0;
    return (1.0 - smoothstep(wide - 0.1, wide + 0.1, abs(at.x)))
        * (shape(at) + shape(at + one) + shape(at - one) + shape(at + two)
           + shape(at - two) + shape(at + three) + shape(at - three)) / 7.0;
}

void main(void) {
    // The farther from the lamp, the bigger. Only a shadow on a wall does this.
    spot = tex_coord0 / (1.0 + others.a * max(0.0, tex_coord0.y));
    float up = clamp(dot(spot, way.xy) / size.z, 0.0, 1.0);
    // Left and right change places when the light goes past the side. Both
    // are mixed there, so nothing jumps.
    float front = smoothstep(-0.1, 0.1, way.y);
    float dark = 0.0;
    if (front > 0.0) dark += front * softly(find(1.0));
    if (front < 1.0) dark += (1.0 - front) * softly(find(-1.0));
    // The sky reaches the far end better than the foot
    dark = dark * frag_color.a * (1.0 - 0.35 * up);
    float light = max(0.0, 1.0 - dot(place, place));
    vec3 without = max(vec3(0.0), night + others.rgb);
    vec3 full = min(vec3(1.0), without + frag_color.rgb * light * light);
    vec3 left = min(vec3(1.0), without) / max(full, vec3(0.004));
    gl_FragColor = vec4(mix(vec3(1.0), min(vec3(1.0), left), dark), 1.0);
}
'''


def make_canvas():
    """Something to draw shadows on"""
    canvas = RenderContext(use_parent_projection=True)
    canvas.shader.vs = SHADOW_VERTEX
    canvas.shader.fs = SHADOW_FRAGMENT
    if not canvas.shader.success:
        raise RuntimeError('The shader for the shadows does not work here')
    with canvas.before:
        Callback(_multiply)
    with canvas.after:
        Callback(_normal)
    return canvas


def _add(instruction):
    cgl.glBlendFunc(GL_ONE, GL_ONE)


def _multiply(instruction):
    # The fourth color of the hidden picture is only for the walls
    cgl.glBlendFuncSeparate(GL_DST_COLOR, GL_ZERO, GL_ZERO, GL_ONE)


def _normal(instruction):
    cgl.glBlendFunc(GL_SRC_ALPHA, GL_ONE_MINUS_SRC_ALPHA)


def _light_context():
    """What draws lights: a mesh, and where they are on the screen"""
    context = RenderContext(use_parent_projection=False,
                            use_parent_modelview=False)
    context.shader.vs = LIGHT_VERTEX
    context.shader.fs = LIGHT_FRAGMENT
    if not context.shader.success:
        raise RuntimeError('The shader for the lights does not work here')
    mesh = LightMesh()
    context.add(mesh)
    context.add(Callback(_normal))
    return context, mesh


cdef class LightMesh(Instruction):
    """Draws lights, and the sides of walls that stop them.

    First come the sides around a light and then this light. It only shines
    where the fourth color of the picture is free, and it wipes it for the next
    one. Lights without a wall need no extra step."""

    def __cinit__(self):
        cdef int i
        self.data = NULL
        self.runs = NULL
        self.numbers = <unsigned short*>PyMem_Malloc(
            MOST_CORNERS * sizeof(short))
        if self.numbers == NULL:
            raise MemoryError()
        self.count = self.space = self.run_count = self.run_space = 0

    def __init__(self):
        Instruction.__init__(self)
        self.vbo = VBO(VertexFormat(*LIGHT_FORMAT))

    def __dealloc__(self):
        PyMem_Free(self.data)
        PyMem_Free(self.runs)
        PyMem_Free(self.numbers)

    cdef void start(self):
        """Forgets the last frame"""
        self.count = self.run_count = 0

    cdef float* add(self, int corners, bint is_side) except? NULL:
        """Makes room for more corners. NULL if there are too many."""
        cdef float* data
        cdef int* runs
        cdef int space
        if self.count + corners > MOST_CORNERS:
            return NULL
        if self.count + corners > self.space:
            space = 2 * self.space + corners + 256
            data = <float*>PyMem_Realloc(
                self.data, space * FLOATS * sizeof(float))
            if data == NULL:
                raise MemoryError()
            self.data, self.space = data, space
        # Lights and sides take turns, and lights are first
        if self.run_count == 0 or (self.run_count % 2 == 0) != is_side:
            if self.run_count + 2 > self.run_space:
                space = 2 * self.run_space + 64
                runs = <int*>PyMem_Realloc(self.runs, space * sizeof(int))
                if runs == NULL:
                    raise MemoryError()
                self.runs, self.run_space = runs, space
            if self.run_count == 0 and is_side:
                self.runs[0] = 0
                self.run_count = 1
            self.runs[self.run_count] = 0
            self.run_count += 1
        self.runs[self.run_count - 1] += corners
        data = self.data + self.count * FLOATS
        self.count += corners
        return data

    cdef int show(self) except -1:
        """Gives everything to the graphics card"""
        self.vbo.data.clear()
        if self.count:
            self.vbo.add_vertex_data(self.data, self.numbers, self.count)
        self.flag_data_update()
        return 0

    cdef int apply(self) except -1:
        """Draws everything. Called by Kivy for every frame."""
        cdef int i, first = 0
        if self.count == 0:
            return 0
        self.vbo.bind()
        for i in range(self.run_count):
            if self.runs[i] == 0:
                continue
            if i % 2:
                cgl.glBlendFuncSeparate(GL_ZERO, GL_ONE, GL_ONE, GL_ONE)
            else:
                cgl.glBlendFuncSeparate(
                    GL_ONE_MINUS_DST_ALPHA, GL_ONE, GL_ZERO, GL_ZERO)
            cgl.glDrawArrays(GL_TRIANGLES, first, self.runs[i])
            first += self.runs[i]
        self.vbo.unbind()
        return 0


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


def _is_beam(kind):
    """Checks the kind of a shadow"""
    if kind not in ('shape', 'beam'):
        raise ValueError(f"The kind of a shadow is 'shape' or 'beam', "
                         f"not {kind!r}")
    return kind == 'beam'


cdef class ShadowComponent(MemComponent):
    """The shadow of one entity."""

    @property
    def kind(self):
        """str: 'shape' is a shadow that looks like the picture. 'beam' is a
        shadow like behind a pillar: a dark beam that is as long as the light
        reaches. The sun always makes a 'shape'."""
        return 'beam' if (<ShadowStruct*>self.pointer).beam else 'shape'

    @kind.setter
    def kind(self, value):
        (<ShadowStruct*>self.pointer).beam = _is_beam(value)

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

    Lays the picture of a thing on the ground, black and away from the light. It
    starts at both feet. It is short if the light is near, and long if it is far away.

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
        self.beams = NULL
        self.sorted_data = NULL
        self.space = self.beam_space = self.sorted_space = 0

    def __init__(self, **kwargs):
        self.meshes = {}
        self.sheets = {}
        self.corners = array('H')
        self.layers = {}
        self.canvas = make_canvas()
        super().__init__(**kwargs)

    def __dealloc__(self):
        PyMem_Free(self.data)
        PyMem_Free(self.beams)
        PyMem_Free(self.sorted_data)

    def init_component(self, unsigned int component_index,
                       unsigned int entity_id, str zone, args):
        """
        Args:
            args (dict): 'kind', 'foot', 'base' and 'on' are optional, see
            ShadowComponent.
        """
        cdef ShadowStruct* data = <ShadowStruct*>(
            self.imz_components.memory_zone.get_pointer(component_index))
        unknown = set(args) - {'kind', 'foot', 'base', 'on'}
        if unknown:
            raise ValueError(f'A shadow has no {sorted(unknown)}')
        foot = args.get('foot')
        data.foot = 0 if foot is None else foot
        data.knows_foot = foot is not None
        data.base = args.get('base', 1.)
        data.beam = _is_beam(args.get('kind', 'shape'))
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

    cdef int find_beams(self, set walls, View view) except -1:
        """Makes a small blocker at the feet of each thing with a beam. A wall
        has its own one already. Returns how many there are."""
        cdef void** components = <void**>(
            self.entity_components.memory_block.data)
        cdef unsigned int width = self.entity_components.count
        cdef unsigned int things = self.entity_components.memory_block.count
        cdef unsigned int i
        cdef int found = 0, k
        cdef ShadowStruct* data
        cdef RenderStruct* render
        cdef BlockerStruct* beam
        cdef float[CORNERS][4] corner
        cdef float[4] borders
        cdef float foot, top, left, right, middle, half
        for i in range(things):
            data = <ShadowStruct*>components[i * width]
            if (data == NULL or not data.beam or not data.on
                    or data.entity_id in walls):
                continue
            render = <RenderStruct*>components[i * width + 2]
            if (not render.render or render.model == NULL
                    or (<VertexModel>render.model)._vertex_count != CORNERS):
                continue
            if found == self.beam_space:
                beam = <BlockerStruct*>PyMem_Realloc(
                    self.beams,
                    (2 * self.beam_space + 16) * sizeof(BlockerStruct))
                if beam == NULL:
                    raise MemoryError()
                self.beams = beam
                self.beam_space = 2 * self.beam_space + 16
            read_corners(<VertexModel>render.model, corner, borders, &foot,
                         &top)
            if data.knows_foot:
                foot = data.foot
            left = right = corner[0][0]
            for k in range(1, CORNERS):
                left = min(left, corner[k][0])
                right = max(right, corner[k][0])
            # A picture has some room at its sides
            middle = (left + right) / 2
            half = .35 * data.base * (right - left)
            left, right = middle - half, middle + half
            top = foot + .7 * half
            beam = self.beams + found
            beam.entity_id = data.entity_id
            beam.on = beam.beam = True
            beam.front = 0
            beam.count = 4
            beam.points[0], beam.points[1] = left, foot
            beam.points[2], beam.points[3] = right, foot
            beam.points[4], beam.points[5] = right, top
            beam.points[6], beam.points[7] = left, top
            beam.reach = 0
            for k in range(4):
                view.turn(data.entity_id, &beam.points[2 * k],
                          &beam.points[2 * k + 1])
                beam.reach = max(beam.reach, fabs(beam.points[2 * k])
                                 + fabs(beam.points[2 * k + 1]))
            found += 1
        return found

    cdef object sheet_of(self, unsigned int texkey):
        """The number of the texture that this picture is a part of"""
        sheet = self.sheets.get(texkey)
        if sheet is None:
            sheet = self.sheets[texkey] = (
                texture_manager.get_groupkey_from_texkey(texkey))
        return sheet

    cdef int draw(self, Shine* shines, int count, night, Walls* walls,
                  seen, View view) except -1:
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
        cdef bint is_wall, upright
        cdef int pieces, piece, things_drawn = 0
        cdef bint climbs = False
        cdef dict on_walls = {}
        cdef set fronts = set(), middle = None
        cdef float across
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
            daylight = min(1., max(0., 2 * max(night) - .8))
            for k in range(3):
                sunlight[k] = (min(1., max(0., night[k]))
                               * self.sun_depth * daylight)
            if far > 0 and sun_length > 0 and daylight > 0:
                has_sun = True
                sun_x, sun_y = sun_x / far, sun_y / far
        for i in range(walls.count):
            if (<BlockerStruct*>walls.data[i * walls.width]).front > 0:
                fronts.add(
                    (<BlockerStruct*>walls.data[i * walls.width]).entity_id)
            if not (<BlockerStruct*>walls.data[i * walls.width]).beam:
                walled.add(
                    (<BlockerStruct*>walls.data[i * walls.width]).entity_id)
        climbs = bool(fronts)
        middle = self._in_the_middle(fronts)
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
                across = 0
                foot = (data.foot if data.knows_foot
                        else lowest(<VertexModel>render.model))
                view.turn(data.entity_id, &across, &foot)
                feet[data.entity_id] = (position.x + across, position.y + foot)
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
                x, y = 0, foot
                upright = view.turn(data.entity_id, &x, &y)
                x, y = position.x + x, position.y + y
                total[0] = total[1] = total[2] = 0
                for j in range(count):
                    part = brightness(shines + j, x, y)
                    # Behind a wall, there is nothing to throw a shadow
                    if part > 0 and shines[j].shadows and walls.count:
                        part *= 1 - covered(walls, shines + j, x, y,
                                            data.entity_id)
                    shines[j].here = part
                    for k in range(3):
                        total[k] += part * shines[j].color[k]
                is_wall = data.entity_id in walled
                room = high * max(1., sun_length) + wide
                if (has_sun and x + room > left and x - room < right
                        and y + room > bottom and y - room < up):
                    self.make_space(drawn + MOST_PIECES)
                    # By day, a lamp is nothing against the sun
                    for k in range(3):
                        lamps[k] = total[k] * dark
                    write_shadow(
                        self.data + drawn * CORNERS * SHADOW_FLOATS, corner,
                        borders, foot, high, wide, x, y, sun_x, sun_y,
                        sun_length, is_wall, 1., data.base, NULL, sunlight,
                        lamps, 1., view if upright else None)
                    pieces = 1
                    if climbs:
                        pieces = self.climb(
                            drawn, walls, data.entity_id, x, y, sun_x, sun_y,
                            sun_length, high, wide, NULL,
                            view if upright else None)
                    self.sort_pieces(
                        self.sheet_of(render.texkey), drawn, pieces, middle,
                        places, on_walls)
                    drawn += pieces
                    things_drawn += 1
                # Its blocker or its beam already stops the lamps
                if is_wall or data.beam:
                    continue
                for j in range(count):
                    shine = shines + j
                    if not shine.shadows or shine.entity_id == data.entity_id:
                        continue
                    part = shine.here
                    if part <= .002:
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
                    self.make_space(drawn + MOST_PIECES)
                    write_shadow(
                        self.data + drawn * CORNERS * SHADOW_FLOATS, corner,
                        borders, foot, high, wide, x, y, dx, dy, stretch,
                        False, depth, data.base, shine, shine.color, total,
                        part, view if upright else None)
                    pieces = 1
                    if climbs:
                        pieces = self.climb(
                            drawn, walls, data.entity_id, x, y, dx, dy,
                            stretch, high, wide, shine,
                            view if upright else None)
                    self.sort_pieces(
                        self.sheet_of(render.texkey), drawn, pieces, middle,
                        places, on_walls)
                    drawn += pieces
                    things_drawn += 1
        self.show(places, on_walls, night)
        self.visible_shadows = things_drawn
        return 0

    cdef int climb(self, int number, Walls* walls, unsigned int entity_id,
                   float x, float y, float dx, float dy, float stretch,
                   float high, float wide, Shine* shine, View view) except -1:
        """Folds a shadow up where it reaches the front of a wall. Returns how
        many pieces it has now. They are next to each other, from number on.

        The shadow is cut at the foot of the wall. What would lie behind it is
        on the front instead: going up there by 1 is the same as going on by
        stretch on the ground.

        The shadow of a lamp also gets bigger with the distance, like in real
        life. It does so little by little when it reaches the wall, so nothing
        jumps.
        """
        cdef float* data = self.data + number * CORNERS * SHADOW_FLOATS
        cdef float* out
        cdef float[SHADOW_FLOATS] same
        # The pieces: left, bottom, right, top, and the foot of the wall that
        # they are on. On the ground, it is their top.
        cdef float[MOST_PIECES][5] pieces
        cdef float[MOST_PIECES][5] before
        cdef unsigned int[MOST_PIECES] on_before
        cdef float[4] box
        cdef int count = 1, old, i, k
        cdef unsigned int w
        cdef Front[MOST_FRONTS] fronts
        cdef Front wall
        cdef int hits = 0, j, last
        cdef float left, right, foot, up, px, py, far, zoom, hid_from, hid_to
        cdef float grows = 0, farthest = y, length = stretch * high
        if dy <= 0:
            return 1
        for k in range(SHADOW_FLOATS):
            same[k] = data[k]
        box[0] = box[2] = data[0]
        box[1] = box[3] = data[1]
        for i in range(1, CORNERS):
            out = data + i * SHADOW_FLOATS
            box[0], box[2] = min(box[0], out[0]), max(box[2], out[0])
            box[1], box[3] = min(box[1], out[1]), max(box[3], out[1])
        for w in range(walls.count):
            if hits < MOST_FRONTS and front_of(walls, w, entity_id, y, box,
                                               &wall):
                # The nearest one first
                k = hits
                while k > 0 and fronts[k - 1].foot > wall.foot:
                    fronts[k] = fronts[k - 1]
                    k -= 1
                fronts[k] = wall
                hits += 1
        if hits == 0:
            return 1
        if shine != NULL and view is None:
            for w in range(hits):
                # From the feet to the wall, in the direction of the shadow
                far = (fronts[w].foot - y) / dy
                farthest = max(farthest, fronts[w].foot)
                grows = max(grows, min(1., (length - far) / (.4 * length)))
            # The lamp is far away from the feet by stretch * its height
            grows *= wide / (stretch * max(1., shine.height) * dy)
        if grows > 0:
            zoom = 1 + grows * (farthest - y) / wide
            far = (farthest - y) * dx / dy
            box[0] = min(box[0], x + min(0., far) - 1.3 * wide * zoom)
            box[2] = max(box[2], x + max(0., far) + 1.3 * wide * zoom)
            box[3] += box[3] - y
            same[24] = grows
        for k in range(4):
            pieces[0][k] = box[k]
        pieces[0][4] = box[3]
        self.piece_on[0] = GROUND
        for w in range(hits):
            wall = fronts[w]
            left, right, foot = wall.left, wall.right, wall.foot
            # Each piece can become three, and some are on the wall
            if 3 * count + 1 + w > MOST_PIECES:
                break
            old, count = count, 0
            for i in range(old):
                before[i] = pieces[i]
                on_before[i] = self.piece_on[i]
            for i in range(old):
                if (on_before[i] != GROUND or before[i][3] <= foot
                        or before[i][2] <= left or before[i][0] >= right):
                    # It is on another wall, or this one doesn't hide it
                    pieces[count] = before[i]
                    self.piece_on[count] = on_before[i]
                    count += 1
                    continue
                if before[i][1] < foot:
                    pieces[count] = before[i]
                    self.piece_on[count] = on_before[i]
                    pieces[count][3] = pieces[count][4] = foot
                    count += 1
                if before[i][0] < left:
                    pieces[count] = before[i]
                    self.piece_on[count] = on_before[i]
                    pieces[count][1] = max(foot, before[i][1])
                    pieces[count][2] = left
                    count += 1
                if before[i][2] > right:
                    pieces[count] = before[i]
                    self.piece_on[count] = on_before[i]
                    pieces[count][1] = max(foot, before[i][1])
                    pieces[count][0] = right
                    count += 1
            pieces[count][0] = max(left, box[0]
                                   - fabs(dx) * stretch * (wall.top - foot))
            pieces[count][2] = min(right, box[2]
                                   + fabs(dx) * stretch * (wall.top - foot))
            pieces[count][1] = pieces[count][4] = foot
            pieces[count][3] = wall.top
            self.piece_on[count] = wall.entity_id
            last = count
            count += 1
            # A wall in front of it can stop the light
            for j in range(w):
                far = foot - fronts[j].foot
                if far <= 0:
                    continue
                if shine == NULL:
                    hid_from = fronts[j].left + far * dx / dy
                    hid_to = fronts[j].right + far * dx / dy
                elif fronts[j].foot > shine.y:
                    zoom = (foot - shine.y) / (fronts[j].foot - shine.y)
                    hid_from = shine.x + (fronts[j].left - shine.x) * zoom
                    hid_to = shine.x + (fronts[j].right - shine.x) * zoom
                else:
                    continue
                i = last
                while i < count:
                    if hid_to <= pieces[i][0] or hid_from >= pieces[i][2]:
                        i += 1
                    elif hid_from > pieces[i][0]:
                        if hid_to < pieces[i][2] and count < MOST_PIECES:
                            # Only its middle is hidden
                            pieces[count] = pieces[i]
                            pieces[count][0] = hid_to
                            self.piece_on[count] = wall.entity_id
                            count += 1
                        pieces[i][2] = hid_from
                        i += 1
                    elif hid_to < pieces[i][2]:
                        pieces[i][0] = hid_to
                        i += 1
                    else:
                        count -= 1
                        pieces[i] = pieces[count]
        for i in range(count):
            for k in range(CORNERS):
                out = data + (i * CORNERS + k) * SHADOW_FLOATS
                memcpy(out, same, SHADOW_FLOATS * sizeof(float))
                out[0] = pieces[i][2 if k in (2, 3) else 0]
                out[1] = pieces[i][3 if k in (1, 2) else 1]
                # How far up the wall it is
                up = max(0., out[1] - pieces[i][4]) * stretch
                px = (out[0] - x + dx * up) / wide
                py = (min(out[1], pieces[i][4]) - y + dy * up) / wide
                if view is not None:
                    px, py = (px * view.turn_cos - py * view.turn_sin,
                              px * view.turn_sin + py * view.turn_cos)
                if self.piece_on[i] != GROUND:
                    # A wall is equally far away everywhere
                    zoom = 1 + grows * (pieces[i][4] - y) / wide
                    px, py = px / zoom, py / zoom
                    out[24] = 0
                out[2], out[3] = px, py
                if shine != NULL:
                    out[16] = (out[0] - shine.x) / shine.radius
                    out[17] = (out[1] - shine.y) / shine.radius
        return count

    def _update(self, dt):
        pass

    def sort_pieces(self, sheet, int first, int count, middle, places,
                    on_walls):
        """Notes where the pieces of a shadow are drawn: on the ground, which is
        also right for a wall that is a part of the ground, or on a wall in the
        middle."""
        cdef int i
        if count == 1 or not middle:
            places.setdefault(sheet, []).extend(range(first, first + count))
            return
        for i in range(count):
            wall = self.piece_on[i]
            where = (on_walls.setdefault(wall, {}) if wall in middle
                     else places)
            where.setdefault(sheet, []).append(first + i)

    cdef object _in_the_middle(self, walls):
        """Which of these walls are sorted together with other things, so that
        someone can stand in front of them and behind them."""
        cdef set found = set()
        name = self.system_names[2]
        renderer = None
        if walls or self.layers:
            renderer = self.gameworld.system_manager[name]
            if renderer.y_sort:
                for wall in walls:
                    entity = self.gameworld.entities[wall]
                    if entity.get_component_index(name) != GROUND:
                        found.add(wall)
        for wall in [wall for wall in self.layers if wall not in found]:
            renderer.draw_after(wall, None)
            del self.layers[wall]
        # Also without a shadow, so that the first one isn't a frame late
        for wall in found:
            if wall not in self.layers:
                self.layers[wall] = (make_canvas(), {})
                renderer.draw_after(wall, self.layers[wall][0])
        return found

    def show(self, places, on_walls, night):
        """Gives the shadows to the graphics card.

        Args:
            places (dict): The numbers of the shadows on the ground, for each
            texture.

            on_walls (dict): The same for each wall in the middle.

            night (list): The color of the night.
        """
        cdef int start = 0
        cdef float* sorted_data
        cdef bint copied = (
            len(places) + sum(map(len, on_walls.values())) > 1)
        if copied and self.space > self.sorted_space:
            sorted_data = <float*>PyMem_Realloc(
                self.sorted_data,
                self.space * CORNERS * SHADOW_FLOATS * sizeof(float))
            if sorted_data == NULL:
                raise MemoryError()
            self.sorted_data = sorted_data
            self.sorted_space = self.space
        for canvas in [self.canvas, *(c for c, _ in self.layers.values())]:
            canvas['night'] = [min(1., max(0., part)) for part in night]
            canvas['blur'] = float(self.blur)
        start = self.give(self.canvas, self.meshes, places, start, copied)
        for wall, (canvas, meshes) in self.layers.items():
            start = self.give(canvas, meshes, on_walls.get(wall, {}), start,
                              copied)

    cdef int give(self, canvas, dict meshes, dict places, int start,
                  bint copied) except -1:
        """Fills one mesh for each texture. Returns where the next shadow has
        its place."""
        cdef int count, k
        cdef int size = CORNERS * SHADOW_FLOATS
        cdef float* data
        for sheet in places:
            if sheet not in meshes:
                with canvas:
                    meshes[sheet] = Mesh(
                        fmt=SHADOW_FORMAT, mode='triangles',
                        texture=texture_manager.get_texture(sheet))
        for sheet, mesh in meshes.items():
            numbers = places.get(sheet, [])[:MOST_PICTURES]
            if not numbers:
                if mesh.indices:
                    mesh.indices = []
                    mesh.vertices = []
                continue
            count = len(numbers)
            data = self.data
            if copied:
                # Each mesh needs its own shadows next to each other. It only
                # reads them later, so every mesh has its own place.
                data = self.sorted_data + start * size
                start += count
                for k in range(count):
                    memcpy(data + k * size,
                           self.data + <int>numbers[k] * size,
                           size * sizeof(float))
            mesh.vertices = <float[:count * size]>data
            if count * 6 > len(self.corners):
                self.corners = array('H', [
                    4 * i + corner
                    for i in range(min(MOST_PICTURES, 2 * count))
                    for corner in (0, 1, 2, 2, 3, 0)])
            if len(mesh.indices) != count * 6:
                mesh.indices = self.corners[:count * 6]
        return start


cdef bint front_of(Walls* walls, unsigned int number, unsigned int entity_id,
                   float y, float* box, Front* front) noexcept nogil:
    """If this is a wall whose front a shadow in this box can reach. Finds the
    borders of the front."""
    cdef BlockerStruct* wall = <BlockerStruct*>walls.data[number * walls.width]
    cdef PositionStruct2D* position
    cdef int k
    if wall.front <= 0 or wall.entity_id == entity_id:
        return False
    position = <PositionStruct2D*>walls.data[number * walls.width + 1]
    front.left = front.right = wall.points[0]
    front.foot = wall.points[1]
    for k in range(1, wall.count):
        front.left = min(front.left, wall.points[2 * k])
        front.right = max(front.right, wall.points[2 * k])
        front.foot = min(front.foot, wall.points[2 * k + 1])
    front.left += position.x
    front.right += position.x
    front.foot += position.y
    front.top = front.foot + wall.front
    front.entity_id = wall.entity_id
    # The thing stands in front of it, and the shadow is long enough
    return (y < front.foot < box[3] and front.left < box[2]
            and front.right > box[0])


cdef void write_shadow(float* out, float[4]* corner, float* borders, float foot,
                       float high, float wide, float x, float y, float dx,
                       float dy, float stretch, bint is_wall, float depth,
                       float base, Shine* shine, float* color, float* total,
                       float part, View view) noexcept:
    """A box around the shadow. The graphics card finds the shadow in it.
    Without a shine, the light is the sun, which is the same everywhere.
    With a view, the thing keeps standing while the camera is turned."""
    cdef int k, m
    cdef float left = 0, right = 0, u_left = 0, u_right = 0
    cdef float v_foot = 0, v_top = 0, along, beside, px, py
    cdef float turn_cos = 1, turn_sin = 0
    cdef float length = stretch * high / wide, turns = 0. if is_wall else 1.
    for k in range(CORNERS):
        if k == 0 or corner[k][0] < left:
            left, u_left = corner[k][0], corner[k][2]
        if k == 0 or corner[k][0] > right:
            right, u_right = corner[k][0], corner[k][2]
        if fabs(corner[k][1] - foot) < .01 * high:
            v_foot = corner[k][3]
        else:
            v_top = corner[k][3]
    left, right = left / wide, right / wide
    length = max(.01, length)
    if view is not None:
        # From here on, everything is seen on the screen
        turn_cos, turn_sin = view.turn_cos, view.turn_sin
        dx, dy = dx * turn_cos - dy * turn_sin, dx * turn_sin + dy * turn_cos
    for k in range(CORNERS):
        along = -fabs(dx) - .2 if k in (0, 1) else length + fabs(dx) + .2
        # With room for the soft border
        beside = -1.25 if k in (0, 3) else 1.25
        px, py = along * dx + beside * dy, along * dy - beside * dx
        out[0] = x + (px * turn_cos + py * turn_sin) * wide
        out[1] = y + (py * turn_cos - px * turn_sin) * wide
        out[2], out[3] = px, py
        out[6] = (u_right - u_left) / max(.001, right - left)
        out[7] = v_top - v_foot
        out[4], out[5] = u_left - left * out[6], v_foot
        out[8], out[9], out[10] = left, right, length
        # At 1, nothing is cut off at the sides
        out[11] = base * 1.2
        out[12], out[13], out[14], out[15] = dx, dy, turns, depth
        out[16] = out[17] = 0
        if shine != NULL:
            out[16] = (out[0] - shine.x) / shine.radius
            out[17] = (out[1] - shine.y) / shine.radius
        for m in range(3):
            out[18 + m] = color[m]
            # The sun is a part of the daylight, so it can be below 0
            out[21 + m] = total[m] - part * color[m]
        # See climb
        out[24] = 0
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


cdef class View:
    """Knows which things keep standing while the camera turns, see
    Renderer.upright. Their feet, lamps and beams turn with them."""

    cdef int look(self, gameworld) except -1:
        """Finds the renderers that keep things standing"""
        cdef SystemManager manager = gameworld.system_manager
        cdef float turn
        self.renderers, self.slots = [], []
        self.entities = gameworld.entities
        self.turn_cos, self.turn_sin = 1, 0
        for system in manager.systems:
            if not isinstance(system, Renderer):
                continue
            turn = (<Renderer>system).get_turn()
            if turn != 0:
                self.renderers.append(system)
                # The first number of an entity is the entity_id
                self.slots.append(system.system_index + 1)
                self.turn_cos, self.turn_sin = cos(turn), sin(turn)
        return 0

    cdef bint turn(self, unsigned int entity_id, float* x, float* y) except -1:
        """Moves a place on a thing to where it is while the thing stands. The
        place is seen from the position of the entity. Returns False, and
        changes nothing, if this thing turns with the world."""
        cdef Renderer renderer
        cdef RenderStruct* component
        cdef unsigned int index
        cdef int i
        cdef float foot, dx, dy
        for i in range(len(self.renderers)):
            renderer = <Renderer>self.renderers[i]
            index = (<unsigned int*>self.entities.memory_zone.get_pointer(
                entity_id))[<unsigned int>self.slots[i]]
            if index == <unsigned int>-1:
                continue
            component = <RenderStruct*>(
                renderer.imz_components.memory_zone.get_pointer(index))
            if component.model == NULL:
                continue
            foot = stands_at(component)
            dx, dy = x[0], y[0] - foot
            x[0] = dx * self.turn_cos + dy * self.turn_sin
            y[0] = foot + dy * self.turn_cos - dx * self.turn_sin
            return True
        return False


cdef class LitComponent(MemComponent):
    """How one entity takes the light."""

    @property
    def entity_id(self):
        """unsigned int: The entity, or <unsigned int>-1 if not in use."""
        return (<LitStruct*>self.pointer).entity_id

    @property
    def foot(self):
        """float: Where it stands, seen from the position of the entity. The
        light at this place is the light of the whole thing."""
        return (<LitStruct*>self.pointer).foot

    @foot.setter
    def foot(self, float value):
        (<LitStruct*>self.pointer).foot = value

    @property
    def back(self):
        """float: How much of a light behind it still reaches the side that
        you see, from 0 to 1."""
        return (<LitStruct*>self.pointer).back

    @back.setter
    def back(self, float value):
        (<LitStruct*>self.pointer).back = value


cdef class LitSystem(StaticMemGameSystem):
    """
    Processing Depends On: LitSystem, PositionSystem2D, ColorSystem

    Makes a thing bright or dark as a whole, like a person who walks into the
    shadow of a wall. It finds out how much light is at the feet, and writes it
    into the color of the entity.

    Draw these things with a renderer that knows colors, such as ColorRenderer,
    and after LightSystem. So they don't get dark twice.
    """
    system_id = StringProperty('lit')
    """The name of this system."""
    updateable = BooleanProperty(False)
    """LightSystem calls it, after it knows which lights can be seen."""
    processor = BooleanProperty(True)
    """It keeps its own list of components, together with the positions and
    the colors."""
    system_names = ListProperty(['lit', 'position', 'color'])
    """The components it works with. Keep this order."""
    type_size = NumericProperty(sizeof(LitStruct))
    """Bytes for each component."""
    component_type = ObjectProperty(LitComponent)
    """The class of the components."""

    def init_component(self, unsigned int component_index,
                       unsigned int entity_id, str zone, args):
        """
        Args:
            args (dict): 'foot' and 'back' are optional, see LitComponent.
        """
        cdef LitStruct* data = <LitStruct*>(
            self.imz_components.memory_zone.get_pointer(component_index))
        unknown = set(args) - {'foot', 'back'}
        if unknown:
            raise ValueError(f'A lit thing has no {sorted(unknown)}')
        data.foot = args.get('foot', 0.)
        data.back = args.get('back', .35)
        data.entity_id = entity_id
        self.entity_components.add_entity(entity_id, zone)

    def remove_component(self, unsigned int component_index):
        """Stops lighting an entity as a whole. It keeps its last color."""
        cdef LitStruct* data = <LitStruct*>(
            self.imz_components.memory_zone.get_pointer(component_index))
        self.entity_components.remove_entity(data.entity_id)
        super().remove_component(component_index)

    def clear_component(self, unsigned int component_index):
        """Resets the component, so that the next entity can use it."""
        cdef LitStruct* data = <LitStruct*>(
            self.imz_components.memory_zone.get_pointer(component_index))
        memset(data, 0, sizeof(LitStruct))
        data.entity_id = -1

    def _update(self, dt):
        pass

    cdef int light_up(self, Shine* shines, int count, night,
                      Walls* walls, View view) except -1:
        """Writes the light at the feet into the colors"""
        cdef void** components = <void**>(
            self.entity_components.memory_block.data)
        cdef unsigned int width = self.entity_components.count
        cdef unsigned int things = self.entity_components.memory_block.count
        cdef unsigned int i
        cdef int j, k
        cdef LitStruct* data
        cdef PositionStruct2D* position
        cdef ColorStruct* color
        cdef float[3] total
        cdef float[3] dark
        cdef float x, y, part, behind
        cdef bint upright
        for k in range(3):
            dark[k] = night[k]
        for i in range(things):
            data = <LitStruct*>components[i * width]
            if data == NULL:
                continue
            position = <PositionStruct2D*>components[i * width + 1]
            color = <ColorStruct*>components[i * width + 2]
            x, y = 0, data.foot
            upright = view.turn(data.entity_id, &x, &y)
            x, y = position.x + x, position.y + y
            for k in range(3):
                total[k] = dark[k]
            for j in range(count):
                part = brightness(shines + j, x, y)
                if part <= 0:
                    continue
                if shines[j].shadows and walls.count:
                    part *= 1 - covered(walls, shines + j, x, y,
                                        data.entity_id)
                # The light is higher on the screen, so it is behind
                behind = shines[j].y - y
                if upright:
                    behind = (behind * view.turn_cos
                              + (shines[j].x - x) * view.turn_sin)
                behind /= .4 * shines[j].radius
                if behind > 0 and shines[j].entity_id != data.entity_id:
                    part *= 1 - (1 - data.back) * min(1., behind)
                for k in range(3):
                    total[k] += part * shines[j].color[k]
            for k in range(3):
                color.color[k] = <unsigned char>(
                    255 * min(1., max(0., total[k])) + .5)
        return 0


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

    @property
    def front(self):
        """float: How high the side is that you see, from the lower border on.
        A shadow that reaches it climbs up there. With 0, no shadow does. For
        a straight wall that is painted as you see it from the front."""
        return (<BlockerStruct*>self.pointer).front

    @front.setter
    def front(self, value):
        (<BlockerStruct*>self.pointer).front = max(0., value)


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
            for a circle, or 'points' for your own corners. 'offset', 'on'
            and 'front' are optional.
        """
        cdef BlockerStruct* data = <BlockerStruct*>(
            self.imz_components.memory_zone.get_pointer(component_index))
        shape = set(args) - {'offset', 'on', 'front'}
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
        data.front = max(0., args.get('front', 0.))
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
    wall, the softer they get. 0 is sharp. Both are equally fast."""
    blocker_system = StringProperty('blocker')
    """The name of the BlockerSystem. Only walls need it."""
    shadow_system = StringProperty('shadow')
    """The name of the ShadowSystem. Only lights with shadows need it."""
    lit_system = StringProperty('lit')
    """The name of the LitSystem. Only things that get bright or dark as a
    whole need it."""
    visible_lights = NumericProperty(0)
    """How many lights were on the screen in the last frame."""

    def __cinit__(self, **kwargs):
        self.shines = NULL
        self.stops = NULL
        self.space = self.stop_space = 0
        self.view = View()

    def __init__(self, **kwargs):
        self.projection = None
        # The corners are given as they are on the screen, from -1 to 1
        self.canvas = RenderContext(use_parent_projection=False,
                                    use_parent_modelview=False)
        self.canvas['projection_mat'] = Matrix()
        self.canvas['modelview_mat'] = Matrix()
        self.lights, self.light_mesh = _light_context()
        self.glows, self.glow_mesh = _light_context()
        super().__init__(**kwargs)
        with self.canvas:
            # The camera can still move after our update
            Callback(self._follow_camera)
            self.fbo = Fbo(size=self._picture_size())
            Callback(_multiply)
            self.overlay = Rectangle(pos=(-1, -1), size=(2, 2),
                                     texture=self.fbo.texture)
            self.air = Fbo(size=self._picture_size())
            Callback(_add)
            self.air_overlay = Rectangle(pos=(-1, -1), size=(0, 0),
                                         texture=self.air.texture)
            Callback(_normal)
        with self.fbo:
            self.clear_color = ClearColor(*self.darkness[:3], 0)
            ClearBuffers()
        self.fbo.add(self.lights)
        with self.air:
            ClearColor(0, 0, 0, 0)
            ClearBuffers()
        self.air.add(self.glows)
        Window.bind(size=self._resize)
        self.bind(detail=self._resize)

    def __dealloc__(self):
        PyMem_Free(self.shines)
        PyMem_Free(self.stops)

    def _picture_size(self):
        return [max(1, round(side * self.detail)) for side in Window.size]

    def _resize(self, *args):
        self.fbo.size = self._picture_size()
        self.overlay.texture = self.fbo.texture
        self.air.size = self._picture_size()
        self.air_overlay.texture = self.air.texture

    def on_darkness(self, instance, value):
        """Changes the color of the night."""
        if self.clear_color is not None:
            self.clear_color.rgba = (*value[:3], 0)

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

    cdef int find_walls(self, Walls* walls, ShadowSystem shadows) except -1:
        """Finds everything that stops light: blockers, and beams"""
        cdef BlockerSystem blockers = self._system(self.blocker_system)
        cdef void** components = NULL
        cdef void** stops
        cdef BlockerStruct* data
        cdef unsigned int width = 0, count = 0, i
        cdef int beams = 0, found = 0, k
        cdef set own = set()
        if blockers is not None:
            components = <void**>blockers.entity_components.memory_block.data
            width = blockers.entity_components.count
            count = blockers.entity_components.memory_block.count
        if shadows is not None:
            for i in range(count):
                if (components[i * width] != NULL and
                        (<BlockerStruct*>components[i * width]).on):
                    own.add((<BlockerStruct*>components[i * width]).entity_id)
            beams = shadows.find_beams(own, self.view)
        if <int>count + beams > self.stop_space:
            stops = <void**>PyMem_Realloc(
                self.stops, 2 * (count + beams) * sizeof(void*))
            if stops == NULL:
                raise MemoryError()
            self.stops = stops
            self.stop_space = count + beams
        for i in range(count):
            data = <BlockerStruct*>components[i * width]
            if data != NULL and data.on:
                self.stops[2 * found] = data
                self.stops[2 * found + 1] = components[i * width + 1]
                found += 1
        if beams:
            components = <void**>shadows.entity_components.memory_block.data
            width = shadows.entity_components.count
            k = 0
            for i in range(shadows.entity_components.memory_block.count):
                # They are in the same order
                if (k < beams and components[i * width] != NULL
                        and (<ShadowStruct*>components[i * width]).entity_id
                        == shadows.beams[k].entity_id):
                    self.stops[2 * found] = &shadows.beams[k]
                    self.stops[2 * found + 1] = components[i * width + 1]
                    found += 1
                    k += 1
        walls.data, walls.width, walls.count = self.stops, 2, found
        return 0

    cdef int make_space(self, int count) except -1:
        """Makes sure that this many lights can be seen"""
        if count <= self.space:
            return 0
        cdef Shine* shines = <Shine*>PyMem_Realloc(
            self.shines, count * sizeof(Shine))
        if shines == NULL:
            raise MemoryError()
        self.shines = shines
        self.space = count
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
        cdef Walls walls = Walls(NULL, 0, 0)
        cdef Shine* shine
        cdef LightMesh mesh = self.light_mesh, glow_mesh = self.glow_mesh
        cdef ShadowSystem shadows = self._system(self.shadow_system)
        cdef LitSystem lit = self._system(self.lit_system)
        cdef int lights = 0, glows = 0
        cdef float x, y, radius, strength, wild
        cdef float left, bottom, right, top
        # Never 0, so that a sharp shadow has a smooth edge too
        cdef float lamp = max(.004, .22 * min(1., self.softness))
        # By day, nobody sees the air shine
        cdef float night = 1. - max(self.darkness[:3])
        night = min(1., max(0., night))
        self.time += dt
        self.view.look(self.gameworld)
        self.find_walls(&walls, shadows)
        self.make_space(self.get_active_component_count())
        left, bottom, right, top = self._seen()
        mesh.start()
        glow_mesh.start()
        for i in range(count):
            data = <LightStruct*>component_data[i * width]
            if data == NULL or not data.on or lights == self.space:
                continue
            position = <PositionStruct2D*>component_data[i * width + 1]
            x, y = data.x, data.y
            self.view.turn(data.entity_id, &x, &y)
            x += position.x
            y += position.y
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
            shine = self.shines + lights
            shine.entity_id = data.entity_id
            shine.x, shine.y, shine.radius = x, y, radius
            shine.height, shine.shadows = data.height, data.shadows
            shine.lamp = lamp
            shine.color[0] = data.color[0] * strength
            shine.color[1] = data.color[1] * strength
            shine.color[2] = data.color[2] * strength
            if data.shadows:
                add_sides(mesh, &walls, shine)
            if not add_light(mesh, shine, 1.):
                break
            lights += 1
            if data.glow > 0 and night > 0:
                if data.shadows:
                    add_sides(glow_mesh, &walls, shine)
                add_light(glow_mesh, shine, data.glow * night)
                glows += 1
        mesh.show()
        if glows or self.glows_before:
            glow_mesh.show()
            self.air_overlay.size = (2, 2) if glows else (0, 0)
        self.glows_before = glows
        self.visible_lights = lights
        if shadows is not None:
            shadows.draw(self.shines, lights, self.darkness[:3], &walls,
                         (left, bottom, right, top), self.view)
        if lit is not None:
            lit.light_up(self.shines, lights, self.darkness[:3], &walls,
                         self.view)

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


cdef void write_corner(float* corner, Shine* shine, float x, float y, float a,
                       float b, float c, float d, float lamp) noexcept nogil:
    """The place is seen from the light, and 1 is as far as it reaches"""
    corner[0] = shine.x + x * shine.radius
    corner[1] = shine.y + y * shine.radius
    corner[2] = x
    corner[3] = y
    corner[4] = a
    corner[5] = b
    corner[6] = c
    corner[7] = d
    corner[8] = lamp


cdef bint add_light(LightMesh mesh, Shine* shine, float strength) except *:
    """A square that is as big as the light. False if there are too many."""
    cdef int i
    cdef float across, up
    cdef float* corner = mesh.add(LIGHT_CORNERS, False)
    if corner == NULL:
        return False
    for i in range(LIGHT_CORNERS):
        across = 1. if i in (1, 2, 3) else -1.
        up = 1. if i in (2, 3, 4) else -1.
        write_corner(corner + i * FLOATS, shine, across, up,
                     shine.color[0] * strength, shine.color[1] * strength,
                     shine.color[2] * strength, 0, -1)
    return True


cdef int add_sides(LightMesh mesh, Walls* walls, Shine* shine) except -1:
    """The sides that stop this light. Only the sides at the back count, so a
    thing itself is bright, and its shadow starts behind it. A light that is
    inside a blocker, such as a lamp in its post, is not stopped by it."""
    cdef unsigned int i
    cdef int side, after, k
    cdef BlockerStruct* data
    cdef PositionStruct2D* position
    cdef float far_x, far_y, reach, ax, ay, bx, by, long_a, long_b, long_side
    cdef float lamp = shine.lamp, radius = shine.radius
    cdef float[5][2] place
    cdef int* order = [0, 2, 3, 0, 3, 1, 1, 3, 4]
    cdef float* corner
    for i in range(walls.count):
        data = <BlockerStruct*>walls.data[i * walls.width]
        # Someone with a lamp doesn't stop the own light
        if data.beam and data.entity_id == shine.entity_id:
            continue
        position = <PositionStruct2D*>walls.data[i * walls.width + 1]
        far_x, far_y = position.x - shine.x, position.y - shine.y
        reach = radius + data.reach
        if (fabs(far_x) > reach or fabs(far_y) > reach
                or is_inside(data, -far_x, -far_y)):
            continue
        for side in range(data.count):
            after = side + 1 if side + 1 < data.count else 0
            ax = (far_x + data.points[2 * side]) / radius
            ay = (far_y + data.points[2 * side + 1]) / radius
            bx = (far_x + data.points[2 * after]) / radius
            by = (far_y + data.points[2 * after + 1]) / radius
            if (ax * by - ay * bx <= 1e-7 or (ax > 1 and bx > 1)
                    or (ax < -1 and bx < -1) or (ay > 1 and by > 1)
                    or (ay < -1 and by < -1)):
                continue
            corner = mesh.add(SIDE_CORNERS, True)
            if corner == NULL:
                return 0
            place[0][0], place[0][1] = ax, ay
            place[1][0], place[1][1] = bx, by
            # From the other edge of the lamp past each end, far out
            long_a = sqrtf(ax * ax + ay * ay)
            long_b = sqrtf(bx * bx + by * by)
            go_out(place[2], ax, ay, lamp * ay / long_a, -lamp * ax / long_a)
            go_out(place[4], bx, by, -lamp * by / long_b, lamp * bx / long_b)
            # And straight away from the wall
            go_out(place[3], (ax + bx) / 2, (ay + by) / 2,
                   by - ay - (ax + bx) / 2, ax - bx - (ay + by) / 2)
            for k in range(SIDE_CORNERS):
                write_corner(corner + k * FLOATS, shine, place[order[k]][0],
                             place[order[k]][1], ax, ay, bx, by, lamp)
    return 0


cdef void go_out(float* place, float x, float y, float dx,
                 float dy) noexcept nogil:
    """From x, y in the direction x + dx, y + dy, to a place that is outside of
    every light"""
    cdef float length
    dx += x
    dy += y
    length = sqrtf(dx * dx + dy * dy)
    if length > 0:
        dx, dy = dx / length, dy / length
    place[0] = x + 4 * dx
    place[1] = y + 4 * dy


cdef float lamp_part(float ex, float ey, float x, float y, float far,
                     float lamp, float beside) noexcept nogil:
    """The same as part in LIGHT_FRAGMENT"""
    cdef float wx = ex - x, wy = ey - y, nx = -x / far, ny = -y / far
    cdef float ahead = wx * nx + wy * ny, at = beside
    if ahead > .0001:
        at = (wy * nx - wx * ny) / ahead * far / lamp
    at = min(1., max(0., at * .5 + .5))
    return at * at * (3 - 2 * at)


cdef float covered(Walls* walls, Shine* shine, float to_x,
                   float to_y, unsigned int entity_id) noexcept nogil:
    """How much of a lamp is covered at this place, from 0 to 1. The same as
    in LIGHT_FRAGMENT, but nothing is in its own shadow."""
    cdef unsigned int i
    cdef int side, after
    cdef BlockerStruct* data
    cdef PositionStruct2D* position
    cdef float radius = shine.radius, room = shine.lamp * shine.radius
    cdef float left = min(shine.x, to_x) - room
    cdef float right = max(shine.x, to_x) + room
    cdef float bottom = min(shine.y, to_y) - room
    cdef float top = max(shine.y, to_y) + room
    cdef float x = (to_x - shine.x) / radius, y = (to_y - shine.y) / radius
    cdef float far = sqrtf(x * x + y * y), ax, ay, bx, by, found = 0
    if far < .0001:
        return 0
    for i in range(walls.count):
        data = <BlockerStruct*>walls.data[i * walls.width]
        if (data.entity_id == entity_id
                or (data.beam and data.entity_id == shine.entity_id)):
            continue
        position = <PositionStruct2D*>walls.data[i * walls.width + 1]
        if (position.x + data.reach < left or position.x - data.reach > right
                or position.y + data.reach < bottom
                or position.y - data.reach > top
                or is_inside(data, shine.x - position.x,
                             shine.y - position.y)):
            continue
        for side in range(data.count):
            after = side + 1 if side + 1 < data.count else 0
            ax = (position.x + data.points[2 * side] - shine.x) / radius
            ay = (position.y + data.points[2 * side + 1] - shine.y) / radius
            bx = (position.x + data.points[2 * after] - shine.x) / radius
            by = (position.y + data.points[2 * after + 1] - shine.y) / radius
            if (ax * by - ay * bx <= 1e-7
                    or (bx - ax) * (y - ay) - (by - ay) * (x - ax) > 0
                    or ((ax - x) * x + (ay - y) * y > 0
                        and (bx - x) * x + (by - y) * y > 0)):
                continue
            found += max(0., lamp_part(ax, ay, x, y, far, shine.lamp, 2)
                         - lamp_part(bx, by, x, y, far, shine.lamp, -2))
            if found >= 1:
                return 1
    return found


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


Factory.register('LightSystem', cls=LightSystem)
Factory.register('ShadowSystem', cls=ShadowSystem)
Factory.register('BlockerSystem', cls=BlockerSystem)
Factory.register('LitSystem', cls=LitSystem)
