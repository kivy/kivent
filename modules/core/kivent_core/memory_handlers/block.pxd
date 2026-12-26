from kivent_core.memory_handlers.membuffer cimport Buffer

cdef class MemoryBlock(Buffer):
    #: The Buffer from which memory has been allocated. Defaults to None, will
    #: be set after **allocate_memory_with_buffer** has been called.
    cdef Buffer master_buffer
    #: The location the data has been allocated at in the master_buffer.
    #: Defaults to 0, will be set after **allocate_memory_with_buffer** has
    #: been called.
    cdef unsigned int master_index

    cdef void* allocate_memory_with_buffer(self,
    	Buffer master_buffer) except NULL
    cdef void remove_from_buffer(self) except *
    cdef void deallocate_memory(self) noexcept
