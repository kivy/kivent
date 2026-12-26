from kivent_core.managers.resource_managers cimport ModelManager
from kivent_core.managers.animation_manager cimport AnimationManager
from kivent_core.managers.game_manager cimport GameManager
from kivent_core.memory_handlers.block cimport MemoryBlock


cdef class MapManager(GameManager):
    #: The memory block which stores the structs for a TileMap.
    cdef MemoryBlock maps_block
    #: Instance of the gameworld's model_manager for obtaining rendering info.
    cdef ModelManager model_manager
    #: Instance of the gameworld's animation_manager to be used by TileMaps for
    #: obtaining animation info.
    cdef AnimationManager animation_manager
    #: Size of maps_block
    cdef unsigned int allocation_size
    cdef dict _maps
