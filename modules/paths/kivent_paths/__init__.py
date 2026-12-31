'''
Path finding for KivEnt: many entities find their way around walls.

Importing this package registers PathSystem with the Kivy Factory.
'''

import os

__VERSION__ = '1.0.0'

if 'KIVENT_PREVENT_INIT' not in os.environ:
    from kivent_paths import paths
