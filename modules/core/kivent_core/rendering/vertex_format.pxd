from cython cimport Py_ssize_t
from kivy.graphics.vertex cimport VertexFormat

cdef class KEVertexFormat(VertexFormat):
    #: Pointer to the array containing the offsets for each attribute of the
    #: VertexFormat. Separate from the rest of the data to maintain
    #: compatibility with the Kivy VertexFormat.
    cdef Py_ssize_t* attr_offsets
    #: For every attribute, whether integers are scaled to the range from 0 to
    #: 1.
    cdef int* attr_normalize
    #: The format as a list of attributes.
    cdef object fmt

    cdef void bind(self) except *
