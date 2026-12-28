'''
The data of a map in memory.

A TileMap holds the tiles of all layers and the objects that are placed freely.
Tile is one place of the grid, and LayerTile is what one layer shows there. The
subclasses of TileMap calculate positions for staggered, hexagonal and
isometric maps.

What is inside:

- **LayerTile**: A LayerTile represents data for one layer of a Tile.
- **Tile**: A Tile is a collection of LayerTiles for one grid position on the
  map.
- **LayerObject**: LayerObject is a non-tile object on the map.
- **TileMap**: A TileMap holds all tile data for each location of the map grid
  for each layer, and a list of arbitrarily positioned LayerObjects.
- **StaggeredTileMap**: StaggeredTileMap is a subclass of TileMap which is used
  for isometric staggered tile maps.
- **HexagonalTileMap**: HexagonalTileMap is for hexagonal tiles.
- **IsometricTileMap**: IsometricTileMap is used to display isometric tiles in
  the isometric projection layout.
'''

from kivent_core.rendering.model cimport VertexModel
from kivent_core.rendering.vertex_formats cimport VertexFormat2F4UB
from kivent_core.rendering.animation cimport FrameList
from kivent_core.managers.resource_managers import texture_manager
from kivent_core.memory_handlers.block cimport MemoryBlock
from kivent_maps.map_manager cimport MapManager
from libc.string cimport memset
import math

cdef class LayerTile:
    '''
    A LayerTile represents data for one layer of a Tile. It stores informtion
    required to render this layer of the tile.
    '''

    def __cinit__(self,
                  ModelManager model_manager,
                  AnimationManager animation_manager,
                  unsigned int layer):
        self.model_manager = model_manager
        self.animation_manager = animation_manager
        self.layer = layer

    @property
    def model(self):
        '''str: Name of the model used by this LayerTile'''
        cdef VertexModel model = <VertexModel> self.tile_pointer.model
        return model.name

    @model.setter
    def model(self, value):
        self.tile_pointer.model = <void *> self.model_manager.models[value]

    @property
    def texture(self):
        '''str: Name of the texture used by this LayerTile'''
        return texture_manager.get_texname_from_texkey(self.tile_pointer.texkey)

    @texture.setter
    def texture(self, value):
        self.tile_pointer.texkey = texture_manager.get_texkey_from_name(value)

    @property
    def animation(self):
        '''
        str: Name of the animation used by this LayerTile or None if this
        LayerTile is not animated.
        '''
        cdef FrameList animation
        if self.tile_pointer.animation != NULL:
            animation = <FrameList> self.tile_pointer.animation
            return animation.name
        else:
            return False

    @animation.setter
    def animation(self, str value):
        if value is not None:
            self.tile_pointer.animation = <void *> self.animation_manager.animations[value]
        else:
            self.tile_pointer.animation = NULL

    @property
    def layer(self):
        '''unsigned int: Layer index of this LayerTile.'''
        return self.layer

cdef class Tile:
    '''
    A Tile is a collection of LayerTiles for one grid position on the map.
    The LayerTiles hold data for idividual layers and collectively form one
    Tile. Multiple Tiles arranged on the grid form the TileMap.
    '''

    def __cinit__(self, ModelManager model_manager,
                  AnimationManager animation_manager,
                  unsigned int layer_count):
        self.model_manager = model_manager
        self.animation_manager = animation_manager
        self.layer_count = layer_count

    def get_layer_tile(self, unsigned int layer):
        '''
        Returns a LayerTile object for the given layer.

        Args:
            layer (unsigned int): The layer for which to return the LayerTile.

        '''

        tile = LayerTile(self.model_manager, self.animation_manager, layer)
        tile.tile_pointer = &(self._layers[layer])

        return tile

    @property
    def layers(self):
        '''
        list: List of LayerTiles contained in this tile. The list only contains
        a LayerTile for the non-empty layers so the list size may be less than
        layer_count.
        '''
        l = []
        cdef LayerTile tile

        for i in range(self.layer_count):
            tile = LayerTile(self.model_manager, self.animation_manager, i)
            tile.tile_pointer = &(self._layers[i])

            # Check if the struct has data or is empty
            if (tile.tile_pointer.model != NULL
                    or tile.tile_pointer.animation != NULL):
                l.append(tile)
        return l

cdef class LayerObject:
    '''
    LayerObject is a non-tile object on the map. The types of LayerObject are
    polygons, ellipses and images. To render a LayerObject we require the
    render data (model and color/texture) and position.
    '''

    def __cinit__(self, ModelManager model_manager, AnimationManager animation_manager):
        self.model_manager = model_manager
        self.animation_manager = animation_manager

    @property
    def model(self):
        '''
        VertexModel: The vertex model to render for this object. If it is a
        polygon/ellipse this model will contain the vertices data for those
        shapes.
        '''
        cdef VertexModel model = <VertexModel> self.obj_pointer.model
        return model.name

    @model.setter
    def model(self, value):
        self.obj_pointer.model = <void *> self.model_manager.models[value]

    @property
    def texture(self):
        '''
        str: Name of the texture used. This will be set only if the LayerObject
        is an image else will be None.
        '''
        if self.obj_pointer.texkey > 0:
            return texture_manager.get_texname_from_texkey(self.obj_pointer.texkey)
        else:
            return None

    @texture.setter
    def texture(self, value):
        self.obj_pointer.texkey = texture_manager.get_texkey_from_name(value)

    @property
    def animation(self):
        '''str: Name of the animation, or None.'''
        cdef FrameList animation
        if self.obj_pointer.animation != NULL:
            animation = <FrameList> self.obj_pointer.animation
            return animation.name
        else:
            return False

    @animation.setter
    def animation(self, str value):
        if value is not None:
            self.obj_pointer.animation = <void *> self.animation_manager.animations[value]
        else:
            self.obj_pointer.animation = NULL

    @property
    def position(self):
        '''
        tuple: Position as (x,y) of the first vertex inside this Object's
        VertexModel, x being distance from left-edge and y being distance from
        top-edge.
        '''
        return (self.obj_pointer.x, self.obj_pointer.y)

    @position.setter
    def position(self, value):
        self.obj_pointer.x = value[0]
        self.obj_pointer.y = value[1]

    @property
    def layer(self):
        '''unsigned int: Layer in which the object is.'''
        return self.layer

    @property
    def color(self):
        '''
        tuple: Color of the Object if it is a shape. This color data is taken
        from the first vertex of its VertexModel.
        '''
        cdef VertexModel model = <VertexModel> self.obj_pointer.model
        cdef VertexFormat2F4UB * vertex = \
            <VertexFormat2F4UB *> model.vertices_block.data
        return (vertex.v_color[0], vertex.v_color[1],
                vertex.v_color[2], vertex.v_color[3])

cdef class TileMap:
    '''
    A TileMap holds all tile data for each location of the map grid for each
    layer, and a list of arbitrarily positioned LayerObjects.
    The tiles in this TileMap will be orthogonal.

    Render data for tiles is stored as a contiguous array of TileStructs.
    If the map size is M rows, N columns and L layers then the array dimensions
    are [M][N][L]. Each location (i,j) has a 1D array of size [L] which can be
    interfaced using Tile object. Each TileStruct inside that 1D array is
    interfaced using LayerTile.
    '''

    def __cinit__(self, unsigned int size_x, unsigned int size_y,
                  unsigned int tile_layer_count, unsigned int object_count,
                  MemoryBlock tile_buffer,
                  ModelManager model_manager,
                  AnimationManager animation_manager,
                  str name):
        self.size_x = size_x
        self.size_y = size_y
        self.tile_layer_count = tile_layer_count
        self.object_count = object_count
        self.name = name
        self.model_manager = model_manager
        self.animation_manager = animation_manager

        cdef MemoryBlock tiles_block = MemoryBlock(
            size_x * size_y * tile_layer_count * sizeof(TileStruct),
            tile_layer_count * sizeof(TileStruct), 1)
        tiles_block.allocate_memory_with_buffer(tile_buffer)
        # An old map may have used this memory. Without data it is empty.
        memset(tiles_block.data, 0, tiles_block.real_size)
        self.tiles_block = tiles_block

        cdef MemoryBlock objects_block = MemoryBlock(
            object_count * sizeof(ObjStruct),
            sizeof(ObjStruct), 1)
        objects_block.allocate_memory_with_buffer(tile_buffer)
        memset(objects_block.data, 0, objects_block.real_size)
        self.objects_block = objects_block

    def __dealloc__(self):
        if self.tiles_block is not None:
            self.tiles_block.remove_from_buffer()
            self.tiles_block = None
        if self.objects_block is not None:
            self.objects_block.remove_from_buffer()
            self.objects_block = None

    def get_tile(self, unsigned int i, unsigned int j, bint empty=False):
        '''
        Get a Tile at (i,j) grid position of the tile map from TileStruct array

        Args:
            i (unsigned int): col of the tile

            j (unsigned int): row of the tile

            empty (boolean): Will set NULL to the pointers in all the
            TileStructs if True. Default False.

        Return:
            Tile: contains data of TileStruct array

        '''
        if i >= self.size_x or j >= self.size_y:
            raise IndexError()

        cdef Tile tile = Tile(self.model_manager, self.animation_manager,
                              self.tile_layer_count)
        tile._layers = <TileStruct *> self.tiles_block \
            .get_pointer(i * self.size_y + j)

        cdef TileStruct* tile_data
        if empty:
            for i in range(self.tile_layer_count):
                tile_data = &tile._layers[i]
                tile_data.model = NULL
                tile_data.texkey = 0
                tile_data.animation = NULL

        return tile

    def get_object(self, unsigned int n, bint empty=False):
        '''
        Get nth LayerObject in the map from ObjStruct. Because there is no
        fixed number of objects for each object layer, the objects are one
        big array and they are referenced by that index. The layer value
        is stored in the ObjStruct.

        Args:
            n (unssigned int): index of the object in the list

            empty (boolean): Will set NULL to the pointers in the ObjStructs
            if True. Default False.

        Return:
            LayerObject: containing data of the ObjStruct

        '''
        if n >= self.object_count:
            raise IndexError()

        cdef LayerObject obj = LayerObject(self.model_manager, self.animation_manager)
        obj_data = <ObjStruct *> self.objects_block.get_pointer(n)

        if empty:
            obj_data.model = NULL
            obj_data.texkey = 0
            obj_data.animation = NULL

        obj.obj_pointer = obj_data
        return obj

    def free_memory(self):
        '''
        Gives the memory of the tiles and objects back. The map can't be used
        afterwards.
        '''
        if self.tiles_block is not None:
            self.tiles_block.remove_from_buffer()
            self.tiles_block = None
        if self.objects_block is not None:
            self.objects_block.remove_from_buffer()
            self.objects_block = None

    def get_tile_position(self, unsigned int i, unsigned int j):
        '''
        Calculates the pixel position of the center of the tile
        at (i, j) grid position.

        Args:
            i (unsigned int): col of the tile

            j (unsigned int): row of the tile

        Return:
            (unsigned int, unsigned int): Pixel position of center as x,y
            where x is distance from left edge and y is from top edge.

        '''
        w, h = self.size_on_screen
        tw, th = self.tile_size

        return i * tw + tw / 2, h - j * th - th / 2

    def get_tile_index(self, pixel_x, pixel_y):
        '''
        Calculates the grid position(index) of the tile at a given pixel
        position

        Args:
            pixel_x: horizontal pixel position of tile from left edge

            pixel_y: vertical pixel position of tile from its bottom edge

        Return:
            (unsigned i, unsigned j): col and row of the tile.
        '''
        w, h = self.size_on_screen
        tw, th = self.tile_size

        return int(pixel_x / tw), int((h - pixel_y) / th)

    @property
    def tiles(self):
        '''
        list: 2D list of Tile objects representing every grid grid location on
        the map. The outer list is a list of columns, and every column is a
        list of layer dicts as shown below.

        To set the tile data provide it a 2D list of dicts in the below format,
        where 'i' is the column and 'j' is the row.

        .. code-block:: python

            tiles[i][j] = \
                    [{
                        'model': 'model-name',
                        'texture': 'texture-name',
                        'layer': 1,
                    },
                    {
                        'animation': 'animation-name',
                        'layer': 2,
                    }]

        The 'layer' is zero indexed and layers for which there is no dict in
        this list are left empty.
        '''
        tile_list = []
        for i in range(self.size_x):
            tile_col = []
            for j in range(self.size_y):
                tile_col.append(self.get_tile(i, j))
            tile_list.append(tile_col)
        return tile_list

    @tiles.setter
    def tiles(self, list tiles):
        cdef unsigned int size_x = len(tiles)
        cdef unsigned int size_y = len(tiles[0])
        cdef FrameList frames

        if size_x != self.size_x or size_y != self.size_y:
            raise Exception(
                "Provided tiles list does not match internal size." +
                "Expected %dx%d, got %dx%d" % \
                (self.size_x, self.size_y, size_x, size_y))
        for i in range(size_x):
            for j in range(size_y):
                tile_layers = self.get_tile(i, j, True)
                layer_data = tiles[i][j]

                for data in layer_data:
                    tile = tile_layers.get_layer_tile(data['layer'])
                    if 'animation' in data:
                        frames = self.animation_manager \
                            .animations[data['animation']]
                        tile.animation = data['animation']

                        # Take initial data from first frame
                        tile.texture = frames[0].texture
                        tile.model = frames[0].model
                    else:
                        tile.texture = data['texture']
                        tile.model = data['model']

    @property
    def objects(self):
        '''
        list: 2D list of LayerObjects on the map, separated by layer. To set
        data for these pass a 2D list of dicts of the format

        .. code-block:: python

            objects[layer] = \
                    [{
                        'model': 'model-name',
                        'texture': texture-name',
                        'position': (x, y)
                    }]
        '''
        cdef unsigned int layer_size
        cdef unsigned int pos
        cdef LayerObject obj

        objs = []
        for i in range(self.obj_layer_count):
            obj_layer = []
            layer_size = (self._obj_layers_index[i + 1] -
                          self._obj_layers_index[i])

            for j in range(layer_size):
                pos = self._obj_layers_index[i] + j
                obj = self.get_object(pos)
                obj.layer = i + self.tile_layer_count
                obj_layer.append(obj)

            objs.append(obj_layer)
        return objs

    @objects.setter
    def objects(self, list objs):
        cdef unsigned int layers = len(objs)
        cdef unsigned int obj_count = 0
        cdef LayerObject obj

        self._obj_layers_index = []

        for i in range(layers):
            self._obj_layers_index.append(obj_count)

            for obj_data in objs[i]:
                obj = self.get_object(obj_count, True)
                if 'animation' in obj_data:
                    frames = self.animation_manager \
                        .animations[obj_data['animation']]
                    obj.animation = obj_data['animation']

                    # Take initial data from first frame
                    obj.texture = frames[0].texture
                    obj.model = frames[0].model
                else:
                    if 'texture' in obj_data:
                        obj.texture = obj_data['texture']
                    obj.model = obj_data['model']
                obj.position = obj_data['position']
                obj.layer = i + self.tile_layer_count

                obj_count += 1
        self.obj_layer_count = layers
        self._obj_layers_index.append(obj_count)

    @property
    def z_index_map(self):
        '''
        list: List of ints which maps layer index of tiles and objects to z
        index i.e. render order for that layer. While initialising entities
        from this TileMap use this z_index_map to get which system to add the
        entity to given the layer index. Values till tile_layer_count
        correspond to tile layers and after that to object layers.
        '''
        return self._z_index_map

    @z_index_map.setter
    def z_index_map(self, list value):
        self._z_index_map = value

    @property
    def size(self):
        '''tuple: Size of the grid i.e. (rows, cols)'''
        return (self.size_x, self.size_y)

    @property
    def size_on_screen(self):
        '''tuple: Size in pixels when displayed on the screen'''
        sx, sy = self.size_x, self.size_y
        tw, th = self.tile_size_x, self.tile_size_y

        return (sx * tw, sy * th)

    @property
    def tile_size(self):
        '''tuple: Size in pixels of one tile image'''
        return (self.tile_size_x, self.tile_size_y)

    @tile_size.setter
    def tile_size(self, tuple value):
        self.tile_size_x = value[0]
        self.tile_size_y = value[1]

    @property
    def name(self):
        '''str: Name of this TileMap'''
        return self.name

cdef class StaggeredTileMap(TileMap):
    '''
    StaggeredTileMap is a subclass of TileMap which is used for isometric
    staggered tile maps. It overrides the get_tile_position function
    and size_on_screen property because they are calculated differently
    for staggered tiles.

    Staggered tiles are arranged like this:

    .. code-block:: python

        ---------
         ---------
        ---------
         ---------

        or

        | | | |
        |||||||
        |||||||
        |||||||
        |||||||
         | | |
    '''
    def get_tile_position(self, i, j):
        '''Overrides TileMap's get_tile_position for staggered tiles.'''
        w, h = self.size_on_screen
        tw, th = self.tile_size
        sa = self._stagger_axis
        si = self._stagger_index

        if sa:
            # Staggered along x axis

            y = h - (j * th + th)
            x = (i * tw) / 2 + tw / 2

            # If tile's x index matches the stagger index
            # it needs to be shifted down on the y axis
            if si != ((i + 1) % 2 == 0):
                y -= th / 2
        else:
            # Staggered along y axis

            y = h - ((j * th) / 2 + th)
            x = i * tw + tw / 2

            # If tile's y index matches the stagger index
            # it needs to be shifted right on the x axis
            if si != ((j + 1) % 2 == 0):
                x += tw / 2

        return x, y

    def get_tile_index(self, pixel_x, pixel_y):
        '''Overrides TileMap's get_tile_index for staggered tiles.'''
        w, h = self.size_on_screen
        tw, th = self.tile_size
        sa = self._stagger_axis
        si = self._stagger_index

        m = float(th) / tw  # positive slope of the tile sides
        col_shifted = int((pixel_x - tw / 2) / tw)
        col_non_shifted = int(pixel_x / tw)
        row_shifted = int((h - pixel_y - th / 2) / th)
        row_non_shifted = int((h - pixel_y) / th)

        # Here g and r in the name signifies green and red
        # as the two kinds of boxes for separation.
        rel_x_g = abs(pixel_x - col_non_shifted * tw)

        if si:
            rel_y_g = abs(h - pixel_y - row_shifted * th - 1.5 * th)
        else:
            rel_y_g = abs(h - pixel_y - row_non_shifted * th - th)

        # checking whether the point (pixel_x, pixel_y) lies inside the
        # tile by using the line equations of the four bounding lines.
        if (rel_y_g >= m * rel_x_g - th / 2
                and rel_y_g <= (-1) * m * rel_x_g + 3 * (th / 2)
                and rel_y_g <= m * rel_x_g + th / 2
                and rel_y_g >= (-1) * m * rel_x_g + th / 2):
            if sa:
                row = row_shifted if si else row_non_shifted
                col = col_non_shifted * 2
            else:
                col = col_non_shifted
                row = row_shifted * 2 + 1 if si else row_non_shifted * 2

        # Otherwise it is in a red tile, or outside every tile at the edge of
        # the map.
        else:
            if sa:
                row = row_non_shifted if si else row_shifted
                col = col_shifted * 2 + 1
            else:
                col = col_shifted
                row = row_non_shifted * 2 if si else row_shifted * 2 + 1

        return col, row

    @property
    def size_on_screen(self):
        '''
        (unsigned int, unsigned int): Size in pixels of the whole map. Includes
        the half tile by which every other row or column is shifted.
        '''
        sx, sy = self.size_x, self.size_y
        tw, th = self.tile_size_x, self.tile_size_y
        sa = self._stagger_axis

        if sa:  # x axis
            return ((sx - 1) * tw / 2 + tw,
                    sy * th + th / 2)
        else:  # y axis
            return (sx * tw + tw / 2,
                    (sy - 1) * th / 2 + th)

    @property
    def stagger_index(self):
        '''
        str: Indicates whether to shift even or odd tiles while staggering. Can
        take value 'even' or 'odd.
        '''
        return 'even' if self._stagger_index else 'odd'

    @stagger_index.setter
    def stagger_index(self, str value):
        self._stagger_index = value == 'even'

    @property
    def stagger_axis(self):
        '''
        boolean: Whether to stagger along x or y axis. Can take values 'x' and
        'y'.
        '''
        return 'x' if self._stagger_axis else 'y'

    @stagger_axis.setter
    def stagger_axis(self, str value):
        self._stagger_axis = value == 'x'

cdef class HexagonalTileMap(StaggeredTileMap):
    '''
    HexagonalTileMap is for hexagonal tiles. Hexagonal tiles are like isometric
    tiles but with an extra flat length along width or height. They are also
    arranged in the staggered format.
    '''
    def get_tile_position(self, i, j):
        '''Overrides TileMap's get_tile_position for hexagonal tiles.'''
        w, h = self.size_on_screen
        tw, th = self.tile_size
        sa = self._stagger_axis
        si = self._stagger_index
        ts = self.hex_side_length

        if sa:
            y = h - (j * th + th / 2)
            x = (i * (tw + ts)) / 2 + tw / 2

            if si != ((i + 1) % 2 == 0):
                y -= th / 2
        else:
            y = h - ((j * (th + ts)) / 2 + th / 2)
            x = i * tw + tw / 2

            if si != ((j + 1) % 2 == 0):
                x += tw / 2

        return x, y

    def get_tile_index(self, pixel_x, pixel_y):
        '''Overrides TileMap's get_tile_index for hexagonal tiles.'''
        w, h = self.size_on_screen
        tw, th = self.tile_size
        sa = self._stagger_axis
        si = self._stagger_index
        ts = self.hex_side_length

        if sa:
            c = (tw - ts) / 2
            m = float(th / 2) / c
            col_shifted = int((pixel_x - ts - c) / (tw + ts))
            col_non_shifted = int(pixel_x / (tw + ts))

            row_shifted = int((h - pixel_y - th / 2) / th)
            row_non_shifted = int((h - pixel_y) / th)

            rel_x_g = abs(pixel_x - col_non_shifted * (tw + ts))
            rel_x_r = abs(pixel_x - col_shifted * (tw + ts) - (ts + c))

            if si:
                rel_y_g = abs(h - pixel_y - row_shifted * th - 1.5 * th)
                rel_y_r = abs(h - pixel_y - row_non_shifted * th - th)
            else:
                rel_y_r = abs(h - pixel_y - row_shifted * th - 1.5 * th)
                rel_y_g = abs(h - pixel_y - row_non_shifted * th - th)

            # check if the pixel (pixel_x, pixel_y) lies inside the tile by
            # using the line equations of all bounding sides.
            if (rel_y_g >= m * rel_x_g - m * (ts + c)
                    and rel_y_g <= (-1) * m * rel_x_g + th + m * (ts + c)
                    and rel_y_g <= th and rel_y_g >= 0
                    and rel_y_g <= m * rel_x_g + th / 2
                    and rel_y_g >= (-1) * m * rel_x_g + th / 2):
                col = col_non_shifted * 2
                row = row_shifted if si else row_non_shifted

            else:
                col = col_shifted * 2 + 1
                row = row_non_shifted if si else row_shifted

        else:
            c = (th - ts) / 2
            m = float(c) / (tw / 2)
            col_shifted = int((pixel_x - tw / 2) / tw)
            col_non_shifted = int(pixel_x / tw)
            row_non_shifted = int((h - pixel_y) / (th + ts))
            row_shifted = int((h - pixel_y - (ts + c)) / (th + ts))

            rel_y_g = abs(h - pixel_y - row_non_shifted * (th + ts) - (th + ts))
            rel_y_r = abs(h - pixel_y - (row_shifted + 1) * (th + ts) - (ts + c))

            if si:
                rel_x_g = abs(pixel_x - tw / 2 - col_shifted * tw)
                rel_x_r = abs(pixel_x - col_non_shifted * tw)
            else:
                rel_x_g = abs(pixel_x - col_non_shifted * tw)
                rel_x_r = abs(pixel_x - tw / 2 - col_shifted * tw)

            if (rel_y_g >= -1 * m * rel_x_g + (ts + c)
                    and rel_y_g >= m * rel_x_g + (ts - c)
                    and rel_y_g <= m * rel_x_g + (2 * ts + c)
                    and rel_y_g <= -1 * m * rel_x_g + (2 * ts + 3 * c)):
                col = col_shifted if si else col_non_shifted
                row = row_non_shifted * 2

            else:
                col = col_non_shifted if si else col_shifted
                row = row_shifted * 2 + 1

        return col, row

    @property
    def size_on_screen(self):
        '''
        (unsigned int, unsigned int): Size in pixels of the whole map, for
        hexagonal tiles.
        '''
        sx, sy = self.size_x, self.size_y
        tw, th = self.tile_size_x, self.tile_size_y
        sa = self._stagger_axis
        ts = self.hex_side_length

        if sa:
            return ((sx - 1) * (tw + ts) / 2 + tw,
                    sy * th + th / 2)
        else:
            return (sx * tw + tw / 2,
                    (sy - 1) * (th + ts) / 2 + th)

    @property
    def hex_side_length(self):
        '''
        unsigned int: The side length of the hexagon in the tile. This turns
        out to be the same as considering an isometric tile lengthened along
        width/height. The extra length makes one side of the hexagon.
        '''
        return self.hex_side_length

    @hex_side_length.setter
    def hex_side_length(self, unsigned int value):
        self.hex_side_length = value

cdef class IsometricTileMap(TileMap):
    '''
    IsometricTileMap is used to display isometric tiles in the isometric
    projection layout. It is a subclass of TileMap with different
    get_tile_position and size_on_screen.
    '''
    def get_tile_position(self, i, j):
        '''Overrides TileMap's get_tile_position for isometric tiles.'''
        w, h = self.size_on_screen
        tw, th = self.tile_size

        x, y = ((i - j) * tw / 2,
                (i + j) * th / 2)

        x += w / 2
        y = h - th - y

        return x, y

    def get_tile_index(self, pixel_x, pixel_y):
        '''Overrides TileMap's get_tile_index for isometric tiles.'''
        w, h = self.size_on_screen
        tw, th = self.tile_size

        m = float(th) / tw
        cos = 1 / math.sqrt(1 + m * m)
        sin = math.sqrt(1 - cos * cos)
        side = th / (2 * sin)

        pixel_y = h - pixel_y
        pixel_x -= w / 2

        # changed the co-ordinates from x-y to co-ordinates parallel to the
        # sides of isometric tile with new_u and new_v as new co-ordinates.
        new_u = (pixel_x / (2 * cos) + pixel_y / (2 * sin))
        new_v = (pixel_y / (2 * sin) - pixel_x / (2 * cos))

        col = int(new_u / side)
        row = int(new_v / side)

        return col, row

    @property
    def size_on_screen(self):
        '''
        (unsigned int, unsigned int): Size in pixels of the whole map, for
        isometric tiles.
        '''
        s = max(self.size_x, self.size_y)
        tw, th = self.tile_size_x, self.tile_size_y

        return s * tw, s * th
