# cython: embedsignature=True
'''The Kivy instruction that draws a batch.'''

from kivy.graphics.instructions cimport VertexInstruction
from kivent_core.rendering.batching cimport IndexedBatch
include "opcodes.pxi"
include "common.pxi"


cdef class CMesh(VertexInstruction):
    '''
    Kivy instruction that draws an IndexedBatch. The batch is given as the
    keyword argument **batch**.
    '''

    def __init__(self, **kwargs):
        VertexInstruction.__init__(self, **kwargs)
        cdef IndexedBatch batch = kwargs.get('batch')
        self._batch = batch


    cdef int apply(self) except -1:
        '''
        Draws the batch, using its next buffers if the data has changed. Called
        by Kivy for every frame.
        '''
        if self.flags & GI_NEEDS_UPDATE:
            self._batch.current_frame += 1
            self.flag_update_done()
        self._batch.draw_frame()
