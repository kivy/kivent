'''
The system for tiles: its component remembers which place of which map an
entity shows.

What is inside:

- **MapComponent**: The component associated with MapSystem.
- **MapSystem**: The MapSystem manages a dynamic set of renderers used to
  display the various labels of the provided tilemap.
'''

from kivent_core.systems.staticmemgamesystem cimport StaticMemGameSystem, MemComponent
from kivent_core.memory_handlers.zone cimport MemoryZone
from kivent_core.gameworld import GameWorld
from kivy.properties import (StringProperty, ObjectProperty, NumericProperty,
        BooleanProperty, ListProperty)
from kivy.factory import Factory
from kivent_maps.map_data cimport TileMap
from kivent_maps.map_manager cimport MapManager


cdef class MapComponent(MemComponent):
    '''
    The component associated with MapSystem.
    '''
    @property
    def entity_id(self):
        '''
        unsigned int: The entity_id this component is currently associated
        with. Will be <unsigned int>-1 if the component is unattached.
        '''
        cdef MapStruct* data = <MapStruct*>self.pointer
        return data.entity_id

    @property
    def pos(self):
        '''tuple: The coordinate position for this tile on the map.'''
        cdef MapStruct* data = <MapStruct*>self.pointer
        return (data.pos_x, data.pos_y)

    @pos.setter
    def pos(self, value):
        cdef MapStruct* data = <MapStruct*>self.pointer
        data.pos_x = value[0]
        data.pos_y = value[1]

cdef class MapSystem(StaticMemGameSystem):
    '''
    The MapSystem manages a dynamic set of renderers used to display the
    various labels of the provided tilemap. It will register a new MapManager
    with **Gameworld.reigster_manager** that will be used to manage the various
    data loaded from .tmx files. Each component represents a coordinate
    for a tile.
    '''

    system_id = StringProperty('tile_map')
    '''
    Name of this system. It is used in GameWorld.init_gameworld, as the key in
    GameWorld.init_entity, and as the attribute of the entity that returns the
    component.
    '''

    processor = BooleanProperty(True)
    '''
    If True, this system processes components of several systems together,
    which are listed in system_names.
    '''

    updataeble = BooleanProperty(False)
    '''
    Not used, because of the typo in its name. The attribute that is used is
    **updateable** of GameSystem.
    '''

    type_size = NumericProperty(sizeof(MapStruct))
    '''Size in bytes of the C struct that holds the data of one component.'''

    component_type = ObjectProperty(MapComponent)
    '''Class of the Python objects that wrap the components.'''

    system_names = ListProperty(['tile_map','renderer'])
    '''
    List of the system_id of every system whose components are used in update.
    The order has to be kept: the first is this system itself.
    '''

    gameworld = ObjectProperty(None)
    '''
    The GameWorld this system belongs to. The MapManager is created when it is
    set.
    '''

    memory_required = NumericProperty(500*1024)
    '''Memory in bytes to reserve for the MapManager.'''

    def on_gameworld(self, instance, value):
        '''
        Creates the MapManager and registers it with the GameWorld as
        'map_manager'.
        '''
        super().on_gameworld(instance, value)
        model_manager = self.gameworld.managers["model_manager"]
        animation_manager = self.gameworld.managers["animation_manager"]
        map_manager = MapManager(model_manager, animation_manager,
                                 self.memory_required)
        self.gameworld.register_manager("map_manager", map_manager)

    def init_component(self, unsigned int component_index,
                       unsigned int entity_id, str zone, args):
        '''
        Args:
            args (dict): Has the keys 'name' (str), the name of the map,
            and 'pos' (tuple), the column and row of the tile.
        '''
        model_manager = self.gameworld.managers["model_manager"]
        map_manager = self.gameworld.managers["map_manager"]

        cdef MemoryZone memory_zone = self.imz_components.memory_zone
        cdef MapStruct* component = <MapStruct*>(
                memory_zone.get_pointer(component_index))
        cdef TileMap tile_map = map_manager.maps[args['name']]

        component.entity_id = entity_id
        component.tile_map = <void*>tile_map
        component.pos_x = args['pos'][0]
        component.pos_y = args['pos'][1]


Factory.register('MapSystem', cls=MapSystem)
