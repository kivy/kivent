'''
The managers of the GameWorld.

A manager looks after one kind of resource for the whole game: systems,
entities, textures, models, animations or sounds. They are registered with
GameWorld.register_manager, which allocates them from the master buffer of the
GameWorld, and can be found in GameWorld.managers.
'''

from kivent_core.managers import resource_managers
from kivent_core.managers import entity_manager
from kivent_core.managers import system_manager
from kivent_core.managers import sound_manager
from kivent_core.managers import game_manager
