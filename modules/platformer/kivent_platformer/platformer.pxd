from kivent_core.systems.staticmemgamesystem cimport (
    MemComponent, StaticMemGameSystem)


ctypedef struct HeroStruct:
    unsigned int entity_id
    # What the player wants
    double go
    bint jump
    bint down
    # How the hero is
    double speed
    double jump_height
    double width
    double height
    double foot
    # What happens now. x is the middle, and feet is the lower side
    double x
    double feet
    double vx
    double vy
    bint on_ground
    bint on_slope
    bint on_plank
    # If the jump button was down in the last update
    bint held
    # How long a jump is still possible after the edge
    double late
    # How long a jump is remembered that came too early
    double early
    # How long planks don't hold the hero
    double drop
    double landed
    int jumps
    int look


cdef class HeroComponent(MemComponent):
    pass


cdef class HeroSystem(StaticMemGameSystem):
    cdef unsigned char* tiles
    cdef int columns
    cdef int rows
    cdef double size
    cdef int kind(self, int column, int row) noexcept
    cdef double line(self, HeroStruct* one) noexcept
    cdef void across(self, HeroStruct* one, double dx) noexcept
    cdef bint rise(self, HeroStruct* one, double dy) noexcept
    cdef bint fall(self, HeroStruct* one, double dy, double dx) noexcept
