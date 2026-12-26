'''
The path from an entity to the graphics card.

This package has the vertex formats, the models that are made of vertices and
indices, the batches that collect many entities into one draw call, and the
vertex buffer objects that hold the batches on the graphics card.
'''

from kivent_core.rendering import vertex_format
from kivent_core.rendering import frame_objects
from kivent_core.rendering import cmesh
from kivent_core.rendering import batching
from kivent_core.rendering import vertex_formats
from kivent_core.rendering import fixedvbo
from kivent_core.rendering import model
