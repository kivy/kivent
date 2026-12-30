'''
Projectiles and what happens when they hit something.

A ProjectileTemplate describes one kind of projectile. ProjectileSystem creates
entities from the templates, registers the collision handlers, and deals the
damage.

What is inside:

- **ProjectileTemplate**: Settings of one kind of projectile.
- **ProjectileComponent**: The component associated with ProjectileSystem.
- **ProjectileSystem**: Creates projectiles from templates, and damages what
  they hit.
'''

from kivent_core.systems.staticmemgamesystem cimport (
    StaticMemGameSystem, MemComponent
    )
from kivent_core.memory_handlers.zone cimport MemoryZone
from kivy.factory import Factory
from kivent_core.entity cimport Entity
from kivy.properties import StringProperty, ObjectProperty, NumericProperty
import math
from kivent_core.memory_handlers.membuffer cimport Buffer
from kivent_core.managers.sound_manager cimport SoundManager
include "projectile_config.pxi"

cdef class ProjectileTemplate:
    '''
    Settings of one kind of projectile. Created by
    ProjectileSystem.register_projectile_template.
    '''

    def __init__(self, float damage, float armor_pierce, int projectile_type,
                 str texture, str model, float width, float height, float mass,
                 int collision_type, float speed, float rot_speed,
                 str main_effect, str tail_effect, float lifespan,
                 int hit_sound, object destruction_callback):
        self.damage = damage
        self.armor_pierce = armor_pierce
        self.projectile_type = projectile_type
        self.texture = texture
        self.model = model
        self.width = width
        self.height = height
        self.mass = mass
        self.collision_type = collision_type
        self.speed = speed
        self.main_effect = main_effect
        self.tail_effect = tail_effect
        self.rot_speed = rot_speed
        self.lifespan = lifespan
        self.hit_sound = hit_sound
        self.destruction_callback = destruction_callback

cdef class ProjectileComponent(MemComponent):
    '''The component associated with ProjectileSystem.'''

    @property
    def entity_id(self):
        '''
        unsigned int: The entity_id this component is currently associated
        with. Will be <unsigned int>-1 if the component is unattached.
        '''
        cdef ProjectileStruct* data = <ProjectileStruct*>self.pointer
        return data.entity_id

    @property
    def damage(self):
        '''float: The amount of damage this projectile will do.'''
        cdef ProjectileStruct* data = <ProjectileStruct*>self.pointer
        return data.damage

    @damage.setter
    def damage(self, float value):
        cdef ProjectileStruct* data = <ProjectileStruct*>self.pointer
        data.damage = value

    @property
    def armor_pierce(self):
        '''float: The amount of armor this projectile will pierce.'''
        cdef ProjectileStruct* data = <ProjectileStruct*>self.pointer
        return data.armor_pierce

    @armor_pierce.setter
    def armor_pierce(self, float value):
        cdef ProjectileStruct* data = <ProjectileStruct*>self.pointer
        data.armor_pierce = value

    @property
    def projectile_type(self):
        '''int: The type of the projectile. See projectile_config.pxi.'''
        cdef ProjectileStruct* data = <ProjectileStruct*>self.pointer
        return data.projectile_type

    @projectile_type.setter
    def projectile_type(self, int value):
        cdef ProjectileStruct* data = <ProjectileStruct*>self.pointer
        data.projectile_type = value

    @property
    def origin_entity(self):
        '''unsigned int: The entity that fired this projectile.'''
        cdef ProjectileStruct* data = <ProjectileStruct*>self.pointer
        return data.origin_entity

    @origin_entity.setter
    def origin_entity(self, value):
        cdef ProjectileStruct* data = <ProjectileStruct*>self.pointer
        # None and -1 both mean that there is no owner
        if value is None or value == -1:
            data.origin_entity = <unsigned int>-1
        else:
            data.origin_entity = value

    @property
    def hit_sound(self):
        '''int: Index of the sound for a hit, or -1 for none.'''
        cdef ProjectileStruct* data = <ProjectileStruct*>self.pointer
        return data.hit_sound

    @hit_sound.setter
    def hit_sound(self, int value):
        cdef ProjectileStruct* data = <ProjectileStruct*>self.pointer
        data.hit_sound = value


cdef class ProjectileSystem(StaticMemGameSystem):
    '''
    Creates projectiles from templates, and damages what they hit.

    The entity of a projectile has components in the systems position, rotate,
    cymunk_physics, rotate_renderer, emitters, projectiles, combat_stats and
    lifespan, so all of these have to be part of the GameWorld.
    '''

    system_id = StringProperty('projectiles')
    '''
    Name of this system. It is used in GameWorld.init_gameworld, as the key in
    GameWorld.init_entity, and as the attribute of the entity that returns the
    component.
    '''

    projectile_types =  {'NO_WEAPON': 0, 'SINGLESHOT': 1, 'MISSLE': 2,
        'MULTISHOT': 3}
    '''
    The kinds of projectile by name. The numbers are the same as in
    projectile_config.pxi.
    '''

    projectile_zone = StringProperty('projectiles')
    '''Zone the entities of projectiles are created in.'''

    type_size = NumericProperty(sizeof(ProjectileStruct))
    '''Size in bytes of the C struct that holds the data of one component.'''

    component_type = ObjectProperty(ProjectileComponent)
    '''Class of the Python objects that wrap the components.'''

    emitter_system = ObjectProperty(None)
    '''The EmitterSystem for the effects of projectiles.'''

    physics_system = ObjectProperty(None)
    '''The CymunkPhysics system the collision handlers are added to.'''

    combat_stats_system = ObjectProperty(None)
    '''The CombatStatsSystem that is told about damage.'''

    player_system = ObjectProperty(None)
    '''
    An object with a method get_distance_from_player_scalar(position,
    max_distance=...) that returns the volume for a sound at this position.
    KivEnt has no such class, the game has to provide it.
    '''

    def __init__(self, **kwargs):
        super().__init__(**kwargs)
        self.projectile_templates = {}
        self.projectile_keys = {}
        self.projectile_count = 0
        self.collision_type_index = {}

    def allocate(self, Buffer master_buffer, dict reserve_spec):
        '''
        Overrides StaticMemGameSystem's allocate to set up the collisions as
        well.

        Args:
            master_buffer (Buffer): The buffer the memory is taken from.

            reserve_spec (dict): Number of components for each zone.
        '''
        super().allocate(master_buffer, reserve_spec)
        self.register_collision_types()
        self.setup_interprojectile_collisions()

    def register_collision_types(self):
        '''
        Reserves a collision_type for every entry in **projectile_types**.
        '''
        cdef dict projectile_types = self.projectile_types
        cdef dict collision_type_index = self.collision_type_index
        register_collision_type = self.physics_system.register_collision_type
        cdef int type_int
        cdef str type_key
        for type_key in projectile_types:
            type_int = projectile_types[type_key]
            collision_type_index[type_int] = register_collision_type(type_key)


    @property
    def projectile_templates(self):
        '''dict: The ProjectileTemplate objects by index.'''
        return self.projectile_templates

    @property
    def projectile_keys(self):
        '''dict: The index of the templates by name.'''
        return self.projectile_keys

    @property
    def collision_type_index(self):
        '''dict: The collision_type for every projectile_type.'''
        return self.collision_type_index

    def register_projectile_template(self, str name, float damage,
        float armor_pierce, int projectile_type, str texture_key,
        str model_key, float width, float height, float mass,
        float speed, float rot_speed, str main_effect=None,
        str tail_effect=None, float lifespan=5.0, int hit_sound=-1,
        object destruction_callback=None):
        '''
        Adds a kind of projectile.

        Args:
            name (str): Name of the template.

            damage (float): Amount of damage. Also the health of the
            projectile itself.

            armor_pierce (float): Amount of armor that is ignored.

            projectile_type (int): A value of **projectile_types**.

            texture_key (str): Name of the texture.

            model_key (str): Name of the model.

            width (float): Width of the physics box.

            height (float): Height of the physics box.

            mass (float): Mass of the physics body.

            speed (float): Highest speed.

            rot_speed (float): Highest speed of rotation in degrees per
            second.

        Kwargs:
            main_effect (str): Name of a particle effect.

            tail_effect (str): Name of a second particle effect.

            lifespan (float): Time in seconds until the projectile
            disappears. Defaults to 5.

            hit_sound (int): Index of the sound for a hit. Defaults to -1,
            no sound.

            destruction_callback (function): Called with the entity_id when
            the projectile is removed.

        Return:
            int: Index of the template, which is the ammo_type of a weapon.
        '''
        count = self.projectile_count
        self.projectile_keys[name] = count
        self.projectile_templates[count] = ProjectileTemplate(
            damage, armor_pierce, projectile_type, texture_key, model_key,
            width, height, mass, self.collision_type_index[projectile_type],
            speed, rot_speed, main_effect, tail_effect, lifespan, hit_sound,
            destruction_callback
            )
        self.projectile_count += 1
        return count

    def setup_interprojectile_collisions(self):
        '''Adds the collision handlers for projectiles that hit each other.'''
        type_index = self.collision_type_index
        singleshot_type = type_index[1]
        missle_type = type_index[2]
        multishot_type = type_index[3]
        physics_system = self.physics_system
        physics_system.add_collision_handler(singleshot_type, singleshot_type,
            begin_func=self.on_collision_begin_projectiles)
        physics_system.add_collision_handler(singleshot_type, missle_type,
            begin_func=self.on_collision_begin_projectiles)
        physics_system.add_collision_handler(singleshot_type, multishot_type,
            begin_func=self.on_collision_begin_projectiles)
        physics_system.add_collision_handler(missle_type, missle_type,
            begin_func=self.on_collision_begin_projectiles)
        physics_system.add_collision_handler(missle_type, multishot_type,
            begin_func=self.on_collision_begin_projectiles)
        physics_system.add_collision_handler(multishot_type, multishot_type,
            begin_func=self.on_collision_begin_projectiles)

    def add_custom_collision_type(self, int type_to_register, object callback):
        '''
        Adds a collision handler of your own for all kinds of projectile.

        Args:
            type_to_register (int): The collision_type that can be hit.

            callback (function): Called with space and arbiter when the
            collision begins. The projectile is the first shape.
        '''
        type_index = self.collision_type_index
        singleshot_type = type_index[1]
        missle_type = type_index[2]
        multishot_type = type_index[3]
        physics_system = self.physics_system
        physics_system.add_collision_handler(singleshot_type, type_to_register,
            begin_func=callback)
        physics_system.add_collision_handler(missle_type, type_to_register,
            begin_func=callback)
        physics_system.add_collision_handler(multishot_type, type_to_register,
            begin_func=callback)

    def add_origin_collision_type(self, int type_to_register):
        '''
        Lets projectiles damage everything with this collision_type, except for
        the entity that fired them.

        Args:
            type_to_register (int): The collision_type that can be hit.
        '''
        type_index = self.collision_type_index
        singleshot_type = type_index[1]
        missle_type = type_index[2]
        multishot_type = type_index[3]
        physics_system = self.physics_system
        physics_system.add_collision_handler(singleshot_type, type_to_register,
            begin_func=self.on_collision_begin_origin_entity)
        physics_system.add_collision_handler(missle_type, type_to_register,
            begin_func=self.on_collision_begin_origin_entity)
        physics_system.add_collision_handler(multishot_type, type_to_register,
            begin_func=self.on_collision_begin_origin_entity)

    def on_collision_begin_projectiles(self, space, arbiter):
        '''
        Collision handler for two projectiles. If they were fired by different
        entities, each one gets the damage of the other one.
        '''
        bullet_id = arbiter.shapes[0].body.data
        collision_id = arbiter.shapes[1].body.data
        entities = self.gameworld.entities
        projectile_entity = entities[bullet_id]
        collided_entity = entities[collision_id]
        cdef ProjectileComponent bullet_comp = projectile_entity.projectiles
        cdef ProjectileComponent bullet_comp2 = collided_entity.projectiles
        if bullet_comp.origin_entity != bullet_comp2.origin_entity:
            self.combat_stats_system.damage_entity(
                collision_id,
                bullet_comp.damage, bullet_comp.armor_pierce)
            self.combat_stats_system.damage_entity(
                bullet_id, bullet_comp2.damage,
                bullet_comp2.armor_pierce)
        return True

    def on_collision_begin_origin_entity(self, space, arbiter):
        '''
        Collision handler for a projectile and another entity. Both are damaged
        and the hit_sound is played, unless the entity has fired the projectile
        itself.
        '''
        bullet_id = arbiter.shapes[0].body.data
        collision_id = arbiter.shapes[1].body.data
        projectile_entity = self.gameworld.entities[bullet_id]
        cdef ProjectileComponent comp = projectile_entity.projectiles
        damage_entity = self.combat_stats_system.damage_entity
        cdef SoundManager sound_manager
        if comp.origin_entity != collision_id:
            damage_entity(collision_id, comp.damage, comp.armor_pierce)
            damage_entity(bullet_id, comp.damage, comp.armor_pierce)
            hit_sound = comp.hit_sound
            if hit_sound != -1:
                volume = self.player_system.get_distance_from_player_scalar(
                    projectile_entity.position.pos, max_distance=500.)
                sound_manager = self.gameworld.sound_manager
                sound_manager.play_direct(hit_sound, volume)
        return True

    cdef unsigned int create_projectile(self, int ammo_type, tuple position,
        float rotation, unsigned int firing_entity) except? -1:
        '''
        Creates the entity of a projectile and returns its entity_id.

        Args:
            ammo_type (int): Index of the template.

            position (tuple): Where the projectile starts.

            rotation (float): Its angle in radians.

            firing_entity (unsigned int): The entity that fires it.
        '''
        cdef ProjectileTemplate template = self.projectile_templates[ammo_type]
        gameworld = self.gameworld
        box_dict = {
            'width': template.width, 
            'height': template.height,
            'mass': template.mass}
        col_shape_dict = {
            'shape_type': 'box', 'elasticity': .5, 
            'collision_type': template.collision_type,
            'shape_info': box_dict, 'friction': 1.0
            }
        physics_component_dict = {
            'main_shape': 'box', 
            'velocity': (0, 0), 'position': position, 'angle': rotation, 
            'angular_velocity': 0, 'mass': template.mass, 
            'vel_limit': template.speed, 
            'ang_vel_limit': math.radians(template.rot_speed), 
            'col_shapes': [col_shape_dict]}
        projectile_dict = {
            'damage': template.damage,
            'projectile_type': template.projectile_type,
            'armor_pierce': template.armor_pierce,
            'origin_entity': firing_entity,
            'hit_sound': template.hit_sound
        }
        create_component_dict = {
            'position': position,
            'rotate': rotation,
            'cymunk_physics': physics_component_dict,
            'projectiles': projectile_dict,
            'emitters': [],
            'lifespan': {'lifespan': template.lifespan},
            'combat_stats': {
                        'health': template.damage,
                        'destruction_callback': template.destruction_callback
                        },
            'rotate_renderer': {
                'model_key': template.model, 'texture': template.texture
                }
        }
        component_order = [
            'position', 'rotate', 'cymunk_physics',
            'rotate_renderer', 'emitters',  
            'projectiles', 'combat_stats', 'lifespan'
            ]
        if template.model is None and template.texture is None:
            component_order.remove('rotate_renderer')
        cdef unsigned int entity_id = gameworld.init_entity(
            create_component_dict, component_order, 
            zone=self.projectile_zone,
                )
        cdef Entity entity
        cdef ProjectileComponent component
        cdef ProjectileStruct* projectiles

        if template.main_effect is not None or template.tail_effect is not None:
            entity = gameworld.entities[entity_id]
            component = entity.projectiles
            projectiles = <ProjectileStruct*>component.pointer
            if template.main_effect is not None:
                projectiles.main_effect = self.emitter_system.add_effect(
                        entity_id, template.main_effect)
                    
            if template.tail_effect is not None:
                projectiles.tail_effect = self.emitter_system.add_effect(
                        entity_id, template.tail_effect)

        return entity_id


    def init_component(self, unsigned int component_index, 
        unsigned int entity_id, str zone_name, dict args):
        '''
        Args:
            args (dict): Has to contain 'damage' (float) and
            'origin_entity' (unsigned int), the entity that fired. The
            other keys are optional:

            'projectile_type' (int): Defaults to 0, NO_WEAPON.

            'armor_pierce' (float): Defaults to 0.

            'hit_sound' (int): Defaults to -1, no sound.
        '''
        cdef MemoryZone memory_zone = self.imz_components.memory_zone
        cdef ProjectileStruct* component = <ProjectileStruct*>(
            memory_zone.get_pointer(component_index))
        component.entity_id = entity_id
        component.damage = args.get('damage')
        component.projectile_type = args.get('projectile_type', NO_WEAPON)
        component.armor_pierce = args.get('armor_pierce', 0.)
        origin_entity = args.get('origin_entity')
        if origin_entity is None or origin_entity == -1:
            component.origin_entity = <unsigned int>-1
        else:
            component.origin_entity = origin_entity
        component.hit_sound = args.get('hit_sound', -1)


    def clear_component(self, unsigned int component_index):
        '''
        Resets the component at **component_index** to its default values, so
        that it can be used by the next entity.

        Args:
            component_index (unsigned int): Index of the component to be
            cleared.
        '''
        cdef MemoryZone memory_zone = self.imz_components.memory_zone
        cdef ProjectileStruct* component = <ProjectileStruct*>(
            memory_zone.get_pointer(component_index))
        component.entity_id = -1
        component.origin_entity = -1
        component.projectile_type = NO_WEAPON
        component.damage = 0.
        component.armor_pierce = 0.
        component.main_effect = -1
        component.tail_effect = -1
        component.hit_sound = -1


Factory.register('ProjectileSystem', cls=ProjectileSystem)