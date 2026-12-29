'''
Entities that shoot by themselves when their target is in sight.

What is inside:

- **WeaponAIComponent**: The component associated with WeaponAISystem.
- **WeaponAISystem**: Fires the weapon of an entity when its target is in
  sight.
'''

from kivent_core.systems.staticmemgamesystem cimport (StaticMemGameSystem,
                                                     MemComponent)
from cymunk.cymunk cimport (
    GearJoint, PivotJoint, Vec2d, cpVect, cpv,
    cpFloat, cpBool, cpvunrotate, cpvrotate, cpvdot, cpvsub, cpvnear,
    cpBody, cpvmult, cpvlerp, Space, cpvforangle, cpvadd, cpvlength,
    cpvnormalize,
    )
from kivent_cymunk.physics cimport (
    PhysicsComponent, PhysicsStruct, CymunkPhysics
    )
from kivy.properties import (ListProperty, NumericProperty, BooleanProperty,
                            StringProperty, ObjectProperty)
from kivent_core.memory_handlers.zone cimport MemoryZone
from kivy.factory import Factory
from kivent_projectiles.weapons cimport ProjectileWeaponStruct
from kivent_core.entity cimport Entity
from kivent_core.memory_handlers.block cimport MemoryBlock
from kivent_core.memory_handlers.zone cimport MemoryZone
from kivent_core.memory_handlers.indexing cimport IndexedMemoryZone
from math import radians

cdef class WeaponAIComponent: 
    '''
    The component associated with WeaponAISystem. Holds which entity to shoot
    at, and how far this one can see.
    '''

    @property
    def entity_id(self):
        '''
        unsigned int: The entity this component belongs to, or <unsigned int>-1
        if it is not in use.
        '''
        cdef WeaponAIStruct* data = <WeaponAIStruct*>self.pointer
        return data.entity_id

    @property
    def target_id(self):
        '''
        unsigned int: The entity to shoot at. <unsigned int>-1 means none, and
        it is set to that when the target was removed.
        '''
        cdef WeaponAIStruct* data = <WeaponAIStruct*>self.pointer
        return data.target_id

    @target_id.setter
    def target_id(self, value):
        cdef WeaponAIStruct* data = <WeaponAIStruct*>self.pointer
        (<WeaponAISystem>data.system).set_target(data, value)

    @property
    def line_of_sight(self):
        '''float: How far the entity can see.'''
        cdef WeaponAIStruct* data = <WeaponAIStruct*>self.pointer
        return data.line_of_sight

    @line_of_sight.setter
    def line_of_sight(self, float value):
        cdef WeaponAIStruct* data = <WeaponAIStruct*>self.pointer
        data.line_of_sight = value

    @property
    def cone_size(self):
        '''float: Angle in degrees that the entity can see to each side.'''
        cdef WeaponAIStruct* data = <WeaponAIStruct*>self.pointer
        return data.cone_size

    @cone_size.setter
    def cone_size(self, float value):
        cdef WeaponAIStruct* data = <WeaponAIStruct*>self.pointer
        data.cone_size = value


cdef class WeaponAISystem(StaticMemGameSystem):
    '''
    Processing Depends On: WeaponAISystem, CymunkPhysics,
    ProjectileWeaponSystem

    Fires the weapon of an entity when its target is in sight. It looks along
    three lines: straight ahead, and at **cone_size** to each side.
    '''

    system_id = StringProperty('weapon_ai')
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

    type_size = NumericProperty(sizeof(WeaponAIStruct))
    '''Size in bytes of the C struct that holds the data of one component.'''

    component_type = ObjectProperty(WeaponAIComponent)
    '''Class of the Python objects that wrap the components.'''

    system_names = ListProperty(['weapon_ai','cymunk_physics', 
                                'projectile_weapons'])
    '''
    List of the system_id of every system whose components are used in update.
    The order has to be kept: the first is this system itself.
    '''

    physics_system = ObjectProperty(None)
    '''
    The CymunkPhysics system, which is used to find what is in sight. It has to
    be the system itself, not a proxy such as an id in a kv file.
    '''

    cdef void set_target(self, WeaponAIStruct* component,
                         object target_id) except *:
        '''
        Sets the target, and remembers which entity has this entity_id now. It
        can belong to another one after the target was removed, often to the
        next bullet.

        Args:
            component (WeaponAIStruct*): The component that gets the target.

            target_id (unsigned int): The entity to shoot at. None and -1 both
            mean that there is no target.
        '''
        cdef Entity target
        if target_id is None or target_id == -1:
            component.target_id = <unsigned int>-1
        else:
            target = self.gameworld.entities[target_id]
            component.target_id = target_id
            component.target_times_used = target._times_used

    def init_component(self, unsigned int component_index, 
                       unsigned int entity_id, str zone, dict args):
        '''
        Args:
            args (dict): Has to contain 'target_id' (unsigned int), the
            entity to shoot at. The other keys are optional:

            'line_of_sight' (float): Defaults to 1000.

            'cone_size' (float): In degrees. Defaults to 10.

            'active' (bool): Defaults to True.

            'team' (int): Defaults to -1.
        '''
        cdef MemoryZone memory_zone = self.imz_components.memory_zone
        cdef WeaponAIStruct* component = <WeaponAIStruct*>(
            memory_zone.get_pointer(component_index))
        component.entity_id = entity_id
        component.line_of_sight = args.get('line_of_sight', 1000.)
        component.team = args.get('team', -1)
        component.active = args.get('active', True)
        component.cone_size = args.get('cone_size', 10.)
        component.system = <void*>self
        self.set_target(component, args.get('target_id'))
        return self.entity_components.add_entity(entity_id, zone)


    def update(self, dt):
        '''
        Sets **firing** of the weapon component for every entity that sees its
        target.

        Args:
            dt (float): Time since the last update in seconds.
        '''
        gameworld = self.gameworld
        cdef IndexedMemoryZone entities = gameworld.entities
        cdef WeaponAIStruct* ai_component 
        cdef PhysicsStruct* physics_component
        cdef ProjectileWeaponStruct* weapons_component
        cdef void** component_data = <void**>(
            self.entity_components.memory_block.data)
        cdef unsigned int component_count = self.entity_components.count
        cdef unsigned int count = self.entity_components.memory_block.count
        cdef unsigned int i, real_index
        cdef CymunkPhysics physics_system = self.physics_system
        cdef object query_segment = physics_system.query_segment
        cdef list in_sight
        cdef set entities_in_sight
        cdef Entity target_entity
        cdef cpBody* body
        cdef cpVect unit_vector, sight_end, unit2, unit3
        cdef cpVect sight_end2, sight_end3
        for i in range(count):
            real_index = i*component_count
            if component_data[real_index] == NULL:
                continue
            ai_component = <WeaponAIStruct*>component_data[real_index]
            physics_component = <PhysicsStruct*>component_data[real_index+1]
            weapons_component = <ProjectileWeaponStruct*>component_data[
                real_index+2]
            if ai_component.target_id == <unsigned int>-1:
                continue
            target_entity = entities[ai_component.target_id]
            # system_manager is None if there never was an entity with this id
            if (target_entity._times_used != ai_component.target_times_used
                    or target_entity.system_manager is None
                    or target_entity.get_component_index('cymunk_physics')
                    == <unsigned int>-1):
                # The target was removed. Its entity_id can already belong to
                # another entity.
                ai_component.target_id = <unsigned int>-1
                continue
            if not ai_component.active:
                continue
            body = physics_component.body
            unit2 = cpvforangle(body.a + radians(ai_component.cone_size))
            unit3 = cpvforangle(body.a + radians(-ai_component.cone_size))
            sight_end2 = cpvadd(cpvmult(
                unit2, ai_component.line_of_sight), body.p)
            sight_end3 = cpvadd(cpvmult(
                unit3, ai_component.line_of_sight), body.p)
            sight_end = cpvadd(cpvmult(
                body.rot, ai_component.line_of_sight), body.p)
            in_sight = query_segment((body.p.x, body.p.y),
                                     (sight_end.x, sight_end.y))
            in_sight2 = query_segment((body.p.x, body.p.y),
                                      (sight_end2.x, sight_end2.y))
            in_sight3 = query_segment((body.p.x, body.p.y),
                                      (sight_end3.x, sight_end3.y))
            entities_in_sight = set(
                [element[0] for element in in_sight + in_sight2 + in_sight3])
            if ai_component.target_id in entities_in_sight:
                weapons_component.firing = True




    def clear_component(self, unsigned int component_index):
        '''
        Clears the component at **component_index**. We must set the 
        pointers in the C struct to empty and the references in the 
        CymunkTouchComponent to None.

        Args:

            component_index (unsigned int): Component to remove.

        '''
        cdef MemoryZone memory_zone = self.imz_components.memory_zone
        cdef WeaponAIStruct* component = <WeaponAIStruct*>(
            memory_zone.get_pointer(component_index))
        component.entity_id = -1
        component.line_of_sight = 1000.
        component.team = -1
        component.active = False
        component.target_id = -1



    def remove_component(self, unsigned int component_index):
        '''
        Removes the component from the aggregator of this system before it is
        cleared and its slot is made available again.

        Args:
            component_index (unsigned int): Index of the component to be
            removed.
        '''
        cdef WeaponAIComponent py_component = self.components[
            component_index]
        self.entity_components.remove_entity(py_component.entity_id)
        super().remove_component(component_index)
        
Factory.register('WeaponAISystem', cls=WeaponAISystem)