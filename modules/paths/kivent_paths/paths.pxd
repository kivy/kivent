from kivent_core.systems.staticmemgamesystem cimport (
    MemComponent, StaticMemGameSystem)


ctypedef struct PathStruct:
    unsigned int entity_id
    bint on
    # Units in a second
    float speed
    # How quickly it gets to its speed
    float grip
    # How much space it needs
    float radius
    # Where it stands on the ground, seen from its position
    float foot
    float vx
    float vy
    bint arrived
    bint lost
    # Its place on the ground, only while everybody moves
    float x
    float y
    int next


cdef class PathComponent(MemComponent):
    pass


# The floor, cut into squares. Each has a sign that points to the goal.
cdef class Signs:
    cdef int columns
    cdef int rows
    cdef float size
    cdef unsigned char* wall
    # How far it is to the goal, or -1 if there is no way
    cdef int* far
    cdef float* signs
    # Squares that wait for their turn, sorted by how far they are
    cdef int* waiting
    cdef int* after
    cdef int column(self, float x) noexcept
    cdef int row(self, float y) noexcept
    cdef bint closed(self, int column, int row) noexcept
    cdef void write(self, int column, int row) noexcept
    cdef bint is_open(self, int x, int y, int k) noexcept
    cdef void read(self, float x, float y, float* sign) noexcept
    cdef bint sees(self, float x, float y, float to_x, float to_y) noexcept


cdef class PathSystem(StaticMemGameSystem):
    cdef Signs signs
    cdef int goal_square
    cdef int* first
    cdef unsigned int target_times_used
    cdef int follow(self) except -1
    cdef void walls(self, PathStruct* one) noexcept
    cdef void stay_out(self, PathStruct* one, float x, float y,
                       float dt) noexcept
    cdef int push_body(self, PathStruct* one, float want_x, float want_y,
                       float dt) except -1
    cdef bint is_closed_at(self, float x, float y) noexcept
    cdef void squeeze_out(self, PathStruct* one, int column, int row) noexcept
