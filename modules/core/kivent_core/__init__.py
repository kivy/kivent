'''
KivEnt Core: an entity-component game engine for Kivy.

Importing this package imports the modules that register the built-in
GameSystem classes with the Kivy Factory, which makes them available in kv
files.

The parts of the package are:

- gameworld: the GameWorld, the root of every KivEnt game.

- entity: the Entity, a set of indices that point to components.

- systems: the GameSystem classes that hold components and process them.

- managers: loading and lookup of systems, entities, textures, models,
  animations and sounds.

- rendering: vertex formats, models, batches and buffers.

- memory_handlers: the static memory that components live in.

- uix: the widgets that KivEnt is built on.
'''

import os

__VERSION__ = '2.1.0'

if 'KIVENT_PREVENT_INIT' not in os.environ:
    from kivy.core.window import Window
    from kivent_core import memory_handlers
    from kivent_core import rendering
    from kivent_core import managers
    from kivent_core import entity
    from kivent_core import gameworld
    from kivent_core import systems
