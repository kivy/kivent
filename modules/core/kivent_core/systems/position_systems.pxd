from kivent_core.systems.staticmemgamesystem cimport StaticMemGameSystem, MemComponent


ctypedef struct PositionStruct2D:
    unsigned int entity_id
    float x
    float y


cdef class PositionComponent2D(MemComponent):
    pass


cdef class PositionSystem2D(StaticMemGameSystem):
    cdef object fast_class(self)
    cdef int write_component(self, void* pointer, unsigned int entity_id,
        args) except -1
    cdef int wipe_component(self, void* pointer) except -1
