from kivent_core.systems.staticmemgamesystem cimport (StaticMemGameSystem, 
    MemComponent)


cdef class ProjectileTemplate:
    #: Name of the texture, or None.
    cdef str texture
    #: Name of the model, or None.
    cdef str model
    #: Name of a second particle effect, or None.
    cdef str tail_effect
    #: Name of a particle effect, or None.
    cdef str main_effect
    #: Amount of damage. Also the health of the projectile itself.
    cdef float damage
    #: Amount of armor that is ignored.
    cdef float armor_pierce
    #: Width of the physics box.
    cdef float width
    #: Height of the physics box.
    cdef float height
    #: Mass of the physics body.
    cdef float mass
    #: Kind of projectile, see projectile_config.pxi.
    cdef int projectile_type
    #: The collision_type for the physics shape.
    cdef int collision_type
    #: Highest speed (vel_limit).
    cdef float speed
    #: Highest speed of rotation in degrees per second.
    cdef float rot_speed
    #: Time in seconds until the projectile disappears.
    cdef float lifespan
    #: Index of the sound for a hit, or -1 for none.
    cdef int hit_sound
    #: Function called with the entity_id when the projectile is removed.
    cdef object destruction_callback


ctypedef struct ProjectileStruct:
    unsigned int entity_id
    float damage
    float armor_pierce
    int projectile_type
    int main_effect
    int tail_effect
    int hit_sound
    unsigned int origin_entity


cdef class ProjectileComponent(MemComponent):
    pass


cdef class ProjectileSystem(StaticMemGameSystem):
    cdef dict projectile_templates
    cdef dict projectile_keys
    cdef dict collision_type_index
    #: Number of templates, used as the index of the next one.
    cdef int projectile_count
    cdef unsigned int create_projectile(self, int ammo_type, tuple position,
        float rotation, unsigned int firing_entity) except? -1

