from kivy.graphics.cgl cimport GLuint
from kivent_core.memory_handlers.block cimport MemoryBlock
from kivent_core.memory_handlers.indexing cimport IndexedMemoryZone
from kivent_core.memory_handlers.membuffer cimport Buffer
from kivent_core.rendering.vertex_format cimport KEVertexFormat
from cpython cimport bool
from kivent_core.rendering.frame_objects cimport FixedFrameData
from kivent_core.systems.staticmemgamesystem cimport ComponentPointerAggregator
from kivent_core.managers.resource_managers import texture_manager


cdef class IndexedBatch:
    #: List of FixedFrameData objects for this batch.
    cdef list frame_data
    #: Every frame rendered (calling **draw_frame**) will increment this by 1.
    cdef unsigned int current_frame
    #: Number of FixedFrameData objects in the **frame_data** list. The number
    #: of buffers to use.
    cdef unsigned int frame_count
    #: Identifier for the texture resource that will be used when drawing the
    #: entities in this batch. All entities must share the same texture.
    cdef unsigned int tex_key
    #: The identifier for this batch, will be set by the **BatchManager**
    #: controlling this batch. Defaults to <unsigned int>-1.
    cdef unsigned int batch_id
    #: The drawing mode for this batch. Will be one of GL_TRIANGLES, GL_LINES,
    #: GL_POINTS, GL_TRIANGLE_FAN, GL_LINE_STRIP, GL_LINE_LOOP,
    #: GL_TRIANGLE_STRIP.
    cdef GLuint mode
    #: Reference to the actual instruction that will be added to the canvas of
    #: the parent renderer.
    cdef object mesh_instruction
    #: The texture that belongs to **tex_key**.
    cdef object texture
    #: How many indices the sorting has written for the next frame.
    cdef unsigned int sorted_count
    #: Helper object for retrieving pointers to the components of entities
    #: added to this batch.
    cdef ComponentPointerAggregator entity_components

    cdef tuple add_entity(self, unsigned int entity_id, unsigned int num_verts,
        unsigned int num_indices)
    cdef void remove_entity(self, unsigned int entity_id,
        unsigned int num_verts, unsigned int vert_index,
        unsigned int num_indices, unsigned int ind_index) except *
    cdef bool check_empty(self)
    cdef bool can_fit_data(self, unsigned int num_verts,
        unsigned int num_indices)
    cdef void* get_vbo_frame_to_draw(self) except? NULL
    cdef FixedFrameData get_current_vbo(self)
    cdef FixedFrameData get_next_vbo(self)
    cdef void* get_indices_frame_to_draw(self) except? NULL
    cdef void set_index_count_for_frame(self,
        unsigned int index_count) except *
    cdef void draw_frame(self) except *
    cdef void clear_frames(self) except *

cdef class BatchManager:
    #: The MemoryBlock reserved for holding vertex data of the IndexedBatch.
    cdef MemoryBlock batch_block
    #: The MemoryBlock reserved for holding indices data of the IndexedBatch.
    cdef MemoryBlock indices_block
    #: A list containing the active IndexedBatch objects.
    cdef list batches
    #: A list containing any currently unused batches waiting to be reused.
    cdef list free_batches
    #: Grouping of batches that share the same texture.
    cdef dict batch_groups
    #: Reference to the active gameworld, used when creating
    #: ComponentPointerAggregator to make iterating an IndexedBatch easier when
    #: rendering.
    cdef object gameworld
    #: The number of active batches either in use or waiting in the free list
    #: for reuse.
    cdef unsigned int batch_count
    #: The maximum number of batches that can be used.
    cdef unsigned int max_batches
    #: The number of frames that will be multibuffered for each IndexedBatch.
    cdef unsigned int frame_count
    #: The number of vertices held in each IndexedBatch.
    cdef unsigned int slots_per_block
    #: The number of indices held in each IndexedBatch. *Note: OpenGL ES2 have
    #: a limit of 65,535*
    cdef unsigned int index_slots_per_block
    #: The size of the batch VBO in kibibytes.
    cdef unsigned int vbo_size_in_kb
    #: The human readable mode of the rendering. Can be 'triangles', 'points',
    #: 'line_strip', 'line_loop', 'lines', 'triangle_strip', or 'triangle_fan'.
    cdef str mode_str
    #: The GL translation of the **mode_str**. Will be either GL_TRIANGLES,
    #: GL_POINTS, GL_LINE_STRIP, GL_LINE_LOOP, GL_LINES, GL_TRIANGLE_STRIP, or
    #: GL_TRIANGLE_FAN.
    cdef GLuint mode
    #: The KEVertexFormat containing information for binding the format of the
    #: vertices during rendering.
    cdef KEVertexFormat vertex_format
    #: Draws all batches together if the renderer uses **y_sort**, else None.
    cdef object sorted_mesh
    #: The canvas of the parent GameSystem that all batches will be drawn to.
    cdef object canvas
    #: List of the system_names that we should write pointers to in the
    #: ComponentPointerAggregator for rendering.
    cdef list system_names
    #: The Buffer from which all memory will be allocated.
    cdef Buffer master_buffer
    #: An estimation of the number of entities that will fit in each batch. The
    #: ComponentPointerAggregator will be this size per batch. Created during
    #: initialization by dividing the **slots_per_block** by the
    #: **smallest_vertex_count** init arg.
    cdef unsigned int ent_per_batch

    cdef void set_mode(self, str mode) except *
    cdef str get_mode(self)
    cdef unsigned int get_size(self) except? -1
    cdef unsigned int get_size_of_component_pointers(self) except? -1
    cdef unsigned int create_batch(self, unsigned int tex_key) except -1
    cdef int remove_batch(self, unsigned int batch_id) except 0
    cdef IndexedBatch get_batch_with_space(self, unsigned int tex_key,
        unsigned int num_verts, unsigned int num_indices)
    cdef tuple batch_entity(self, unsigned int entity_id, unsigned int tex_key,
        unsigned int num_verts, unsigned int num_indices)
    cdef bint unbatch_entity(self, unsigned int entity_id,
        unsigned int batch_id, unsigned int num_verts,
        unsigned int num_indices, unsigned int vert_index,
        unsigned int ind_index) except 0
    cdef list get_vbos(self)
