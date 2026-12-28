"""Maps: where the tiles are, and loading files from Tiled."""
import pathlib

import pytest
import tmx
from conftest import ASSETS
from kivent_core.managers.resource_managers import texture_manager
from kivent_maps import map_utils

MAPS = ['orthogonal', 'isometric', 'isometric_staggered', 'hexagonal']


@pytest.fixture
def world(make_world, picture):
    world = make_world('position', 'color', 'tile_map')
    for name in ('grass', 'stone'):
        world.gameworld.model_manager.load_textured_rectangle(
            'vertex_format_4f', 10, 10, picture, name)
    return world


@pytest.fixture
def make_map(world, picture):
    def make_map(columns, rows, orientation='orthogonal', layers=1,
                 name='map', tile_size=(20, 10), **options):
        manager = world.gameworld.managers['map_manager']
        manager.load_map(name, columns, rows, tile_layers=layers,
                         orientation=orientation, **options)
        tile_map = manager.maps[name]
        tile_map.tile_size = tile_size
        return tile_map
    return make_map


def tiles(picture, columns, rows, *models):
    """The same tile everywhere, with one model for each layer"""
    return [[[{'model': model, 'texture': picture, 'layer': layer}
              for layer, model in enumerate(models) if model]
             for _ in range(rows)] for _ in range(columns)]


def names(tile):
    return [(each.layer, each.model) for each in tile.layers]


def test_positions(make_map):
    """The first tile is at the top left"""
    tile_map = make_map(4, 3)
    assert tile_map.size == (4, 3)
    assert tile_map.size_on_screen == (80, 30)
    assert tile_map.get_tile_position(0, 0) == (10, 25)
    assert tile_map.get_tile_position(3, 2) == (70, 5)
    assert tile_map.get_tile_index(1, 29) == (0, 0)
    assert tile_map.get_tile_index(79, 1) == (3, 2)


@pytest.mark.parametrize('columns, rows', [(5, 4), (4, 5), (6, 6)])
@pytest.mark.parametrize('axis, index', [
    ('x', 'odd'), ('x', 'even'), ('y', 'odd'), ('y', 'even')])
@pytest.mark.parametrize('orientation', [
    'orthogonal', 'staggered', 'hexagonal', 'isometric'])
def test_position_and_back(make_map, orientation, axis, index, columns, rows):
    tile_map = make_map(columns, rows, orientation, tile_size=(40, 20))
    if orientation in ('staggered', 'hexagonal'):
        tile_map.stagger_axis, tile_map.stagger_index = axis, index
    if orientation == 'hexagonal':
        tile_map.hex_side_length = 10
    # Staggered and isometric pictures are higher than their tile, so
    # their middle is above it: on the lower edge, half a tile further down
    up = 10 if orientation in ('staggered', 'isometric') else 0
    wrong = {}
    for i in range(columns):
        for j in range(rows):
            x, y = tile_map.get_tile_position(i, j)
            found = tile_map.get_tile_index(x, y + up)
            if found != (i, j):
                wrong[i, j] = found
    assert wrong == {}


def test_tiles(make_map, picture):
    tile_map = make_map(3, 2, layers=2)
    data = tiles(picture, 3, 2, 'grass', None)
    data[2][1].append({'model': 'stone', 'texture': picture, 'layer': 1})
    tile_map.tiles = data
    assert names(tile_map.get_tile(0, 0)) == [(0, 'grass')]
    assert names(tile_map.get_tile(2, 1)) == [(0, 'grass'), (1, 'stone')]
    assert tile_map.get_tile(2, 1).layers[1].texture == picture
    assert len(tile_map.tiles), len(tile_map.tiles[0]) == (3, 2)


def test_new_tiles_replace_the_old_ones(make_map, picture):
    tile_map = make_map(3, 2, layers=2)
    tile_map.tiles = tiles(picture, 3, 2, 'grass', 'stone')
    tile_map.tiles = tiles(picture, 3, 2, 'stone', None)
    assert names(tile_map.get_tile(1, 1)) == [(0, 'stone')]


def test_new_map_is_empty(make_map, world, picture):
    """Also if it gets the memory of an old one"""
    make_map(3, 2, layers=2).tiles = tiles(picture, 3, 2, 'grass', 'stone')
    make_map(3, 2, layers=2)
    tile_map = make_map(3, 2, layers=2)
    assert {tuple(names(tile_map.get_tile(i, j)))
            for i in range(3) for j in range(2)} == {()}


@pytest.mark.parametrize('i, j', [(3, 0), (0, 2), (3, 2), (100, 0)])
def test_tile_outside(make_map, i, j):
    with pytest.raises(IndexError):
        make_map(3, 2).get_tile(i, j)


def test_wrong_number_of_tiles(make_map, picture):
    with pytest.raises(Exception, match='3x2, got 2x2'):
        make_map(3, 2).tiles = tiles(picture, 2, 2, 'grass')


def test_unknown_orientation(make_map):
    with pytest.raises(ValueError, match='round'):
        make_map(3, 2, 'round')


def test_objects(make_map, picture):
    tile_map = make_map(3, 2, object_count=3, objects=[
        [{'model': 'grass', 'texture': picture, 'position': (1, 2)}],
        [{'model': 'stone', 'texture': picture, 'position': (3, 4)},
         {'model': 'grass', 'texture': picture, 'position': (5, 6)}]])
    assert [[(each.model, each.position, each.layer) for each in layer]
            for layer in tile_map.objects] == [
        [('grass', (1, 2), 1)],
        [('stone', (3, 4), 2), ('grass', (5, 6), 2)]]
    with pytest.raises(IndexError):
        tile_map.get_object(3)


@pytest.fixture
def clean_up():
    """Pictures that have to go, because the next map may use them too"""
    pictures = []
    yield pictures
    for name in pictures:
        texture_manager.unload_texture(name)


@pytest.mark.parametrize('name', MAPS)
def test_file_from_tiled(make_world, clean_up, name):
    """Every tile and every object of the file is an entity"""
    path = str(ASSETS / 'maps' / f'{name}.tmx')
    file = tmx.TileMap.load(path)
    expected = 0
    for layer in file.layers:
        if isinstance(layer, tmx.Layer):
            expected += sum(tile.gid > 0 for tile in layer.tiles)
        else:
            expected += len(layer.objects)

    shader = str(ASSETS / 'glsl' / 'positionshader.glsl')
    drawing = {'zones': ['general'], 'shader_source': shader}
    for tileset in file.tilesets:
        clean_up.append(pathlib.Path(tileset.image.source).name)
    names = []

    def add_layers(gameworld):
        renderers, animators = map_utils.load_map_systems(
            len(file.layers), gameworld, dict(drawing),
            {'zones': ['general']}, dict(drawing))
        names.extend(renderers + animators)
        return renderers + animators

    world = make_world('position', 'color', 'tile_map', general=6000,
                       before_start=add_layers)
    assert map_utils.parse_tmx(path, world.gameworld) == name
    tile_map = world.gameworld.managers['map_manager'].maps[name]
    assert tile_map.size == (file.width, file.height)
    map_utils.init_entities_from_map(tile_map, world.gameworld.init_entity)
    assert world.count == expected

    # Look at one tile: is it the one from the file, in the right place?
    layer = file.layers[0]
    n = next(n for n, tile in enumerate(layer.tiles) if tile.gid > 0)
    column, row = n % file.width, n // file.width
    first = tile_map.get_tile(column, row).layers[0]
    assert first.texture == f'tile_{layer.tiles[n].gid}' or first.animation
    entity = next(each for each in world.having('tile_map')
                  if each.tile_map.pos == (column, row))
    assert entity.position.pos == pytest.approx(
        tile_map.get_tile_position(column, row))


@pytest.mark.parametrize('margin, spacing, extra', [
    (0, 0, 0), (0, 2, 0), (3, 0, 0), (3, 2, 0), (0, 0, 5), (3, 2, 5)])
def test_place_in_the_picture(tmp_path, margin, spacing, extra):
    """The margin is around all tiles, and the spacing is between them"""
    width = 2 * margin + 3 * 16 + 2 * spacing + extra
    height = 2 * margin + 2 * 10 + spacing + extra
    (tmp_path / 'map.tmx').write_text(f'''<?xml version="1.0"?>
<map version="1.0" orientation="orthogonal" width="1" height="1"
     tilewidth="16" tileheight="10">
 <tileset firstgid="1" name="t" tilewidth="16" tileheight="10"
          margin="{margin}" spacing="{spacing}">
  <image source="t.png" width="{width}" height="{height}"/>
 </tileset>
 <layer name="l" width="1" height="1"><data encoding="csv">6</data></layer>
</map>''')
    file = tmx.TileMap.load(str(tmp_path / 'map.tmx'))
    found = {}
    map_utils._load_tilesets(
        file.tilesets, set(range(1, 7)),
        lambda atlas, *args: [found.update(each) for each in atlas.values()],
        lambda *args: None, lambda *args: None)
    # The first one is at the top left, but textures count from the bottom
    assert {name: tuple(place) for name, place in found.items()} == {
        f'tile_{1 + column + 3 * row}': (
            margin + column * (16 + spacing),
            height - margin - 10 - row * (10 + spacing), 16, 10)
        for row in range(2) for column in range(3)}
