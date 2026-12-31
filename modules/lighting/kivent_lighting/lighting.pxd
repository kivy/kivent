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


cdef class LightComponent(MemComponent):
    pass


cdef class BlockerComponent(MemComponent):
    pass


cdef class BlockerSystem(StaticMemGameSystem):
    pass


cdef class LightSystem(StaticMemGameSystem):
    # Draws the lights into the hidden picture, and the glow into the game
    cdef object fbo
    cdef object lights
    cdef object glows
    cdef object light_mesh
    cdef object glow_mesh
    cdef object clear_color
    cdef object overlay
    # What was drawn last
    cdef object projection
    cdef float time
    cdef float* light_data
    cdef float* glow_data
    cdef int space
    cdef int make_space(self, int count) except -1
    # The lights with shadows, made of triangles
    cdef object shadow_mesh
    cdef object shadow_glow_mesh
    cdef float* shadow_data
    cdef float* shadow_glow_data
    cdef int shadow_space
    cdef int make_shadow_space(self, int triangles) except -1
