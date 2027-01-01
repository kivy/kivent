from kivent_core.systems.staticmemgamesystem cimport (
    MemComponent, StaticMemGameSystem)


ctypedef struct SoundStruct:
    unsigned int entity_id
    void* manager
    # The index of the sound in the SoundManager, or -1 for no sound
    int sound
    float volume
    float reach


cdef class SoundComponent(MemComponent):
    pass


cdef class SoundSystem(StaticMemGameSystem):
    # The Kivy sounds that are heard now, by the index of their sound
    cdef dict _loops
    cdef void find_ears(self)
