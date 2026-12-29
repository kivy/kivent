# cython: embedsignature=True
'''
The Entity, and the exceptions raised when a component can't be found.

An entity has no data of its own. It is one row of unsigned ints: its
entity_id, followed by the index of its component in every GameSystem, or
<unsigned int>-1 where it has none. The Entity class wraps such a row, so that
components can be accessed as attributes with the system_id of their system.

What is inside:

- **Entity**: Entity is a python object that will allow access to all of the
  components attached to that particular entity.
- Exceptions: NoSystemWithNameError, SystemHasNoComponentsError,
  NoComponentActiveError.
'''

from kivent_core.systems.staticmemgamesystem cimport MemComponent
from kivent_core.memory_handlers.block cimport MemoryBlock
from kivent_core.memory_handlers.indexing cimport IndexedMemoryZone

class NoSystemWithNameError(Exception):
    '''
    Raised when an entity is asked for a component of a system that doesn't
    exist.
    '''

class SystemHasNoComponentsError(Exception):
    '''
    Raised when an entity is asked for a component of a system that has none,
    because its **do_components** is False.
    '''

class NoComponentActiveError(Exception):
    '''Raised when an entity is asked for a component that it doesn't have.'''

cdef class Entity(MemComponent):
    '''Entity is a python object that will allow access to all of the components
    attached to that particular entity. GameWorld is responsible for creating
    and recycling entities. You should never create an Entity directly or
    modify an entity_id. You can access an active entity component by dot
    lookup: for instance entity.position would retrieve the component for
    GameSystem with system_id 'position'. If no component is active for that
    GameSystem a NoComponentActiveError will be raised.
    '''
    def __cinit__(self, MemoryBlock memory_block, unsigned int index,
            unsigned int offset):
        self._load_order = []
        self.system_manager = None

    def __getattr__(self, str name):
        '''
        Returns the component of this entity in the system with the system_id
        **name**.

        Raises NoSystemWithNameError if there is no such system,
        SystemHasNoComponentsError if the system has no components, and
        NoComponentActiveError if this entity has no component in it. These are
        not AttributeErrors, so hasattr() raises them as well instead of
        returning False.
        '''
        system_manager = self.system_manager
        # It is set by GameWorld.init_entity
        if system_manager is None:
            raise NoComponentActiveError(
                'Entity {ent_id} has no component active for {system_name}, '
                'because it was never created'.format(
                    ent_id=str(self._id), system_name=name))
        cdef unsigned int system_index = system_manager.get_system_index(name)
        if system_index == -1:
            raise NoSystemWithNameError(
                'There is no system named {system_name}'
                .format(system_name=name))
        if system_index >= system_manager.system_count:
            raise SystemHasNoComponentsError(
                'The {system_name} system has no components'
                .format(system_name=name))
        system = system_manager[name]
        cdef unsigned int* pointer = <unsigned int*>self.pointer
        cdef unsigned int component_index = pointer[system_index+1]
        if component_index == <unsigned int>-1:
            raise NoComponentActiveError(
                'Entity {ent_id} has no component '
                'active for {system_name}'.format(ent_id=str(self._id),
                    system_name=name))
        return system.components[component_index]

    @property
    def entity_id(self):
        '''
        int: The entity_id will be assigned on creation by the GameWorld. You
        will use this number to refer to the entity throughout your Game.
        '''
        return self._id

    @property
    def times_used(self):
        '''
        unsigned int: How many entities had this entity_id until now. An
        entity_id is used again after its entity was removed. If a system
        remembers an entity for longer, it should remember this number as
        well: if it is different now, the entity_id belongs to somebody else.
        '''
        return self._times_used

    @property
    def load_order(self):
        '''
        list: The load order is the order in which GameSystem components should
        be initialized. When GameWorld.remove_entity is called components will
        be removed in the reverse of load_order.
        '''
        return self._load_order

    @load_order.setter
    def load_order(self, list value):
        self._load_order = value

    cdef void set_component(self, unsigned int component_id,
        unsigned int system_index) noexcept:
        '''Sets the component_id for component of system with system_id index
        Args:
            component_id (unsigned int): Index of the component in the
            GameSystem

            system_index (unsigned int): System index of the GameSystem
        '''
        cdef unsigned int* pointer = <unsigned int*>self.pointer
        pointer[system_index+1] = component_id

    cpdef unsigned int get_component_index(self, str name) except? -1:
        '''Gets the index of the component for GameSystem with system_id name.
        Args:
            name (str): The system_id of the GameSystem to retrieve the
            component for.
        Return:
            component_index (unsigned int): The index of the component
            for the GameSystem with system_id name. Will be <unsigned int>-1
            if there is none.
        '''
        if self.system_manager is None:
            return <unsigned int>-1
        cdef unsigned int system_index = self.system_manager.get_system_index(
            name)
        cdef unsigned int* pointer = <unsigned int*>self.pointer
        return pointer[system_index+1]
