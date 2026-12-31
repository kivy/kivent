"""Steering, following, and dragging with a finger."""
import pytest
from conftest import physics

STEERING = {'turn_speed': 10, 'stability': 900000, 'max_force': 200000,
            'speed': 150, 'arrived_radius': 50}
# A body falls asleep after 5 seconds without moving
RESTS = [1, 7]


class Finger:
    def __init__(self, x, y):
        self.x, self.y, self.ud = x, y, {}


@pytest.fixture
def world(make_world):
    return make_world('position', 'rotate', 'cymunk_physics', 'cymunk_touch',
                      'steering')


@pytest.mark.parametrize('rest', RESTS)
def test_steering(world, rest):
    ship = world.add_ball(0, 0, steering={**STEERING, 'target': (0, 0)})
    ship.steering.active = False
    world.run(rest)
    ship.steering.target = 400, 0
    ship.steering.active = True
    world.run(1)
    assert ship.position.x > 50
    world.run(5)
    assert not ship.steering.active
    assert ship.position.x == pytest.approx(400, abs=60)
    assert ship.position.y == pytest.approx(0, abs=5)


def test_steering_turns_first(world):
    ship = world.add_ball(0, 0, steering={**STEERING, 'target': (0, 300)})
    ship.steering.active = True
    world.run(5)
    assert ship.position.y == pytest.approx(300, abs=60)
    assert ship.rotate.r == pytest.approx(1.57, abs=.2)


def test_steering_without_movement(world):
    ship = world.add_ball(0, 0, steering={
        **STEERING, 'target': (0, 300), 'do_movement': False})
    ship.steering.active = True
    world.run(3)
    assert ship.position.pos == pytest.approx((0, 0), abs=1)
    assert ship.rotate.r == pytest.approx(1.57, abs=.1)


@pytest.mark.parametrize('rest', RESTS)
def test_drag(world, rest):
    ball = world.add_ball(100, 100)
    touch, finger = world['cymunk_touch'], Finger(100, 100)
    assert touch.on_touch_down(finger)
    world.run(rest)
    finger.x = 300
    touch.on_touch_move(finger)
    world.run(2)
    assert ball.position.pos == pytest.approx((300, 100), abs=2)
    touch.on_touch_up(finger)
    assert world.count == 1


def test_touch_beside_it(world):
    world.add_ball(100, 100)
    assert not world['cymunk_touch'].on_touch_down(Finger(400, 400))
    assert world.count == 1


@pytest.fixture
def floor(world):
    """A floor that nothing can move, and a ball that lies on it"""
    world['cymunk_physics'].gravity = 0, -300
    box = {'width': 200, 'height': 30, 'mass': 0}
    floor = world.add(
        position=(100, 100), rotate=0,
        cymunk_physics=physics((100, 100), 0, (0, 0), 0, 0, 'box', box),
        steering=STEERING)
    ball = world.add_ball(100, 125)
    world.run(1)
    return floor, ball


def test_a_floor_can_not_be_dragged(world, floor):
    floor, ball = floor
    touch, finger = world['cymunk_touch'], Finger(30, 95)
    touch.touch_radius = 2
    assert not touch.on_touch_down(finger)
    assert 'ent_id' not in finger.ud and world.count == 2
    finger.x = 300
    touch.on_touch_move(finger)
    world.run(1)
    touch.on_touch_up(finger)
    assert floor.position.pos == (100, 100)
    assert ball.position.y == pytest.approx(125, abs=1)


def test_drag_something_from_a_floor(world, floor):
    """The finger touches both, but only the ball can be dragged"""
    floor, ball = floor
    touch, finger = world['cymunk_touch'], Finger(100, 118)
    assert touch.on_touch_down(finger)
    assert finger.ud['touched_ent_id'] == ball.entity_id
    finger.y = 300
    touch.on_touch_move(finger)
    world.run(2)
    assert ball.position.y == pytest.approx(300, abs=10)
    touch.on_touch_up(finger)
    world.run(3)
    assert ball.position.y == pytest.approx(125, abs=1)


def test_steering_does_not_break_a_floor(world, floor):
    floor, ball = floor
    floor.steering.target = 400, 100
    floor.steering.active = True
    world.run(2)
    assert floor.position.pos == (100, 100)
    assert floor.cymunk_physics.body.velocity.x == 0
    assert ball.position.y == pytest.approx(125, abs=1)
    world.gameworld.remove_entity(floor.entity_id)
    world.run(1)
    assert ball.position.y < 0


@pytest.fixture
def chase(make_world):
    """A ship that follows a ball"""
    world = make_world('position', 'rotate', 'cymunk_physics', 'steering',
                       'steering_ai')
    world['steering_ai'].physics_system = world['cymunk_physics']
    ball = world.add_ball(200, 0)
    ship = world.add_ball(0, 0, steering=STEERING, steering_ai={
        'base_distance': 100, 'distance_variance': 20, 'angle_variance': 0,
        'query_radius': 1})
    ship.steering_ai.target_id = ball.entity_id
    return world, ship, ball


def test_follow(chase):
    world, ship, ball = chase
    world.run(3)
    ball.cymunk_physics.body.velocity = 100, 0
    ball.cymunk_physics.body.activate()
    before = ship.position.x
    world.run(4)
    assert ship.position.x > before + 200


def test_followed_entity_is_removed(chase):
    """The ship must not follow whoever gets the same entity_id next."""
    world, ship, ball = chase
    world.run(1)
    world.gameworld.remove_entity(ball.entity_id)
    world.run(1)
    assert ship.steering_ai.target_id in (None, -1, 2 ** 32 - 1)
    assert not ship.steering.active


def test_remove_while_steering(world):
    ship = world.add_ball(0, 0, steering={**STEERING, 'target': (400, 0)})
    ship.steering.active = True
    world.run(1)
    world.gameworld.remove_entity(ship.entity_id)
    world.run(1)
    assert world.count == 0
    assert world['cymunk_physics'].space.constraints == []


@pytest.mark.parametrize('set_later', [False, True])
def test_do_not_follow_a_stranger(chase, set_later):
    """Somebody else gets the entity_id, before the ship looked again"""
    world, _, ball = chase
    ball_id = ball.entity_id
    ship = world.add_ball(0, 200, steering=STEERING, steering_ai={
        'target': None if set_later else ball_id, 'query_radius': 1})
    if set_later:
        ship.steering_ai.target_id = ball_id
    world.gameworld.remove_entity(ball_id)
    for _ in range(world.gameworld.zones['general']):
        stranger = world.add_ball(1000, 200)
        if stranger.entity_id == ball_id:
            break
    assert stranger.entity_id == ball_id
    world.run(2)
    assert ship.steering_ai.target_id == 2 ** 32 - 1
    assert ship.position.pos == pytest.approx((0, 200), abs=1)
    # Unless the game says so
    ship.steering_ai.target_id = ball_id
    world.run(2)
    assert ship.steering_ai.target_id == ball_id
    assert ship.position.x > 50
