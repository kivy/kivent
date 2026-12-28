'''
Health and armor of entities.

Bullets reduce the health with CombatStatsSystem.damage_entity, and the system
removes entities that have none left.

What is inside:

- **CombatStatsComponent**: The component associated with CombatStatsSystem.
- **CombatStatsSystem**: Keeps track of the health of entities, and removes
  those that have none left.
'''

from kivent_core.systems.staticmemgamesystem cimport (StaticMemGameSystem, 
    MemComponent)
from kivy.properties import (StringProperty, BooleanProperty, ListProperty,
    NumericProperty, ObjectProperty)
from kivent_core.memory_handlers.block cimport MemoryBlock
from kivent_core.memory_handlers.zone cimport MemoryZone
from kivent_core.memory_handlers.membuffer cimport Buffer
from kivy.factory import Factory


cdef class CombatStatsComponent(MemComponent):
    '''
    The component associated with CombatStatsSystem. Holds the health and the
    armor of an entity.
    '''

    def __cinit__(self, MemoryBlock memory_block, unsigned int index,
            unsigned int offset):
        self._destruction_callback = None
        self._on_hit_callback = None

    @property
    def destruction_callback(self):
        '''
        function: Called with the entity_id when the component is removed.
        '''
        return self._destruction_callback

    @destruction_callback.setter
    def destruction_callback(self, new_callback):
        self._destruction_callback = new_callback

    @property
    def on_hit_callback(self):
        '''function: Called with the entity_id when the entity is damaged.'''
        return self._on_hit_callback

    @on_hit_callback.setter
    def on_hit_callback(self, new_callback):
        self._on_hit_callback = new_callback

    @property
    def entity_id(self):
        '''
        unsigned int: The entity this component belongs to, or <unsigned int>-1
        if it is not in use.
        '''
        cdef CombatStatsStruct* data = <CombatStatsStruct*>self.pointer
        return data.entity_id

    @property
    def health(self):
        '''
        float: Current health. The entity is removed when it is 0 or less.
        '''
        cdef CombatStatsStruct* data = <CombatStatsStruct*>self.pointer
        return data.health

    @health.setter
    def health(self, float value):
        cdef CombatStatsStruct* data = <CombatStatsStruct*>self.pointer
        data.health = value

    @property
    def armor(self):
        '''float: Is subtracted from the damage of every hit.'''
        cdef CombatStatsStruct* data = <CombatStatsStruct*>self.pointer
        return data.armor

    @armor.setter
    def armor(self, float value):
        cdef CombatStatsStruct* data = <CombatStatsStruct*>self.pointer
        data.armor = value

    @property
    def max_health(self):
        '''float: Health the entity started with.'''
        cdef CombatStatsStruct* data = <CombatStatsStruct*>self.pointer
        return data.max_health

    @max_health.setter
    def max_health(self, float value):
        cdef CombatStatsStruct* data = <CombatStatsStruct*>self.pointer
        data.max_health = value


cdef class CombatStatsSystem(StaticMemGameSystem):
    '''
    Processing Depends On: CombatStatsSystem

    Keeps track of the health of entities, and removes those that have none
    left.
    '''

    system_id = StringProperty('combat_stats')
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

    type_size = NumericProperty(sizeof(CombatStatsStruct))
    '''Size in bytes of the C struct that holds the data of one component.'''

    component_type = ObjectProperty(CombatStatsComponent)
    '''Class of the Python objects that wrap the components.'''

    system_names = ListProperty(['combat_stats'])
    '''
    List of the system_id of every system whose components are used in update.
    The order has to be kept: the first is this system itself.
    '''


    def damage_entity(self, unsigned int entity_id, float damage,
        float armor_pen):
        '''
        Reduces the health of an entity by damage + armor_pen - armor, and
        calls its on_hit_callback. If the armor is stronger than the hit, the
        health stays the same.

        Args:
            entity_id (unsigned int): The entity that is hit.

            damage (float): Amount of damage.

            armor_pen (float): Amount of armor that is ignored.
        '''
        entity = self.gameworld.entities[entity_id]
        cdef CombatStatsComponent py_component = entity.combat_stats
        py_component.health -= max(
            0., damage + armor_pen - py_component.armor)
        if py_component._on_hit_callback is not None:
            py_component._on_hit_callback(entity_id)

    def init_component(self, unsigned int component_index, 
        unsigned int entity_id, str zone_name, dict args):
        '''
        Args:
            args (dict): All keys are optional:

            'health' (float): Also used as max_health. Defaults to 100.

            'armor' (float): Defaults to 0.

            'destruction_callback' (function): Called with the entity_id
            when the component is removed.

            'on_hit_callback' (function): Called with the entity_id when
            the entity is damaged.
        '''
        cdef MemoryZone memory_zone = self.imz_components.memory_zone
        cdef CombatStatsStruct* component = <CombatStatsStruct*>(
            memory_zone.get_pointer(component_index)
            )
        cdef CombatStatsComponent py_component = (
            self.components[component_index]
            )
        component.entity_id = entity_id
        cdef float health = args.get('health', 100.)
        component.health = health
        component.max_health = health
        component.armor = args.get('armor', 0.)
        py_component._destruction_callback = args.get('destruction_callback',
            None)
        py_component._on_hit_callback = args.get('on_hit_callback',
            None)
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
        cdef CombatStatsStruct* component = <CombatStatsStruct*>(
            memory_zone.get_pointer(component_index))
        cdef CombatStatsComponent py_component = (
            self.components[component_index]
            )
        component.entity_id = -1
        py_component._destruction_callback = None
        py_component._on_hit_callback = None

    def remove_component(self, unsigned int component_index):
        '''
        Calls the destruction_callback before the component is cleared and its
        slot is made available again.

        Args:
            component_index (unsigned int): Index of the component to be
            removed.
        '''
        cdef CombatStatsComponent component = self.components[component_index]
        if component._destruction_callback is not None:
            component._destruction_callback(component.entity_id)
        self.entity_components.remove_entity(component.entity_id)
        super().remove_component(component_index)

    def update(self, dt):
        '''
        Removes every entity with no health left.

        Args:
            dt (float): Time since the last update in seconds.
        '''
        cdef CombatStatsStruct* system_comp
        cdef void** component_data = <void**>(
            self.entity_components.memory_block.data)
        cdef unsigned int component_count = self.entity_components.count
        cdef unsigned int count = self.entity_components.memory_block.count
        cdef unsigned int i, real_index, x, bullet_ent
        remove_entity = self.gameworld.remove_entity

        for i in range(count):
            real_index = i*component_count
            if component_data[real_index] == NULL:
                continue
            system_comp = <CombatStatsStruct*>component_data[real_index]
            if system_comp.health <= 0.:
                remove_entity(system_comp.entity_id)

Factory.register('CombatStatsSystem', cls=CombatStatsSystem)