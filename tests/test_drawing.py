"""What the renderers draw."""
import pytest
from kivy.core.window import Window
from kivy.graphics import (
    ClearBuffers, ClearColor, Color, Fbo, Rectangle, RenderContext)

from conftest import FRAME

WHITE, BLACK = (255, 255, 255), (0, 0, 0)


def add(world, picture, x, y):
    world.add(position=(x, y), renderer={
        'texture': picture, 'size': (20, 20)})


@pytest.mark.parametrize('y_sort', [False, True])
def test_static_rendering_does_not_flicker(make_world, picture, y_sort):
    """KivEnt has two copies of the corners. An old one must not come back."""
    def before_start(gameworld):
        gameworld.ids.renderer.y_sort = y_sort
        return []

    world = make_world('position', 'renderer', before_start=before_start)
    renderer = world['renderer']
    renderer.static_rendering = True
    screen = Fbo(size=Window.size)
    with screen:
        ClearColor(0, 0, 0, 1)
        ClearBuffers()
    screen.add(world.gameworld.canvas)

    def look(x, y):
        """The color at this place in each of the next six frames"""
        seen = []
        for _ in range(6):
            world.gameworld.update(FRAME)
            screen.ask_update()
            screen.draw()
            pixels = screen.texture.get_region(x, y, 1, 1).pixels
            seen.append(tuple(pixels[:3]))
        return seen

    for x in (100, 200):
        add(world, picture, x, 100)
        renderer._redraw(0)
        assert look(x, 100) == [WHITE] * 6
        assert look(x, 150) == [BLACK] * 6


def extra(place, color):
    """Something with its own shader"""
    layer = RenderContext(use_parent_projection=True,
                          use_parent_modelview=True)
    with layer:
        Color(*color)
        Rectangle(pos=place, size=(20, 20))
    return layer


def test_draw_after(make_world, picture):
    """It is over its thing, and under who stands in front of that"""
    def before_start(gameworld):
        gameworld.ids.renderer.y_sort = True
        return []

    world = make_world('position', 'renderer', before_start=before_start)
    renderer = world['renderer']
    screen = Fbo(size=Window.size)
    with screen:
        ClearColor(0, 0, 0, 1)
        ClearBuffers()
    screen.add(world.gameworld.canvas)

    def look(x, y):
        world.gameworld.update(FRAME)
        screen.ask_update()
        screen.draw()
        return tuple(screen.texture.get_region(x, y, 1, 1).pixels[:3])

    # The second one stands in front, and covers the right half
    behind = world.add(position=(100, 105), renderer={
        'texture': picture, 'size': (20, 20)})
    world.add(position=(110, 100), renderer={
        'texture': picture, 'size': (20, 20)})
    renderer.draw_after(behind.entity_id, extra((90, 95), (1, 0, 0, 1)))
    for _ in range(3):
        assert look(95, 105) == (255, 0, 0)
        assert look(105, 105) == look(115, 105) == WHITE
    renderer.draw_after(behind.entity_id, None)
    assert look(95, 105) == WHITE


def test_draw_after_needs_sorting(make_world, picture):
    world = make_world('position', 'renderer')
    with pytest.raises(ValueError, match='y_sort'):
        world['renderer'].draw_after(0, extra((0, 0), (1, 1, 1, 1)))
