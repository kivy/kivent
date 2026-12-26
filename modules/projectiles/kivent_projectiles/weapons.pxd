from kivent_core.systems.staticmemgamesystem cimport (StaticMemGameSystem, 
    MemComponent)
from libc.stdlib cimport rand, RAND_MAX
from kivent_projectiles.projectiles cimport ProjectileSystem
from kivent_core.managers.sound_manager cimport SoundManager
from kivent_cymunk.physics cimport PhysicsStruct
include "projectile_config.pxi"


ctypedef struct ProjectileWeapon:
    float reload_time
    int projectile_type
    int ammo_count
    int shot_count
    float spread
    int current_shot
    float shot_timer
    float time_between_shots
    float rate_of_fire
    int in_clip
    int clip_size
    float[MAX_BARRELS*2] barrel_offsets
    float projectile_width
    float projectile_height
    int barrel_count
    int ammo_type
    float accel
    int reload_begin_sound
    int reload_end_sound
    int fire_sound
    int display_name_id


cdef class Weapon:
    #: Pointer to the ProjectileWeapon struct.
    cdef ProjectileWeapon *weapon_pointer


cdef class WeaponTemplate:
    #: The struct that is copied to the component of an entity.
    cdef ProjectileWeapon weapon_data
    cdef Weapon weapon


ctypedef struct ProjectileWeaponStruct:
    unsigned int entity_id
    int current_weapon
    bint firing
    bint reloading
    float cooldown
    ProjectileWeapon[MAX_WEAPONS] weapons


cdef class ProjectileWeaponComponent(MemComponent):
    pass

cdef class ProjectileWeaponSystem(StaticMemGameSystem):
    cdef dict weapon_templates
    #: Display names of the weapons by display_name_id.
    cdef list weapon_display_names
    #: Number of templates, used as the next display_name_id.
    cdef int weapon_count
    cdef void copy_template_to_weapon(self, str template_name, 
        ProjectileWeapon *weapon) except *
    cdef void fire_projectile(self, unsigned int entity_id, float accel) except *
    cdef void handle_multi_shot(self, ProjectileWeaponStruct* system_comp,
        ProjectileWeapon* weapon, PhysicsStruct* physics_comp, 
        SoundManager sound_manager, ProjectileSystem projectile_system,
        float dt) except *
    cdef void handle_single_shot(self, ProjectileWeaponStruct* system_comp,
        ProjectileWeapon* weapon, PhysicsStruct* physics_comp, 
        SoundManager sound_manager, ProjectileSystem projectile_system,
        float dt) except *
    cdef void handle_missle(self, ProjectileWeaponStruct* system_comp,
        ProjectileWeapon* weapon, PhysicsStruct* physics_comp, 
        SoundManager sound_manager, ProjectileSystem projectile_system,
        float dt) except *
    cdef void fire_missle(self, unsigned int entity_id, float accel) except *


cdef inline float cy_random() noexcept:
    return <float>rand()/<float>RAND_MAX

cdef inline float random_variance(float base, float variance) noexcept:
    return base + variance * (cy_random() * 2.0 - 1.0)