from kivent_core.systems.staticmemgamesystem cimport (StaticMemGameSystem, 
    MemComponent)

ctypedef struct WeaponAIStruct:
    unsigned int entity_id
    float line_of_sight
    int team
    bint active
    unsigned int target_id
    unsigned int target_times_used
    float cone_size
    void* system

cdef class WeaponAISystem(StaticMemGameSystem):
    cdef void set_target(self, WeaponAIStruct* component,
        object target_id) except *

cdef class WeaponAIComponent(MemComponent):
    pass