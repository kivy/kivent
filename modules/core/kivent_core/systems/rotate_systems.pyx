# cython: embedsignature=True
'''
Rotations: the component that holds an angle in radians, and its system.

What is inside:

- **RotateComponent2D**: The component associated with RotateSystem2D. Holds
  which way an entity points.
- **RotateSystem2D**: RotateSystem2D abstracts 2 dimensional rotation data out
  into its own system so that all other GameSystem can interact with the
  rotation of an Entity without having to know specifically about dependent
  systems such as the CymunkPhysics system or any other method of determining
  the actual rotation.
'''

from kivent_core.systems.staticmemgamesystem cimport StaticMemGameSystem, MemComponent
from kivent_core.memory_handlers.zone cimport MemoryZone
from kivent_core.memory_handlers.indexing cimport IndexedMemoryZone
from kivent_core.memory_handlers.membuffer cimport Buffer
from kivy.factory import Factory
from kivy.properties import ObjectProperty, NumericProperty, StringProperty

cdef class RotateComponent2D(MemComponent):
    '''
    The component associated with RotateSystem2D. Holds which way an entity
    points.
    '''

    @property
    def entity_id(self):
        '''
        unsigned int: The entity_id this component is currently associated
        with. Will be <unsigned int>-1 if the component is unattached.
        '''
        cdef RotateStruct2D* data = <RotateStruct2D*>self.pointer
        return data.entity_id

    @property
    def r(self):
        '''float: The rotation around center of the entity.'''
        cdef RotateStruct2D* data = <RotateStruct2D*>self.pointer
        return data.r

    @r.setter
    def r(self, float value):
        cdef RotateStruct2D* data = <RotateStruct2D*>self.pointer
        data.r = value


cdef class RotateSystem2D(StaticMemGameSystem):
    '''
    RotateSystem2D abstracts 2 dimensional rotation data out into its own
    system so that all other GameSystem can interact with the rotation of an
    Entity without having to know specifically about dependent systems such as
    the CymunkPhysics system or any other method of determining the actual
    rotation. This GameSystem does no processing of its own, just holding data.

    Typically other GameSystems will interpret this rotation as being a
    rotation around the center of the entity.
    '''
    type_size = NumericProperty(sizeof(RotateStruct2D))
    '''Size in bytes of the C struct that holds the data of one component.'''

    component_type = ObjectProperty(RotateComponent2D)
    '''Class of the Python objects that wrap the components.'''

    system_id = StringProperty('rotate')
    '''
    Name of this system. It is used in GameWorld.init_gameworld, as the key in
    GameWorld.init_entity, and as the attribute of the entity that returns the
    component.
    '''

    def init_component(self, unsigned int component_index,
        unsigned int entity_id, str zone, float r):
        '''A RotateComponent2D is always initialized with a single float
        representing a rotation in radians.
        '''
        cdef MemoryZone memory_zone = self.imz_components.memory_zone
        cdef RotateStruct2D* component = <RotateStruct2D*>(
            memory_zone.get_pointer(component_index))
        component.entity_id = entity_id
        component.r = r

    def clear_component(self, unsigned int component_index):
        '''
        Resets the component at **component_index** to its default values, so
        that it can be used by the next entity.

        Args:
            component_index (unsigned int): Index of the component to be
            cleared.
        '''
        cdef MemoryZone memory_zone = self.imz_components.memory_zone
        cdef RotateStruct2D* pointer = <RotateStruct2D*>(
            memory_zone.get_pointer(component_index))
        pointer.entity_id = -1
        pointer.r = 0.

    cdef object fast_class(self):
        '''This system has a fast way, see StaticMemGameSystem.'''
        return RotateSystem2D

    cdef int write_component(self, void* pointer, unsigned int entity_id,
        args) except -1:
        '''The same as **init_component**, see StaticMemGameSystem.'''
        cdef RotateStruct2D* component = <RotateStruct2D*>pointer
        component.r = args
        component.entity_id = entity_id
        return 0

    cdef int wipe_component(self, void* pointer) except -1:
        '''The same as **clear_component**, see StaticMemGameSystem.'''
        cdef RotateStruct2D* component = <RotateStruct2D*>pointer
        component.entity_id = -1
        component.r = 0.
        return 0


Factory.register('RotateSystem2D', cls=RotateSystem2D)
