from kivent_core.memory_handlers.membuffer cimport Buffer
from kivent_core.memory_handlers.block cimport MemoryBlock
from kivent_core.rendering.vertex_formats cimport FormatConfig


cdef class Vertex:
    #: Count, type and offset of every attribute by name.
    cdef dict vertex_format
    #: Pointer to the data of the vertex.
    cdef void* vertex_pointer


cdef class VertexModel:
    #: The MemoryBlock holding the vertex data for this model.
    cdef MemoryBlock vertices_block
    #: The MemoryBlock holding the indices data for this model.
    cdef MemoryBlock indices_block
    cdef FormatConfig _format_config
    cdef unsigned int _vertex_count
    cdef unsigned int _index_count
    #: The Buffer from which we will actually allocate the **indices_block**.
    #: Used when **index_count** changes.
    cdef Buffer index_buffer
    #: The Buffer from which we will actually allocate the **vertices_block**.
    #: Used when **vertex_count** changes.
    cdef Buffer vertex_buffer
    cdef str _name
    #: Width, height and uvs of the last **set_textured_rectangle**, and the
    #: vertices that it made. Used to skip the work if nothing has changed.
    cdef double[6] _rectangle
    cdef bytes _rectangle_vertices

    cdef bint _is_rectangle(self, double* rectangle) except -1
