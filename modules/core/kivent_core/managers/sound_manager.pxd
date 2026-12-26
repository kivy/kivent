from kivent_core.managers.game_manager cimport GameManager

cdef class SoundManager(GameManager):
    #: Data of the short sounds by their index.
    cdef dict sound_dict
    #: Index of the short sounds by their name.
    cdef dict sound_keys
    #: Number of short sounds that were loaded, used as the next index.
    cdef int sound_count
    cdef dict music_dict
    cdef object _next_track
    cpdef play_direct(self, int sound_index, float volume)
    cpdef play_direct_loop(self, int sound_index, float volume)
    cpdef stop_direct(self, int sound_index)