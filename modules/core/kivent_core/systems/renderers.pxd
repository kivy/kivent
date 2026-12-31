from kivent_core.rendering.cmesh cimport CMesh, SortedMesh
from kivent_core.systems.staticmemgamesystem cimport StaticMemGameSystem, MemComponent
from kivent_core.rendering.batching cimport BatchManager
from kivent_core.rendering.vertex_format cimport KEVertexFormat
from kivent_core.memory_handlers.membuffer cimport Buffer
from kivent_core.rendering.model cimport VertexModel
from kivent_core.managers.resource_managers cimport ModelManager
from cpython cimport bool


ctypedef struct RenderStruct:
    unsigned int entity_id
    unsigned int texkey
    unsigned int batch_id
    void* model
    void* renderer
    int vert_index
    int ind_index
    bint render
    float sort_offset


# One entity while the renderer sorts by y
ctypedef struct SortItem:
    float y
    unsigned int entity_id
    RenderStruct* component
    void* batch


cdef class RenderComponent(MemComponent):
    pass


# Where the entity stands, seen from its position. See Renderer.upright.
cdef float stands_at(RenderStruct* component)


cdef class Renderer(StaticMemGameSystem):
    #: The BatchManager that is responsible for actually submitting vertex data
    #: to the GPU.
    cdef BatchManager batch_manager
    cdef object update_trigger
    #: True if the entities are drawn with a texture.
    cdef bint do_texture
    #: Draws the batches in the order of **y_sort**, else None.
    cdef SortedMesh sorted_mesh
    #: What is drawn after which entity, see **draw_after**.
    cdef dict extras
    cdef SortItem* sort_items
    cdef unsigned int sort_space
    #: How far the camera was turned when everything was drawn, if **upright**
    #: is True, else 0.
    cdef float drawn_turn
    #: Where the center and the rotation are in the vertex format, or -1.
    cdef int center_offset
    cdef int rot_offset
    #: The ModelManager of **gameworld**, see **get_model_manager**.
    cdef ModelManager _model_manager

    #: The args, texture and model of the last entity while many are made.
    cdef object last_args
    cdef unsigned int last_texkey
    cdef VertexModel last_model

    cdef VertexModel find_model(self, args, unsigned int* texkey)
    cdef object fast_class(self)
    cdef int write_component(self, void* pointer, unsigned int entity_id,
        args) except -1
    cdef int wipe_component(self, void* pointer) except -1
    cdef ModelManager get_model_manager(self)
    cdef float get_turn(self) except? -1000
    cdef int _stand_up(self, float turn) except -1
    cdef int _sort_by_y(self) except -1
    cdef void* _batch_entity(self, unsigned int entity_id,
        RenderStruct* component_data) except NULL
    cdef void* _unbatch_entity(self, unsigned int entity_id,
        RenderStruct* component_data) except NULL
    cdef void* _init_component(self, unsigned int component_index,
        unsigned int entity_id, bool render, VertexModel model,
        unsigned int texkey) except NULL
    cdef void* setup_batch_manager(self, Buffer master_buffer) except NULL


cdef class RotateRenderer(Renderer):
    pass

cdef class RotateScaleRenderer(RotateRenderer):
    pass

cdef class RotateColorRenderer(Renderer):
    pass

cdef class RotateColorScaleRenderer(RotateColorRenderer):
    pass

cdef class ColorRenderer(Renderer):
    pass
    
cdef class PolyRenderer(Renderer):
    pass

cdef class RotatePolyRenderer(Renderer):
    pass

cdef class RotateColorScalePolyRenderer(RotatePolyRenderer):
    pass

cdef class ColorPolyRenderer(Renderer):
    pass

cdef class ScaledRenderer(Renderer):
    pass

