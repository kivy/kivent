"""Many who find their way around walls."""
import heapq
import random
from math import dist, hypot

import pytest

from conftest import FRAME, physics

SQUARE = 48
COLUMNS, ROWS = 30, 20
GOAL = 15, 10


def middle(column, row):
    return (column + .5) * SQUARE, (row + .5) * SQUARE


class Garden:
    def __init__(self, make_world, *names, **options):
        self.world = make_world('position', 'path', *names, **options)
        self.path = self.world['path']
        self.path.square = SQUARE
        self.path.map_size = COLUMNS * SQUARE, ROWS * SQUARE
        self.path.goal = middle(*GOAL)
        self.walls = set()

    def wall(self, *squares):
        for square in squares:
            self.walls.add(square)
            self.path.set_wall(*middle(*square))

    def plant(self, seed, part=.25):
        dice = random.Random(seed)
        self.wall(*((column, row) for column in range(COLUMNS)
                    for row in range(ROWS)
                    if dice.random() < part and (column, row) != GOAL))
        return dice

    def walker(self, column, row, **path):
        return self.world.add(position=middle(column, row),
                              path={'speed': 100, 'radius': 13, **path})

    def far(self):
        """How far it is from each square to the goal, with a slow method"""
        far, waiting = {GOAL: 0}, [(0, GOAL)]
        while waiting:
            way, (column, row) = heapq.heappop(waiting)
            if way > far[column, row]:
                continue
            for x in -1, 0, 1:
                for y in -1, 0, 1:
                    to = column + x, row + y
                    if (not (x or y) or not self.is_free(*to)
                            or not self.is_free(column + x, row)
                            or not self.is_free(column, row + y)):
                        continue
                    step = way + (14 if x and y else 10)
                    if step < far.get(to, 1e9):
                        far[to] = step
                        heapq.heappush(waiting, (step, to))
        return far

    def is_free(self, column, row):
        return (0 <= column < COLUMNS and 0 <= row < ROWS
                and (column, row) not in self.walls)


@pytest.fixture
def garden(make_world):
    return Garden(make_world)


@pytest.mark.parametrize('seed', range(10))
def test_every_sign_shows_the_shortest_way(garden, seed):
    garden.plant(seed, .3)
    far = garden.far()
    for column in range(COLUMNS):
        for row in range(ROWS):
            sign = garden.path.sign_at(*middle(column, row))
            if (column, row) not in far:
                assert sign is None
            elif (column, row) != GOAL:
                x, y = (round(part * 1.2) for part in sign)
                step = 14 if x and y else 10
                assert (far[column + x, row + y] + step
                        == far[column, row])


@pytest.mark.parametrize('seed', range(3))
def test_everybody_arrives_and_stays_out_of_walls(garden, seed):
    dice = garden.plant(seed)
    garden.path.near = 60
    who = [garden.walker(*square)
           for square in dice.sample(sorted(garden.far()), 40)]
    for _ in range(20 * 60):
        garden.world.gameworld.update(FRAME)
        assert not any(garden.path.is_wall(*one.position.pos) for one in who)
        if all(dist(one.position.pos, garden.path.goal) < 180 for one in who):
            break
    else:
        pytest.fail('Somebody did not arrive')


def test_a_crowd_does_not_push_anyone_into_a_wall(make_world):
    garden = Garden(make_world, general=400)
    garden.plant(1)
    far = garden.far()
    who = [garden.walker(*max(far, key=far.get)) for _ in range(300)]
    for _ in range(5 * 60):
        garden.world.gameworld.update(FRAME)
        assert not any(garden.path.is_wall(*one.position.pos) for one in who)


def test_they_do_not_stand_on_each_other(garden):
    who = [garden.walker(5, 5, on=False) for _ in range(20)]
    garden.world.run(3)
    places = [one.position.pos for one in who]
    assert min(dist(a, b) for i, a in enumerate(places)
               for b in places[:i]) > 20


def test_straight_if_nothing_is_in_the_way(garden):
    one = garden.walker(2, 3)
    start = one.position.pos
    garden.world.run(2)
    x, y = (now - before for now, before in zip(one.position.pos, start))
    to_x, to_y = (goal - before for goal, before in
                  zip(garden.path.goal, start))
    assert hypot(x, y) == pytest.approx(200, abs=20)
    assert y / x == pytest.approx(to_y / to_x, abs=.01)


def test_speed(garden):
    fast, slow = garden.walker(1, 1, speed=700), garden.walker(1, 18, speed=70)
    start = fast.position.pos, slow.position.pos
    garden.world.run(.5)
    assert dist(fast.position.pos, start[0]) == pytest.approx(300, abs=60)
    assert dist(slow.position.pos, start[1]) == pytest.approx(30, abs=6)
    slow.path.speed = 0
    garden.world.run(1)
    before = slow.position.pos
    garden.world.run(1)
    assert dist(before, slow.position.pos) < 1


def test_even_fast_ones_do_not_jump_over_a_wall(garden):
    garden.wall(*((8, row) for row in range(ROWS)))
    one = garden.walker(2, 10, speed=5000)
    garden.world.run(2)
    assert one.position.x < 8 * SQUARE
    assert one.path.lost


def test_a_new_wall_changes_the_way(garden):
    one = garden.walker(2, 10)
    garden.world.run(1)
    written = garden.path.written
    garden.world.run(.2)
    assert garden.path.written == written
    # Only one gap, at the top
    garden.wall(*((8, row) for row in range(ROWS - 1)))
    garden.world.run(1)
    assert garden.path.written == written + 1
    assert one.path.velocity[1] > 30
    garden.path.set_wall(*middle(8, 10), False)
    garden.world.run(10)
    assert dist(one.position.pos, garden.path.goal) < 30


def test_a_wall_on_top_of_someone(garden):
    one = garden.walker(5, 5, on=False)
    garden.wall((5, 5))
    garden.world.run(.5)
    assert not garden.path.is_wall(*one.position.pos)


def test_nobody_goes_between_two_corners(garden):
    # The walls touch each other only at their corners
    garden.wall(*((column, column - 5) for column in range(5, 25)))
    garden.path.goal = middle(5, 10)
    assert garden.path.sign_at(*middle(20, 5)) is None


def test_arrived_and_lost(garden):
    garden.path.near = 20
    here, far = garden.walker(*GOAL), garden.walker(2, 2)
    garden.wall((1, 3), (2, 3), (3, 3), (3, 2), (3, 1), (2, 1), (1, 1), (1, 2))
    garden.world.run(.1)
    assert (here.path.arrived, here.path.lost) == (True, False)
    assert (far.path.arrived, far.path.lost) == (False, True)
    assert garden.path.arrived == 1


def test_off(garden):
    one = garden.walker(2, 2, on=False)
    start = one.position.pos
    garden.world.run(.5)
    assert one.position.pos == start
    one.path.on = True
    garden.world.run(.5)
    assert one.position.pos != start


def test_follow_a_target(garden):
    hero = garden.world.add(position=(1000, 500))
    garden.path.target = hero.entity_id
    garden.path.target_foot = -20
    one = garden.walker(2, 2, foot=-10)
    garden.world.run(.1)
    assert tuple(garden.path.goal) == (1000, 480)
    hero.position.pos = 300, 200
    garden.world.run(6)
    x, y = one.position.pos
    assert dist((x, y - 10), (300, 180)) < 20


def test_the_target_is_removed(garden):
    hero = garden.world.add(position=(1000, 500))
    garden.path.target = hero.entity_id
    garden.walker(2, 2)
    garden.world.run(.1)
    garden.world.gameworld.remove_entity(hero.entity_id)
    # A stranger gets the same number
    stranger = garden.world.add(position=(50, 50))
    garden.world.run(.1)
    assert garden.path.target is None
    assert tuple(garden.path.goal) == (1000, 500)
    assert stranger.position.pos == (50, 50)


def test_remove_someone(garden):
    who = [garden.walker(2, row) for row in range(2, 8)]
    garden.world.run(.1)
    garden.world.gameworld.remove_entity(who[2].entity_id)
    garden.world.run(.1)
    garden.walker(4, 4)
    garden.world.run(.1)
    assert garden.world.count == 6


def test_walls_from_a_box(garden):
    # Two squares wide and one high, right on their borders
    garden.path.set_walls(3 * SQUARE, 2.5 * SQUARE, 2 * SQUARE, SQUARE)
    walls = {(column, row) for column in range(COLUMNS) for row in range(ROWS)
             if garden.path.is_wall(*middle(column, row))}
    assert walls == {(2, 2), (3, 2)}
    garden.path.set_walls(3 * SQUARE, 2.5 * SQUARE, 10, 10, False)
    assert not garden.path.is_wall(*middle(2, 2))
    # A part of it is outside
    garden.path.set_walls(0, 0, 100, 60)
    assert garden.path.is_wall(*middle(0, 0))
    assert garden.path.is_wall(*middle(1, 0))
    assert not garden.path.is_wall(*middle(0, 1))


def test_outside_is_a_wall(garden):
    assert garden.path.is_wall(-1, 50)
    assert garden.path.is_wall(50, ROWS * SQUARE + 1)
    with pytest.raises(ValueError, match='not on the floor'):
        garden.path.set_wall(-1, 50)


def make_map(world, picture, orientation='orthogonal', size=(32, 32)):
    models = world.gameworld.model_manager
    for name in 'grass', 'stone':
        models.load_textured_rectangle(
            'vertex_format_4f', 10, 10, picture, name)
    manager = world.gameworld.managers['map_manager']
    manager.load_map('map', 4, 3, tile_layers=2, orientation=orientation)
    tile_map = manager.maps['map']
    tile_map.tile_size = size
    tile_map.tiles = [[[
        {'model': name, 'texture': picture, 'layer': layer}
        for layer, name in enumerate(('grass', 'stone'))
        if layer == 0 or (column, row) in ((1, 0), (3, 2))]
        for row in range(3)] for column in range(4)]
    return tile_map


def test_walls_from_a_map(make_world, picture):
    garden = Garden(make_world, 'color', 'tile_map')
    tile_map = make_map(garden.world, picture)
    garden.path.walls_from_map(tile_map, [1])
    assert garden.path.square == 32
    assert tuple(garden.path.map_size) == (128, 96)
    # The first tile of a map is at the top
    assert [(column, row) for column in range(4) for row in range(3)
            if garden.path.is_wall(column * 32 + 16, row * 32 + 16)
            ] == [(1, 2), (3, 0)]


@pytest.mark.parametrize('orientation, size', [
    ('isometric', (32, 32)), ('orthogonal', (32, 16))])
def test_a_map_without_straight_squares(make_world, picture, orientation,
                                        size):
    garden = Garden(make_world, 'color', 'tile_map')
    tile_map = make_map(garden.world, picture, orientation, size)
    with pytest.raises(ValueError, match='square tiles'):
        garden.path.walls_from_map(tile_map, [1])


def test_too_fat_for_the_gaps(garden):
    with pytest.raises(ValueError, match='does not fit'):
        garden.walker(2, 2, radius=30)


def test_a_wrong_word(garden):
    with pytest.raises(ValueError, match='spede'):
        garden.walker(2, 2, spede=30)


@pytest.fixture
def fight(make_world):
    """Walkers and walls that have physics"""
    garden = Garden(make_world, 'rotate', 'cymunk_physics')
    garden.path.physics_system = 'cymunk_physics'
    set_wall = garden.path.set_wall

    def wall(*squares):
        for square in squares:
            garden.walls.add(square)
            set_wall(*middle(*square))
            garden.world.add(
                position=middle(*square), rotate=0, cymunk_physics=physics(
                    middle(*square), 0, (0, 0), 0, 0, 'box',
                    {'width': SQUARE, 'height': SQUARE, 'mass': 1}))

    def walker(column, row, mass=10, **path):
        return garden.world.add_ball(
            *middle(column, row), mass=mass, radius=13,
            path={'speed': 100, 'radius': 13, **path})
    garden.wall, garden.walker = wall, walker
    return garden


@pytest.mark.parametrize('seed', range(3))
def test_bodies_find_their_way(fight, seed):
    dice = fight.plant(seed)
    fight.path.near = 60
    who = [fight.walker(*square)
           for square in dice.sample(sorted(fight.far()), 15)]
    for _ in range(25):
        fight.world.run(1)
        if all(dist(one.position.pos, fight.path.goal) < 150 for one in who):
            break
    else:
        pytest.fail('Somebody did not arrive')


@pytest.mark.parametrize('grip, far', [(9, 55), (3, 190)])
def test_a_knock(fight, grip, far):
    """First it flies away, and then it comes back"""
    one = fight.walker(6, 10, grip=grip)
    fight.world.run(1)
    x = one.position.x
    one.cymunk_physics.body.velocity = -800, 0
    fight.world.run(.1)
    assert one.position.x < x - 40
    lowest = min((fight.world.run(.1), one.position.x)[1] for _ in range(20))
    assert x - lowest == pytest.approx(far, rel=.15)
    fight.world.run(10)
    assert dist(one.position.pos, fight.path.goal) < 30


def test_a_wall_stops_a_knock(fight):
    fight.wall(*((4, row) for row in range(ROWS)))
    one = fight.walker(6, 10)
    one.cymunk_physics.body.velocity = -900, 0
    fight.world.run(.5)
    assert one.position.x > 5 * SQUARE
    fight.world.run(10)
    assert one.path.arrived


def test_knocked_into_a_wall_without_a_body(fight):
    fight.path.set_wall(*middle(4, 10))
    one = fight.walker(4, 10)
    fight.world.run(3)
    assert not fight.path.is_wall(*one.position.pos)


def test_knocked_off_the_floor(fight):
    one = fight.walker(1, 10)
    one.cymunk_physics.body.position = -80, 300
    fight.world.run(3)
    assert one.position.x > 0


def test_wake_up(fight):
    """A body that doesn't move falls asleep, but it hears the goal"""
    fight.wall((5, 9), (5, 11), (4, 10), (6, 10))
    one = fight.walker(5, 10)
    start = one.position.pos
    fight.world.run(8)
    assert one.path.lost and one.cymunk_physics.body.is_sleeping
    fight.path.set_wall(*middle(4, 10), False)
    fight.path.goal = middle(5, 10)
    fight.path.goal = middle(4, 10)
    fight.world.run(1)
    assert one.position.pos != start


def test_a_body_that_waits(fight):
    one = fight.walker(5, 10, on=False)
    one.cymunk_physics.body.velocity = 300, 0
    fight.world.run(2)
    x = one.position.x
    fight.world.run(1)
    assert one.position.x == pytest.approx(x, abs=1)


def test_something_that_nothing_can_move(fight):
    one = fight.walker(5, 10, mass=0)
    fight.world.run(1)
    assert one.position.pos == middle(5, 10)


def test_no_body(fight):
    fight.world.add(position=(50, 50), path={'speed': 10})
    with pytest.raises(ValueError, match='no cymunk_physics'):
        fight.world.run(.1)


def test_grip_without_physics(garden):
    quick, slow = garden.walker(1, 1), garden.walker(1, 18, grip=1)
    garden.world.run(.3)
    assert hypot(*quick.path.velocity) > 85
    assert hypot(*slow.path.velocity) < 40
