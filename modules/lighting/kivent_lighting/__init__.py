'''
Night, torches and other lights for KivEnt.

Importing this package registers LightSystem with the Kivy Factory.
'''

import os

__VERSION__ = '1.0.0'

if 'KIVENT_PREVENT_INIT' not in os.environ:
    from kivent_lighting import lighting
