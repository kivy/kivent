from kivent_core.systems.staticmemgamesystem cimport (
    MemComponent, StaticMemGameSystem)

cdef enum:
    MAX_BONES = 32
    MAX_PARTS = 48
    MAX_AREAS = 24
    # What a pose consists of: these three, and then the angle of every bone
    ROOT_X = 0
    ROOT_Y = 1
    TRAVEL = 2
    FIRST_BONE = 3
    CHANNELS = 35


cdef class Move:
    cdef readonly str name
    cdef readonly bint loop
    cdef readonly float length
    cdef readonly float start
    cdef int key_count
    cdef int channel_count
    cdef float* times
    # For every key: all channels
    cdef float* values
    cdef float* slopes
    # For every key and every part: 1 shows it, 0 hides it, and -1 leaves it
    # as it is. NULL if this move changes no pictures.
    cdef signed char* pictures
    cdef list shows

    cdef void sample(self, float time, float* pose) noexcept nogil
    cdef int key_at(self, float time) noexcept nogil


cdef class Skeleton:
    cdef readonly str name
    cdef readonly dict bones
    cdef readonly dict moves
    cdef readonly dict parts
    cdef readonly list part_names
    # Index of every touch area by name, and the names
    cdef readonly dict areas
    cdef list area_names
    cdef list old_moves
    # Only for a character from another program, see SkeletonSystem.load_rig
    cdef readonly object rig
    cdef readonly list skins
    cdef readonly list notes
    cdef int bone_count
    cdef int part_count
    cdef int area_count
    cdef int[MAX_BONES] parent
    cdef float[MAX_BONES] x
    cdef float[MAX_BONES] y
    cdef float[MAX_BONES] angle
    # For loose bones: how fast they follow, and how much they are slowed down
    cdef float[MAX_BONES] pull
    cdef float[MAX_BONES] brake
    cdef int[MAX_PARTS] part_bone
    cdef float[MAX_PARTS][4][2] corners
    # If a part can't be seen until it is shown
    cdef bint[MAX_PARTS] hidden
    # A touch area is a line along a bone, as thick as two times the radius
    cdef int[MAX_AREAS] area_bone
    cdef float[MAX_AREAS] area_start
    cdef float[MAX_AREAS] area_end
    cdef float[MAX_AREAS] area_y
    cdef float[MAX_AREAS] area_radius


ctypedef struct SkeletonStruct:
    unsigned int entity_id
    void* skeleton
    void* move
    void* then
    void* model
    float time
    float rate
    float facing
    float scale
    float blend_time
    float blend_length
    bint ended
    # Something else moves the bones, see SkeletonSystem.hold
    bint held
    bint[MAX_PARTS] hidden
    # The difference to the new move when it started. It fades away.
    float[CHANNELS] offset
    float[CHANNELS] offset_speed
    float[CHANNELS] pose
    float[CHANNELS] pose_speed
    # Where every bone is now, seen from the position of the entity
    float[MAX_BONES] bone_x
    float[MAX_BONES] bone_y
    float[MAX_BONES] bone_cos
    float[MAX_BONES] bone_sin
    # Where loose bones point to now, and how fast they turn
    float[MAX_BONES] loose
    float[MAX_BONES] loose_speed
    # Both ends of every touch area, now and one update before
    float[MAX_AREAS][4] area_now
    float[MAX_AREAS][4] area_before


cdef class SkeletonComponent(MemComponent):
    pass


cdef class SkeletonSystem(StaticMemGameSystem):
    cdef readonly dict skeletons
    # For every character from load_rig: its skin, and the parts it shows
    cdef dict outfits
    cdef object dress(self, SkeletonStruct* data)
    cdef SkeletonStruct* find(self, unsigned int entity_id) except NULL
    cdef void start(self, SkeletonStruct* data, Move move, float blend,
        float rate) noexcept
    cdef void place_bones(self, SkeletonStruct* data, float dt) noexcept
