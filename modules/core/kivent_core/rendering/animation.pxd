from kivent_core.managers.resource_managers cimport ModelManager
from kivent_core.memory_handlers.membuffer cimport Buffer
from kivent_core.memory_handlers.block cimport MemoryBlock


ctypedef struct FrameStruct:
    unsigned int texkey
    void* model
    float duration


cdef class Frame:
    #: Pointer to the FrameStruct.
    cdef FrameStruct* frame_pointer
    #: The sounds of the whole FrameList.
    cdef list sounds
    #: Which frame of the FrameList this is.
    cdef unsigned int index
    #: ModelManager used to find a model by its name.
    cdef ModelManager model_manager


cdef class FrameList:
    #: Block that holds the FrameStructs.
    cdef MemoryBlock frames_block
    #: ModelManager used to find a model by its name.
    cdef ModelManager model_manager
    #: Name of the animation.
    cdef str name
    #: (name, volume) of the sound of each frame, or None.
    cdef list sounds
    #: Number of frames.
    cdef unsigned int frame_count
