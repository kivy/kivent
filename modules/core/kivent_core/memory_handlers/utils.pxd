from kivent_core.memory_handlers.indexing cimport IndexedMemoryZone

cdef class memrange_iter:
    #: The components to iterate over.
    cdef IndexedMemoryZone memory_index
    #: Index of the next slot.
    cdef unsigned int current
    #: Index of the last slot.
    cdef unsigned int end

cdef class memrange:
    #: The components to iterate over.
    cdef IndexedMemoryZone memory_index
    #: Index of the first slot.
    cdef unsigned int start
    #: Index of the last slot.
    cdef unsigned int end
