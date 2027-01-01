'''
The GameSystem classes of KivEnt Core.

A GameSystem holds one kind of component, for example positions or colors, and
processes all of them in its update method. The base classes are in gamesystem
and staticmemgamesystem.
'''

from kivent_core.systems import gamesystem
from kivent_core.systems import staticmemgamesystem
from kivent_core.systems import scale_systems
from kivent_core.systems import gameview
from kivent_core.systems import rotate_systems
from kivent_core.systems import save_system
from kivent_core.systems import color_systems
from kivent_core.systems import position_systems
from kivent_core.systems import gamemap
from kivent_core.systems import renderers
from kivent_core.systems import lifespan
from kivent_core.systems import trail_system
from kivent_core.systems import animation_sys
from kivent_core.systems import sound_system
