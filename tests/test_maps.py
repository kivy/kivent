"""Maps: where the tiles are, and loading files from Tiled."""
import pathlib

import pytest
import tmx
from conftest import ASSETS
from kivy.graphics.texture import Texture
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
    gid = layer.tiles[n].gid
    assert first.texture == f'{path}/tile_{gid}' or first.animation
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


RED, GREEN, BLUE = (255, 0, 0, 255), (0, 255, 0, 255), (0, 0, 255, 255)


def save_picture(path, *colors):
    """One tile of 16 x 16 for every color, next to each other"""
    path.parent.mkdir(exist_ok=True)
    texture = Texture.create(size=(16 * len(colors), 16))
    row = b''.join(bytes(color) * 16 for color in colors)
    texture.blit_buffer(row * 16, colorfmt='rgba')
    texture.save(str(path))


def save_map(path, picture, gids, columns, extra='', objects=''):
    """A map with one row of tiles"""
    path.parent.mkdir(exist_ok=True)
    path.write_text(f'''<?xml version="1.0"?>
<map version="1.0" orientation="orthogonal" width="{len(gids)}" height="1"
     tilewidth="16" tileheight="16">
 <tileset firstgid="1" name="t" tilewidth="16" tileheight="16">
  <image source="{picture}" width="{16 * columns}" height="16"/>{extra}
 </tileset>
 <layer name="l" width="{len(gids)}" height="1">
  <data encoding="csv">{",".join(map(str, gids))}</data>
 </layer>{objects}
</map>''')
    return str(path)


@pytest.fixture
def map_world(make_world):
    """A world that can show the maps of save_map"""
    before = set(texture_manager.loaded_textures)
    shader = str(ASSETS / 'glsl' / 'positionshader.glsl')
    drawing = {'zones': ['general'], 'shader_source': shader}

    def add_layers(gameworld):
        renderers, animators = map_utils.load_map_systems(
            2, gameworld, dict(drawing), {'zones': ['general']}, dict(drawing))
        return renderers + animators

    yield make_world('position', 'color', 'tile_map',
                     before_start=add_layers)
    for name in texture_manager.loaded_textures:
        # The pictures, and with them their tiles
        if name not in before and name in texture_manager.loaded_textures:
            key = texture_manager.get_texkey_from_name(name)
            if texture_manager.get_groupkey_from_texkey(key) == key:
                texture_manager.unload_texture(name)


def load(world, path):
    """Load a map, and return the entities of its tiles"""
    name = map_utils.parse_tmx(path, world.gameworld)
    before = {each.entity_id for each in world.having('position')}
    tile_map = world.gameworld.managers['map_manager'].maps[name]
    map_utils.init_entities_from_map(tile_map, world.gameworld.init_entity)
    return [each for each in world.having('position')
            if each.entity_id not in before]


def looks(world, entities, layer=0):
    """The color that each entity really shows: its picture, at the place
    that its model says"""
    result = []
    for entity in entities:
        shown = getattr(entity, f'map_layer{layer}')
        key = texture_manager.get_texkey_from_name(shown.texture_key)
        texture = texture_manager.get_texture(
            texture_manager.get_groupkey_from_texkey(key))
        model = shown.model
        uvs = [model[i].uvs for i in range(4)]
        x = sum(u for u, v in uvs) / 4 * texture.width
        result.append(tuple(texture.get_region(int(x), 8, 1, 1).pixels))
    return result


def test_two_maps_with_the_same_picture(map_world, tmp_path):
    save_picture(tmp_path / 'tiles.png', RED, GREEN, BLUE)
    first = load(map_world, save_map(
        tmp_path / 'one.tmx', 'tiles.png', [1, 2], 3))
    pictures = len(texture_manager.loaded_textures)
    second = load(map_world, save_map(
        tmp_path / 'two.tmx', 'tiles.png', [3, 1], 3))
    assert looks(map_world, first) == [RED, GREEN]
    assert looks(map_world, second) == [BLUE, RED]
    # Only the two tiles are new: the picture is in the memory once
    assert len(texture_manager.loaded_textures) == pictures + 2


def test_two_maps_with_different_pictures(map_world, tmp_path):
    """Both have a tile 1, but it doesn't look the same"""
    save_picture(tmp_path / 'red.png', RED, GREEN)
    save_picture(tmp_path / 'blue.png', BLUE)
    first = load(map_world, save_map(
        tmp_path / 'one.tmx', 'red.png', [1, 2], 2))
    second = load(map_world, save_map(
        tmp_path / 'two.tmx', 'blue.png', [1], 1))
    assert looks(map_world, first) == [RED, GREEN]
    assert looks(map_world, second) == [BLUE]
    # Also for the entities that are made later
    again = map_world.gameworld.managers['map_manager'].maps['one']
    assert again.get_tile(0, 0).layers[0].texture.endswith('one.tmx/tile_1')


def test_same_file_names_in_two_folders(map_world, tmp_path):
    save_picture(tmp_path / 'forest' / 'tiles.png', GREEN)
    save_picture(tmp_path / 'lava' / 'tiles.png', RED)
    first = load(map_world, save_map(
        tmp_path / 'forest' / 'map.tmx', 'tiles.png', [1], 1))
    second = load(map_world, save_map(
        tmp_path / 'lava' / 'map.tmx', 'tiles.png', [1], 1))
    assert looks(map_world, first) == [GREEN]
    assert looks(map_world, second) == [RED]


def test_load_a_map_again(map_world, tmp_path):
    """For example to start the level again"""
    save_picture(tmp_path / 'tiles.png', RED, GREEN)
    water = """
  <tile id="0"><animation>
   <frame tileid="0" duration="100"/><frame tileid="1" duration="100"/>
  </animation></tile>"""
    path = save_map(tmp_path / 'one.tmx', 'tiles.png', [1, 2], 2, water)
    first = load(map_world, path)
    pictures = texture_manager.loaded_textures
    animations = map_world.gameworld.animation_manager.animations
    name = f'{path}/animation_tile_1'
    old = animations[name]
    second = load(map_world, path)
    assert texture_manager.loaded_textures == pictures
    # The entities of the first time still read this memory
    assert animations[name] is old
    assert looks(map_world, first) == looks(map_world, second) == [RED, GREEN]
    map_world.run(.15)
    assert looks(map_world, first) == looks(map_world, second) == [
        GREEN, GREEN]


def test_unload_the_picture(map_world, tmp_path):
    """All tiles of all maps go with it, and it can be loaded again"""
    save_picture(tmp_path / 'tiles.png', RED, GREEN)
    before = texture_manager.loaded_textures
    paths = [save_map(tmp_path / name, 'tiles.png', [1, 2], 2)
             for name in ('one.tmx', 'two.tmx')]
    for path in paths:
        map_utils.parse_tmx(path, map_world.gameworld)
    texture_manager.unload_texture('tiles.png')
    assert texture_manager.loaded_textures == before
    save_picture(tmp_path / 'tiles.png', BLUE, GREEN)
    assert looks(map_world, load(map_world, paths[0])) == [BLUE, GREEN]


def test_shapes_and_pictures_on_two_maps(map_world, tmp_path):
    """Every map has its own objects, also if they have the same number"""
    save_picture(tmp_path / 'tiles.png', RED)
    found = []
    for name, size in ('one', 10), ('two', 30):
        entities = load(map_world, save_map(
            tmp_path / f'{name}.tmx', 'tiles.png', [1] * 5, 1, objects=f"""
 <objectgroup name="o" width="5" height="1">
  <object id="1" x="0" y="0" width="{size}" height="{size}"/>
 </objectgroup>"""))
        model = entities[-1].map_layer1_polygons.model
        found.append(max(model[i].pos[0] for i in range(4)))
    assert found == [5, 15]


def test_size_of_picture_objects(map_world, tmp_path):
    """The same picture, small and big. Tiled gives the lower left corner,
    counted from the top."""
    save_picture(tmp_path / 'tiles.png', RED)
    entities = load(map_world, save_map(
        tmp_path / 'one.tmx', 'tiles.png', [1] * 5, 1, objects="""
 <objectgroup name="o" width="5" height="1">
  <object id="1" gid="1" x="0" y="16" width="16" height="16"/>
  <object id="2" gid="1" x="20" y="16" width="40" height="60"/>
 </objectgroup>"""))
    assert [each.position.pos for each in entities[-2:]] == [
        (8, 8), (40, 30)]


def test_objects_that_stick_out(map_world, tmp_path):
    """Tiled lets you put objects over the edge of the map"""
    save_picture(tmp_path / 'tiles.png', RED)
    entities = load(map_world, save_map(
        tmp_path / 'one.tmx', 'tiles.png', [1] * 5, 1, objects="""
 <objectgroup name="o" width="5" height="1">
  <object id="1" gid="1" x="-20" y="5" width="16" height="16"/>
  <object id="2" x="-20" y="-8" width="11" height="10"/>
 </objectgroup>"""))
    assert [each.position.pos for each in entities[-2:]] == [
        (-12, 19), (-14.5, 19)]


def test_atlas_file_twice(tmp_path):
    save_picture(tmp_path / 'atlas-0.png', RED, GREEN)
    for name, content in (
            ('a', '{"atlas-0.png": {"red": [0, 0, 16, 16]}}'),
            ('b', '{"atlas-0.png": {"green": [16, 0, 16, 16]}}')):
        (tmp_path / f'{name}.atlas').write_text(content)
    first = texture_manager.load_atlas(str(tmp_path / 'a.atlas'))
    assert texture_manager.load_atlas(str(tmp_path / 'a.atlas')) == first
    second = texture_manager.load_atlas(str(tmp_path / 'b.atlas'))
    group = texture_manager.get_groupkey_from_texkey
    assert group(first['red']) == group(second['green'])
    texture_manager.unload_texture('atlas-0.png')
    assert not {'red', 'green'} & set(texture_manager.loaded_textures)
