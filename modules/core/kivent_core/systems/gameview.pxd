from kivent_core.systems.gamesystem cimport GameSystem
from kivy.graphics.transformation cimport Matrix


cdef class GameView(GameSystem):
	cdef Matrix matrix
	cdef list _touches
	cdef int _touch_count
	cdef double _shake_strength
	cdef double _shake_length
	cdef double _shake_left
	cdef tuple _shake_start


cdef class BackgroundSystem(GameSystem):
	cdef object _mesh
	cdef str _missing
