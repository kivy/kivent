from kivent_core.rendering.fixedvbo cimport FixedVBO

cdef class FixedFrameData:
    #: The FixedVBO holding indices data. Will have the target:
    #: GL_ELEMENTS_ARRAY_BUFFER.
    cdef FixedVBO index_vbo
    #: The FixedVBO holding vertex data. Will have the target: GL_ARRAY_BUFFER.
    cdef FixedVBO vertex_vbo

    cdef void return_memory(self) except *
    cdef void clear(self) except *
