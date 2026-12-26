'''
The buffers that are needed to draw one frame of a batch.

A batch has several of them and takes turns, so that it doesn't have to wait
for the graphics card to finish with the last frame.
'''

from kivent_core.memory_handlers.block cimport MemoryBlock
from kivent_core.rendering.vertex_format cimport KEVertexFormat
from kivent_core.rendering.fixedvbo cimport FixedVBO

cdef class FixedFrameData:
    '''The FixedFrameData manages 2 FixedVBO, suitable for rendering using the
    GL_TRIANGLES mode. One FixedVBO will hold the indices data and the other
    the actual vertex data.
    '''

    def __cinit__(self, MemoryBlock index_block, MemoryBlock vertex_block,
        KEVertexFormat vertex_format):
        '''When initializing a FixedFrameData we must pass in the MemoryBlock
        that will be used to store the data, and the KEVertexFormat specifying
        the format of the data.

        Args:
            index_block (MemoryBlock): Container for holding the indices data.

            vertex_block (MemoryBlock): Container for holding the vertex data.

            vertex_format (KEVertexFormat): Format of the vertex data.
        '''
        self.index_vbo = FixedVBO(
            vertex_format, index_block, 'stream', 'elements')
        self.vertex_vbo = FixedVBO(
            vertex_format, vertex_block, 'stream', 'array')

    cdef void return_memory(self) except *:
        '''Returns the memory held by **index_vbo** and **vertex_vbo** by
        calling their respective return_memory functions'''
        self.index_vbo.return_memory()
        self.vertex_vbo.return_memory()

    cdef void clear(self) except *:
        '''
        Forgets the ids of the buffers and creates them again. Needed when the
        OpenGL context was lost, for example after a pause on Android.
        '''
        self.index_vbo.reload()
        self.vertex_vbo.reload()
