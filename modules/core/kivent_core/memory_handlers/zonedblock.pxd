from cpython cimport bool
from kivent_core.memory_handlers.membuffer cimport Buffer


cdef class BlockZone:
    #: The number of memory blocks used up.
    cdef unsigned int used_count
    #: The total number of memory blocks found in this BlockZone.
    cdef unsigned int total
    #: The starting index of this zone in the overall ZonedBlock. The index in
    #: a specific BlockZone will be index in the ZonedBlock - this value.
    cdef unsigned int start
    #: The total number of blocks currently reclaimed and ready for reuse.
    cdef unsigned int data_in_free
    #: List managing the reclaimed blocks in the zone. Will be stored as tuples
    #: (block_index, block_count).
    cdef list free_blocks
    #: The name of the zone this BlockZone represents.
    cdef str name

    cdef unsigned int add_data(self, unsigned int block_count) except -1
    cdef void remove_data(self, unsigned int block_index,
        unsigned int block_count) except *
    cdef unsigned int get_largest_free_block(self) except? -1
    cdef unsigned int get_first_free_block_that_fits(self,
        unsigned int block_count) except? -1
    cdef unsigned int get_blocks_on_tail(self) noexcept
    cdef bool can_fit_data(self, unsigned int block_count)
    cdef void clear(self) except *


cdef class ZonedBlock:
    #: Dict containing the BlockZones, keyed by the name of the zone.
    cdef dict zones
    #: The Buffer from which this ZonedBlock will allocate its memory.
    cdef Buffer master_buffer
    #: The location of the data in the **master_buffer**
    cdef unsigned int master_index
    #: The size in bytes of the whole ZonedBlock allocation.
    cdef unsigned int size
    #: The size of each slot in the ZonedBlock in bytes.
    cdef unsigned int type_size
    #: The number of slots in the ZonedBlock, each slot will be **type_size**
    #: in bytes.
    cdef unsigned int count
    #: Pointer to the actual data in memory.
    cdef void* data

    cdef bool check_empty(self)
    cdef void* allocate_memory_with_buffer(self,
        Buffer master_buffer) except NULL
    cdef void remove_from_buffer(self) except *
    cdef unsigned int add_data(self, unsigned int block_count,
        str zone) except -1
    cdef void remove_data(self, unsigned int block_index,
        unsigned int block_count) except *
    cdef BlockZone get_zone_from_index(self, unsigned int block_index)
    cdef void* get_pointer(self, unsigned int block_index) except NULL
    cdef void clear(self) except *
