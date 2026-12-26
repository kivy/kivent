from cpython cimport bool

cdef class Buffer:
    #: The number of blocks (**real_size** / **type_size**) that will fit in
    #: the Buffer.
    cdef unsigned int size
    #: Pointer to the beginning of the data array.
    cdef void* data
    #: The number of blocks currently in use, use is either actively storing
    #: memory or in the free list waiting for reuse.
    cdef unsigned int used_count
    #: A list of previously used blocks or a contiguous collection of blocks,
    #: each entrant is a tuple of block_index, block_count.
    cdef list free_blocks
    #: The number of entrants in the **free_blocks** list, a single entrant
    #: could actually be comprised of multiple blocks, held contiguously.
    cdef unsigned int free_block_count
    #: The size of a single block in bytes.
    cdef unsigned int type_size
    #: The actual number of blocks held in the **free_blocks** list.
    cdef unsigned int data_in_free
    #: The size in bytes of the entire Buffer.
    cdef unsigned int real_size
    #: The number of blocks allocated from the parent buffer. Unused in the
    #: basic Buffer, but used by subclasses such as MemoryBlock.
    cdef unsigned int size_in_blocks

    cdef unsigned int add_data(self, unsigned int block_count) except -1
    cdef void remove_data(self, unsigned int block_index,
        unsigned int block_count) except *
    cdef unsigned int get_largest_free_block(self) except? -1
    cdef unsigned int get_first_free_block_that_fits(self,
        unsigned int block_count) except? -1
    cdef unsigned int get_blocks_on_tail(self) noexcept
    cdef bool can_fit_data(self, unsigned int block_count)
    cdef void clear(self) except *
    cdef void* get_pointer(self, unsigned int block_index) except NULL
    cdef void deallocate_memory(self) noexcept
    cdef void* allocate_memory(self) except NULL
    cdef bool check_empty(self)
    cdef unsigned int get_offset(self, unsigned int block_index) noexcept
