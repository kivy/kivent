# cython: embedsignature=True
'''The Kivy instructions that draw the batches.'''

from kivy.graphics.instructions cimport (Instruction, RenderContext,
    VertexInstruction, getActiveContext)
from kivy.graphics.cgl cimport (GL_ARRAY_BUFFER, GL_ELEMENT_ARRAY_BUFFER,
    GL_UNSIGNED_SHORT, GLushort, cgl)
from kivent_core.rendering.fixedvbo cimport FixedVBO
from kivent_core.rendering.frame_objects cimport FixedFrameData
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


cdef class SortedMesh(VertexInstruction):
    '''
    Kivy instruction that draws all batches of a renderer with **y_sort**.
    Entities next to each other in the order that also share a batch are one
    run, which is one draw call.
    '''

    def __cinit__(self, *args, **kwargs):
        self.batches = []
        self.extras = []
        self.runs = NULL
        self.run_count = 0
        self.run_space = 0

    def __init__(self, list batches):
        VertexInstruction.__init__(self)
        self.batches = batches

    def __dealloc__(self):
        free(self.runs)

    @property
    def draw_calls(self):
        '''int: How many draw calls the last sorting needs, where something
        from **draw_after** counts as one. Read only.'''
        return self.run_count

    cdef int start_sorting(self) except -1:
        '''Forgets the last order. Called before the first **add**.'''
        cdef IndexedBatch batch
        self.run_count = 0
        self.extras.clear()
        for batch in self.batches:
            batch.sorted_count = 0

    cdef int add(self, IndexedBatch batch, unsigned int count) except -1:
        '''
        Adds the next **count** indices of the batch to what is drawn.
        '''
        cdef Run* run
        if self.run_count:
            run = &self.runs[self.run_count - 1]
            if run.batch == <void*>batch:
                run.count += count
                batch.sorted_count += count
                return 0
        run = self.new_run()
        run.batch = <void*>batch
        run.start = batch.sorted_count
        run.count = count
        batch.sorted_count += count

    cdef int add_extra(self, Instruction instruction) except -1:
        '''
        Draws another instruction after everything that was added so far, and
        before everything that comes later.
        '''
        self.new_run().extra = len(self.extras)
        self.extras.append(instruction)

    cdef Run* new_run(self) except NULL:
        '''Makes space for one more run, and returns it. It is empty.'''
        cdef Run* new_runs
        cdef Run* run
        if self.run_count == self.run_space:
            new_runs = <Run*>realloc(
                self.runs, (self.run_space * 2 + 64) * sizeof(Run))
            if new_runs == NULL:
                raise MemoryError()
            self.runs = new_runs
            self.run_space = self.run_space * 2 + 64
        run = &self.runs[self.run_count]
        run.batch = NULL
        run.start = run.count = 0
        run.extra = -1
        self.run_count += 1
        return run

    cdef void forget(self, IndexedBatch batch):
        '''Stops drawing a batch that was removed since the last sorting.'''
        cdef unsigned int i
        for i in range(self.run_count):
            if self.runs[i].batch == <void*>batch:
                self.runs[i].count = 0

    cdef int apply(self) except -1:
        '''Draws the runs. Called by Kivy for every frame.'''
        cdef IndexedBatch batch
        cdef FixedFrameData frame
        cdef FixedVBO vertices, indices
        cdef RenderContext context
        cdef object texture = None
        cdef void* last = NULL
        cdef unsigned int i
        if self.flags & GI_NEEDS_UPDATE:
            for batch in self.batches:
                batch.current_frame += 1
            self.flag_update_done()
        if not self.run_count:
            return 0
        # Send every batch to the graphics card once, however many runs it has
        for batch in self.batches:
            if batch.sorted_count:
                frame = batch.get_current_vbo()
                vertices = frame.vertex_vbo
                indices = frame.index_vbo
                vertices.update_buffer()
                indices.update_buffer()
        context = getActiveContext()
        for i in range(self.run_count):
            if self.runs[i].extra >= 0:
                (<Instruction>self.extras[self.runs[i].extra]).apply()
                # It used its own shader, picture and buffers
                cgl.glBlendFunc(self.blend_source, self.blend_dest)
                texture, last = None, NULL
                continue
            if not self.runs[i].count:
                continue
            batch = <IndexedBatch>self.runs[i].batch
            if self.runs[i].batch != last:
                last = self.runs[i].batch
                if batch.texture is not texture:
                    texture = batch.texture
                    context.set_texture(0, texture)
                frame = batch.get_current_vbo()
                vertices = frame.vertex_vbo
                indices = frame.index_vbo
                cgl.glBindBuffer(GL_ARRAY_BUFFER, vertices.id)
                vertices.vertex_format.bind()
                cgl.glBindBuffer(GL_ELEMENT_ARRAY_BUFFER, indices.id)
            cgl.glDrawElements(batch.mode, self.runs[i].count,
                GL_UNSIGNED_SHORT,
                <void*>(self.runs[i].start * sizeof(GLushort)))
        cgl.glBindBuffer(GL_ARRAY_BUFFER, 0)
        cgl.glBindBuffer(GL_ELEMENT_ARRAY_BUFFER, 0)
