'''
Characters made of bones for KivEnt, with smooth moves such as walking and
waving.

Importing this package registers SkeletonSystem with the Kivy Factory.
'''

import os

__VERSION__ = '1.0.0'

if 'KIVENT_PREVENT_INIT' not in os.environ:
    from kivent_skeleton import skeleton
