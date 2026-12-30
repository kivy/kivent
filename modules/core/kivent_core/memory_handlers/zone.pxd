from kivent_core.memory_handlers.membuffer cimport Buffer
from kivent_core.memory_handlers.pool cimport MemoryPool
from kivent_core.memory_handlers.block cimport MemoryBlock

cdef class MemoryZone:
    #: The size of each MemoryBlock that makes up the pools.
    cdef unsigned int block_size_in_kb
    #: Dict storing the MemoryPool for each zone. key is the index of the
    #: MemoryPool (the order in which it was initialized).
    cdef dict memory_pools
    #: The same MemoryPool, in the order of their index.
    cdef list pools
    #: List of tuples representing the start and ending indices of each
    #: individual MemoryPool.
    cdef list reserved_ranges
    #: The total number of slots available across all MemoryPool.
    cdef unsigned int count
    #: List storing the name of each pool, ordered by index of pool.
    cdef list reserved_names
    #: The total number of MemoryPool reserved.
    cdef unsigned int reserved_count
    #: The Buffer from which all MemoryPool will be allocated.
    cdef Buffer master_buffer

    cdef unsigned int get_pool_index_from_index(self, unsigned int index) except? -1
    cdef unsigned int remove_pool_offset(self, unsigned int index,
        unsigned int pool_index) except? -1
    cdef unsigned int add_pool_offset(self, unsigned int index,
        unsigned int pool_index) except? -1
    cdef MemoryPool get_pool_from_pool_index(self, unsigned int pool_index)
    cdef unsigned int get_block_from_index(self, unsigned int index) except? -1
    cdef unsigned int get_slot_index_from_index(self, unsigned int index) except? -1
    cdef MemoryBlock get_memory_block_from_index(self, unsigned int index)
    cdef unsigned int get_index_from_slot_block_pool_index(self,
        unsigned int slot_index, unsigned int block_index,
        unsigned int pool_index) except? -1
    cdef tuple get_pool_block_slot_indices(self, unsigned int index)
    cdef unsigned int get_free_slot(self, str reserved_hint) except -1
    cdef int free_slot(self, unsigned int index) except -1
    cdef bint is_used(self, unsigned int index) except -1
    cdef void* get_pointer(self, unsigned int index) except NULL
    cdef unsigned int get_pool_end_from_pool_index(self, unsigned int index) except? -1
    cdef tuple get_pool_range(self, unsigned int pool_index)
    cdef unsigned int get_pool_index_from_name(self, str zone_name) except <unsigned int>-1
    cdef unsigned int get_pool_offset(self, unsigned int pool_index) except? -1
    cdef unsigned int get_size(self) except? -1
    cdef unsigned int get_active_slot_count(self) except? -1
    cdef unsigned int get_active_slot_count_in_pool(self, unsigned int pool_index) except <unsigned int>-1