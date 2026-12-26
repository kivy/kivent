from kivent_core.managers.resource_managers cimport ModelManager
from kivent_core.managers.animation_manager cimport AnimationManager
from kivent_core.memory_handlers.block cimport MemoryBlock


ctypedef struct TileStruct:
    void* model
    unsigned int texkey
    void* animation

ctypedef struct ObjStruct:
    void* model
    unsigned int texkey
    void * animation
    unsigned int x
    unsigned int y

cdef class LayerTile:
    #: Pointer to a TileStruct which stores data required by the attributes.
    cdef TileStruct* tile_pointer
    #: Instance of the gameworld's ModelManager to get vertex model pointer
    #: from model name.
    cdef ModelManager model_manager
    #: Instance of the gameworld's AnimationManager to get animation data
    #: pointer from animation name.
    cdef AnimationManager animation_manager
    cdef unsigned int layer

cdef class LayerObject:
    #: Pointer to the ObjStruct.
    cdef ObjStruct* obj_pointer
    #: ModelManager used to find a model by its name.
    cdef ModelManager model_manager
    #: AnimationManager used to find an animation by its name.
    cdef AnimationManager animation_manager
    cdef unsigned int layer

cdef class Tile:
    #: Pointer to TileStruct array which holds data for each layer of this
    #: tile. Size of this array is given by layer_count.
    cdef TileStruct* _layers
    #: Gameworld's ModelManager instance to pass to LayerTiles while
    #: initialising them.
    cdef ModelManager model_manager
    #: Gameworld's AnimationManager instance to pass to LayerTiles while
    #: initialising them.
    cdef AnimationManager animation_manager
    #: The maximum number of layers this Tile can hold i.e. the size of the
    #: TileStruct array.
    cdef unsigned int layer_count

cdef class TileMap:
    #: Block that holds the TileStructs.
    cdef MemoryBlock tiles_block
    #: Block that holds the ObjStructs.
    cdef MemoryBlock objects_block
    #: ModelManager used to find a model by its name.
    cdef ModelManager model_manager
    #: AnimationManager used to find an animation by its name.
    cdef AnimationManager animation_manager
    cdef str name
    #: Number of columns.
    cdef unsigned int size_x
    #: Number of rows.
    cdef unsigned int size_y
    #: Width of a tile in pixels.
    cdef unsigned int tile_size_x
    #: Height of a tile in pixels.
    cdef unsigned int tile_size_y
    #: Number of layers with tiles.
    cdef unsigned int tile_layer_count
    #: Number of layers with objects.
    cdef unsigned int obj_layer_count
    #: Number of objects in all layers.
    cdef unsigned int object_count
    cdef list _z_index_map
    cdef list _obj_layers_index

cdef class StaggeredTileMap(TileMap):
    cdef bint _stagger_index # True for Even, False for Odd
    cdef bint _stagger_axis # True for X, False for Y

cdef class HexagonalTileMap(StaggeredTileMap):
    cdef unsigned int hex_side_length

cdef class IsometricTileMap(TileMap):
    pass

