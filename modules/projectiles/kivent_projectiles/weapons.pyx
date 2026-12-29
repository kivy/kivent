'''
Weapons that shoot projectiles.

A WeaponTemplate describes one kind of weapon. The component of an entity holds
copies of templates as Weapon objects, and ProjectileWeaponSystem takes care of
shooting, waiting and reloading.

What is inside:

- **WeaponTemplate**: Settings of one kind of weapon.
- **Weapon**: Gives access to one weapon of a ProjectileWeaponComponent, or to
  that of a WeaponTemplate.
- **ProjectileWeaponComponent**: The component associated with
  ProjectileWeaponSystem.
- **ProjectileWeaponSystem**: Fires the weapons of entities.
- Exceptions: TooManyWeapons.
'''

from kivent_core.systems.staticmemgamesystem cimport (
    StaticMemGameSystem, MemComponent
    )
from kivent_core.memory_handlers.zone cimport MemoryZone
from kivy.factory import Factory
from kivy.properties import (
    StringProperty, BooleanProperty, NumericProperty, ObjectProperty,
    ListProperty
    )
from kivent_cymunk.physics cimport (
    PhysicsStruct
    )
from kivy.factory import Factory
cdef extern from "string.h":
    void *memcpy(void *dest, void *src, size_t n)
from cymunk.cymunk cimport (
    GearJoint, PivotJoint, Vec2d, cpVect, cpv,
    cpFloat, cpBool, cpvunrotate, cpvrotate, cpvdot, cpvsub, cpvnear,
    cpBody, cpvmult, cpvlerp, Space, cpvadd
    )
from kivent_projectiles.projectiles cimport ProjectileSystem
from libc.math cimport cos, sin
from kivent_core.managers.sound_manager cimport SoundManager


cdef class WeaponTemplate:
    '''
    Settings of one kind of weapon. Created by
    ProjectileWeaponSystem.register_weapon_template.
    '''
    
    def __init__(self, float reload_time, int projectile_type, int ammo_count,
        float rate_of_fire, int clip_size, list barrel_offsets, 
        int barrel_count, int ammo_type, float projectile_width,
        float projectile_height, float accel, int reload_begin_sound,
        int reload_end_sound, int fire_sound, int shot_count,
        float time_between_shots, float spread, int display_name_id,
        ):
        self.weapon_data.reload_time = reload_time
        self.weapon_data.projectile_type = projectile_type
        self.weapon_data.ammo_count = ammo_count
        self.weapon_data.rate_of_fire = rate_of_fire
        self.weapon_data.clip_size = clip_size
        self.weapon_data.barrel_count = barrel_count
        self.weapon_data.ammo_type = ammo_type
        self.weapon_data.projectile_width = projectile_width
        self.weapon_data.projectile_height = projectile_height
        self.weapon_data.accel = accel
        self.weapon_data.in_clip = clip_size
        self.weapon_data.shot_count = shot_count
        self.weapon_data.spread = spread
        self.weapon_data.time_between_shots = time_between_shots
        self.weapon_data.current_shot = 0
        self.weapon_data.display_name_id = display_name_id
        for i in range(barrel_count):
            self.weapon_data.barrel_offsets[2*i] = barrel_offsets[i][0]
            self.weapon_data.barrel_offsets[2*i+1] = barrel_offsets[i][1]
        self.weapon = Weapon()
        self.weapon.weapon_pointer = &self.weapon_data
        self.weapon_data.fire_sound = fire_sound
        self.weapon_data.reload_begin_sound = reload_begin_sound
        self.weapon_data.reload_end_sound = reload_end_sound

    @property
    def weapon(self):
        '''Weapon: Access to the settings from Python.'''
        return self.weapon


cdef class Weapon:
    '''
    Gives access to one weapon of a ProjectileWeaponComponent, or to that of a
    WeaponTemplate.
    '''

    def __cinit__(self):
        self.weapon_pointer = NULL

    @property
    def display_name_id(self):
        '''int: Index of the display name in the ProjectileWeaponSystem.'''
        return self.weapon_pointer.display_name_id

    @property
    def reload_time(self):
        '''float: Time in seconds that reloading takes.'''
        return self.weapon_pointer.reload_time

    @reload_time.setter
    def reload_time(self, float value):
        self.weapon_pointer.reload_time = value

    @property
    def projectile_width(self):
        '''float: Width of a projectile, used to calculate where it starts.'''
        return self.weapon_pointer.projectile_width

    @projectile_width.setter
    def projectile_width(self, float value):
        self.weapon_pointer.projectile_width = value

    @property
    def projectile_height(self):
        '''float: Height of a projectile.'''
        return self.weapon_pointer.projectile_height

    @projectile_height.setter
    def projectile_height(self, float value):
        self.weapon_pointer.projectile_height = value

    @property
    def accel(self):
        '''
        float: Strength of the impulse, or of the force for missiles, that is
        applied to a projectile.
        '''
        return self.weapon_pointer.accel

    @accel.setter
    def accel(self, float value):
        self.weapon_pointer.accel = value

    @property
    def projectile_type(self):
        '''int: Kind of projectile, see projectile_config.pxi.'''
        return self.weapon_pointer.projectile_type

    @projectile_type.setter
    def projectile_type(self, int value):
        self.weapon_pointer.projectile_type = value

    @property
    def in_clip(self):
        '''
        int: Number of projectiles that are left before the weapon has to be
        reloaded.
        '''
        return self.weapon_pointer.in_clip

    @in_clip.setter
    def in_clip(self, int value):
        self.weapon_pointer.in_clip = value

    @property
    def ammo_count(self):
        '''int: Number of projectiles that are left for reloading.'''
        return self.weapon_pointer.ammo_count

    @ammo_count.setter
    def ammo_count(self, int value):
        self.weapon_pointer.ammo_count = value

    @property
    def clip_size(self):
        '''int: Number of projectiles that are loaded at once.'''
        return self.weapon_pointer.clip_size

    @clip_size.setter
    def clip_size(self, int value):
        self.weapon_pointer.clip_size = value

    @property
    def rate_of_fire(self):
        '''float: Time in seconds between two shots.'''
        return self.weapon_pointer.rate_of_fire

    @rate_of_fire.setter
    def rate_of_fire(self, float value):
        self.weapon_pointer.rate_of_fire = value

    @property
    def ammo_type(self):
        '''int: Index of the ProjectileTemplate.'''
        return self.weapon_pointer.ammo_type

    @ammo_type.setter
    def ammo_type(self, int value):
        self.weapon_pointer.ammo_type = value

    @property
    def barrel_count(self):
        '''
        int: Number of barrels, which all fire at once. The limit is
        MAX_BARRELS in projectile_config.pxi.
        '''
        return self.weapon_pointer.barrel_count

    @barrel_count.setter
    def barrel_count(self, int value):
        self.weapon_pointer.barrel_count = value

    @property
    def barrel_offsets(self):
        '''list: Position (x, y) of every barrel relative to the entity.'''
        cdef float* barrel_offsets = self.weapon_pointer.barrel_offsets
        return [
            (barrel_offsets[2*x], barrel_offsets[2*x+1]) for x in range(
                self.weapon_pointer.barrel_count)
            ]

    @barrel_offsets.setter
    def barrel_offsets(self, list new_offsets):
        cdef tuple offsets
        cdef float* barrel_offsets = self.weapon_pointer.barrel_offsets
        for x in range(self.weapon_pointer.barrel_count):
            offsets = new_offsets[x]
            barrel_offsets[2*x] = offsets[0]
            barrel_offsets[2*x+1] = offsets[1]


cdef class ProjectileWeaponComponent(MemComponent):
    '''
    The component associated with ProjectileWeaponSystem. Holds the weapons of
    an entity and what it is doing with them.
    '''

    @property
    def entity_id(self):
        '''
        unsigned int: The entity this component belongs to, or <unsigned int>-1
        if it is not in use.
        '''
        cdef ProjectileWeaponStruct* data = <ProjectileWeaponStruct*>(
            self.pointer
            )
        return data.entity_id

    @property
    def current_weapon(self):
        '''int: Index of the weapon that is in use.'''
        cdef ProjectileWeaponStruct* data = <ProjectileWeaponStruct*>(
            self.pointer
            )
        return data.current_weapon

    @current_weapon.setter
    def current_weapon(self, int value):
        cdef ProjectileWeaponStruct* data = <ProjectileWeaponStruct*>(
            self.pointer
            )
        data.current_weapon = value

    @property
    def equipped_weapon(self):
        '''Weapon: The weapon that is in use.'''
        cdef ProjectileWeaponStruct* data = <ProjectileWeaponStruct*>(
            self.pointer
            )
        cdef ProjectileWeapon* weapon_pointer = &data.weapons[
            data.current_weapon]
        cdef Weapon weapon = Weapon()
        weapon.weapon_pointer = weapon_pointer
        return weapon

    @property
    def weapons(self):
        '''
        list: All weapons, including empty places, which have the
        projectile_type 0.
        '''
        cdef ProjectileWeaponStruct* data = <ProjectileWeaponStruct*>(
            self.pointer
            )
        cdef list return_list = []
        cdef ProjectileWeapon* weapon_pointer
        cdef Weapon weapon
        for x in range(MAX_WEAPONS):
            weapon_pointer = &data.weapons[x]
            weapon = Weapon()
            weapon.weapon_pointer = weapon_pointer
            return_list.append(weapon)
        return return_list

    @property
    def firing(self):
        '''bool: Set it to True to fire the weapon.'''
        cdef ProjectileWeaponStruct* data = <ProjectileWeaponStruct*>(
            self.pointer
            )
        return data.firing

    @firing.setter
    def firing(self, bint value):
        cdef ProjectileWeaponStruct* data = <ProjectileWeaponStruct*>(
            self.pointer
            )
        data.firing = value

    @property
    def reloading(self):
        '''bool: True while the weapon is reloaded.'''
        cdef ProjectileWeaponStruct* data = <ProjectileWeaponStruct*>(
            self.pointer
            )
        return data.reloading

    @reloading.setter
    def reloading(self, bint value):
        cdef ProjectileWeaponStruct* data = <ProjectileWeaponStruct*>(
            self.pointer
            )
        data.reloading = value

    @property
    def cooldown(self):
        '''float: Time in seconds until the weapon can be used again.'''
        cdef ProjectileWeaponStruct* data = <ProjectileWeaponStruct*>(
            self.pointer
            )
        return data.cooldown

    @cooldown.setter
    def cooldown(self, float value):
        cdef ProjectileWeaponStruct* data = <ProjectileWeaponStruct*>(
            self.pointer
            )
        data.cooldown = value


class TooManyWeapons(Exception):
    '''
    Raised when an entity gets more weapons than MAX_WEAPONS in
    projectile_config.pxi allows.
    '''


cdef cpVect get_rotated_vector(float angle, float x, float y) noexcept:
        '''
        Returns the position of a barrel relative to the entity.

        Args:
            angle (float): Angle of the entity in radians.

            x (float): Offset to the side.

            y (float): Offset to the front.
        '''
        return cpv((y * cos(angle)) - (x * sin(angle)), 
            (x * cos(angle)) + (y * sin(angle)))


cdef class ProjectileWeaponSystem(StaticMemGameSystem):
    '''
    Processing Depends On: ProjectileWeaponSystem, CymunkPhysics

    Fires the weapons of entities. It looks after the time between shots, the
    ammunition, reloading and the sounds, and creates the projectiles with the
    **projectile_system**.
    '''

    system_id = StringProperty('projectile_weapons')
    '''
    Name of this system. It is used in GameWorld.init_gameworld, as the key in
    GameWorld.init_entity, and as the attribute of the entity that returns the
    component.
    '''

    updateable = BooleanProperty(True)
    '''If True, the GameWorld calls update for this system.'''

    processor = BooleanProperty(True)
    '''
    If True, this system processes components of several systems together,
    which are listed in system_names.
    '''

    type_size = NumericProperty(sizeof(ProjectileWeaponStruct))
    '''Size in bytes of the C struct that holds the data of one component.'''

    component_type = ObjectProperty(ProjectileWeaponComponent)
    '''Class of the Python objects that wrap the components.'''

    system_names = ListProperty(['projectile_weapons','cymunk_physics'])
    '''
    List of the system_id of every system whose components are used in update.
    The order has to be kept: the first is this system itself.
    '''

    projectile_system = ObjectProperty(None)
    '''The ProjectileSystem that creates the projectiles.'''

    player_entity = NumericProperty(None, allownone=True)
    '''The entity_id of the player.'''

    player_system = ObjectProperty(None)
    '''
    An object with a method get_distance_from_player_scalar(position,
    max_distance=...) that returns the volume for a sound at this position.
    KivEnt has no such class, the game has to provide it.
    '''

    sound_distance = NumericProperty(1250.)
    '''Distance from which a shot can still be heard.'''

    def __init__(self, **kwargs):
        super().__init__(**kwargs)
        self.weapon_templates = {}
        self.weapon_count = 0
        self.weapon_display_names = []


    cdef void copy_template_to_weapon(self, str template_name, 
        ProjectileWeapon *weapon) except *:
        '''
        Copies the settings of a template.

        Args:
            template_name (str): Name of the template.

            weapon (ProjectileWeapon*): Where they are copied to.
        '''
        cdef WeaponTemplate template = self.weapon_templates[template_name]
        memcpy(<char *>weapon, &template.weapon_data, sizeof(ProjectileWeapon))


    def register_weapon_template(
        self, str template_name,
        str display_name,
        float reload_time=1.0, 
        int projectile_type=0,
        int ammo_count=100,
        float rate_of_fire=.25,
        int clip_size=10,
        list barrel_offsets=[], 
        int barrel_count=2,
        int ammo_type=0,
        float projectile_width=10.,
        float projectile_height=10.,
        float accel=500,
        int reload_begin_sound=-1,
        int reload_end_sound=-1,
        int fire_sound=-1,
        int shot_count=1,
        float time_between_shots=0.,
        float spread=0.):
        '''
        Adds a kind of weapon.

        Args:
            template_name (str): Name of the template.

            display_name (str): Name to show to the player.

        Kwargs:
            reload_time (float): Time in seconds that reloading takes.

            projectile_type (int): Kind of projectile, see
            projectile_config.pxi. With the default of 0 the weapon doesn't
            fire.

            ammo_count (int): Number of projectiles for reloading.

            rate_of_fire (float): Time in seconds between two shots.

            clip_size (int): Number of projectiles that are loaded at once.

            barrel_offsets (list): Position (x, y) of every barrel relative
            to the entity.

            barrel_count (int): Number of barrels. Has to match
            barrel_offsets.

            ammo_type (int): Index of the ProjectileTemplate.

            projectile_width (float): Width of a projectile.

            projectile_height (float): Height of a projectile.

            accel (float): Strength of the impulse or force.

            reload_begin_sound (int): Index of a sound, or -1 for none.

            reload_end_sound (int): Index of a sound, or -1 for none.

            fire_sound (int): Index of a sound, or -1 for none.

            shot_count (int): Number of shots each time the weapon is
            fired.

            time_between_shots (float): Time in seconds between these
            shots. Only used for MULTISHOT.

            spread (float): How far the start of a projectile can differ
            from the angle of the entity, in radians.
        '''
        display_name_id = self.weapon_count
        self.weapon_display_names.append(display_name)
        self.weapon_count += 1
        self.weapon_templates[template_name] = WeaponTemplate(
            reload_time, projectile_type, ammo_count, rate_of_fire, clip_size,
            barrel_offsets, barrel_count, ammo_type, projectile_width,
            projectile_height, accel, reload_begin_sound, reload_end_sound,
            fire_sound, shot_count, time_between_shots, spread,
            display_name_id,
            )


    def set_weapon_at_position(self, unsigned int entity_id, str weapon_name,
        int index):
        '''
        Replaces a weapon of an entity.

        Args:
            entity_id (unsigned int): The entity.

            weapon_name (str): Name of the template.

            index (int): Place of the weapon, less than MAX_WEAPONS.
        '''
        entity = self.gameworld.entities[entity_id]
        cdef ProjectileWeaponComponent weapon_comp = entity.projectile_weapons
        cdef ProjectileWeaponStruct* data = <ProjectileWeaponStruct*>(
            weapon_comp.pointer
            )
        self.copy_template_to_weapon(weapon_name, &data.weapons[index])

    def get_current_weapon_name(self, unsigned int entity_id):
        '''
        Returns the display name (str) of the weapon that the entity uses.
        '''
        entity = self.gameworld.entities[entity_id]
        weapon_comp = entity.projectile_weapons
        weapon = weapon_comp.equipped_weapon
        return self.weapon_display_names[weapon.display_name_id]


    def init_component(self, unsigned int component_index, 
        unsigned int entity_id, str zone_name, dict args):
        '''
        Args:
            args (dict): Can have the key 'weapons' (list), the names of
            the templates for the weapons of this entity.
        '''
        cdef MemoryZone memory_zone = self.imz_components.memory_zone
        cdef ProjectileWeaponStruct* component = <ProjectileWeaponStruct*>(
            memory_zone.get_pointer(component_index)
            )
        component.entity_id = entity_id
        component.current_weapon = 0
        component.cooldown = 0.0
        component.firing = 0
        component.reloading = 0
        cdef ProjectileWeapon *weapon
        for x in range(MAX_WEAPONS):
            weapon = &component.weapons[x]
            weapon.projectile_type = NO_WEAPON
        weapons_to_initialize = args.get('weapons', [])
        if len(weapons_to_initialize) > MAX_WEAPONS:
            raise TooManyWeapons(
                '''Tried to add too many weapons, MAX_WEAPONS is {max}, you 
                can raise this value by setting MAX_WEAPONS in 
                projectile_config.pxi and recompiling the projectiles module.
                '''.format(max=MAX_WEAPONS)
                )
        for index, each in enumerate(weapons_to_initialize):
            self.copy_template_to_weapon(each, &component.weapons[index])
        return self.entity_components.add_entity(entity_id, zone_name)


    def clear_component(self, unsigned int component_index):
        '''
        Resets the component at **component_index** to its default values, so
        that it can be used by the next entity.

        Args:
            component_index (unsigned int): Index of the component to be
            cleared.
        '''
        cdef MemoryZone memory_zone = self.imz_components.memory_zone
        cdef ProjectileWeaponStruct* component = <ProjectileWeaponStruct*>(
            memory_zone.get_pointer(component_index))
        component.entity_id = -1
        component.current_weapon = 0
        for x in range(MAX_WEAPONS):
            weapon = &component.weapons[x]
            weapon.projectile_type = NO_WEAPON


    def remove_component(self, unsigned int component_index):
        '''
        Removes the component from the aggregator of this system before it is
        cleared and its slot is made available again.

        Args:
            component_index (unsigned int): Index of the component to be
            removed.
        '''
        cdef ProjectileWeaponComponent component = (
            self.components[component_index])
        self.entity_components.remove_entity(component.entity_id)
        super().remove_component(component_index)

    cdef void fire_projectile(self, unsigned int entity_id, float accel) except *:
        '''
        Applies an impulse to a projectile, in the direction it points to.

        Args:
            entity_id (unsigned int): The projectile.

            accel (float): Strength of the impulse.
        '''
        entities = self.gameworld.entities
        bullet = entities[entity_id]
        physics_data = bullet.cymunk_physics
        unit_vector = physics_data.unit_vector
        force = accel*unit_vector[0], accel*unit_vector[1]
        force_offset = -unit_vector[0], -unit_vector[1]
        bullet_body = physics_data.body
        bullet_body.apply_impulse(force, force_offset)

    cdef void fire_missle(self, unsigned int entity_id, float accel) except *:
        '''
        Applies a constant force to a projectile, so that it gets faster over
        time.

        Args:
            entity_id (unsigned int): The projectile.

            accel (float): Strength of the force.
        '''
        entities = self.gameworld.entities
        bullet = entities[entity_id]
        physics_data = bullet.cymunk_physics
        unit_vector = physics_data.unit_vector
        force = accel*unit_vector[0], accel*unit_vector[1]
        force_offset = -unit_vector[0], -unit_vector[1]
        bullet_body = physics_data.body
        bullet_body.apply_force(force, force_offset)

    cdef void handle_missle(self, ProjectileWeaponStruct* system_comp,
        ProjectileWeapon* weapon, PhysicsStruct* physics_comp, 
        SoundManager sound_manager, ProjectileSystem projectile_system,
        float dt) except *:
        '''Fires a weapon of the type MISSLE.'''

        cdef cpBody* body
        cdef float x_offset, y_offset
        cdef cpVect rotated_vec, bullet_position
        cdef int c, x
        cdef float threshold = .00001


        system_comp.cooldown += weapon.rate_of_fire
        weapon.in_clip = max(0, weapon.in_clip - weapon.barrel_count)
        system_comp.firing = 0
        body = physics_comp.body
        for c in range(weapon.shot_count):
            for x in range(weapon.barrel_count):
                x_offset = weapon.barrel_offsets[2*x] + (
                    weapon.projectile_width*.5)
                y_offset = weapon.barrel_offsets[2*x+1]
                
                rotated_vec = get_rotated_vector(
                    random_variance(body.a, weapon.spread),
                    x_offset, y_offset
                    )
                bullet_position = cpvadd(rotated_vec, body.p)
                bullet_ent = projectile_system.create_projectile(
                    weapon.ammo_type, 
                    (bullet_position.x, bullet_position.y),
                    body.a, system_comp.entity_id
                    )
                self.fire_missle(bullet_ent, weapon.accel)
        if weapon.fire_sound != -1:
            volume = self.player_system.get_distance_from_player_scalar(
                    (body.p.x, body.p.y), max_distance=self.sound_distance)
            sound_manager.play_direct(weapon.fire_sound, volume)

    cdef void handle_single_shot(self, ProjectileWeaponStruct* system_comp,
        ProjectileWeapon* weapon, PhysicsStruct* physics_comp, 
        SoundManager sound_manager, ProjectileSystem projectile_system,
        float dt) except *:
        '''Fires a weapon of the type SINGLESHOT.'''

        cdef cpBody* body
        cdef float x_offset, y_offset
        cdef cpVect rotated_vec, bullet_position
        cdef int c, x
        cdef float threshold = .00001


        system_comp.cooldown += weapon.rate_of_fire
        weapon.in_clip = max(0, weapon.in_clip - weapon.barrel_count)
        system_comp.firing = 0
        body = physics_comp.body
        for c in range(weapon.shot_count):
            for x in range(weapon.barrel_count):
                x_offset = weapon.barrel_offsets[2*x] + (
                    weapon.projectile_width*.5)
                y_offset = weapon.barrel_offsets[2*x+1]
                
                rotated_vec = get_rotated_vector(
                    random_variance(body.a, weapon.spread),
                    x_offset, y_offset
                    )
                bullet_position = cpvadd(rotated_vec, body.p)
                bullet_ent = projectile_system.create_projectile(
                    weapon.ammo_type, 
                    (bullet_position.x, bullet_position.y),
                    body.a, system_comp.entity_id
                    )
                self.fire_projectile(bullet_ent, weapon.accel)
        if weapon.fire_sound != -1:
            volume = self.player_system.get_distance_from_player_scalar(
                    (body.p.x, body.p.y), max_distance=self.sound_distance)
            sound_manager.play_direct(weapon.fire_sound, volume)


    cdef void handle_multi_shot(self, ProjectileWeaponStruct* system_comp,
        ProjectileWeapon* weapon, PhysicsStruct* physics_comp, 
        SoundManager sound_manager, ProjectileSystem projectile_system,
        float dt) except *:
        '''
        Fires a weapon of the type MULTISHOT. It is called in every update
        until all shots have been fired.
        '''

        cdef cpBody* body
        cdef float x_offset, y_offset
        cdef cpVect rotated_vec, bullet_position
        cdef int c, x
        cdef float threshold = .00001
        weapon.shot_timer -= dt
        if weapon.current_shot == 0:
            weapon.shot_timer = 0.0
        if weapon.shot_timer <= threshold:
            weapon.shot_timer += weapon.time_between_shots
            for x in range(weapon.barrel_count):
                x_offset = weapon.barrel_offsets[2*x] + (
                    weapon.projectile_width*.5)
                y_offset = weapon.barrel_offsets[2*x+1]
                body = physics_comp.body
                rotated_vec = get_rotated_vector(
                    random_variance(body.a, weapon.spread),
                    x_offset, y_offset
                    )
                bullet_position = cpvadd(rotated_vec, body.p)
                bullet_ent = projectile_system.create_projectile(
                    weapon.ammo_type, 
                    (bullet_position.x, bullet_position.y),
                    body.a, system_comp.entity_id
                    )
                self.fire_projectile(bullet_ent, weapon.accel)
            if weapon.fire_sound != -1:
                volume = self.player_system.get_distance_from_player_scalar(
                    (body.p.x, body.p.y), max_distance=self.sound_distance)
                sound_manager.play_direct(weapon.fire_sound, volume)
            weapon.current_shot += 1
            if weapon.current_shot == weapon.shot_count:
                system_comp.firing = 0
                weapon.current_shot = 0
                system_comp.cooldown += weapon.rate_of_fire
                weapon.in_clip = max(0, weapon.in_clip - weapon.barrel_count)

    def update(self, float dt):
        '''
        Reloads and fires the weapons that are due.

        Args:
            dt (float): Time since the last update in seconds.
        '''
        cdef ProjectileWeaponStruct* system_comp
        cdef PhysicsStruct* physics_comp
        cdef ProjectileWeapon* weapon
        cdef ProjectileSystem projectile_system = self.projectile_system
        cdef void** component_data = <void**>(
            self.entity_components.memory_block.data)
        cdef unsigned int component_count = self.entity_components.count
        cdef unsigned int count = self.entity_components.memory_block.count
        cdef unsigned int i, real_index, x, bullet_ent, entity_id, bullet_count
        cdef float threshold = .00001
        cdef float volume
        cdef cpBody* body
        cdef cpVect rotated_vec, bullet_position
        cdef SoundManager sound_manager = self.gameworld.sound_manager
        player_entity = self.player_entity
        player_system = self.player_system

        for i in range(count):
            real_index = i*component_count
            if component_data[real_index] == NULL:
                continue

            system_comp = <ProjectileWeaponStruct*>component_data[real_index]
            physics_comp = <PhysicsStruct*>component_data[real_index+1]
            weapon = &system_comp.weapons[system_comp.current_weapon]
            system_comp.cooldown = max(0.0, system_comp.cooldown - dt)
            entity_id = system_comp.entity_id
            if system_comp.reloading and system_comp.cooldown <= threshold \
                and not weapon.projectile_type == NO_WEAPON:
                system_comp.reloading = 0
                bullet_count = min(weapon.clip_size, weapon.ammo_count)
                weapon.ammo_count -= bullet_count
                weapon.in_clip = bullet_count
                if weapon.reload_end_sound != -1:
                    volume = player_system.get_distance_from_player_scalar(
                        (physics_comp.body.p.x, physics_comp.body.p.y),
                        max_distance=self.sound_distance)
                    sound_manager.play_direct(weapon.reload_end_sound, volume)
                system_comp.cooldown += .5 + weapon.rate_of_fire
                system_comp.firing = 0
            if system_comp.firing and system_comp.cooldown <= threshold:
                if weapon.in_clip <= 0 and not system_comp.reloading:
                    system_comp.cooldown += weapon.reload_time
                    system_comp.reloading = 1
                    system_comp.firing = 0
                    if weapon.reload_begin_sound != -1:
                        volume = player_system.get_distance_from_player_scalar(
                            (physics_comp.body.p.x, physics_comp.body.p.y),
                            max_distance=self.sound_distance)
                        sound_manager.play_direct(weapon.reload_begin_sound,
                                                  volume)
                elif weapon.projectile_type == SINGLESHOT:
                    self.handle_single_shot(system_comp, weapon, physics_comp,
                        sound_manager, projectile_system, dt)
                elif weapon.projectile_type == MISSLE:
                    self.handle_missle(system_comp, weapon, physics_comp,
                        sound_manager, projectile_system, dt)
                elif weapon.projectile_type == MULTISHOT:
                    self.handle_multi_shot(system_comp, weapon, physics_comp,
                        sound_manager, projectile_system, dt)





    @property
    def weapon_templates(self):
        '''dict: The WeaponTemplate objects by name.'''
        return self.weapon_templates
        
Factory.register('ProjectileWeaponSystem', cls=ProjectileWeaponSystem)