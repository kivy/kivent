from kivy.graphics.instructions cimport Instruction, VertexInstruction
from kivent_core.rendering.batching cimport IndexedBatch

cdef class CMesh(VertexInstruction):
    cdef IndexedBatch _batch


ctypedef struct Run:
    void* batch
    unsigned int start
    unsigned int count
    # The place in **extras** of what is drawn before this run, or -1
    int extra


cdef class SortedMesh(VertexInstruction):
    #: The batches of the renderer, shared with its BatchManager.
    cdef list batches
    #: What to draw, in this order. Each run is a part of one batch.
    cdef Run* runs
    cdef unsigned int run_count
    cdef unsigned int run_space
    #: Other instructions that are drawn between the runs.
    cdef list extras
    #: The blend function of the renderer, which has to be set after them.
    cdef unsigned int blend_source
    cdef unsigned int blend_dest

    cdef int start_sorting(self) except -1
    cdef int add(self, IndexedBatch batch, unsigned int count) except -1
    cdef int add_extra(self, Instruction instruction) except -1
    cdef Run* new_run(self) except NULL
    cdef void forget(self, IndexedBatch batch)
