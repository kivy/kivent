"""What the renderers draw."""
import pytest
from kivy.core.window import Window
from kivy.graphics import ClearBuffers, ClearColor, Fbo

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
