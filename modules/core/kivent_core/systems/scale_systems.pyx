# cython: embedsignature=True
'''
Scales: the component that holds a factor for x and for y, and its system.

What is inside:

- **ScaleComponent2D**: The component associated with ScaleSystem2D. Holds how
  much larger or smaller than its model an entity is drawn.
- **ScaleSystem2D**: ScaleSystem2D abstracts 2 dimensional scale data out into
  its own system so that all other GameSystem can interact with the scale
  factor of an Entity without having to know specifically about dependent
  systems actually controlling the scale.
'''

from kivent_core.systems.staticmemgamesystem cimport StaticMemGameSystem, MemComponent
from kivent_core.memory_handlers.zone cimport MemoryZone
from kivent_core.memory_handlers.indexing cimport IndexedMemoryZone
from kivent_core.memory_handlers.membuffer cimport Buffer
from kivy.factory import Factory
from kivy.properties import ObjectProperty, NumericProperty, StringProperty


cdef class ScaleComponent2D(MemComponent):
    '''
    The component associated with ScaleSystem2D. Holds how much larger or
    smaller than its model an entity is drawn.
    '''

    @property
    def entity_id(self):
        '''
        unsigned int: The entity_id this component is currently associated
        with. Will be <unsigned int>-1 if the component is unattached.
        '''
        cdef ScaleStruct2D* data = <ScaleStruct2D*>self.pointer
        return data.entity_id

    @property
    def s(self):
        '''
        float: The arithmetic average of the x scale and y scale, when set the
        x scale and y scale will be set to the value provided. Useful if you
        want uniform scaling in both axes.
        '''
        cdef ScaleStruct2D* data = <ScaleStruct2D*>self.pointer
        return (data.sx + data.sy)/2.

    @s.setter
    def s(self, float value):
        cdef ScaleStruct2D* data = <ScaleStruct2D*>self.pointer
        data.sx = value
        data.sy = value

    @property
    def sx(self):
        '''float: The x axis scaling of the entity.'''
        cdef ScaleStruct2D* data = <ScaleStruct2D*>self.pointer
        return data.sx

    @sx.setter
    def sx(self, float value):
        cdef ScaleStruct2D* data = <ScaleStruct2D*>self.pointer
        data.sx = value

    @property
    def sy(self):
        '''float: The y axis scaling of the entity.'''
        cdef ScaleStruct2D* data = <ScaleStruct2D*>self.pointer
        return data.sy

    @sy.setter
    def sy(self, float value):
        cdef ScaleStruct2D* data = <ScaleStruct2D*>self.pointer
        data.sy = value


cdef class ScaleSystem2D(StaticMemGameSystem):
    '''
    ScaleSystem2D abstracts 2 dimensional scale data out into its own
    system so that all other GameSystem can interact with the scale factor of
    an Entity without having to know specifically about dependent systems
    actually controlling the scale. This GameSystem does no processing of its
    own, just holding data.
    '''
    system_id = StringProperty('scale')
    '''
    Name of this system. It is used in GameWorld.init_gameworld, as the key in
    GameWorld.init_entity, and as the attribute of the entity that returns the
    component.
    '''

    type_size = NumericProperty(sizeof(ScaleStruct2D))
    '''Size in bytes of the C struct that holds the data of one component.'''

    component_type = ObjectProperty(ScaleComponent2D)
    '''Class of the Python objects that wrap the components.'''

    def init_component(self, unsigned int component_index,
        unsigned int entity_id, str zone, args):
        '''A ScaleComponent2D can be initialized with either a separate
        scaling factor for x axis and y axis or a single scaling factor for
        both. If args is a tuple sx will be args[0] and sy will be args[1],
        otherwise sx = sy = args.
        '''
        cdef float sx, sy
        if isinstance(args, tuple):
            sx = args[0]
            sy = args[1]
        else:
            sx = args
            sy = args
        cdef MemoryZone memory_zone = self.imz_components.memory_zone
        cdef ScaleStruct2D* component = <ScaleStruct2D*>(
            memory_zone.get_pointer(component_index))
        component.entity_id = entity_id
        component.sx = sx
        component.sy = sy

    def clear_component(self, unsigned int component_index):
        '''
        Resets the component at **component_index** to its default values, so
        that it can be used by the next entity.

        Args:
            component_index (unsigned int): Index of the component to be
            cleared.
        '''
        cdef MemoryZone memory_zone = self.imz_components.memory_zone
        cdef ScaleStruct2D* pointer = <ScaleStruct2D*>(
            memory_zone.get_pointer(component_index))
        pointer.entity_id = -1
        pointer.sx = 1.
        pointer.sy = 1.

    cdef object fast_class(self):
        '''This system has a fast way, see StaticMemGameSystem.'''
        return ScaleSystem2D

    cdef int write_component(self, void* pointer, unsigned int entity_id,
        args) except -1:
        '''The same as **init_component**, see StaticMemGameSystem.'''
        cdef ScaleStruct2D* component = <ScaleStruct2D*>pointer
        if isinstance(args, tuple):
            component.sx = args[0]
            component.sy = args[1]
        else:
            component.sx = component.sy = args
        component.entity_id = entity_id
        return 0

    cdef int wipe_component(self, void* pointer) except -1:
        '''The same as **clear_component**, see StaticMemGameSystem.'''
        cdef ScaleStruct2D* component = <ScaleStruct2D*>pointer
        component.entity_id = -1
        component.sx = 1.
        component.sy = 1.
        return 0


Factory.register('ScaleSystem2D', cls=ScaleSystem2D)
