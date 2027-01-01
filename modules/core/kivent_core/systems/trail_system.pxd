from kivent_core.systems.staticmemgamesystem cimport (
    MemComponent, StaticMemGameSystem)

cdef enum:
    # How many places a trail remembers
    PLACES = 64


ctypedef struct TrailPlace:
    # Both ends of the blade. For a line, they are the same.
    float x0
    float y0
    float x1
    float y1
    # In seconds
    float age


ctypedef struct TrailStruct:
    unsigned int entity_id
    float color[4]
    float width
    float seconds
    # Both ends of the blade, seen from the entity
    float blade[4]
    bint is_blade
    # The places are a ring: the newest one, and how many there are
    int newest
    int count
    TrailPlace places[PLACES]


cdef class TrailComponent(MemComponent):
    pass


cdef class TrailSystem(StaticMemGameSystem):
    # Trails that still fade, but their entities are gone
    cdef TrailStruct* lost
    cdef unsigned int lost_count
    cdef unsigned int lost_space
    cdef list meshes
    cdef list corners
    cdef object numbers

    cdef int keep(self, TrailStruct* trail) except -1
    cdef int show(self, int sheet, unsigned int count) except -1
