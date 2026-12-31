"""Shadows of walls and things, and things that are lit as a whole."""
import pytest
from kivent_core.managers.resource_managers import texture_manager
from kivy.graphics.texture import Texture

from conftest import FRAME
from test_lighting import Scene, near

WIDTH, HEIGHT = 20, 40


@pytest.fixture
def scene(make_world):
    """A gray ground, and things that are 20 wide and 40 high"""
    scene = Scene(make_world, 'color', 'renderer', 'blocker', 'shadow', 'lit')
    if 'thing' not in texture_manager.loaded_textures:
        texture = Texture.create(size=(WIDTH, HEIGHT))
        texture.blit_buffer(b'\xff' * WIDTH * HEIGHT * 4, colorfmt='rgba')
        texture_manager.load_texture('thing', texture)
    scene.world.gameworld.model_manager.load_textured_rectangle(
        'vertex_format_4f', WIDTH, HEIGHT, 'thing', 'thing')
    # Only the ground is looked at
    scene.world.gameworld.canvas.remove(scene.world['renderer'].canvas)
    return scene


def thing(scene, x=200, y=200, **shadow):
    return scene.world.add(
        position=(x, y), renderer={'texture': 'thing', 'model_key': 'thing'},
        shadow=shadow)


def bright(scene, x, y):
    return scene.look(x, y)[0]


def test_a_blocker_makes_it_dark_behind_it(scene):
    scene.add(200, 200, radius=150, shadows=True)
    before = bright(scene, 290, 200)
    scene.world.add(position=(240, 200), blocker={'width': 10, 'height': 30})
    assert before > 20
    assert bright(scene, 290, 200) == 0
    assert abs(bright(scene, 110, 200) - before) <= 2


def test_a_light_without_shadows_shines_through(scene):
    scene.add(200, 200, radius=150)
    before = bright(scene, 290, 200)
    scene.world.add(position=(240, 200), blocker={'width': 10, 'height': 30})
    assert bright(scene, 290, 200) == before


def test_softness(scene):
    """There is a place that is neither dark nor bright"""
    scene.add(200, 200, radius=150, shadows=True)
    scene.world.add(position=(230, 220), blocker={'width': 10, 'height': 40})
    # It ends at y = 200, so the border of the shadow is there
    places = range(190, 211, 2)
    sharp = [bright(scene, 290, y) for y in places]
    scene.light.softness = 1
    soft = [bright(scene, 290, y) for y in places]
    assert len(set(soft)) > len(set(sharp)) + 3


@pytest.mark.parametrize('dx, dy', [(1, 0), (-1, 0), (0, 1), (0, -1),
                                    (.7, .7), (-.7, -.7), (.7, -.7)])
def test_the_shadow_is_at_both_feet(scene, dx, dy):
    """The lower corners are at (190, 180) and (210, 180)"""
    scene.world['shadow'].blur = 0
    scene.add(200 - 80 * dx, 180 - 80 * dy, radius=300, shadows=True)

    def look():
        # From the side, one foot is a bit in front of the other one
        return [min(bright(scene, x + 6 * dx, 180 + 6 * dy + more)
                    for more in (-3, 0, 3)) for x in (194, 206)]

    before = look()
    thing(scene)
    after = look()
    assert all(a < .7 * b for a, b in zip(after, before))


def test_a_shape_is_shorter_near_the_light(scene):
    light = scene.add(200, 280, radius=300, shadows=True, height=80)
    thing(scene)
    far_end = (200, 150)
    # 100 away: 40 * 100 / 80 is 50 long
    assert bright(scene, *far_end) < 60
    scene.world.gameworld.entities[light.entity_id].position.y = 210
    # 30 away: only 15 long
    assert bright(scene, *far_end) > 100


def test_a_beam_is_as_long_as_the_light(scene):
    scene.add(200, 230, radius=200, shadows=True)
    places = [(200, 170), (200, 120), (200, 80)]
    entity = thing(scene, kind='beam')
    assert [bright(scene, *place) for place in places] == [0, 0, 0]
    entity.shadow.kind = 'shape'
    assert bright(scene, 200, 80) > 10


def test_pictures_from_two_files(scene):
    """Each shadow has the shape of its own picture"""
    texture = Texture.create(size=(WIDTH, HEIGHT))
    # Only the left half is there
    texture.blit_buffer((b'\xff' * 40 + b'\0' * 40) * HEIGHT, colorfmt='rgba')
    if 'half' not in texture_manager.loaded_textures:
        texture_manager.load_texture('half', texture)
    scene.world.gameworld.model_manager.load_textured_rectangle(
        'vertex_format_4f', WIDTH, HEIGHT, 'half', 'half')
    scene.world['shadow'].blur = 0
    scene.light.darkness = (1, 1, 1)
    ground = bright(scene, 105, 175)
    scene.world['shadow'].sun = (0, -1)
    thing(scene, 100, 200)
    scene.world.add(
        position=(300, 200),
        renderer={'texture': 'half', 'model_key': 'half'}, shadow={})
    dark = [bright(scene, x, 170) < ground - 30 for x in (95, 105, 295, 305)]
    assert dark == [True, True, True, False]


def test_the_kind(scene):
    assert thing(scene).shadow.kind == 'shape'
    entity = thing(scene, kind='beam')
    assert entity.shadow.kind == 'beam'
    with pytest.raises(ValueError):
        entity.shadow.kind = 'round'
    with pytest.raises(ValueError):
        thing(scene, kind='round')


def test_off_and_removed(scene):
    scene.add(200, 230, radius=200, shadows=True)
    before = bright(scene, 200, 170)
    for kind in ('shape', 'beam'):
        entity = thing(scene, kind=kind)
        assert bright(scene, 200, 170) < before - 30
        entity.shadow.on = False
        assert bright(scene, 200, 170) == before
        entity.shadow.on = True
        scene.world.gameworld.remove_entity(entity.entity_id)
        scene.world.gameworld.update(FRAME)
        assert bright(scene, 200, 170) == before


def test_own_light_makes_no_own_beam(scene):
    before = scene.add(200, 230, radius=200, shadows=True)
    wanted = bright(scene, 200, 150)
    scene.world.gameworld.remove_entity(before.entity_id)
    scene.world.add(
        position=(200, 200),
        renderer={'texture': 'thing', 'model_key': 'thing'},
        shadow={'kind': 'beam'},
        light={'radius': 200, 'shadows': True, 'offset': (0, 30)})
    assert abs(bright(scene, 200, 150) - wanted) <= 1


def test_the_sun(scene):
    scene.light.darkness = (1, 1, 1)
    thing(scene)
    before = bright(scene, 200, 170)
    scene.world['shadow'].sun = (0, -1)
    assert bright(scene, 200, 170) < before - 30


def test_no_sun_at_night(scene):
    scene.light.darkness = (.2, .2, .4)
    thing(scene)
    before = bright(scene, 200, 170)
    scene.world['shadow'].sun = (0, -1)
    assert bright(scene, 200, 170) == before


def lit_red(scene, entity):
    scene.world.gameworld.update(FRAME)
    return entity.color.r


def test_lit_as_a_whole(scene):
    scene.add(200, 200, radius=200, shadows=True)
    entity = scene.world.add(position=(300, 200), color=(9, 9, 9, 255),
                             lit={})
    alone = lit_red(scene, entity)
    assert abs(alone - 2 * bright(scene, 300, 200)) <= 3
    scene.world.add(position=(250, 200), blocker={'width': 10, 'height': 30})
    assert lit_red(scene, entity) == 0


def test_nothing_is_in_its_own_shadow(scene):
    scene.add(200, 200, radius=200, shadows=True)
    entity = scene.world.add(
        position=(300, 200), color=(9, 9, 9, 255), lit={'foot': -10},
        blocker={'width': 10, 'height': 10})
    assert lit_red(scene, entity) > 50


def test_a_light_behind_a_thing(scene):
    """The side that you see is darker"""
    colors = []
    for y in (150, 250):
        light = scene.add(200, y, radius=100)
        entity = scene.world.add(position=(200, 200), color=(9, 9, 9, 255),
                                 lit={'back': .5})
        colors.append(lit_red(scene, entity))
        scene.world.gameworld.remove_entity(light.entity_id)
    assert near([colors[1]], [colors[0] * .5])
