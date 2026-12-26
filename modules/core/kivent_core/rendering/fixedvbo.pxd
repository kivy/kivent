from kivent_core.memory_handlers.block cimport MemoryBlock
from kivent_core.rendering.vertex_format cimport KEVertexFormat
from kivy.graphics.cgl cimport GLuint

cdef class FixedVBO:
    #: MemoryBlock holding the data for this VBO.
    cdef MemoryBlock memory_block
    #: The usage hint for this VBO, currently only GL_STREAM_DRAW is supported.
    #: Pass in 'stream' when initializing. Any other argument will raise
    #: VBOUsageException.
    cdef int usage
    #: The id assigned by GL for this buffer. Returned from glGenBuffers.
    cdef GLuint id
    #: State used by Kivy during rendering.
    cdef short flags
    #: The target of the buffer when binding. Can be either GL_ARRAY_BUFFER or
    #: GL_ELEMENT_ARRAY_BUFFER at the moment. When initializing pass in either
    #: 'array' or 'elements' respectively. Any other argument with raise a
    #: VBOTargetException
    cdef int target
    #: The number of elements rendered during the last frame. Used to determine
    #: whether we should glBufferData or glBufferSubData when updating the vbo.
    cdef unsigned int size_last_frame
    #: The amount of data to be rendered next frame.
    cdef unsigned int data_size
    #: The object containing data about the vertex format for this VBO.
    cdef KEVertexFormat vertex_format

    cdef int have_id(self) noexcept
    cdef void generate_buffer(self) except *
    cdef void update_buffer(self) except *
    cdef void bind(self) except *
    cdef void unbind(self) except *
    cdef void return_memory(self) except *
    cdef void reload(self) except *
