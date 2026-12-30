"""CymunkPhysics: does the physics end up in the components?"""
import math

import pytest
from conftest import physics
from cymunk import Vec2d


@pytest.fixture
def world(make_world):
    return make_world('position', 'rotate', 'cymunk_physics')


def test_remove_a_floor(world):
    """Something with a mass of 0 isn't in the space, only its shapes are"""
    world['cymunk_physics'].gravity = 0, -300
    floor = world.add(
        position=(0, 0), rotate=0, cymunk_physics=physics(
            (0, 0), 0, (0, 0), 0, 0, 'box',
            {'width': 100, 'height': 30, 'mass': 0}))
    ball = world.add_ball(0, 26)
    world.run(.2)
    assert ball.position.y == pytest.approx(26, abs=2)
    world.gameworld.remove_entity(floor.entity_id)
    assert not world['cymunk_physics'].space.shapes.keys() - {
        shape._hashid_private for shape in ball.cymunk_physics.shapes}
    world.run(1)
    assert ball.position.y < -50


def test_moves_with_its_velocity(world):
    ball = world.add_ball(0, 0, velocity=(60, -30))
    world.run(1)
    assert ball.position.pos == pytest.approx((60, -30), abs=.01)


def test_falls(world):
    world['cymunk_physics'].gravity = 0, -100
    ball = world.add_ball(0, 500)
    world.run(1)
    # 500 - 100 / 2, but the steps add a little
    assert ball.position.y == pytest.approx(450, abs=2)
    assert ball.cymunk_physics.body.velocity.y == pytest.approx(-100, abs=.1)


def test_spins(world):
    ball = world.add_ball(0, 0, angle=1, spin=2)
    assert ball.rotate.r == pytest.approx(1)
    world.run(1)
    assert ball.rotate.r == pytest.approx(3, abs=.01)


def test_lands_on_a_floor(world):
    world['cymunk_physics'].gravity = 0, -500
    world.add(position=(0, 0), rotate=0, cymunk_physics=physics(
        (0, 0), 0, (0, 0), 0, 0, 'box',
        {'width': 400, 'height': 20, 'mass': 1}))
    ball = world.add_ball(0, 100)
    world.run(3)
    # Half of the floor and the radius of the ball
    assert ball.position.y == pytest.approx(20, abs=1)


@pytest.mark.parametrize('shape, info', [
    ('box', {'width': 20, 'height': 20, 'mass': 10}),
    ('circle', {'inner_radius': 0, 'outer_radius': 10, 'mass': 10,
                'offset': (0, 0)}),
    ('poly', {'vertices': [(-10, -10), (-10, 10), (10, 10), (10, -10)],
              'offset': (0, 0), 'mass': 10}),
    ('segment', {'a': (-10, 0), 'b': (10, 0), 'radius': 5, 'mass': 10}),
    ('segment', {'a': Vec2d(-10, 0), 'b': Vec2d(10, 0), 'radius': 5,
                 'mass': 10}),
])
def test_shapes(world, shape, info):
    entity = world.add(position=(50, 50), rotate=0, cymunk_physics=physics(
        (50, 50), 10, (0, 0), 0, 0, shape, info))
    assert entity.cymunk_physics.shape_type == shape
    find = world['cymunk_physics'].query_bb
    assert find([45, 45, 55, 55]) == [entity.entity_id]
    assert find([200, 200, 210, 210]) == []


def test_unknown_shape_leaves_nothing_in_the_space(world):
    with pytest.raises(ValueError, match='star'):
        world.add(position=(0, 0), rotate=0, cymunk_physics=physics(
            (0, 0), 10, (0, 0), 0, 0, 'star', {'mass': 10}))
    assert world['cymunk_physics'].space.bodies == []


def test_query_segment(world):
    near, far = world.add_ball(100, 0), world.add_ball(200, 0)
    world.add_ball(100, 100)
    hits = world['cymunk_physics'].query_segment((0, 0), (300, 0))
    assert {hit[0] for hit in hits} == {near.entity_id, far.entity_id}
    where = {hit[0]: hit[1] for hit in hits}
    assert where[near.entity_id] == pytest.approx(90 / 300, abs=.001)


@pytest.mark.parametrize('by_name', [True, False])
def test_collision_handler(world, by_name):
    system = world['cymunk_physics']
    ship_type = system.register_collision_type('ship')
    rock_type = system.register_collision_type('rock')
    met = []

    def begin(space, arbiter):
        met.append([shape.body.data for shape in arbiter.shapes])
        return False

    pair = ('ship', 'rock') if by_name else (ship_type, rock_type)
    system.add_collision_handler(*pair, begin_func=begin)
    ship = world.add_ball(0, 0, velocity=(100, 0),
                          collision_type=ship_type)
    rock = world.add_ball(50, 0, collision_type=rock_type)
    world.run(1)
    assert met == [[ship.entity_id, rock.entity_id]]
    # False means that they go through each other
    assert ship.position.x == pytest.approx(100, abs=.01)


def test_remove_takes_it_out_of_the_space(world):
    system = world['cymunk_physics']
    ball, other = world.add_ball(0, 0), world.add_ball(100, 0)
    world.gameworld.remove_entity(ball.entity_id)
    world.run(.1)
    assert len(system.space.bodies) == 1
    assert system.query_bb([-500, -500, 500, 500]) == [other.entity_id]


def test_make_and_remove_many(world):
    system = world['cymunk_physics']
    for _ in range(5):
        ids = [world.add_ball(i * 5, 0).entity_id for i in range(100)]
        world.run(.1)
        world.gameworld.remove_entities(ids)
    assert world.count == 0
    assert system.space.bodies == []
    assert not system.space.shapes


def test_unit_vector(world):
    ball = world.add_ball(0, 0, angle=math.pi / 2)
    vector = ball.cymunk_physics.unit_vector
    assert (vector.x, vector.y) == pytest.approx((0, 1), abs=.001)
