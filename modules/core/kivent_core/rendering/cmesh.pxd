from kivy.graphics.instructions cimport VertexInstruction
from kivent_core.rendering.batching cimport IndexedBatch

cdef class CMesh(VertexInstruction):
    cdef IndexedBatch _batch


ctypedef struct Run:
    void* batch
    unsigned int start
    unsigned int count


cdef class SortedMesh(VertexInstruction):
    #: The batches of the renderer, shared with its BatchManager.
    cdef list batches
    #: What to draw, in this order. Each run is a part of one batch.
    cdef Run* runs
    cdef unsigned int run_count
    cdef unsigned int run_space

    cdef int start_sorting(self) except -1
    cdef int add(self, IndexedBatch batch, unsigned int count) except -1
    cdef void forget(self, IndexedBatch batch)
