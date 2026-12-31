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


THINGS = {
    'circle': {'inner_radius': 0, 'outer_radius': 30, 'offset': (0, 0)},
    'box': {'width': 200, 'height': 30},
    'segment': {'a': (-100, 0), 'b': (100, 0), 'radius': 5},
    'poly': {'vertices': [(-30, -20), (0, 30), (30, -20)], 'offset': (0, 0)}}


class Flight:
    """A ship that follows a ball, with things in its way"""
    def __init__(self, make_world, goal=(800, 0), **options):
        self.world = make_world('position', 'rotate', 'cymunk_physics',
                                'steering', 'steering_ai')
        self.physics = self.world['cymunk_physics']
        self.world['steering_ai'].physics_system = self.physics
        self.goal = self.world.add_ball(*goal)
        self.ship = self.world.add_ball(
            0, 0, collision_type=5, steering=STEERING, steering_ai={
                'target': self.goal.entity_id, 'desired_distance': 0,
                'base_distance': 0, 'angle_variance': 0,
                'distance_variance': 60, **options})
        self.bumps = 0
        self.physics.space.add_collision_handler(5, 1, begin=self.bump)

    def bump(self, space, arbiter):
        self.bumps += 1
        return True

    def put(self, x, y, kind='circle', mass=0, angle=0, **shape):
        shape = {**THINGS[kind], 'mass': mass or 1, **shape}
        return self.world.add(
            position=(x, y), rotate=angle, cymunk_physics=physics(
                (x, y), mass, (0, 0), angle, 0, kind, shape))

    def fly(self, seconds=10):
        """Returns how far to the side it was, until it is there"""
        sides = []
        for _ in range(seconds * 10):
            self.world.run(.1)
            x, y = self.ship.position.pos
            sides.append(y)
            to_x, to_y = self.goal.position.pos
            if (x - to_x) ** 2 + (y - to_y) ** 2 < 90 ** 2:
                return sides
        pytest.fail(f'The ship did not arrive, it is at {x}, {y}')


@pytest.mark.parametrize('mass', [0, 10, 100])
@pytest.mark.parametrize('y', [30, 0, -30])
def test_steer_around_something(make_world, mass, y):
    """Not into it, even if it is exactly in the way"""
    flight = Flight(make_world)
    flight.put(400, y, mass=mass)
    sides = flight.fly()
    assert flight.bumps == 0
    # On the side where there is more space
    side = max(sides, key=abs)
    assert side < -10 if y > 0 else side > 10 if y < 0 else abs(side) > 10


@pytest.mark.parametrize('kind', THINGS)
@pytest.mark.parametrize('angle', [0, .7, 1.57, 2.5])
def test_steer_around_every_shape(make_world, kind, angle):
    flight = Flight(make_world)
    flight.put(400, 20, kind, angle=angle)
    flight.fly()
    assert flight.bumps == 0


def test_nothing_in_the_way(make_world):
    """Neither things that are far away, nor sensors, nor what is behind the
    goal"""
    flight = Flight(make_world)
    flight.put(400, 200)
    flight.put(950, 0)
    sensor = flight.put(300, 10)
    sensor.cymunk_physics.shapes[0].sensor = True
    assert max(map(abs, flight.fly())) < 1


def test_a_heavy_target_does_not_push_the_ship_away(make_world):
    flight = Flight(make_world)
    flight.world.gameworld.remove_entity(flight.goal.entity_id)
    flight.goal = flight.put(500, 0, mass=0)
    flight.ship.steering_ai.target_id = flight.goal.entity_id
    assert max(map(abs, flight.fly())) < 1


def test_things_all_around(make_world):
    flight = Flight(make_world)
    for x, y in ((250, 20), (400, -70), (400, 90), (540, 0), (660, 80),
                 (660, -90)):
        flight.put(x, y, outer_radius=25)
    flight.fly(12)
    assert flight.bumps == 0


def test_something_on_top_of_the_ship(make_world):
    flight = Flight(make_world)
    thing = flight.put(0, 0)
    flight.world.run(.1)
    assert all(abs(part) < 2000 for part in flight.ship.steering.target)
    flight.world.gameworld.remove_entity(thing.entity_id)
    flight.fly()


def test_smaller_than_the_ship(make_world):
    """The ship doesn't look further than its own side"""
    flight = Flight(make_world, query_radius=5)
    flight.put(400, 100)
    assert max(map(abs, flight.fly())) < 1
