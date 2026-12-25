cdef enum:
    MAX_EMITTERS = 8
    EMITTER_TYPE_GRAVITY = 0
    EMITTER_TYPE_RADIAL = 1

cdef extern from *:
    """
    #define KIVENT_MIN_PARTICLE_SIZE .1
    """
    const double MIN_PARTICLE_SIZE "KIVENT_MIN_PARTICLE_SIZE"
