'''
Entities that disappear after some time: the component that counts the seconds,
and the system that removes the entity.

What is inside:

- **LifespanComponent**: The component associated with LifespanSystem.
- **LifespanSystem**: Removes entities after some time.
'''

from kivent_core.systems.staticmemgamesystem cimport (StaticMemGameSystem, 
    MemComponent)
from kivy.properties import (StringProperty, BooleanProperty, ListProperty,
    NumericProperty, ObjectProperty)
from kivent_core.memory_handlers.block cimport MemoryBlock
from kivent_core.memory_handlers.zone cimport MemoryZone
from kivent_core.memory_handlers.membuffer cimport Buffer
from kivy.factory import Factory


cdef class LifespanComponent(MemComponent):
    '''
    The component associated with LifespanSystem. Counts the seconds until its
    entity is removed.
    '''

    @property
    def entity_id(self):
        '''
        unsigned int: The entity this component belongs to, or <unsigned int>-1
        if it is not in use.
        '''
        cdef LifespanStruct* data = <LifespanStruct*>self.pointer
        return data.entity_id

    @property
    def current_time(self):
        '''float: Time in seconds that has passed.'''
        cdef LifespanStruct* data = <LifespanStruct*>self.pointer
        return data.current_time

    @current_time.setter
    def current_time(self, float value):
        cdef LifespanStruct* data = <LifespanStruct*>self.pointer
        data.current_time = value

    @property
    def lifespan(self):
        '''float: Time in seconds after which the entity is removed.'''
        cdef LifespanStruct* data = <LifespanStruct*>self.pointer
        return data.lifespan

    @lifespan.setter
    def lifespan(self, float value):
        cdef LifespanStruct* data = <LifespanStruct*>self.pointer
        data.lifespan = value

    @property
    def paused(self):
        '''bool: If True, the time doesn't pass.'''
        cdef LifespanStruct* data = <LifespanStruct*>self.pointer
        return data.paused

    @paused.setter
    def paused(self, bint value):
        cdef LifespanStruct* data = <LifespanStruct*>self.pointer
        data.paused = value


cdef class LifespanSystem(StaticMemGameSystem):
    '''
    Processing Depends On: LifespanSystem

    Removes entities after some time. Useful for everything that should
    disappear by itself, such as projectiles and effects.
    '''

    system_id = StringProperty('lifespan')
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

    type_size = NumericProperty(sizeof(LifespanStruct))
    '''Size in bytes of the C struct that holds the data of one component.'''

    component_type = ObjectProperty(LifespanComponent)
    '''Class of the Python objects that wrap the components.'''

    system_names = ListProperty(['lifespan'])
    '''
    List of the system_id of every system whose components are used in update.
    The order has to be kept: the first is this system itself.
    '''

    def init_component(self, unsigned int component_index, 
        unsigned int entity_id, str zone_name, dict args):
        '''
        Args:
            args (dict): Can have the keys 'lifespan' (float), the time in
            seconds until the entity is removed, which defaults to 5, and
            'paused' (bool), which defaults to False.
        '''
        cdef MemoryZone memory_zone = self.imz_components.memory_zone
        cdef LifespanStruct* component = <LifespanStruct*>(
            memory_zone.get_pointer(component_index)
            )
        component.entity_id = entity_id
        component.lifespan = args.get('lifespan', 5.)
        component.current_time = 0.0
        component.paused = args.get('paused', 0)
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
        cdef LifespanStruct* component = <LifespanStruct*>(
            memory_zone.get_pointer(component_index)
            )
        component.entity_id = -1
        component.current_time = 0.0
        component.paused = 0

    def remove_component(self, unsigned int component_index):
        '''
        Removes the component from the aggregator of this system before it is
        cleared and its slot is made available again.

        Args:
            component_index (unsigned int): Index of the component to be
            removed.
        '''
        cdef LifespanComponent component = self.components[component_index]
        self.entity_components.remove_entity(component.entity_id)
        super().remove_component(component_index)

    def update(self, dt):
        '''
        Adds **dt** to the time of every component that isn't paused, and
        removes the entities whose time is over.

        Args:
            dt (float): Time since the last update in seconds.
        '''
        cdef LifespanStruct* system_comp
        cdef void** component_data = <void**>(
            self.entity_components.memory_block.data)
        cdef unsigned int component_count = self.entity_components.count
        cdef unsigned int count = self.entity_components.memory_block.count
        cdef unsigned int i, real_index
        remove_entity = self.gameworld.remove_entity

        for i in range(count):
            real_index = i*component_count
            if component_data[real_index] == NULL:
                continue
            system_comp = <LifespanStruct*>component_data[real_index]
            if not system_comp.paused:
                system_comp.current_time += dt
            if system_comp.current_time >= system_comp.lifespan:
                remove_entity(system_comp.entity_id)


Factory.register('LifespanSystem', cls=LifespanSystem)