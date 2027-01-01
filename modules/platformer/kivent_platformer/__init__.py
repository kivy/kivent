'''
Heroes for KivEnt that run, jump, walk up slopes and stand on planks.

Importing this package registers HeroSystem with the Kivy Factory.
'''

import os

__VERSION__ = '1.0.0'

if 'KIVENT_PREVENT_INIT' not in os.environ:
    from kivent_platformer import platformer
