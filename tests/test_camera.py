"""The camera shakes, and pictures behind the world move slower."""
import json
from math import cos, hypot, sin

import pytest
from kivent_core.managers.resource_managers import texture_manager
from kivy.core.window import Window
from kivy.graphics import ClearBuffers, ClearColor, Color, Fbo
from kivy.graphics.texture import Texture

from conftest import FRAME

WIDTH, HEIGHT = 120, 80
# Kivy 3 has floats here
WIDE, HIGH = map(int, Window.size)
RED, BLUE, GREEN, WHITE = (
    (255, 0, 0), (0, 0, 255), (0, 255, 0), (255, 255, 255))
BLACK = 0, 0, 0
# Seen like on the screen: the first line is above
COLORS = (GREEN, WHITE), (RED, BLUE)


@pytest.fixture(scope='module')
def pictures(tmp_path_factory):
    """One picture with four colors: a file, and a part of an atlas"""
    folder = tmp_path_factory.mktemp('backgrounds')
    lines = [b''.join(bytes((*color, 255)) * (WIDTH // 2) for color in line)
             for line in COLORS for _ in range(HEIGHT // 2)]
    save(lines, WIDTH, folder / 'hills.png')
    texture_manager.load_image(str(folder / 'hills.png'), 'nearest')
    # Gray is around it in the atlas, and should never be seen
    gray = bytes((90, 90, 90, 255))
    around = [gray * (WIDTH + 40)] * 20
    save(around + [gray * 20 + line + gray * 20 for line in lines] + around,
         WIDTH + 40, folder / 'far-0.png')
    (folder / 'far.atlas').write_text(json.dumps(
        {'far-0.png': {'hills_in_atlas': [20, 20, WIDTH, HEIGHT]}}))
    texture_manager.load_atlas(str(folder / 'far.atlas'), mag_filter='nearest')
    return 'hills', 'hills_in_atlas'


def save(lines, width, path):
    texture = Texture.create(size=(width, len(lines)))
    texture.blit_buffer(b''.join(lines), colorfmt='rgba')
    texture.save(str(path), flipped=False)


class View:
    def __init__(self, make_world, *names):
        self.world = make_world('camera', 'position', *names)
        self.camera = camera = self.world['camera']
        camera.window_size = camera.size = Window.size
        camera.do_scroll_lock = False
        for name in names:
            system = self.world[name]
            system.parent.remove_widget(system)
            camera.add_widget(system)
        self.picture = Fbo(size=Window.size)
        with self.picture:
            ClearColor(0, 0, 0, 1)
            ClearBuffers()
            Color(1, 1, 1)
        self.picture.add(self.world.gameworld.canvas)

    def step(self, dt=FRAME):
        self.world.gameworld.update(dt)

    def draw(self):
        self.step()
        self.picture.ask_update()
        self.picture.draw()
        return self.picture.texture.pixels

    def where(self, x=0, y=0):
        """Where a place of the world is on the screen"""
        x, y, _ = self.camera.canvas['projection_mat'].transform_point(x, y, 0)
        return (x + 1) / 2 * Window.width, (y + 1) / 2 * Window.height


@pytest.fixture
def view(make_world):
    view = View(make_world)
    view.camera.look_at((300, 200))
    view.step()
    return view


def shaking(view, times, dt=FRAME):
    """How far the picture is away from its place in each frame"""
    start = view.where()
    far = []
    for _ in range(times):
        view.step(dt)
        x, y = view.where()
        far.append((x - start[0], y - start[1]))
    return far


def test_shake(view):
    place = view.where()
    view.camera.shake(12, .5)
    far = shaking(view, 29)
    sizes = [hypot(*each) for each in far]
    # It moves to all sides, is strong at first, and gets weaker
    for side in 0, 1:
        assert min(each[side] for each in far) < -4
        assert max(each[side] for each in far) > 4
        assert max(abs(each[side]) for each in far) <= 12
    assert max(sizes[:10]) > 8 > 4 > max(sizes[-5:])
    # Then everything is back where it was
    view.step(.1)
    assert view.where() == place


def test_shake_moves_only_the_picture(view):
    view.camera.shake(50, 1)
    for _ in range(20):
        view.step()
        assert tuple(view.camera.camera_pos) == (
            Window.width / 2 - 300, Window.height / 2 - 200)
        # A finger still finds what it touches
        x, y = view.camera.convert_from_screen_to_world(view.where(40, 70))
        assert (x, y) == pytest.approx((40, 70), abs=.1)


def test_shake_while_the_camera_follows(make_world):
    """It arrives at the same place, with and without a shake"""
    places = []
    for strength in 0, 40:
        view = View(make_world)
        hero = view.world.add(position=(500, 400))
        view.camera.entity_to_focus = hero.entity_id
        view.camera.camera_speed_multiplier = 5
        view.camera.shake(strength, .5)
        for _ in range(60):
            view.step()
        places.append(view.where(500, 400))
    assert places[0] == places[1]


def test_the_stronger_shake_wins(view):
    view.camera.shake(30, 1)
    view.step()
    view.camera.shake(2, .1)
    assert max(hypot(*far) for far in shaking(view, 30)[10:]) > 10
    view.camera.shake(100, .2)
    assert max(hypot(*far) for far in shaking(view, 6)) > 40


def test_a_weak_shake_after_a_strong_one(view):
    view.camera.shake(30, .2)
    for _ in range(15):
        view.step()
    view.camera.shake(5, .2)
    assert max(hypot(*far) for far in shaking(view, 6)) > 2


@pytest.mark.parametrize('wrong', [(-1, 1), (10, 0), (10, -1)])
def test_wrong_shake(view, wrong):
    with pytest.raises(ValueError, match='seconds'):
        view.camera.shake(*wrong)


def expected(x, y, camera, background):
    """Which color is on the screen here, by pen and paper"""
    scale, turn = camera.camera_scale, camera.camera_rotate
    middle_x, middle_y = camera.get_camera_center()
    x, y = (x - Window.width / 2) * scale, (y - Window.height / 2) * scale
    x, y = (middle_x + x * cos(turn) + y * sin(turn),
            middle_y - x * sin(turn) + y * cos(turn))
    x = (x - middle_x * background.slow) / background.picture_scale
    y = (y - middle_y * background.slow_y
         - background.up) / background.picture_scale + HEIGHT / 2
    x %= WIDTH
    border = min(x % 60, 60 - x % 60, abs(y), abs(y - 40), abs(y - HEIGHT))
    if border * background.picture_scale / scale < 1.5:
        return None
    if not 0 <= y < HEIGHT:
        return BLACK
    return COLORS[y < HEIGHT / 2][x >= WIDTH / 2]


@pytest.mark.parametrize('number', [0, 1])
@pytest.mark.parametrize('camera, settings', [
    ({}, {}),
    ({}, {'slow': 0}),
    ({}, {'slow': 1}),
    ({}, {'slow': .9, 'up': 70}),
    ({}, {'slow': -.5, 'up': -50}),
    ({}, {'slow_y': 0, 'up': 150}),
    ({}, {'slow_y': .5, 'picture_scale': 2.5}),
    ({'camera_scale': 2.5}, {}),
    ({'camera_scale': .4}, {}),
    ({'camera_rotate': 1.}, {'picture_scale': 3}),
    ({'camera_rotate': -2.5, 'camera_scale': 2}, {'slow': .2})])
def test_background(make_world, pictures, camera, settings, number):
    """Every place of the screen has the right color"""
    view = View(make_world, 'background')
    background = view.world['background']
    background.picture = pictures[number]
    for name, value in camera.items():
        setattr(view.camera, name, value)
    for name, value in settings.items():
        setattr(background, name, value)
    for place in (0, 0), (333, 210), (-5021.3, -90):
        view.camera.look_at(place)
        pixels = view.draw()
        wrong, seen = [], set()
        for x in range(3, WIDE, 17):
            for y in range(3, HIGH, 13):
                color = expected(x + .5, y + .5, view.camera, background)
                n = 4 * (y * WIDE + x)
                if color and tuple(pixels[n:n + 3]) != color:
                    wrong.append((x, y, color, tuple(pixels[n:n + 3])))
                seen.add(color)
        assert not wrong, (len(wrong), wrong[:3])
        assert seen - {None, BLACK}


def test_no_gap_between_the_pictures(make_world, pictures):
    view = View(make_world, 'background')
    background = view.world['background']
    background.picture, background.slow = pictures[0], .37
    row = HIGH // 2 + 20
    for step in range(40):
        view.camera.look_at((step * 7.313, 0))
        pixels = view.draw()
        start = 4 * row * WIDE
        line = pixels[start:start + 4 * WIDE]
        # Above is green and white, so green is everywhere
        assert min(line[1::4]) > 250


def test_a_shaking_background_has_no_holes(make_world, pictures):
    view = View(make_world, 'background')
    view.world['background'].picture = pictures[0]
    view.camera.shake(200, 1)
    for _ in range(20):
        pixels = view.draw()
        _, y = view.where(0, HIGH / 2 + 20)
        start = 4 * int(y) * WIDE
        line = pixels[start:start + 4 * WIDE]
        assert min(line[1::4]) > 250


def test_change_the_picture(make_world, pictures):
    view = View(make_world, 'background')
    background = view.world['background']
    assert not any(view.draw()[0::4])
    background.picture = pictures[0]
    assert any(view.draw()[0::4])
    background.picture = 'not there'
    assert not any(view.draw()[0::4])
