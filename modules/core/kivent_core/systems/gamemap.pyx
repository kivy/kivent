# cython: embedsignature=True
'''
The GameMap, which holds the size of the world so that the camera can stop at
its edges.
'''

from kivent_core.systems.gamesystem cimport GameSystem
from kivy.core.window import Window
from kivy.properties import (StringProperty, ListProperty, BooleanProperty)
from kivy.factory import Factory

cdef class GameMap(GameSystem):
    '''
    GameMap is a basic implementation of a map size for your GameWorld that
    limits the scrolling of GameView typically a GameMap does not actually
    have any entities, it simply holds some data and logic for use by
    other GameSystems
    '''
    system_id = StringProperty('default_map')
    '''
    Name of this system. It is used in GameWorld.init_gameworld, as the key in
    GameWorld.init_entity, and as the attribute of the entity that returns the
    component.
    '''

    map_size = ListProperty((2000., 2000.))
    '''
    Sets the size of this map, used to determine scrolling bounds. If the map
    size is smaller than the window it will be centered inside the window.
    '''

    window_size = ListProperty((0., 0.))
    '''Not used. The size of the kivy Window is used instead.'''

    margins = ListProperty((0., 0.))
    '''
    The amount of scrolling beyond the size of the map in x, y directions to be
    allowed. If the map is smaller than the window. This value is calculated
    automatically.
    '''

    map_color = ListProperty((1., 1., 1., 1.))
    '''Not used by KivEnt itself.'''

    do_components = BooleanProperty(False)
    '''False, because entities have no component in this system.'''

    default_margins = ListProperty((0., 0.))
    '''
    The amount of margin if the map is larger than the window, defaults to (0,
    0) which means no scrolling beyond edge of GameMap.
    '''

    def on_map_size(self, instance, value):
        '''Calculates the margins again when **map_size** changes.'''
        self.check_margins()

    def on_size(self, instance, value):
        '''Calculates the margins again when the size of the widget changes.'''
        self.check_margins()

    def check_margins(self):
        '''
        Sets **margins**. A map that is smaller than the window is centered,
        others get the **default_margins**.
        '''
        map_size = self.map_size
        window_size = Window.size
        window_larger_x = False
        window_larger_y = False
        if window_size[0] > map_size[0]:
            margin_x = (window_size[0] - map_size[0])/2.
            window_larger_x = True
        if window_size[1] > map_size[1]:
            margin_y = (window_size[1] - map_size[1])/2.
            window_larger_y = True
        if window_larger_x:
            self.margins[0] = margin_x
        if window_larger_y:
            self.margins[1] = margin_y
        if not window_larger_x and not window_larger_y:
            self.margins = self.default_margins


Factory.register('GameMap', cls=GameMap)
