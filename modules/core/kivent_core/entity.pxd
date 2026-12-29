from kivent_core.systems.staticmemgamesystem cimport MemComponent
from kivent_core.managers.system_manager cimport SystemManager

cdef class Entity(MemComponent):
    cdef list _load_order
    #: The SystemManager for the GameWorld. Typically set during
    #: GameWorld.init_entity. Not accessible from Python, used internally for
    #: retrieving the appropriate index of a GameSystem.
    cdef SystemManager system_manager
    #: Counted by the EntityManager, see the property **times_used**.
    cdef unsigned int _times_used
    cdef void set_component(self, unsigned int component_id,
        unsigned int system_id) noexcept
    cpdef unsigned int get_component_index(self, str name) except? -1
