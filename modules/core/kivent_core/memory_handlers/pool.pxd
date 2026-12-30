from kivent_core.memory_handlers.membuffer cimport Buffer
from kivent_core.memory_handlers.block cimport MemoryBlock

cdef class MemoryPool:
    #: The number of total slots in the pool. Equivalent to **slots_per_block**
    #: * **block_count**.
    cdef unsigned int count
    #: A list of the MemoryBlock objects. Position in this list determines
    #: which indices a MemoryBlock holds: start = **slots_per_block** * index
    #: in memory_blocks end = (**slots_per_block** * (index in memory_blocks +
    #: 1)) - 1
    cdef list memory_blocks
    #: A list of the MemoryBlock that have open slots.
    cdef list blocks_with_free_space
    #: Total number of used slots, will include both active slots and slots
    #: sitting in the free list of their respective MemoryBlock.
    cdef unsigned int used
    #: Total number of slots current in the free list.
    cdef unsigned int free_count
    #: The Buffer passed in on initialization that we will allocate the
    #: **master_block** from.
    cdef Buffer master_buffer
    #: The size in bytes of a single slot in the pool.
    cdef unsigned int type_size
    #: The large MemoryBlock from which we will allocate the individual blocks
    #: in the pool.
    cdef MemoryBlock master_block
    #: The number of MemoryBlock this pool will have. Will be calculated on
    #: initialization using the desired_count arg: (desired_count //
    #: slots_per_block) + 1.
    cdef unsigned int block_count
    #: The number of slots of **type_size** that will fit in each MemoryBlock
    #: in the pool.
    cdef unsigned int slots_per_block
    #: One mark for each slot: 1 from **get_free_slot** until **free_slot**,
    #: otherwise 0.
    cdef unsigned char* used_marks

    cdef unsigned int get_block_from_index(self, unsigned int index) except? -1
    cdef unsigned int get_slot_index_from_index(self, unsigned int index) except? -1
    cdef MemoryBlock get_memory_block_from_index(self, unsigned int index)
    cdef unsigned int get_index_from_slot_index_and_block(self,
        unsigned int slot_index, unsigned int block_index) noexcept
    cdef void* get_pointer(self, unsigned int index) except NULL
    cdef unsigned int get_free_slot(self) except -1
    cdef void free_slot(self, unsigned int index) except *
    cdef bint is_used(self, unsigned int index) noexcept
    cdef void clear(self) except *
    cdef unsigned int get_size(self) noexcept
