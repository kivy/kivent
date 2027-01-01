"""Ground that fits by itself."""
import random

import pytest
from conftest import FRAME
from kivent_core.managers.resource_managers import texture_manager
from kivent_maps.terrain import Terrain
from kivy.core.window import Window
from kivy.graphics import ClearBuffers, ClearColor, Color, Fbo
from kivy.graphics.texture import Texture

SIZE = 8
SCALE = 2
# Kivy 3 has floats here
WIDE = int(Window.width)
# How red each of the five pictures is
RED = {number: 50 * number + 50 for number in range(5)}


@pytest.fixture(scope='module')
def ground():
    """
    Five squares. Red says which one, green and blue which quarter. The first
    line is on top, as in every picture file.
    """
    data = bytearray()
    for y in range(SIZE):
        for x in range(5 * SIZE):
            data += bytes((RED[x // SIZE], 255 * (x % SIZE >= SIZE / 2),
                           255 * (y < SIZE / 2), 255))
    texture = Texture.create(size=(5 * SIZE, SIZE))
    texture.mag_filter = texture.min_filter = 'nearest'
    texture.blit_buffer(bytes(data), colorfmt='rgba')
    texture_manager.load_texture('ground', texture)
    return 'ground'


class Level:
    def __init__(self, make_world, ground, letters=None, **options):
        self.world = make_world('position', 'renderer', general=3000)
        self.gameworld = self.world.gameworld
        self.terrain = Terrain(
            self.gameworld, ground, size=SIZE * SCALE, **options)
        self.picture = Fbo(size=Window.size)
        with self.picture:
            ClearColor(0, 0, 0, 1)
            ClearBuffers()
            Color(1, 1, 1)
        self.picture.add(self.gameworld.canvas)
        if letters:
            self.terrain.add_many(read(letters))

    def look(self, columns=10, rows=8):
        """Which picture each quarter is from: the lines of the screen"""
        self.gameworld.update(FRAME)
        self.picture.ask_update()
        self.picture.draw()
        pixels = self.picture.texture.pixels
        half = SIZE * SCALE // 2
        lines = []
        for row in range(2 * rows):
            line = ''
            for column in range(2 * columns):
                n = 4 * ((row * half + half // 2) * WIDE
                         + column * half + half // 2)
                red, green, blue = pixels[n:n + 3]
                if red:
                    # It is from the same quarter of the picture
                    assert (green > 0, blue > 0) == (
                        column % 2 == 1, row % 2 == 1)
                line += '.' if not red else str(red // 50 - 1)
            lines.append(line)
        return lines[::-1]


def read(letters):
    lines = letters.split()[::-1]
    return [(column, row) for row, line in enumerate(lines)
            for column, letter in enumerate(line) if letter == '#']


def expected(squares, columns=10, rows=8):
    """The same by pen and paper, for each quarter"""
    lines = []
    for y in range(2 * rows):
        line = ''
        for x in range(2 * columns):
            column, row = x // 2, y // 2
            side = column + (1 if x % 2 else -1)
            above = row + (1 if y % 2 else -1)
            if (column, row) not in squares:
                line += '.'
                continue
            there = ((side, row) in squares, (column, above) in squares,
                     (side, above) in squares)
            line += {(False, False): '0', (True, False): '1',
                     (False, True): '2'}.get(there[:2], '34'[there[2]])
        lines.append(line)
    return lines[::-1]


@pytest.fixture
def level(make_world, ground):
    return Level(make_world, ground)


def test_one_square(level):
    level.terrain.add(1, 1)
    assert level.look(3, 3) == [
        '......', '......', '..00..', '..00..', '......', '......']


def test_a_plus_and_a_block(make_world, ground):
    """All five pictures"""
    level = Level(make_world, ground, '''
        .#..###
        ###.###
        .#..###''')
    assert level.look(7, 3) == [
        '..00....011110',
        '..22....244442',
        '013310..244442',
        '013310..244442',
        '..22....244442',
        '..00....011110']


@pytest.mark.parametrize('seed', range(5))
def test_dig_and_build_at_random(level, seed):
    """After every change, all squares look as they should"""
    dice = random.Random(seed)
    squares = set()
    for _ in range(40):
        some = {(dice.randrange(10), dice.randrange(8))
                for _ in range(dice.choice([1, 1, 5]))}
        if dice.random() < .65:
            level.terrain.add_many(some)
            squares |= some
        else:
            level.terrain.remove_many(some)
            squares -= some
        assert level.look() == expected(squares)
        assert set(level.terrain.squares) == squares
        assert level.world.count == len(squares)


def test_all_at_once_is_the_same_as_one_by_one(make_world, ground):
    letters = '''
        ##..####
        #.#.#..#
        ########'''
    one, two = Level(make_world, ground, letters), Level(make_world, ground)
    for square in read(letters):
        two.terrain.add(*square)
    assert one.look() == two.look() == expected(read(letters))


def test_twice_the_same_square(level):
    first = level.terrain.add(2, 2)
    assert level.terrain.add(2, 2) == first
    level.terrain.add_many([(2, 2), (3, 2), (3, 2)])
    assert level.world.count == 2
    level.terrain.remove(7, 7)
    level.terrain.remove(2, 2)
    level.terrain.remove(2, 2)
    assert level.world.count == 1
    assert (3, 2) in level.terrain and (2, 2) not in level.terrain


def test_count_as_ground(level):
    """A slope that somebody else draws"""
    level.terrain.add(2, 2)
    level.terrain.count_as_ground([(1, 2)])
    assert level.look(4, 4)[2:4] == ['....10..', '....10..']
    level.terrain.add(2, 3)
    assert level.look(4, 4)[2:4] == ['....32..', '....10..']
    assert level.world.count == 2
    assert (1, 2) not in level.terrain


def test_clear(level):
    level.terrain.add_many([(1, 1), (2, 1)])
    level.terrain.count_as_ground([(5, 5)])
    level.terrain.clear()
    assert level.world.count == 0
    level.terrain.add(5, 6)
    assert level.look() == expected({(5, 6)})


def test_find(level):
    assert level.terrain.find(0, 0) == (0, 0)
    assert level.terrain.find(33, 15.9) == (2, 0)
    assert level.terrain.find(-1, 16) == (-1, 1)


def test_its_own_size(make_world, ground):
    world = make_world('position', 'renderer')
    terrain = Terrain(world.gameworld, ground)
    entity = world.gameworld.entities[terrain.add(2, 0)]
    assert entity.position.pos == (2.5 * SIZE, .5 * SIZE)


@pytest.mark.parametrize('smooth', ['linear', 'nearest'])
@pytest.mark.parametrize('size', [33.3, 50, 61.7])
def test_no_lines_between_the_squares(make_world, smooth, size):
    """The neighbours in the file are black, and must never be seen"""
    name = f'block_{smooth}_{size}'
    data = bytearray()
    for y in range(SIZE):
        for x in range(5 * SIZE):
            data += bytes([255 * (x // SIZE in (1, 4))] * 3 + [255])
    texture = Texture.create(size=(5 * SIZE, SIZE))
    texture.mag_filter = texture.min_filter = smooth
    texture.blit_buffer(bytes(data), colorfmt='rgba')
    texture_manager.load_texture(name, texture)
    level = Level(make_world, name)
    terrain = Terrain(level.gameworld, name, size=size)
    terrain.add_many([(x, y) for x in range(6) for y in range(6)])
    level.look(1, 1)
    inside = range(int(size) + 2, int(5 * size) - 2)
    pixels = level.picture.texture.pixels
    for line in (int(1.5 * size), int(2.25 * size)):
        assert {pixels[4 * (line * WIDE + x)] for x in inside} == {255}


def test_two_kinds_of_ground(level, ground):
    """They don't see each other"""
    other = Terrain(level.gameworld, ground, size=SIZE * SCALE)
    level.terrain.add(1, 1)
    other.add(2, 1)
    assert level.look(4, 3)[2] == '..0000..'


def test_there_are_47_shapes(level):
    """More are not possible, so a big level needs no more models"""
    before = len(level.gameworld.model_manager.models)
    dice = random.Random(1)
    for _ in range(8):
        level.terrain.add_many([
            (x, y) for x in range(18) for y in range(18)
            if dice.random() < .6])
        level.terrain.clear()
    assert 40 < len(level.gameworld.model_manager.models) - before <= 47


def test_wrong_picture(make_world, picture):
    world = make_world('position', 'renderer')
    with pytest.raises(ValueError, match='five squares'):
        Terrain(world.gameworld, picture)
    with pytest.raises(KeyError):
        Terrain(world.gameworld, 'not there')


def test_wrong_size(make_world, ground):
    world = make_world('position', 'renderer')
    with pytest.raises(ValueError, match='size'):
        Terrain(world.gameworld, ground, size=0)
