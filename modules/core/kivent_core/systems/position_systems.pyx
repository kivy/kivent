# cython: embedsignature=True
'''
Positions: the component that holds x and y, and its system.

What is inside:

- **PositionComponent2D**: The component associated with PositionSystem2D.
  Holds where an entity is.
- **PositionSystem2D**: PositionSystem2D abstracts 2 dimensional position data
  out into its own system so that all other GameSystem can interact with the
  position of an Entity without having to know specifically about dependent
  systems such as the CymunkPhysics system or any other method of determining
  the actual position.
'''

from kivent_core.systems.staticmemgamesystem cimport StaticMemGameSystem, MemComponent
from kivent_core.memory_handlers.zone cimport MemoryZone
from kivent_core.memory_handlers.indexing cimport IndexedMemoryZone
from kivent_core.memory_handlers.membuffer cimport Buffer
from kivy.factory import Factory
from kivy.properties import ObjectProperty, NumericProperty, StringProperty


cdef class PositionComponent2D(MemComponent):
    '''
    The component associated with PositionSystem2D. Holds where an entity is.
    '''

    @property
    def entity_id(self):
        '''
        unsigned int: The entity_id this component is currently associated
        with. Will be <unsigned int>-1 if the component is unattached.
        '''
        cdef PositionStruct2D* data = <PositionStruct2D*>self.pointer
        return data.entity_id

    @property
    def x(self):
        '''float: The x position of the center of the entity.'''
        cdef PositionStruct2D* data = <PositionStruct2D*>self.pointer
        return data.x

    @x.setter
    def x(self, float value):
        cdef PositionStruct2D* data = <PositionStruct2D*>self.pointer
        data.x = value

    @property
    def y(self):
        '''float: The y position of the center of the entity.'''
        cdef PositionStruct2D* data = <PositionStruct2D*>self.pointer
        return data.y

    @y.setter
    def y(self, float value):
        cdef PositionStruct2D* data = <PositionStruct2D*>self.pointer
        data.y = value

    @property
    def pos(self):
        '''tuple: A tuple of the (x, y) position.'''
        cdef PositionStruct2D* data = <PositionStruct2D*>self.pointer
        return (data.x, data.y)

    @pos.setter
    def pos(self, tuple new_pos):
        cdef PositionStruct2D* data = <PositionStruct2D*>self.pointer
        data.x = new_pos[0]
        data.y = new_pos[1]


cdef class PositionSystem2D(StaticMemGameSystem):
    '''
    PositionSystem2D abstracts 2 dimensional position data out into its own
    system so that all other GameSystem can interact with the position of an
    Entity without having to know specifically about dependent systems such as
    the CymunkPhysics system or any other method of determining the actual
    position. This GameSystem does no processing of its own, just holding data.
    '''
    type_size = NumericProperty(sizeof(PositionStruct2D))
    '''Size in bytes of the C struct that holds the data of one component.'''

    component_type = ObjectProperty(PositionComponent2D)
    '''Class of the Python objects that wrap the components.'''

    system_id = StringProperty('position')
    '''
    Name of this system. It is used in GameWorld.init_gameworld, as the key in
    GameWorld.init_entity, and as the attribute of the entity that returns the
    component.
    '''

    def init_component(self, unsigned int component_index,
        unsigned int entity_id, str zone, args):
        '''A PositionComponent2D is initialized with an args tuple of (x, y).
        '''
        cdef float x = args[0]
        cdef float y = args[1]
        cdef MemoryZone memory_zone = self.imz_components.memory_zone
        cdef PositionStruct2D* component = <PositionStruct2D*>(
            memory_zone.get_pointer(component_index))
        component.entity_id = entity_id
        component.x = x
        component.y = y

    def clear_component(self, unsigned int component_index):
        '''
        Resets the component at **component_index** to its default values, so
        that it can be used by the next entity.

        Args:
            component_index (unsigned int): Index of the component to be
            cleared.
        '''
        cdef MemoryZone memory_zone = self.imz_components.memory_zone
        cdef PositionStruct2D* pointer = <PositionStruct2D*>(
            memory_zone.get_pointer(component_index))
        pointer.entity_id = -1
        pointer.x = 0.
        pointer.y = 0.

    cdef object fast_class(self):
        '''This system has a fast way, see StaticMemGameSystem.'''
        return PositionSystem2D

    cdef int write_component(self, void* pointer, unsigned int entity_id,
        args) except -1:
        '''The same as **init_component**, see StaticMemGameSystem.'''
        cdef PositionStruct2D* component = <PositionStruct2D*>pointer
        component.x = args[0]
        component.y = args[1]
        component.entity_id = entity_id
        return 0

    cdef int wipe_component(self, void* pointer) except -1:
        '''The same as **clear_component**, see StaticMemGameSystem.'''
        cdef PositionStruct2D* component = <PositionStruct2D*>pointer
        component.entity_id = -1
        component.x = 0.
        component.y = 0.
        return 0


Factory.register('PositionSystem2D', cls=PositionSystem2D)
