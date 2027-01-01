from kivent_core.managers.resource_managers cimport ModelManager
from kivent_core.memory_handlers.block cimport MemoryBlock
from kivent_core.managers.resource_managers cimport ModelManager
from kivent_core.managers.game_manager cimport GameManager
from kivent_core.managers.sound_manager cimport SoundManager


cdef class AnimationManager(GameManager):
    #: Block the frames of all animations are allocated from.
    cdef MemoryBlock memory_block
    #: ModelManager used to find the models of the frames.
    cdef ModelManager model_manager
    #: SoundManager that knows the sounds of the frames.
    cdef SoundManager sound_manager
    #: Size in bytes of memory_block.
    cdef unsigned int allocation_size
    cdef dict _animations
