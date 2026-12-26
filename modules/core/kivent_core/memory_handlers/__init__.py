'''
Static memory for components and vertex data.

One big Buffer is allocated when the GameWorld starts. From there the memory is
divided into smaller and smaller parts: a MemoryZone has one MemoryPool for
each zone, a MemoryPool has MemoryBlocks, and a MemoryBlock has slots that hold
one C struct each. An IndexedMemoryZone adds Python objects that give access to
the structs.

Keeping the components next to each other lets a system walk over them quickly,
and nothing has to be allocated while the game is running.
'''

from kivent_core.memory_handlers import block
from kivent_core.memory_handlers import membuffer
from kivent_core.memory_handlers import utils
from kivent_core.memory_handlers import indexing
from kivent_core.memory_handlers import pool
from kivent_core.memory_handlers import zone
from kivent_core.memory_handlers import tests
