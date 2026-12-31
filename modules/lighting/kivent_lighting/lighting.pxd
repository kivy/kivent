from kivy.graphics.instructions cimport Instruction
from kivy.graphics.vbo cimport VBO

from kivent_core.memory_handlers.indexing cimport IndexedMemoryZone
from kivent_core.systems.staticmemgamesystem cimport (
    MemComponent, StaticMemGameSystem)


ctypedef struct LightStruct:
    unsigned int entity_id
    float radius
    # Between 0 and 1
    float[3] color
    float strength
    float glow
    float flicker
    # Moves the light away from the position of the entity
    float x
    float y
    bint on
    bint shadows
    # How high above the ground it is
    float height


cdef enum:
    MOST_POINTS = 16


ctypedef struct BlockerStruct:
    unsigned int entity_id
    bint on
    # The corners, seen from the position of the entity. They go around
    # against the clock.
    int count
    float[MOST_POINTS * 2] points
    # How far the farthest corner is away
    float reach
    # It belongs to a shadow, so it is not a wall
    bint beam
    # How high the side is that you see. Shadows climb up there.
    float front


ctypedef struct ShadowStruct:
    unsigned int entity_id
    bint on
    # Where the thing touches the ground, seen from its position
    float foot
    bint knows_foot
    # How wide it is on the ground, where 1 is the whole picture
    float base
    # The lamps throw a beam, and not the shape of the picture
    bint beam


# A light that was drawn in this frame
ctypedef struct Shine:
    unsigned int entity_id
    float x
    float y
    float radius
    float height
    # The size of the lamp, where 1 is as far as it reaches
    float lamp
    float[3] color
    bint shadows
    # How bright it is at the thing that is looked at
    float here


# Everything that stops light: first the blocker, then its position
ctypedef struct Walls:
    void** data
    unsigned int width
    unsigned int count


# Knows which things keep standing while the camera turns
cdef class View:
    # The renderers with upright, or an empty list if the camera is straight
    cdef list renderers
    # Where the entities keep the numbers of their components
    cdef list slots
    cdef IndexedMemoryZone entities
    cdef float turn_cos
    cdef float turn_sin
    cdef int look(self, gameworld) except -1
    cdef bint turn(self, unsigned int entity_id, float* x, float* y) except -1


ctypedef struct LitStruct:
    unsigned int entity_id
    float foot
    float back


cdef class LightMesh(Instruction):
    cdef VBO vbo
    cdef float* data
    cdef int count
    cdef int space
    # How many corners: lights, sides, lights, sides...
    cdef int* runs
    cdef int run_count
    cdef int run_space
    cdef unsigned short* numbers
    cdef void start(self)
    cdef float* add(self, int corners, bint is_side) except? NULL
    cdef int show(self) except -1


cdef class LitComponent(MemComponent):
    pass


cdef class LitSystem(StaticMemGameSystem):
    cdef int light_up(self, Shine* shines, int count, night,
                      Walls* walls, View view) except -1


cdef class ShadowComponent(MemComponent):
    pass


# A wall that a shadow climbs up: the borders of its front
ctypedef struct Front:
    float left
    float right
    float foot
    float top
    unsigned int entity_id


cdef enum:
    # So many pieces a shadow can have, if it climbs up walls
    MOST_PIECES = 24
    # And so many walls it can reach
    MOST_FRONTS = 6


cdef class ShadowSystem(StaticMemGameSystem):
    # The entity of the wall each piece is on, or -1 on the ground
    cdef unsigned int[MOST_PIECES] piece_on
    # The walls that are sorted together with other things, and what is drawn
    # over them: the canvas, and its meshes
    cdef dict layers
    cdef object _in_the_middle(self, walls)
    cdef int give(self, canvas, dict meshes, dict places, int start,
                  bint copied) except -1
    cdef dict meshes
    cdef dict sheets
    # The numbers of the corners, the same for every mesh
    cdef object corners
    cdef float* data
    cdef float* sorted_data
    cdef int sorted_space
    cdef int space
    cdef BlockerStruct* beams
    cdef int beam_space
    cdef int find_beams(self, set walls, View view) except -1
    cdef int draw(self, Shine* shines, int count, night, Walls* walls,
                  seen, View view) except -1
    cdef int make_space(self, int count) except -1
    cdef object sheet_of(self, unsigned int texkey)
    cdef int climb(self, int number, Walls* walls, unsigned int entity_id,
                   float x, float y, float dx, float dy, float stretch,
                   float high, float wide, Shine* shine, View view) except -1


cdef class LightComponent(MemComponent):
    pass


cdef class BlockerComponent(MemComponent):
    pass


cdef class BlockerSystem(StaticMemGameSystem):
    pass


cdef class LightSystem(StaticMemGameSystem):
    # Draws the lights into the hidden picture
    cdef object fbo
    cdef object lights
    cdef object light_mesh
    cdef object clear_color
    cdef object overlay
    # The same for the glow in the air
    cdef object air
    cdef object glows
    cdef object glow_mesh
    cdef object air_overlay
    cdef int glows_before
    # What was drawn last
    cdef object projection
    cdef float time
    # The walls and beams of this frame
    cdef void** stops
    cdef int stop_space
    cdef View view
    cdef int find_walls(self, Walls* walls, ShadowSystem shadows) except -1
    # The lights that can be seen
    cdef Shine* shines
    cdef int space
    cdef int make_space(self, int count) except -1
