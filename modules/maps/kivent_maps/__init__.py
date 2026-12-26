'''
Tile maps for KivEnt.

Loads maps made with the Tiled editor (.tmx files) and creates the entities,
models, textures and animations that are needed to show them. Orthogonal,
isometric, staggered and hexagonal maps are supported.
'''

import os

__VERSION__ = '1.0.0'

if 'KIVENT_PREVENT_INIT' not in os.environ:
    pass
