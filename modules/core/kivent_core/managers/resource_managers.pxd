from kivent_core.managers.game_manager cimport GameManager

cdef class TextureManager(GameManager):
    cdef dict _textures
    cdef dict _keys
    cdef dict _sizes
    cdef dict _uvs
    cdef dict _groups
    cdef dict _key_index
    cdef dict _texkey_index
    cdef dict _atlas_pictures
    cdef int _key_count

cdef class ModelManager(GameManager):
    #: A dict of dicts. Each format that gets allocated will have an entry
    #: here, that is a dict containing keys: 'vertices_block' and
    #: 'indices_block'. Models for that format will be allocated inside these
    #: MemoryBlock.
    cdef dict memory_blocks
    #: Set during initalization of the ModelManager, this is the amount of
    #: space to be reserved for each vertex format if an empty
    #: formats_to_allocate dict is provided to **allocate**. The space will be
    #: split 75/25 for vertices/indices.
    cdef unsigned int allocation_size
    cdef dict _models
    cdef dict _key_counts
    cdef dict _model_register
    cdef dict _svg_index
    cdef dict _models_by_format
