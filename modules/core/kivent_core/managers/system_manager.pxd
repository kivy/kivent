from kivent_core.managers.game_manager cimport GameManager
cdef unsigned int DEFAULT_SYSTEM_COUNT
cdef unsigned int DEFAULT_COUNT

cdef class ZoneConfig:
    #: Name of the zone.
    cdef str zone_name
    #: List of the names of the GameSystem that will reserve space for this
    #: zone.
    cdef list systems
    #: Number of entities in this zone.
    cdef unsigned int count


cdef class SystemConfig:
    #: Hashmap of ZoneConfig objects stored by keys of the zone_name (str).
    cdef dict zone_configs


cdef class SystemManager(GameManager):
    #: List of the currently active systems, unused slots will have a value of
    #: None.
    cdef list systems
    #: Number of entities of every zone by name.
    cdef dict zones
    #: Maps the name of the systems to their index in the systems list, which
    #: corresponds to the component index in the gameworld.entities
    #: IndexedMemoryZone.
    cdef dict system_index
    cdef list _update_order
    #: True after **set_system_count** was called.
    cdef bint initialized
    #: List used internally to track component system slots that have had their
    #: system removed and are available for reuse.
    cdef list free_indices
    #: List used internally to track slots for systems that have been removed
    #: that do not use components.
    cdef list free_non_component_indices
    #: Start of the non-component systems in the systems list.
    cdef unsigned int first_non_component_index
    #: The number of component systems with space reserved in the
    #: gameworld.entities IndexedMemoryZone.
    cdef unsigned int system_count
    #: The number of component systems currently in use.
    cdef unsigned int current_count
    #: Manages the zone counts for each GameSystem that makes use of the
    #: IndexedMemoryZone.
    cdef SystemConfig system_config

    cdef unsigned int get_system_index(self, str system_name) except? -1
