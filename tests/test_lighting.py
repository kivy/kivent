"""Night and lights: which places are bright, and which are dark."""
import pytest
from kivy.core.window import Window
from kivy.graphics import ClearBuffers, ClearColor, Color, Fbo, Rectangle

from conftest import FRAME


class Scene:
    """A light gray wall behind the lights"""

    def __init__(self, make_world, *more, wall=(.5, .5, .5)):
        self.world = make_world('position', *more, 'light')
        self.light = self.world['light']
        self.light.darkness = (0, 0, 0)
        self.light.detail = 1
        self.picture = Fbo(size=Window.size)
        with self.picture:
            ClearColor(0, 0, 0, 1)
            ClearBuffers()
            Color(*wall)
            Rectangle(size=Window.size)
        self.picture.add(self.world.gameworld.canvas)

    def add(self, x=200, y=200, **light):
        return self.world.add(
            position=(x, y), light={'radius': 100, **light})

    def look(self, x, y):
        """Red, green and blue at this place, from 0 to 255"""
        self.world.gameworld.update(FRAME)
        self.picture.ask_update()
        self.picture.draw()
        pixels = self.picture.texture.get_region(int(x), int(y), 1, 1).pixels
        return tuple(pixels[:3])


@pytest.fixture
def scene(make_world):
    return Scene(make_world)


def near(color, wanted, most=4):
    return all(abs(a - b) <= most for a, b in zip(color, wanted))


def test_night_without_a_light(scene):
    assert scene.look(200, 200) == (0, 0, 0)


def test_the_color_of_the_night(scene):
    scene.light.darkness = (.2, .4, 1)
    assert near(scene.look(200, 200), (26, 51, 128))


def test_a_bright_day_changes_nothing(scene):
    scene.light.darkness = (1, 1, 1)
    scene.add()
    assert near(scene.look(200, 200), (128, 128, 128))
    assert near(scene.look(500, 400), (128, 128, 128))


def test_light_is_bright_in_the_middle_and_fades(scene):
    scene.add()
    middle, half, edge, outside = [
        scene.look(200 + far, 200)[0] for far in (0, 50, 90, 110)]
    assert near((middle,), (128,))
    # (1 - .5 * .5) squared is .5625
    assert near((half,), (72,))
    assert half > edge > 0
    assert outside == 0


def test_it_is_round(scene):
    scene.add()
    assert scene.look(280, 280) == (0, 0, 0)
    assert scene.look(280, 200)[0] > 5


def test_color(scene):
    scene.add(color=(255, 0, 128))
    assert near(scene.look(200, 200), (128, 0, 64))


def test_strength(scene):
    scene.add(strength=.5)
    assert near(scene.look(200, 200), (64, 64, 64))


def test_two_lights_are_brighter_than_one(scene):
    scene.add(strength=.3)
    assert near(scene.look(200, 200), (38, 38, 38))
    scene.add(strength=.3)
    assert near(scene.look(200, 200), (77, 77, 77))


def test_glow_shines_where_nothing_is(make_world):
    scene = Scene(make_world, wall=(0, 0, 0))
    light = scene.add()
    assert scene.look(200, 200) == (0, 0, 0)
    light.light.glow = .5
    assert near(scene.look(200, 200), (128, 128, 128))
    light.light.glow = 0
    assert scene.look(200, 200) == (0, 0, 0)


def test_glow_fades_by_day(make_world):
    scene = Scene(make_world, wall=(0, 0, 0))
    scene.add(glow=1)
    seen = []
    for day in (0, .5, 1):
        scene.light.darkness = (day, day, day)
        seen.append(scene.look(200, 200)[0])
    assert near(seen, (255, 128, 0))


def test_on_and_off(scene):
    entity = scene.add(on=False)
    assert scene.look(200, 200) == (0, 0, 0)
    entity.light.on = True
    assert near(scene.look(200, 200), (128, 128, 128))
    entity.light.on = False
    assert scene.look(200, 200) == (0, 0, 0)


def test_it_follows_the_entity(scene):
    entity = scene.add(offset=(0, 50))
    assert near(scene.look(200, 250), (128, 128, 128))
    entity.position.pos = (400, 300)
    assert near(scene.look(400, 350), (128, 128, 128))
    assert scene.look(200, 250) == (0, 0, 0)


def test_a_removed_light_goes_out(scene):
    first, second = scene.add(200, 200), scene.add(500, 200)
    assert near(scene.look(200, 200), (128, 128, 128))
    scene.world.gameworld.remove_entity(first.entity_id)
    assert scene.look(200, 200) == (0, 0, 0)
    assert near(scene.look(500, 200), (128, 128, 128))
    scene.world.gameworld.remove_entity(second.entity_id)
    assert scene.look(500, 200) == (0, 0, 0)


def test_a_used_place_starts_with_new_values(scene):
    old = scene.add(color=(255, 0, 0), glow=1, flicker=.5, offset=(9, 9))
    scene.world.gameworld.remove_entity(old.entity_id)
    light = scene.add().light
    assert light.color == (255, 255, 255)
    assert (light.glow, light.flicker, light.offset) == (0, 0, (0, 0))
    assert light.on


def test_flicker_never_gets_brighter(scene):
    scene.add(flicker=.4)
    seen = {scene.look(200, 200)[0] for _ in range(60)}
    assert len(seen) > 10
    assert max(seen) <= 129
    assert min(seen) >= 128 * .6 - 4


def test_lights_outside_are_not_drawn(scene):
    scene.add(200, 200)
    scene.add(-5000, 200)
    scene.add(-50, 200)
    scene.look(0, 0)
    assert scene.light.visible_lights == 2


def test_many_lights(scene):
    scene.world.gameworld.init_entities([
        {'position': (3 * n, 200), 'light': {'radius': 20, 'strength': .1}}
        for n in range(150)], ['position', 'light'])
    assert scene.look(200, 200)[0] > 50
    assert scene.look(200, 300) == (0, 0, 0)


def test_wrong_name(scene):
    with pytest.raises(ValueError, match='colour'):
        scene.add(colour=(255, 0, 0))


@pytest.mark.parametrize('camera', [
    {'camera_pos': (-100, -50)}, {'camera_scale': 2.}, {'camera_scale': .5},
    {'camera_rotate': 30.}])
def test_it_follows_the_camera(make_world, camera):
    scene = Scene(make_world, 'camera')
    view = scene.world['camera']
    view.window_size = view.size = Window.size
    view.do_scroll_lock = False
    scene.light.gameview = 'camera'
    scene.light.parent.remove_widget(scene.light)
    view.add_widget(scene.light)
    scene.add(260, 240)
    for name, value in camera.items():
        setattr(view, name, value)
    scene.look(0, 0)
    x, y, _ = view.canvas['projection_mat'].transform_point(260, 240, 0)
    x, y = (x + 1) / 2 * Window.width, (y + 1) / 2 * Window.height
    assert near(scene.look(x, y), (128, 128, 128))
    scale = view.camera_scale
    assert scene.look(x + 105 / scale, y) == (0, 0, 0)
    assert scene.look(x + 80 / scale, y)[0] > 5


def test_a_small_hidden_picture_looks_the_same(scene):
    scene.add()
    sharp = [scene.look(200 + far, 200)[0] for far in range(0, 120, 10)]
    scene.light.detail = .25
    soft = [scene.look(200 + far, 200)[0] for far in range(0, 120, 10)]
    assert near(soft, sharp, 6)
    assert sharp[0] > 100
