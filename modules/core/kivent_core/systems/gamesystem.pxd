from kivent_core.uix.cwidget cimport CWidget
from kivent_core.managers.entity_manager cimport EntityManager

cdef class GameSystem(CWidget):
    cdef float _frame_time
    #: The components. Contains None where a component was removed.
    cdef list py_components
    #: Number of components that were created.
    cdef unsigned int component_count
    #: Indices in py_components that can be used again.
    cdef object free_indices
    #: component_index of every entity that uses a component of another entity.
    cdef dict copied_components
    #: The EntityManager of **gameworld**, see **get_entity_manager**.
    cdef EntityManager _entity_manager
    cdef EntityManager get_entity_manager(self)
    cpdef unsigned int get_active_component_count(self) except <unsigned int>-1
    cpdef unsigned int get_active_component_count_in_zone(self, str zone) except <unsigned int>-1
