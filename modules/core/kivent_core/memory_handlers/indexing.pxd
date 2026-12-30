from kivent_core.memory_handlers.zone cimport MemoryZone


cdef class BlockIndex:
    #: The Python objects that wrap the slots of the block.
    cdef list block_objects


cdef class PoolIndex:
    cdef list _block_indices


cdef class ZoneIndex:
    cdef dict _pool_indices
    #: The MemoryZone this index belongs to.
    cdef MemoryZone memory_zone

    cpdef object get_component_from_index(self, unsigned int index)


cdef class IndexedMemoryZone:
    #: The actual MemoryZone holding the data to be indexed.
    cdef MemoryZone memory_zone
    #: The ZoneIndex for the memory_zone.
    cdef ZoneIndex zone_index
    #: If True, **__getitem__** returns None for slots that are not in use.
    cdef bint skip_unused

    cdef object get_component(self, unsigned int index)
    cdef void* get_pointer(self, unsigned int index) except NULL
    cdef unsigned int get_size(self) except? -1
