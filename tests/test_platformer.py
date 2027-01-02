"""Heroes that run, jump, walk up slopes and stand on planks."""
import random

import pytest

from conftest import FRAME

SQUARE = 48
FULL = 270
KINDS = {'#': 'wall', '/': 'up', '\\': 'down', '=': 'plank'}
FLOOR = '''
....................
####################
'''
HILL = '''
........................
....../##\\..............
...../####\\.............
########################
'''
PLANK = '''
............
....====....
............
............
############
'''
LEVEL = '''
....................................
..........####......................
.....==...............==............
../##\\......====......####..../\\....
./####\\...........##..####.../##\\...
########...#####..##..####..########
'''


class Level:
    """A level that is drawn with letters. There is a lot of sky above it."""
    def __init__(self, make_world, letters=FLOOR, **options):
        rows = letters.split()[::-1]
        self.world = make_world('position', 'hero', **options)
        self.system = self.world['hero']
        self.width = len(rows[0]) * SQUARE
        self.system.map_size = self.width, (len(rows) + 8) * SQUARE
        for row, line in enumerate(rows):
            for column, letter in enumerate(line):
                if letter in KINDS:
                    self.system.set_square((column + .5) * SQUARE,
                                           (row + .5) * SQUARE, KINDS[letter])

    def hero(self, column, row, **hero):
        """row is where the feet are"""
        entity = self.world.add(
            position=(column * SQUARE, row * SQUARE + 33),
            hero={'width': 26, 'height': 66, 'speed': FULL,
                  'jump_height': 150, **hero})
        self.step()
        return entity

    def step(self, times=1):
        for _ in range(times):
            self.world.gameworld.update(FRAME)


@pytest.fixture
def make_level(make_world):
    def make_level(*args, **options):
        return Level(make_world, *args, **options)
    return make_level


def feet(hero):
    return hero.position.y - 33


def highest(level, hero, times=60):
    return max((level.step(), feet(hero))[1] for _ in range(times)) - SQUARE


@pytest.mark.parametrize('height', [60, 150, 300])
def test_a_jump_is_as_high_as_it_should_be(make_level, height):
    level = make_level()
    hero = level.hero(5, 1, jump_height=height)
    hero.hero.jump = True
    assert highest(level, hero, 90) == pytest.approx(height, abs=4)
    # Who holds the button doesn't jump again
    assert hero.hero.on_ground and hero.hero.jumps == 1
    assert hero.hero.landed > 300


def test_a_short_tap_is_a_small_jump(make_level):
    level = make_level()
    hero = level.hero(5, 1)
    hero.hero.jump = True
    level.step(2)
    hero.hero.jump = False
    assert 20 < highest(level, hero) < 90


def test_run_and_stop(make_level):
    level = make_level()
    hero = level.hero(5, 1)
    assert hero.hero.look == 1
    hero.hero.go = -1
    level.step(12)
    assert hero.hero.velocity[0] == -FULL and hero.hero.look == -1
    hero.hero.go = -.5
    level.step(12)
    assert hero.hero.velocity[0] == -FULL / 2
    x = hero.position.x
    hero.hero.go = 0
    level.step(12)
    assert hero.hero.velocity[0] == 0 and x - hero.position.x < 25


@pytest.mark.parametrize('speed', [FULL, 5000])
@pytest.mark.parametrize('side', [-1, 1])
def test_walls_and_the_sides_of_the_level(make_level, speed, side):
    level = make_level('....#........#....\n' * 3 + '#' * 18)
    inside, outside = level.hero(9, 1, speed=speed), level.hero(1, 1)
    inside.hero.go, outside.hero.go = side, -1
    level.step(200)
    border = 13 * SQUARE - 13 if side > 0 else 5 * SQUARE + 13
    assert inside.position.x == pytest.approx(border, abs=.1)
    assert outside.position.x == pytest.approx(13, abs=.1)


@pytest.mark.parametrize('side', [-1, 1])
def test_over_the_hill(make_level, side):
    """Without a hop, and without a jerk"""
    level = make_level(HILL)
    hero = level.hero(2 if side > 0 else 20, 1)
    hero.hero.go = side
    heights = [feet(hero)]
    for _ in range(200):
        level.step()
        assert hero.hero.on_ground
        heights.append(feet(hero))
    assert max(heights) == 3 * SQUARE and heights[-1] == SQUARE
    assert max(abs(a - b) for a, b in zip(heights, heights[1:])) < 7


def test_stand_still_on_a_slope(make_level):
    level = make_level(HILL)
    hero = level.hero(5.5, 3)
    level.step(60)
    place = hero.position.pos
    level.step(120)
    assert hero.hero.on_slope and hero.position.pos == place
    assert feet(hero) == pytest.approx(1.5 * SQUARE, abs=1)


def test_planks(make_level):
    level = make_level(PLANK)
    hero = level.hero(6, 1)
    # Up through it, and stand on it
    hero.hero.jump = True
    level.step(60)
    assert feet(hero) == 4 * SQUARE and hero.hero.on_plank
    # Down through it
    hero.hero.jump = False
    level.step()
    hero.hero.down = hero.hero.jump = True
    level.step(60)
    assert feet(hero) == SQUARE and hero.hero.jumps == 1
    # Nothing to go through here, so it is a jump
    hero.hero.jump = False
    level.step()
    hero.hero.jump = True
    level.step(2)
    assert hero.hero.jumps == 2


@pytest.mark.parametrize('forgiving, late, jumps', [
    (True, 0, 1), (True, 4, 1), (True, 9, 0), (False, 1, 0)])
def test_jump_after_the_edge(make_level, forgiving, late, jumps):
    level = make_level('######......')
    level.system.forgiving = forgiving
    hero = level.hero(3, 1)
    hero.hero.go = 1
    while hero.hero.on_ground:
        level.step()
    level.step(late)
    hero.hero.jump = True
    level.step(2)
    assert hero.hero.jumps == jumps


@pytest.mark.parametrize('forgiving, jumps', [(True, 1), (False, 0)])
def test_jump_before_the_ground(make_level, forgiving, jumps):
    level = make_level()
    level.system.forgiving = forgiving
    hero = level.hero(5, 3)
    while feet(hero) > SQUARE + 30:
        level.step()
    hero.hero.jump = True
    level.step(8)
    assert hero.hero.jumps == jumps


@pytest.mark.parametrize('forgiving', [True, False])
def test_only_a_corner_hits_the_head(make_level, forgiving):
    level = make_level('''
        ....#####
        .........
        .........
        #########''')
    level.system.forgiving = forgiving
    # 5 of its 26 are below the wall
    hero = level.hero(4 - 8 / SQUARE, 1)
    hero.hero.jump = True
    assert (highest(level, hero) > 140) is forgiving


def test_a_ceiling(make_level):
    level = make_level('''
        #########
        .........
        .........
        #########''')
    hero = level.hero(4, 1)
    hero.hero.jump = True
    assert highest(level, hero) == pytest.approx(96 - 66, abs=.1)
    assert hero.hero.on_ground


def test_fall_out_of_the_level(make_level):
    level = make_level('####....')
    hero = level.hero(6, 3)
    level.step(120)
    assert hero.position.y < -200


def test_thrown(make_level):
    level = make_level()
    hero = level.hero(5, 1)
    hero.hero.velocity = 0, 900
    level.step(5)
    assert feet(hero) > SQUARE + 40


@pytest.mark.parametrize('seed', range(8))
def test_buttons_at_random(make_level, seed):
    """Never inside of something, and never through it"""
    level, dice = make_level(LEVEL), random.Random(seed)
    heroes = [level.hero(dice.uniform(1, 35), 7) for _ in range(8)]
    for _ in range(600):
        for hero in heroes:
            if dice.random() < .08:
                hero.hero.go = dice.choice([-1, 0, 1])
            if dice.random() < .1:
                hero.hero.jump = not hero.hero.jump
            if dice.random() < .03:
                hero.hero.down = not hero.hero.down
        level.step()
        for hero in heroes:
            x, low = hero.position.x, feet(hero)
            for side, up in ((0, 1), (0, 33), (0, 65), (-12, 64), (12, 64)):
                assert not level.system.is_wall(x + side, low + up)
            if low < -100:
                hero.position.pos = dice.uniform(1, 35) * SQUARE, 9 * SQUARE


def test_walls_from_a_map(make_world, picture):
    world = make_world('position', 'color', 'tile_map', 'hero')
    models = world.gameworld.model_manager
    for name in 'sky', 'stone', 'wood':
        models.load_textured_rectangle(
            'vertex_format_4f', 10, 10, picture, name)
    manager = world.gameworld.managers['map_manager']
    manager.load_map('map', 4, 3, tile_layers=3)
    tile_map = manager.maps['map']
    tile_map.tile_size = 32, 32
    there = {(1, 0): 'stone', (2, 1): 'wood'}
    tile_map.tiles = [[[
        {'model': name, 'texture': picture, 'layer': layer}
        for layer, name in enumerate(('sky', 'stone', 'wood'))
        if layer == 0 or there.get((column, row)) == name]
        for row in range(3)] for column in range(4)]
    system = world['hero']
    system.walls_from_map(tile_map, [1], planks=[2])
    assert system.square == 32 and tuple(system.map_size) == (128, 96)
    # The first tile of a map is at the top
    assert [(column, row) for column in range(4) for row in range(3)
            if system.is_wall(column * 32 + 16, row * 32 + 16)] == [(1, 2)]
    hero = world.add(position=(80, 80), hero={'width': 10, 'height': 20})
    world.run(1)
    assert hero.hero.on_plank and hero.position.y == 64 + 10
    tile_map.tile_size = 32, 16
    with pytest.raises(ValueError, match='square tiles'):
        system.walls_from_map(tile_map, [1])


def test_remove_a_hero(make_level):
    level = make_level()
    heroes = [level.hero(n, 1) for n in range(2, 6)]
    level.world.gameworld.remove_entity(heroes[1].entity_id)
    level.step()
    assert level.hero(8, 1).hero.on_ground
    assert level.world.count == 4


def test_a_new_size_takes_everything_away(make_level):
    level = make_level()
    assert level.system.is_wall(50, 20)
    level.system.map_size = 500, 500
    assert not level.system.is_wall(50, 20)


def test_wrong_values(make_level):
    level = make_level()
    with pytest.raises(ValueError, match='spede'):
        level.hero(2, 1, spede=3)
    with pytest.raises(ValueError, match='width'):
        level.hero(2, 1, width=60)
    with pytest.raises(ValueError, match='lava'):
        level.system.set_square(50, 50, 'lava')
    with pytest.raises(ValueError, match='not in the level'):
        level.system.set_square(-50, 50)
