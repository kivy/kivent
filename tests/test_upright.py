"""Things that keep standing while the camera turns."""
from math import cos, pi, sin

import pytest
from kivent_core.managers.resource_managers import texture_manager
from kivy.core.window import Window
from kivy.graphics import ClearBuffers, ClearColor, Color, Fbo, Rectangle
from kivy.graphics.texture import Texture

from conftest import FRAME

WIDTH, HEIGHT = 20, 40
SIZE = 400
MIDDLE = SIZE / 2
RED, BLUE, WHITE = (255, 0, 0), (0, 0, 255), (255, 255, 255)
TURNS = [.4, pi / 2, 2.5, pi, -1]


class View:
    """A gray floor, and a camera that looks at its middle"""

    def __init__(self, make_world, *names, drawn='renderer', upright=True,
                 **settings):
        self.world = make_world('camera', 'position', *names)
        self.names = names
        self.drawn = drawn
        world = self.world
        view = world['camera']
        # The window, because the lights and the floor fill all of it
        view.window_size = view.size = Window.size
        view.do_scroll_lock = False
        world[drawn].upright = upright
        for name, value in settings.items():
            setattr(world[drawn], name, value)
        for name in ('rotate_renderer', 'renderer', 'shadow', 'light'):
            if name in names:
                system = world[name]
                system.gameview = 'camera'
                if system.parent is not view:
                    system.parent.remove_widget(system)
                    view.add_widget(system)
        view.look_at((MIDDLE, MIDDLE))
        self.picture = Fbo(size=Window.size)
        with self.picture:
            ClearColor(0, 0, 0, 1)
            ClearBuffers()
            Color(.3, .3, .3)
            Rectangle(size=Window.size)
        self.picture.add(world.gameworld.canvas)
        self.turn = 0
        for color in (RED, BLUE, WHITE):
            load(world, color)

    def place(self, x, y):
        """The place in the world that is x, y away from the middle of the
        screen"""
        c, s = cos(self.turn), sin(self.turn)
        return MIDDLE + x * c + y * s, MIDDLE - x * s + y * c

    def thing(self, x, y, picture=WHITE, sort_offset=0, **more):
        """Its feet are x, y away from the middle"""
        foot_x, foot_y = self.place(x, y)
        name = str(picture)
        if self.drawn == 'rotate_renderer':
            more = {'rotate': more.pop('rotate', 0), **more}
        return self.world.add(
            position=(foot_x, foot_y + HEIGHT / 2 - sort_offset),
            **{key: more.pop(key) for key in ('rotate', 'color')
               if key in more},
            **{self.drawn: {
                'sort_offset': sort_offset, 'texture': name,
                'model_key': name}}, **more)

    def look(self):
        """What is on the screen now"""
        self.world['camera'].camera_rotate = self.turn
        # The camera moves its picture at the end of a frame
        self.world['camera'].update_render_state()
        self.world.gameworld.update(FRAME)
        self.picture.ask_update()
        self.picture.draw()
        return self.picture.texture.pixels

    def at(self, x, y):
        """The color x, y away from the middle of the screen"""
        self.look()
        pixels = self.picture.texture.get_region(
            int(Window.width / 2 + x), int(Window.height / 2 + y), 1, 1).pixels
        return tuple(pixels[:3])


def load(world, color):
    name = str(color)
    if name not in texture_manager.loaded_textures:
        texture = Texture.create(size=(WIDTH, HEIGHT))
        texture.blit_buffer(bytes((*color, 255)) * WIDTH * HEIGHT,
                            colorfmt='rgba')
        texture_manager.load_texture(name, texture)
    world.gameworld.model_manager.load_textured_rectangle(
        'vertex_format_4f', WIDTH, HEIGHT, name, name)


def different(one, two, most=12):
    """Which part of two pictures is not the same. A border may move by less
    than a dot."""
    assert len(one) == len(two)
    wrong = sum(abs(a - b) > most for a, b in zip(one, two))
    return wrong / len(one)


def stands(view, x, y):
    """If the whole thing is there, and nothing next to it"""
    inside = [(-7, 4), (7, 4), (-7, 36), (7, 36)]
    outside = [(-14, 4), (14, 4), (-14, 36), (14, 36), (0, -5), (0, 45)]
    return (all(view.at(x + a, y + b) == WHITE for a, b in inside)
            and not any(view.at(x + a, y + b) == WHITE for a, b in outside))


@pytest.fixture(params=['renderer', 'rotate_renderer'])
def drawn(request):
    return request.param


def names(drawn):
    return ('rotate', drawn) if drawn == 'rotate_renderer' else (drawn,)


@pytest.mark.parametrize('turn', [0, *TURNS])
def test_it_stands_on_its_feet(make_world, drawn, turn):
    view = View(make_world, *names(drawn), drawn=drawn)
    view.turn = turn
    view.thing(70, 30)
    assert stands(view, 70, 30)


def test_without_it_everything_turns(make_world, drawn):
    view = View(make_world, *names(drawn), drawn=drawn, upright=False)
    view.turn = pi
    view.thing(70, 30)
    assert view.at(70, 50) != WHITE
    assert view.at(70, 10) == WHITE


def test_it_can_change_while_the_game_runs(make_world, drawn):
    view = View(make_world, *names(drawn), drawn=drawn, upright=False)
    view.turn = pi
    view.thing(70, 30)
    view.world[drawn].upright = True
    assert stands(view, 70, 30)
    view.world[drawn].upright = False
    assert not stands(view, 70, 30)


def test_a_thing_with_an_own_rotation_keeps_it(make_world):
    """Someone who lies on the ground does so from every side"""
    view = View(make_world, 'rotate', 'rotate_renderer',
                drawn='rotate_renderer')
    view.turn = 1.2
    view.thing(0, 0, rotate=pi / 2)
    # The middle is 20 above the feet
    assert view.at(-16, 20) == view.at(16, 20) == WHITE
    assert view.at(0, 34) != WHITE and view.at(0, 6) != WHITE


@pytest.mark.parametrize('turn', TURNS)
def test_it_stands_where_sort_offset_says(make_world, turn):
    view = View(make_world, 'renderer')
    view.turn = turn
    view.thing(0, 0, sort_offset=15)
    # 15 of it are below the feet
    assert view.at(0, -12) == view.at(0, 22) == WHITE
    assert view.at(0, -19) != WHITE and view.at(0, 29) != WHITE


@pytest.mark.parametrize('turn', [0, *TURNS])
@pytest.mark.parametrize('red_first', [True, False])
def test_whoever_is_lower_on_the_screen_is_in_front(make_world, turn,
                                                     red_first):
    def before(gameworld):
        gameworld.ids.renderer.y_sort = True
        return []

    def sorted_world(*names):
        return make_world(*names, before_start=before)

    view = View(sorted_world, 'renderer')
    view.turn = turn
    both = [((0, 0), RED), ((4, 10), BLUE)]
    for (x, y), color in both if red_first else both[::-1]:
        view.thing(x, y, color)
    assert view.at(0, 25) == RED
    assert view.at(4, 45) == BLUE


def test_things_that_are_drawn_once_turn_too(make_world):
    view = View(make_world, 'renderer', static_rendering=True)
    view.thing(0, 0)
    view.world['renderer']._redraw(0)
    for view.turn in (0, 1, 2, 0):
        # KivEnt has two copies of the corners, and both have to be right
        for _ in range(4):
            assert view.at(0, 32) == WHITE and view.at(0, -8) != WHITE


def test_things_that_are_drawn_once_do_not_flicker(make_world):
    view = View(make_world, 'renderer', static_rendering=True, upright=False)
    for x in (0, 60):
        view.thing(x, 0)
        view.world['renderer']._redraw(0)
        assert [view.at(x, 20) for _ in range(6)] == [WHITE] * 6


def night(make_world, turn, kind='shape', soft=0):
    view = View(make_world, 'blocker', 'color', 'renderer', 'shadow', 'lit',
                'light')
    view.turn = turn
    light = view.world['light']
    light.darkness = (.1, .1, .15)
    light.detail, light.softness = 1, soft
    view.thing(0, 0, shadow={'kind': kind, 'base': .6})
    # A foot that is not the lowest point
    view.thing(-60, 50, shadow={'kind': kind, 'foot': -15})
    # Someone with a lamp in the hand
    view.thing(60, -20, shadow={'kind': kind},
               light={'radius': 170, 'offset': (12, 9), 'shadows': True})
    x, y = view.place(-50, -40)
    view.world.add(position=(x, y), light={'radius': 150, 'shadows': True})
    return view


@pytest.mark.parametrize('turn', TURNS)
@pytest.mark.parametrize('kind', ['shape', 'beam'])
def test_shadows_and_lamps_stand_too(make_world, turn, kind):
    straight = night(make_world, 0, kind).look()
    turned = night(make_world, turn, kind).look()
    same = different(straight, turned)
    assert same < .0002
    # And that is not because there is nothing to see
    crooked = night(make_world, turn, kind)
    crooked.world['renderer'].upright = False
    assert different(straight, crooked.look()) > max(.0005, 5 * same)


@pytest.mark.parametrize('turn', TURNS)
def test_things_that_are_lit_as_a_whole(make_world, turn):
    def color(turn):
        view = night(make_world, turn)
        entity = view.thing(-20, -90, color=(255, 255, 255, 255),
                            lit={'foot': -20, 'back': .2})
        view.look()
        return entity.color.rgba

    straight = color(0)
    assert straight[0] > 40
    assert all(abs(a - b) <= 2 for a, b in zip(straight, color(turn)))


@pytest.mark.parametrize('turn', TURNS)
def test_the_sun_stays_in_the_world(make_world, turn):
    """The feet of a shadow turn with the thing, and its direction with the
    world"""
    def look(turn):
        view = View(make_world, 'renderer', 'shadow', 'light')
        view.turn = turn
        view.world['light'].darkness = (1, 1, 1)
        view.world['light'].detail = 1
        way = view.place(1, .3)
        view.world['shadow'].sun = (way[0] - MIDDLE, way[1] - MIDDLE)
        view.thing(0, 0, shadow={})
        return view.look()

    assert different(look(0), look(turn)) < .0002
