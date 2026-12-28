from kivent_core.memory_handlers.indexing cimport IndexedMemoryZone
from kivent_core.systems.gamesystem cimport GameSystem
from kivent_core.memory_handlers.block cimport MemoryBlock
from kivent_core.memory_handlers.zonedblock cimport ZonedBlock
from kivent_core.managers.system_manager cimport SystemManager
from cpython cimport bool


cdef class MemComponent:
    #: Pointer to the location in the provided memory_block that this
    #: component's data resides in.
    cdef void* pointer
    #: Index of this component in the overall component memory. Will usually be
    #: locate in MemoryBlock + offset of MemoryBlock in the MemoryPool.
    cdef unsigned int _id


cdef class StaticMemGameSystem(GameSystem):
    #: The memory of the components, with the objects that wrap them.
    cdef IndexedMemoryZone imz_components
    #: Pointers to the components of **system_names** for every entity, if
    #: **processor** is True.
    cdef ZonedAggregator entity_components

    cdef object fast_class(self)
    cdef bint is_unchanged(self, tuple names) except -1
    cdef int write_component(self, void* pointer, unsigned int entity_id,
        args) except -1
    cdef int wipe_component(self, void* pointer) except -1


cdef class ZonedAggregator:
    #: The actual container of the pointer data. Access via memory_block.data
    cdef ZonedBlock memory_block
    #: The number of systems being tracked by this aggregator.
    cdef unsigned int count
    #: The number of entitys data can be collected from summing all zones. The
    #: actual number of pointers being tracked is total * count
    cdef unsigned int total
    #: Stores the actual location of the entity in the Aggregator as keyed by
    #: the entity_id.
    cdef dict entity_block_index
    #: Reference to the GameWorld for access to entities and system_manager.
    cdef object gameworld
    #: Both are taken from **gameworld** when the first entity is added.
    cdef IndexedMemoryZone entities
    cdef SystemManager system_manager
    #: The systems that components will be retrieved from per entity.
    cdef list system_names

    cdef bool check_empty(self)
    cdef void free(self) except *
    cdef unsigned int get_size(self) noexcept
    cdef void clear(self) except *
    cdef int remove_entity(self, unsigned int entity_id) except 0
    cdef unsigned int add_entity(self, unsigned int entity_id,
        str zone_name) except -1


cdef class ComponentPointerAggregator:
    #: The actual container of the pointer data. Access via memory_block.data
    cdef MemoryBlock memory_block
    #: Reference to the GameWorld for access to entities and system_manager.
    cdef object gameworld
    #: Both are taken from **gameworld** when the first entity is added.
    cdef IndexedMemoryZone entities
    cdef SystemManager system_manager
    #: The number of systems being tracked by this aggregator.
    cdef unsigned int count
    #: The number of entitys data can be collected from summing all zones. The
    #: actual number of pointers being tracked is total * count
    cdef unsigned int total
    #: The systems that components will be retrieved from per entity.
    cdef list system_names
    #: Stores the actual location of the entity in the Aggregator as keyed by
    #: the entity_id.
    cdef dict entity_block_index

    cdef bool check_empty(self)
    cdef unsigned int get_size(self) noexcept
    cdef void free(self) except *
    cdef void clear(self) except *
    cdef int remove_entity(self, unsigned int entity_id) except 0
    cdef unsigned int add_entity(self, unsigned int entity_id) except -1
