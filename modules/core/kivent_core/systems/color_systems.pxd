from kivent_core.systems.staticmemgamesystem cimport StaticMemGameSystem, MemComponent


ctypedef struct ColorStruct:
    unsigned int entity_id
    unsigned char[4] color

cdef class ColorComponent(MemComponent):
    pass


cdef class ColorSystem(StaticMemGameSystem):
    cdef object fast_class(self)
    cdef int write_component(self, void* pointer, unsigned int entity_id,
        args) except -1
    cdef int wipe_component(self, void* pointer) except -1
