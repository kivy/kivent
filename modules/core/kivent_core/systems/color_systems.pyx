# cython: embedsignature=True
'''
Colors: the component that holds red, green, blue and alpha from 0 to 255, and
its system.

What is inside:

- **ColorComponent**: The component associated with ColorSystem.
- **ColorSystem**: ColorSystem abstracts color data out into its own system so
  that all other GameSystem can interact with the color of an Entity without
  having to know about whatever system is controlling the actual color the
  entity.
'''

from kivent_core.systems.staticmemgamesystem cimport StaticMemGameSystem, MemComponent
from kivent_core.memory_handlers.zone cimport MemoryZone
from kivent_core.memory_handlers.indexing cimport IndexedMemoryZone
from kivent_core.memory_handlers.membuffer cimport Buffer
from kivy.factory import Factory
from kivy.properties import ObjectProperty, NumericProperty, StringProperty


cdef class ColorComponent(MemComponent):
    '''
    The component associated with ColorSystem. Holds the color of an entity.
    '''

    @property
    def entity_id(self):
        '''
        unsigned int: The entity_id this component is currently associated
        with. Will be <unsigned int>-1 if the component is unattached.
        '''
        cdef ColorStruct* data = <ColorStruct*>self.pointer
        return data.entity_id

    @property
    def r(self):
        '''unsigned char: The red channel, 0 to 255.'''
        cdef ColorStruct* data = <ColorStruct*>self.pointer
        return data.color[0]

    @r.setter
    def r(self, unsigned char value):
        cdef ColorStruct* data = <ColorStruct*>self.pointer
        data.color[0] = value

    @property
    def g(self):
        '''unsigned char: The green channel, 0 to 255.'''
        cdef ColorStruct* data = <ColorStruct*>self.pointer
        return data.color[1]

    @g.setter
    def g(self, unsigned char value):
        cdef ColorStruct* data = <ColorStruct*>self.pointer
        data.color[1] = value

    @property
    def b(self):
        '''unsigned char: The blue channel, 0 to 255.'''
        cdef ColorStruct* data = <ColorStruct*>self.pointer
        return data.color[2]

    @b.setter
    def b(self, unsigned char value):
        cdef ColorStruct* data = <ColorStruct*>self.pointer
        data.color[2] = value

    @property
    def a(self):
        '''unsigned char: The alpha channel, 0 to 255.'''
        cdef ColorStruct* data = <ColorStruct*>self.pointer
        return data.color[3]

    @a.setter
    def a(self, unsigned char value):
        cdef ColorStruct* data = <ColorStruct*>self.pointer
        data.color[3] = value

    @property
    def rgba(self):
        '''tuple: 4-tuple of unsigned ints (r,g,b,a)'''
        cdef ColorStruct* data = <ColorStruct*>self.pointer
        return (data.color[0], data.color[1], data.color[2], data.color[3])

    @rgba.setter
    def rgba(self, tuple value):
        cdef ColorStruct* data = <ColorStruct*>self.pointer
        cdef int i
        for i in range(4):
            data.color[i] = value[i]

    @property
    def rgb(self):
        '''tuple: 3-tuple of unsigned ints (r,g,b)'''
        cdef ColorStruct* data = <ColorStruct*>self.pointer
        return (data.color[0], data.color[1], data.color[2])

    @rgb.setter
    def rgb(self, tuple value):
        cdef ColorStruct* data = <ColorStruct*>self.pointer
        cdef int i
        for i in range(3):
            data.color[i] = value[i]


cdef class ColorSystem(StaticMemGameSystem):
    '''ColorSystem abstracts color data out into its own system so that all
    other GameSystem can interact with the color of an Entity without having to
    know about whatever system is controlling the actual color the entity. It
    is suitable for controlling a color that is applied over the whole model
    of an entity tinting its texture or coloring every vertex.

    This GameSystem does no processing of its own, just holding data.
    '''
    type_size = NumericProperty(sizeof(ColorStruct))
    '''Size in bytes of the C struct that holds the data of one component.'''

    component_type = ObjectProperty(ColorComponent)
    '''Class of the Python objects that wrap the components.'''

    system_id = StringProperty('color')
    '''
    Name of this system. It is used in GameWorld.init_gameworld, as the key in
    GameWorld.init_entity, and as the attribute of the entity that returns the
    component.
    '''

    def init_component(self, unsigned int component_index,
        unsigned int entity_id, str zone, args):
        '''A color component is always initialized with a tuple (r, g, b, a).
        '''
        cdef MemoryZone memory_zone = self.imz_components.memory_zone
        cdef ColorStruct* component = <ColorStruct*>memory_zone.get_pointer(
            component_index)
        component.entity_id = entity_id
        cdef int i
        for i in range(4):
            component.color[i] = args[i]

    def clear_component(self, unsigned int component_index):
        '''
        Resets the component at **component_index** to its default values, so
        that it can be used by the next entity.

        Args:
            component_index (unsigned int): Index of the component to be
            cleared.
        '''
        cdef MemoryZone memory_zone = self.imz_components.memory_zone
        cdef ColorStruct* pointer = <ColorStruct*>memory_zone.get_pointer(
            component_index)
        pointer.entity_id = -1
        cdef int i
        for i in range(4):
            pointer.color[i] = 255

    cdef object fast_class(self):
        '''This system has a fast way, see StaticMemGameSystem.'''
        return ColorSystem

    cdef int write_component(self, void* pointer, unsigned int entity_id,
        args) except -1:
        '''The same as **init_component**, see StaticMemGameSystem.'''
        cdef ColorStruct* component = <ColorStruct*>pointer
        cdef int i
        for i in range(4):
            component.color[i] = args[i]
        component.entity_id = entity_id
        return 0

    cdef int wipe_component(self, void* pointer) except -1:
        '''The same as **clear_component**, see StaticMemGameSystem.'''
        cdef ColorStruct* component = <ColorStruct*>pointer
        component.entity_id = -1
        cdef int i
        for i in range(4):
            component.color[i] = 255
        return 0


Factory.register('ColorSystem', cls=ColorSystem)
