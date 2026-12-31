"""Characters made of bones"""
import json
from math import atan2, degrees

import pytest

from conftest import ASSETS, FRAME
from kivent_core.managers.resource_managers import texture_manager
from kivent_skeleton.skeleton import Move, Skeleton

ROBOT = ASSETS.parent / '20_robot'
SYSTEMS = 'position', 'skeleton', 'renderer'


@pytest.fixture(scope='session')
def robot_pictures():
    texture_manager.load_atlas(str(ROBOT / 'assets' / 'robot.atlas'))


@pytest.fixture
def world(make_world):
    return make_world(*SYSTEMS)


@pytest.fixture
def robots(world, robot_pictures):
    """A world that knows the robot of example 20"""
    skeleton = world['skeleton'].load_skeleton(
        'robot', str(ROBOT / 'robot.json'))
    for file in (ROBOT / 'moves').glob('*.json'):
        skeleton.load_move(file)
    return world


def add(world, move='stand', x=500, skeleton='robot', **more):
    entity_id = world['skeleton'].add_character(
        skeleton, (x, 0), move, **more)
    return world.gameworld.entities[entity_id]


def make_stick(world, picture, turn=90, **settings):
    """A bone of 10 pixels on the end of another one, that turns"""
    skeleton = world['skeleton'].load_skeleton('stick', {
        'bones': [{'name': 'a'},
                  {'name': 'b', 'parent': 'a', 'x': 10, **settings}],
        'parts': [{'bone': 'b', 'image': picture, 'x': 5,
                   'width': 10, 'height': 4}],
        'areas': [{'name': 'tip', 'bone': 'b', 'start': 0, 'end': 5,
                   'radius': 30}]})
    skeleton.add_move('wait', {'poses': [{'time': 0}]})
    skeleton.add_move('turn', {'poses': [
        {'time': 0}, {'time': .1, 'angles': {'a': turn}}]})
    skeleton.add_move('bent', {'poses': [
        {'time': 0, 'angles': {'a': 90, 'b': 90}}]})
    skeleton.add_move('fly', {'poses': [
        {'time': 0}, {'time': FRAME, 'x': 200}]})
    return skeleton


def test_bones_follow_their_parent(world, picture):
    make_stick(world, picture)
    entity = add(world, 'bent', skeleton='stick')
    body = entity.skeleton
    assert body.point_on('a', 10) == pytest.approx((0, 10), abs=1e-4)
    assert body.point_on('b', 10) == pytest.approx((-10, 10), abs=1e-4)
    # The corners of the picture are there too
    corners = sorted(tuple(round(v, 3) for v in vertex.pos)
                     for vertex in entity.renderer.model.vertices)
    assert corners == [(-10, 8), (-10, 12), (0, 8), (0, 12)]
    # It looks to the other side, and is twice as large
    body.facing, body.scale = -1, 2
    assert body.point_on('b', 10) == pytest.approx((20, 20), abs=1e-4)


def test_a_move_goes_through_its_poses():
    move = Move('move', {'a': 0}, {'poses': [
        {'time': 0, 'x': 1, 'angles': {'a': 0}},
        {'time': 1, 'x': 5, 'angles': {'a': 60}},
        {'time': 3, 'x': 2, 'angles': {'a': 20}}]})
    for time, x, angle in ((0, 1, 0), (1, 5, 60), (3, 2, 20), (9, 2, 20)):
        pose = move.pose_at(time)
        assert (pose[0], pose[3]) == pytest.approx((x, angle), abs=1e-3)
    # It doesn't swing further than the poses
    angles = [move.pose_at(i / 100)[3] for i in range(301)]
    assert max(angles) <= 60.001 and min(angles) >= -.001


def test_it_turns_the_short_way():
    move = Move('move', {'a': 0}, {'poses': [
        {'time': 0, 'angles': {'a': 170}},
        {'time': 1, 'angles': {'a': -170}}]})
    assert move.pose_at(.5)[3] == pytest.approx(180, abs=1e-3)


@pytest.mark.parametrize('data, words', [
    ({'poses': []}, 'first pose'),
    ({'poses': [{'time': 1}]}, 'first pose'),
    ({'poses': [{'time': 0}, {'time': 0}]}, 'later time'),
    ({'poses': [{'time': 0, 'angles': {'tail': 1}}]}, 'no bone'),
    ({'loop': True, 'length': 1, 'poses': [{'time': 0}, {'time': 1}]},
     'longer')])
def test_mistakes_in_a_move(data, words):
    with pytest.raises(ValueError, match=words):
        Move('move', {'a': 0}, data)


@pytest.mark.parametrize('bones, words', [
    ([{'name': 'a', 'parent': 'b'}], 'come before'),
    ([{'name': str(i)} for i in range(33)], 'only'),
    ([], 'only')])
def test_mistakes_in_a_skeleton(bones, words):
    with pytest.raises(ValueError, match=words):
        Skeleton('s', {'bones': bones, 'parts': []})


def test_moves_in_the_file_of_the_skeleton(world, picture, tmp_path):
    def turn(angle):
        return {'poses': [{'time': 0, 'angles': {'a': angle}}]}

    file = tmp_path / 'stick.json'
    file.write_text(json.dumps({
        'bones': [{'name': 'a'}],
        'parts': [{'bone': 'a', 'image': picture, 'width': 9, 'height': 9}],
        'moves': {'up': turn(90), 'back': turn(180)}}))
    skeleton = world['skeleton'].load_skeleton('stick', str(file))
    assert list(skeleton.moves) == ['up', 'back']
    body = add(world, 'up', skeleton='stick').skeleton
    assert body.point_on('a', 10) == pytest.approx((0, 10), abs=1e-4)
    # A move from a file of its own is added, or replaces the first one
    for name, angle in ('new', 0), ('back', 270):
        move = tmp_path / f'{name}.json'
        move.write_text(json.dumps(turn(angle)))
        skeleton.load_move(move)
    assert list(skeleton.moves) == ['up', 'back', 'new']
    body = add(world, 'back', skeleton='stick').skeleton
    assert body.point_on('a', 10) == pytest.approx((0, -10), abs=1e-4)


def test_a_mistake_in_a_move_of_the_skeleton():
    with pytest.raises(ValueError, match='no bone'):
        Skeleton('s', {'bones': [{'name': 'a'}], 'parts': [], 'moves': {
            'wag': {'poses': [{'time': 0, 'angles': {'tail': 1}}]}}})


def test_parts_have_to_be_in_one_atlas(world, picture, robot_pictures):
    part = {'bone': 'a', 'width': 1, 'height': 1}
    for parts, words in (
            ([], 'needs a part'),
            ([{**part, 'image': picture}, {**part, 'image': 'robot_hat'}],
             'one atlas')):
        with pytest.raises(ValueError, match=words):
            world['skeleton'].load_skeleton(
                'wrong', {'bones': [{'name': 'a'}], 'parts': parts})
    make_stick(world, picture)
    with pytest.raises(ValueError, match='already'):
        make_stick(world, picture)


def soles(entity):
    """Where both feet are in the world"""
    x, y = entity.position.pos
    return [(x + a, y + b) for a, b in (
        entity.skeleton.point_on(name, 0, -13)
        for name in ('foot', 'foot_back'))]


@pytest.mark.parametrize('facing', [1, -1])
def test_feet_do_not_slide(robots, facing):
    """While the robot walks, the foot on the ground stays where it is"""
    entity = add(robots, 'walk', facing=facing)
    before, slides = soles(entity), []
    for _ in range(180):
        robots.run(FRAME)
        now = soles(entity)
        slides += [abs(new[0] - old[0]) for old, new in zip(before, now)
                   if old[1] < 1.2 and new[1] < 1.2]
        before = now
    assert len(slides) > 100
    # In one frame, the whole body moves about 2 pixels
    assert sum(slides) / len(slides) < .4
    assert (entity.position.x - 500) * facing == pytest.approx(390, abs=5)


@pytest.mark.parametrize('first, wait', [
    ('stand', .4), ('jump', .3), *(('walk', i / 10) for i in range(9))])
@pytest.mark.parametrize('second', ['stand', 'walk', 'wave'])
def test_smooth_from_any_moment(robots, first, wait, second):
    """No bone jumps when another move starts, and it keeps its speed"""
    entity = add(robots, first)
    robots.run(wait)
    poses = []

    def look(frames):
        for _ in range(frames):
            robots.run(FRAME)
            poses.append(entity.skeleton.pose[3:])
    look(6)
    robots['skeleton'].play(entity.entity_id, second, restart=True)
    look(18)

    speeds = [[(b - a + 180) % 360 - 180 for a, b in zip(p, q)]
              for p, q in zip(poses, poses[1:])]
    k = 5       # Here the new move starts
    # Degrees in one frame
    assert max(abs(b - a) for a, b in zip(speeds[k - 1], speeds[k])) < 9


def test_what_follows(robots):
    entity = add(robots)
    ended = []
    robots['skeleton'].move_end_callback = lambda *args: ended.append(args)
    robots['skeleton'].play(entity.entity_id, 'jump', then='walk')
    robots.run(1.2)
    assert (entity.skeleton.move, ended) == ('jump', [])
    robots.run(.2)
    assert entity.skeleton.move == 'walk'
    assert ended == [(entity.entity_id, 'jump')]


def test_without_a_next_move_it_stays(robots):
    entity = add(robots, 'jump')
    robots.run(2)
    assert entity.skeleton.ended and entity.skeleton.move == 'jump'
    robots['skeleton'].play(entity.entity_id, 'jump')
    assert not entity.skeleton.ended


def test_backwards(robots):
    entity = add(robots)
    robots['skeleton'].play(entity.entity_id, 'walk', rate=-1)
    robots.run(2)
    assert entity.position.x < 300
    assert entity.skeleton.facing == 1


def test_characters_do_not_share_their_pose(robots):
    one, two, alone = add(robots), add(robots), add(robots)
    robots['skeleton'].play(two.entity_id, 'jump')
    robots.run(.6)
    corners = [[vertex.pos for vertex in entity.renderer.model.vertices]
               for entity in (one, two, alone)]
    assert corners[0] == corners[2] != corners[1]


def test_remove(robots):
    """It leaves nothing behind, and there is room for the next one"""
    models = robots.gameworld.model_manager.models
    count = len(models)
    for _ in range(100):
        entities = [add(robots) for _ in range(15)]
        assert len(models) == count + 15
        robots.run(FRAME)
        for entity in entities:
            robots.gameworld.remove_entity(entity.entity_id)
        assert len(models) == count
    robots.run(FRAME)


def swing(world, picture, **settings):
    """The angle of the second bone in every frame, while the first turns"""
    make_stick(world, picture, **settings)
    entity = add(world, 'wait', skeleton='stick')
    world['skeleton'].play(entity.entity_id, 'turn')
    angles = []
    for _ in range(120):
        world.run(FRAME)
        (x1, y1), (x2, y2) = (
            entity.skeleton.point_on('b', x) for x in (0, 10))
        angles.append(degrees(atan2(y2 - y1, x2 - x1)))
    return angles


def test_a_loose_bone_comes_later_and_settles(make_world, picture):
    loose = swing(make_world(*SYSTEMS), picture, follow=5, calm=.5)
    stiff = swing(make_world(*SYSTEMS), picture)
    calm = swing(make_world(*SYSTEMS), picture, follow=5, calm=1)
    assert all(a < b - 5 for a, b in zip(loose[1:6], stiff[1:6]))
    assert max(loose) > 92 and max(calm) < 91   # Only one swings too far
    assert stiff[10] == pytest.approx(90, abs=.1)
    assert loose[-1] == pytest.approx(90, abs=.1)


def test_a_jolt_moves_only_loose_bones(robots):
    entity, twin = add(robots), add(robots)
    robots.run(.5)
    robots['skeleton'].jolt(entity.entity_id, 'head', 1500)
    robots['skeleton'].jolt(entity.entity_id, 'foot', 1500)
    way = []
    for _ in range(120):
        robots.run(FRAME)
        one, two = entity.skeleton, twin.skeleton
        way.append(one.point_on('head', 0, 40)[0]
                   - two.point_on('head', 0, 40)[0])
        assert one.point_on('foot', 20) == pytest.approx(
            two.point_on('foot', 20), abs=.01)
    assert min(way[:6]) < -5 and abs(way[-1]) < 1


def test_touch(robots):
    """The front hand of one robot, and the head of another one"""
    for far, expected in ((60, True), (400, False)):
        one, two = add(robots, 'jump'), add(robots, x=500 + far, facing=-1)
        found = None
        for _ in range(60):
            robots.run(FRAME)
            found = found or robots['skeleton'].touch(
                one.entity_id, ['hand'], two.entity_id, ['head'])
        assert bool(found) == expected
        if found:
            name, other, x, y = found
            assert (name, other) == ('hand', 'head')
            assert 480 < x < 620 and 150 < y < 330


def test_nothing_is_too_fast_to_touch(world, picture):
    """It moves 200 pixels in one update, over something small"""
    make_stick(world, picture)
    one = add(world, 'fly', skeleton='stick').entity_id
    two = add(world, 'wait', x=600, skeleton='stick').entity_id

    def touch():
        return world['skeleton'].touch(one, ['tip'], two, ['tip'])
    assert touch() is None
    world.run(FRAME)
    assert touch()[:2] == ('tip', 'tip')
    world.run(FRAME)
    assert touch() is None


def test_show(robots):
    entity = add(robots)
    data = json.loads((ROBOT / 'robot.json').read_text())
    hat = [part['image'] for part in data['parts']].index('robot_hat')

    def is_visible():
        corners = entity.renderer.model.vertices[4 * hat:4 * hat + 4]
        return len({tuple(vertex.pos) for vertex in corners}) == 4
    assert not is_visible()
    for visible in (True, False):
        robots['skeleton'].show(entity.entity_id, 'hat', visible)
        assert is_visible() == visible
        robots.run(FRAME)
        assert is_visible() == visible
    with pytest.raises(KeyError):
        robots['skeleton'].show(entity.entity_id, 'tail')


def seen(entity):
    """The names of the parts that can be seen. The corners of a hidden one
    are all in one point."""
    vertices = entity.renderer.model.vertices
    corners = [tuple(vertex.pos) for vertex in vertices]
    return {name for i, name in enumerate(entity.skeleton.skeleton.part_names)
            if len(set(corners[4 * i:4 * i + 4])) > 1}


def test_a_move_changes_pictures(robots):
    robots['skeleton'].skeletons['robot'].add_move('dress', {'poses': [
        {'time': 0},
        {'time': .1, 'show': {'hat': True, 'antenna': False}},
        {'time': .2}, {'time': .3}]})
    robot, other = add(robots), add(robots)
    usual = seen(robot)
    assert 'antenna' in usual and 'hat' not in usual
    robots['skeleton'].play(robot.entity_id, 'dress')
    looks = []
    for _ in range(18):
        robots.run(FRAME)
        looks.append(seen(robot))
    changed = usual - {'antenna'} | {'hat'}
    # Between .1 and .2 seconds, and only this robot
    assert looks[2] == usual and looks[8] == changed and looks[15] == usual
    assert all(look in (usual, changed) for look in looks)
    assert seen(other) == usual


def test_the_next_move_has_its_own_pictures(robots):
    system = robots['skeleton']
    system.skeletons['robot'].add_move('dress', {'poses': [
        {'time': 0, 'show': {'antenna': False}},
        {'time': .1, 'show': {'antenna': False}}]})
    robot = add(robots)
    system.show(robot.entity_id, 'hat')     # The game does this
    system.play(robot.entity_id, 'dress')
    robots.run(20 * FRAME)
    assert 'antenna' not in seen(robot)     # Also after its end
    assert 'hat' in seen(robot)
    system.play(robot.entity_id, 'stand')
    robots.run(FRAME)
    assert {'antenna', 'hat'} <= seen(robot)


def test_pictures_in_a_loop(robots):
    skeleton = robots['skeleton'].skeletons['robot']
    hat = {'hat': True}
    skeleton.add_move('wink', {'loop': True, 'length': 1, 'poses': [
        {'time': 0}, {'time': .5, 'show': hat}]})
    move = skeleton.moves['wink']
    assert [move.show_at(time) for time in (0, .4, .5, .9, 1.1, 1.6, -.2)] == [
        {}, {}, hat, hat, {}, hat, hat]
    robot = add(robots, 'wink')
    robots['skeleton'].play(robot.entity_id, 'wink', rate=-1)
    robots.run(6 * FRAME)
    assert 'hat' in seen(robot)


def test_a_move_shows_what_is_not_there(robots):
    with pytest.raises(ValueError, match="there is no part 'tail'"):
        robots['skeleton'].skeletons['robot'].add_move('wag', {
            'poses': [{'time': 0, 'show': {'tail': True}}]})


def test_hold(robots):
    """It keeps the pose from outside, until it gets a move again"""
    entity = add(robots, 'walk')
    robots.run(.5)
    robots['skeleton'].hold(entity.entity_id, 5, 20, {'head': 30, 'arm': 70})
    x, pose = entity.position.x, entity.skeleton.pose
    assert pose[:3] == [5, 20, 0] and sum(pose[3:]) == pytest.approx(100)
    robots.run(.5)
    assert (entity.position.x, entity.skeleton.pose) == (x, pose)
    robots['skeleton'].play(entity.entity_id, 'stand')
    robots.run(FRAME)
    assert entity.skeleton.pose[1] == pytest.approx(20, abs=2)
    robots.run(1)
    assert entity.skeleton.pose[1] < 0


def test_a_new_move_with_an_old_name(robots):
    """A character that plays the old one finishes it"""
    entity = add(robots, 'jump')
    robots.run(.3)
    skeleton = robots['skeleton'].skeletons['robot']
    skeleton.add_move('jump', {'poses': [{'time': 0}]})
    robots.run(.5)
    assert not entity.skeleton.ended
    robots['skeleton'].play(entity.entity_id, 'jump', restart=True)
    robots.run(FRAME)
    assert entity.skeleton.ended
