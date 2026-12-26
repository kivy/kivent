from kivent_core.memory_handlers.indexing cimport IndexedMemoryZone
from kivent_core.managers.game_manager cimport GameManager

cdef class EntityManager(GameManager):
    #: Zoned memory for storing the Entity indices.
    cdef IndexedMemoryZone memory_index
    #: The number of slots reserved per Entitywill be one more than the
    #: initialization system_count arg as the first entry is used internally to
    #: determine whether an entity is active.
    cdef unsigned int system_count

    cdef void clear_entity(self, unsigned int entity_id) except *
    cdef void set_component(self, unsigned int entity_id,
        unsigned int component_id, unsigned int system_id) except *
    cdef unsigned int generate_entity(self, str zone) except -1
    cdef void remove_entity(self, unsigned int entity_id) except *
    cdef void set_entity_active(self, unsigned int entity_id) except *
    cdef unsigned int get_size(self) except? -1
    cpdef unsigned int get_active_entity_count(self) except? -1
    cpdef unsigned int get_active_entity_count_in_zone(self, str zone) except <unsigned int>-1