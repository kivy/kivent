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


def wall(scene, front=60, x=200, foot=230, width=200, **more):
    """Its foot is at 230, and you see its front from there up to 290"""
    return scene.world.add(position=(x, foot + 30), blocker={
        'width': width, 'height': 60, 'front': front, **more})


def shadow_part(scene, x, y):
    """How much light the shadow takes away here, from 0 to 1"""
    there = bright(scene, x, y)
    things = scene.world.having('shadow')
    for each in things:
        each.shadow.on = False
    without = bright(scene, x, y)
    for each in things:
        each.shadow.on = True
    return 1 - there / without if without else 0


def sun_scene(scene, sun=(0, 1), length=3):
    system = scene.world['shadow']
    system.sun, system.sun_length, system.blur = sun, length, 0
    scene.light.darkness = (1, 1, 1)
    # Its feet are at 180, and the wall is 50 behind them. On the ground, the
    # shadow would be 120 long.
    return thing(scene, 200, 200)


def test_the_shadow_climbs_up_a_wall(scene):
    sun_scene(scene)
    wall(scene)
    # On the ground, it goes on until 300. The wall stops it at 230, and 70 of
    # the ground are 70 / 3 of the wall.
    assert shadow_part(scene, 200, 220) > .2
    assert shadow_part(scene, 200, 240) > .2
    assert shadow_part(scene, 200, 250) > .2
    assert shadow_part(scene, 200, 257) < .02
    assert shadow_part(scene, 200, 280) < .02


def test_without_a_front_it_lies_on_the_ground(scene):
    sun_scene(scene)
    entity = wall(scene, front=0)
    assert shadow_part(scene, 200, 280) > .1
    entity.blocker.front = 60
    assert shadow_part(scene, 200, 280) < .02
    assert shadow_part(scene, 200, 245) > .2


def test_it_is_one_piece(scene):
    """The sun comes from the side"""
    sun_scene(scene, sun=(.6, .8))
    wall(scene)
    # 50 to the wall are 50 * .6 / .8 = 37 to the side
    assert shadow_part(scene, 237, 228) > .2
    assert shadow_part(scene, 237, 232) > .2


def test_it_ends_at_the_side_and_at_the_top_of_a_wall(scene):
    sun_scene(scene, length=8)
    # It covers only the left half of the shadow
    wall(scene, front=20, x=100, width=200)
    assert shadow_part(scene, 196, 240) > .2
    assert shadow_part(scene, 196, 260) < .02
    # The right half goes on, on the ground
    assert shadow_part(scene, 204, 260) > .2


@pytest.mark.parametrize('sun, foot', [((0, -1), 230), ((0, 1), 170)])
def test_a_wall_somewhere_else_changes_nothing(scene, sun, foot):
    """The sun shines away from it, or the thing stands behind it"""
    sun_scene(scene, sun=sun)
    places = [(200, y) for y in range(100, 300, 20)]
    before = [bright(scene, *place) for place in places]
    wall(scene, foot=foot)
    # The wall has no shadow of its own here
    assert [bright(scene, *place) for place in places] == before


def test_the_shadow_of_a_lamp_climbs_too(scene):
    scene.world['shadow'].blur = 0
    scene.add(200, 100, radius=400, shadows=True, height=40)
    thing(scene, 200, 200)
    flat = shadow_part(scene, 200, 250)
    entity = wall(scene)
    assert flat > .2
    # The lamp is as high as the thing, so on the wall the shadow is so high too:
    # 40, from 230 to 270
    assert shadow_part(scene, 200, 238) > .2
    assert shadow_part(scene, 200, 260) > .2
    assert shadow_part(scene, 200, 276) < .02
    entity.blocker.on = False
    assert abs(shadow_part(scene, 200, 250) - flat) < .02


def test_it_is_bigger_on_a_wall_that_is_farther_away(scene):
    """The lamp is near, so it grows. The thing is 20 wide."""
    scene.world['shadow'].blur = 0
    scene.add(200, 130, radius=400, shadows=True, height=22)
    thing(scene, 200, 200)

    def look(foot):
        blocker = wall(scene, foot=230)
        blocker.position.y = foot + 30
        scene.look(0, 0)
        width = sum(shadow_part(scene, x, foot + 12) > .1
                    for x in range(160, 241, 4)) * 4
        scene.world.gameworld.remove_entity(blocker.entity_id)
        return width

    near, far = look(184), look(205)
    assert abs(near - 20) <= 6
    assert far > near + 5


def test_nothing_jumps_when_a_shadow_reaches_a_wall(scene):
    scene.world['shadow'].blur = 0
    scene.add(200, 100, radius=400, shadows=True, height=40)
    thing(scene, 200, 200)
    entity = wall(scene, foot=300)
    # On the ground, it goes on until 260
    entity.position.y = 291
    before = [bright(scene, 200, y) for y in range(185, 255, 6)]
    entity.position.y = 288
    after = [bright(scene, 200, y) for y in range(185, 255, 6)]
    assert near(after, before, 6)


def test_two_walls_next_to_each_other(scene):
    sun_scene(scene)
    wall(scene, x=149, width=100)
    wall(scene, x=251, width=100)
    for x in (194, 206):
        assert shadow_part(scene, x, 245) > .2
        assert shadow_part(scene, x, 265) < .02


def test_the_number_of_shadows_is_the_number_of_things(scene):
    sun_scene(scene)
    wall(scene)
    scene.look(0, 0)
    assert scene.world['shadow'].visible_shadows == 1


@pytest.fixture
def middle(make_world):
    """Things and walls that are sorted, so that someone can stand in front of a
    wall. They are white, and the ground is gray."""
    def before_start(gameworld):
        gameworld.ids.renderer.y_sort = True
        return []

    def sorted_world(*names):
        return make_world(*names, before_start=before_start)

    scene = Scene(sorted_world, 'color', 'blocker', 'shadow', 'renderer')
    if 'thing' not in texture_manager.loaded_textures:
        texture = Texture.create(size=(WIDTH, HEIGHT))
        texture.blit_buffer(b'\xff' * WIDTH * HEIGHT * 4, colorfmt='rgba')
        texture_manager.load_texture('thing', texture)
    models = scene.world.gameworld.model_manager
    models.load_textured_rectangle(
        'vertex_format_4f', WIDTH, HEIGHT, 'thing', 'thing')
    models.load_textured_rectangle(
        'vertex_format_4f', 200, 60, 'thing', 'wall')
    canvas, names = scene.world.gameworld.canvas, ('shadow', 'renderer', 'light')
    # First the ground, then the things, and then the light
    for name in names:
        canvas.remove(scene.world[name].canvas)
    for name in names:
        canvas.add(scene.world[name].canvas)
    return scene


def sorted_wall(scene, x=200, foot=230):
    return scene.world.add(
        position=(x, foot + 30),
        renderer={'texture': 'thing', 'model_key': 'wall'},
        blocker={'width': 200, 'height': 60, 'front': 60})


def test_a_shadow_on_a_wall_in_the_middle(middle):
    sun_scene(middle)
    sorted_wall(middle)
    assert bright(middle, 150, 240) == 255
    # It is on the wall, and not under it
    assert bright(middle, 200, 245) < 210
    assert bright(middle, 200, 280) == 255


def test_someone_in_front_of_it_is_over_the_shadow(middle):
    sun_scene(middle)
    sorted_wall(middle)
    # From 210 to 250, so in front of the wall, and without a shadow
    middle.world.add(position=(195, 230), renderer={
        'texture': 'thing', 'model_key': 'thing'})
    assert bright(middle, 195, 245) == 255
    assert bright(middle, 208, 245) < 210


def test_a_wall_in_the_middle_can_go_away(middle):
    sun_scene(middle)
    entity = sorted_wall(middle)
    # Here the lights come after the renderer, so a new wall needs a frame
    middle.look(0, 0)
    assert bright(middle, 200, 245) < 210
    entity.blocker.front = 0
    middle.look(0, 0)
    assert bright(middle, 200, 245) == 255
    entity.blocker.front = 60
    middle.look(0, 0)
    assert bright(middle, 200, 245) < 210
    middle.world.gameworld.remove_entity(entity.entity_id)
    middle.look(0, 0)
    # Only the ground is left, with the flat shadow
    assert bright(middle, 200, 245) < 110
    # Someone else gets its number
    other = thing(middle, 100, 100, on=False)
    assert other.entity_id == entity.entity_id
    assert bright(middle, 100, 100) == 255


@pytest.mark.parametrize('lamp', [False, True])
def test_a_wall_hides_the_wall_behind_it(scene, lamp):
    if lamp:
        scene.world['shadow'].blur = 0
        scene.add(200, 100, radius=600, shadows=True, height=25)
        thing(scene, 200, 200)
    else:
        sun_scene(scene, length=6)
    wall(scene, foot=270)
    assert shadow_part(scene, 200, 276) > .2
    first = wall(scene, foot=210, front=40)
    assert shadow_part(scene, 200, 216) > .2
    assert shadow_part(scene, 200, 276) < .02
    # It is wider than the shadow, but now it is only next to it
    first.position.x = 320
    assert shadow_part(scene, 200, 276) > .2
