"""The band behind something fast."""
import math

import pytest
from conftest import FRAME
from kivy.core.window import Window
from kivy.graphics import ClearBuffers, ClearColor, Color, Fbo
from kivy.graphics import Rectangle as Box

RED = 255, 0, 0, 255


class Scene:
    def __init__(self, make_world, *names, **options):
        self.world = make_world('position', *names, 'trail', general=3000)
        self.system = self.world['trail']
        self.picture = Fbo(size=Window.size)
        with self.picture:
            ClearColor(0, 0, 0, 1)
            ClearBuffers()
            self.background = Color(0, 0, 0)
            Box(size=Window.size)
            Color(1, 1, 1)
        self.picture.add(self.world.gameworld.canvas)

    def add(self, x=100, y=100, rotate=None, **trail):
        components = {'position': (x, y), 'trail': {'color': RED, **trail}}
        if rotate is not None:
            components['rotate'] = rotate
        return self.world.add(**components)

    def wait(self, frames=1):
        for _ in range(frames):
            self.world.gameworld.update(FRAME)

    def fly(self, entity, *places, frames=10):
        """Moves it there in a straight line"""
        for x, y in places:
            old_x, old_y = entity.position.pos
            for k in range(1, frames + 1):
                entity.position.pos = (old_x + (x - old_x) * k / frames,
                                       old_y + (y - old_y) * k / frames)
                self.wait()

    def draw(self):
        self.picture.ask_update()
        self.picture.draw()

    def color(self, x, y):
        self.draw()
        # A region of it would be mixed with its own transparency again
        first = 4 * (int(y) * int(Window.width) + int(x))
        return tuple(self.picture.texture.pixels[first:first + 3])

    def see(self, x, y):
        """How red it is at this place, from 0 to 255"""
        return self.color(x, y)[0]

    def reds(self):
        """Everything that is seen, as {(x, y): red}"""
        self.draw()
        pixels = self.picture.texture.pixels
        wide = int(Window.width)
        return {(n % wide, n // wide): red
                for n, red in enumerate(pixels[::4]) if red}


@pytest.fixture
def scene(make_world):
    return Scene(make_world)


def test_nothing_while_it_stands_still(scene):
    scene.add()
    scene.wait(30)
    assert not scene.reds()


def test_fades_and_gets_thinner(scene):
    entity = scene.add(100, 100, width=40, seconds=.5)
    scene.fly(entity, (400, 100), frames=30)
    line = [scene.see(x, 100) for x in range(130, 400, 30)]
    # From nothing to red in 300 dots
    assert line == pytest.approx([25.5 * n for n in range(1, 10)], abs=6)
    heights = {x: sum(1 for (a, _) in scene.reds() if a == x)
               for x in (150, 250, 380)}
    assert heights[150] < heights[250] < heights[380] <= 40
    # Above and below are the same
    reds = scene.reds()
    assert all(abs(red - reds.get((x, 199 - y), 0)) < 12
               for (x, y), red in reds.items())
    # Nothing in front of it, or where it began
    seen = [x for x, _ in scene.reds()]
    assert min(seen) >= 99 and max(seen) <= 401


def test_as_long_as_it_takes(scene):
    """Half a second at 600 dots per second are 300 dots, at any speed of the
    computer"""
    for frames in 30, 60, 240:
        entity = scene.add(0, 50, seconds=.5, width=30)
        for k in range(1, frames + 1):
            entity.position.x = 600 * k / frames
            scene.world.gameworld.update(1 / frames)
        first = min(x for x, _ in scene.reds())
        assert 300 <= first <= 325
        scene.world.gameworld.remove_entity(entity.entity_id)
        scene.system.clear()


def test_the_end_does_not_jump(scene):
    """It follows evenly, and not from place to place"""
    entity = scene.add(0, 100, width=60, seconds=2)
    ends = []
    for k in range(200):
        entity.position.x += 3
        scene.wait()
        if k > 150:
            ends.append(min(x for x, _ in scene.reds()))
    steps = [b - a for a, b in zip(ends, ends[1:])]
    assert all(2 <= step <= 4 for step in steps), steps


def test_goes_around_a_curve(scene):
    entity = scene.add(300, 200, width=20, seconds=.6)
    for k in range(37):
        turn = math.radians(5 * k)
        entity.position.pos = (200 + 100 * math.cos(turn),
                               200 + 100 * math.sin(turn))
        scene.wait()
    for x, y in scene.reds():
        assert 88 <= math.hypot(x - 200, y - 200) <= 112
    assert scene.see(200, 300) > 80


def test_slow_and_shaking(scene):
    """A ship that brakes: the band must not turn to all sides"""
    entity = scene.add(100, 100, width=40, seconds=.5)
    scene.fly(entity, (300, 100), frames=20)
    for k in range(40):
        entity.position.pos = 300 + .1 * k, 100 + .4 * (-1) ** k
        scene.wait()
        for x, y in scene.reds():
            assert 78 <= y <= 122 and x <= 306


def test_fades_after_it_is_removed(scene):
    entity = scene.add(100, 100, width=40, seconds=.5)
    scene.fly(entity, (300, 100), frames=20)
    before = scene.see(280, 100)
    scene.world.gameworld.remove_entity(entity.entity_id)
    scene.wait(10)
    after = scene.see(280, 100)
    assert 0 < after < before - 50
    scene.wait(25)
    assert not scene.reds()


def test_many_are_removed(scene):
    """They fade at different times"""
    entities = [scene.add(20, 20 + 10 * n, width=8, seconds=.1 + .01 * n)
                for n in range(50)]
    for k in range(6):
        for entity in entities:
            entity.position.x += 30
        scene.wait()
    scene.world.gameworld.clear_entities()
    seen = []
    for _ in range(40):
        scene.wait()
        seen.append(len({y // 10 for _, y in scene.reds()}))
    assert seen[0] >= 45 and seen[-1] == 0
    assert seen == sorted(seen, reverse=True)


def test_a_new_entity_does_not_get_the_old_trail(scene):
    entity = scene.add(100, 100)
    scene.fly(entity, (300, 100))
    scene.world.gameworld.remove_entity(entity.entity_id)
    scene.system.clear()
    scene.add(100, 300)
    scene.wait(3)
    assert not scene.reds()


def test_put_somewhere_else(scene):
    entity = scene.add(100, 100, width=40)
    scene.fly(entity, (200, 100))
    entity.position.pos = 200, 400
    entity.trail.clear()
    scene.wait(2)
    assert not scene.reds()
    scene.fly(entity, (300, 400))
    assert scene.see(290, 400) > 150


def test_offset_turns_with_the_entity(make_world):
    scene = Scene(make_world, 'rotate')
    entity = scene.add(100, 200, rotate=math.pi / 2, offset=(50, 0), width=20)
    scene.fly(entity, (300, 200))
    # Turned to the left by a quarter, so it is above and not to the right
    assert scene.see(290, 250) > 150
    assert scene.see(290, 200) == 0


def test_offset_without_rotate(make_world):
    """Some entities have no rotation, and some games don't have it at all"""
    for names in ('rotate',), ():
        scene = Scene(make_world, *names)
        entity = scene.add(100, 200, offset=(0, 50), width=20)
        scene.fly(entity, (300, 200))
        assert scene.see(290, 250) > 150


def test_a_sword(make_world):
    """From the handle to the tip, all the way that it was swung"""
    scene = Scene(make_world, 'rotate')
    entity = scene.add(
        200, 200, rotate=0., blade=((40, 0), (140, 0)), seconds=1)
    for k in range(1, 31):
        entity.rotate.r = math.radians(3 * k)
        scene.wait()
    assert scene.see(200, 290) > 200
    diagonal = 90 * math.sqrt(.5)
    assert 80 < scene.see(200 + diagonal, 200 + diagonal) < 200
    for x, y in scene.reds():
        assert 38 <= math.hypot(x - 200, y - 200) <= 142
        assert x >= 199 and y >= 199


def test_glow(make_world):
    """It adds light, and never makes anything darker"""
    results = []
    for glow in False, True:
        scene = Scene(make_world)
        scene.system.glow = glow
        scene.background.rgb = 0, 1, 0
        entity = scene.add(100, 100, width=40)
        scene.fly(entity, (300, 100))
        results.append(scene.color(295, 100))
    assert results[0][0] > 200 and results[0][1] < 60
    assert results[1][0] > 200 and results[1][1] == 255


def test_two_trails_are_not_connected(scene):
    one, two = scene.add(100, 100, width=20), scene.add(100, 300, width=20)
    for _ in range(10):
        one.position.x += 20
        two.position.x += 20
        scene.wait()
    assert {y // 20 for _, y in scene.reds()} <= {4, 5, 14, 15}


def test_more_than_one_mesh(scene):
    """The graphics card counts only to 65535"""
    entities = [scene.add(10 + n % 700, 10, seconds=1) for n in range(1200)]
    for k in range(65):
        for entity in entities:
            entity.position.y += 5
        scene.wait()
    counts = [len(mesh.indices) for mesh in scene.system.canvas.children
              if hasattr(mesh, 'indices')]
    assert len(counts) > 1 and max(counts) <= 65535
    assert sum(counts) > 1200 * 100
    scene.system.clear()
    assert not scene.reds()


def test_pause(scene):
    entity = scene.add(100, 100, width=40)
    scene.fly(entity, (300, 100))
    before = scene.reds()
    scene.system.paused = True
    scene.wait(60)
    assert scene.reds() == before


def test_values(scene):
    trail = scene.add().trail
    assert (trail.color, trail.width, trail.offset, trail.blade) == (
        RED, 10, (0, 0), None)
    assert trail.seconds == pytest.approx(.3)
    trail.color = 1, 2, 3, 4
    trail.width, trail.seconds = 5, 2
    trail.blade = (1, 2), (3, 4)
    assert trail.color == (1, 2, 3, 4)
    assert (trail.width, trail.seconds) == (5, 2)
    assert trail.blade == ((1, 2), (3, 4))
    trail.offset = 7, 8
    assert trail.offset == (7, 8) and trail.blade is None


@pytest.mark.parametrize('wrong', [
    {'widht': 3}, {'width': 0}, {'seconds': 0}, {'color': (1, 2, 3)},
    {'blade': (1, 2, 3)}, {'offset': (1, 2), 'blade': ((1, 2), (3, 4))}])
def test_wrong_values(scene, wrong):
    with pytest.raises(ValueError):
        scene.add(**wrong)


def test_wrong_values_later(scene):
    trail = scene.add().trail
    with pytest.raises(ValueError):
        trail.width = -1
    with pytest.raises(ValueError):
        trail.seconds = 0
