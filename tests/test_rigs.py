"""Characters from other programs. Now this is only Rigby2D."""
import json
import struct
import zlib

import pytest

from conftest import FRAME
from kivent_core.managers.resource_managers import texture_manager
from kivent_skeleton.ik import Bones, curve, ik_at, shortest, value_at
from kivent_skeleton.rigs import read_rig
from kivent_skeleton.skeleton import Move

ATLAS = '''toy.png
size: 64, 32
filter: Linear, Linear
hand
bounds: 2, 4, 10, 6
hat
bounds: 20, 0, 8, 8
'''


def png(wide, high):
    """A white picture"""
    def chunk(kind, data):
        return (struct.pack('>I', len(data)) + kind + data
                + struct.pack('>I', zlib.crc32(kind + data)))
    return (b'\x89PNG\r\n\x1a\n'
            + chunk(b'IHDR', struct.pack('>IIBBBBB', wide, high, 8, 6, 0, 0, 0))
            + chunk(b'IDAT', zlib.compress(
                (b'\0' + b'\xff' * 4 * wide) * high))
            + chunk(b'IEND', b''))


PNG = png(64, 32)


def toy(folder, **more):
    data = {
        'skeleton': {'spine': '4.3.0'},
        'bones': [{'name': 'root'},
                  {'name': 'arm', 'parent': 'root', 'x': 10, 'rotation': 90}],
        'slots': [{'name': 'arm', 'bone': 'arm', 'attachment': 'hand'},
                  {'name': 'head', 'bone': 'root', 'attachment': 'hat'}],
        'skins': [{'name': 'default', 'attachments': {'arm': {
                      'hand': {'x': 5, 'width': 10, 'height': 6},
                      'fist': {'path': 'hand', 'rotation': 90, 'x': 3,
                               'scaleX': 2, 'width': 10, 'height': 6}}}},
                  {'name': 'party', 'attachments': {'head': {
                      'hat': {'width': 8, 'height': 8}}}}],
        'animations': {}, **more}
    (folder / 'toy.json').write_text(json.dumps(data))
    (folder / 'toy.atlas').write_text(ATLAS)
    (folder / 'toy.png').write_bytes(PNG)
    return folder / 'toy.json'


def read(file):
    return read_rig(file, 'toy')


def moving(folder, **timelines):
    return read(toy(folder, animations={'go': {'bones': timelines}}))


def test_bones_and_pictures(tmp_path):
    character = read(toy(tmp_path))
    assert character.atlas == {'toy.png': {'toy/hand': [2, 22, 10, 6],
                                           'toy/hat': [20, 24, 8, 8]}}
    assert character.bones[1] == {'name': 'arm', 'parent': 'root', 'x': 10,
                                  'y': 0, 'angle': 90}
    assert character.notes == []
    # A turned picture has a bone of its own
    fist = character.skeleton['parts'][1]
    assert character.bones[2] == {'name': fist['bone'], 'parent': 'arm',
                                  'x': 3, 'y': 0, 'angle': 90}
    assert (fist['x'], fist['width'], fist['hidden']) == (0, 20, True)


def test_clothes(tmp_path):
    character = read(toy(tmp_path))
    assert character.skins == ['party']
    assert character.shown() == {'arm/default/hand'}
    assert character.shown(skin='party') == {'arm/default/hand',
                                             'head/party/hat'}


def test_a_picture_changes_in_a_move(tmp_path):
    character = read(toy(tmp_path, animations={'go': {'slots': {'arm': {
        'attachment': [{'time': .5, 'name': 'fist'}, {'time': 1}]}}}}))
    assert [character.shown('go', t) for t in (0, .5, 1)] == [
        {'arm/default/hand'}, {'arm/default/fist'}, set()]


@pytest.mark.parametrize('how', [
    None, 'stepped', [.9, 0, .1, 80], [0, 80, 1, 0]])
def test_moves_are_the_same(tmp_path, how):
    keys = [{'time': .2, 'value': 5, 'curve': how}, {'time': 1.2, 'value': 80}]
    if how is None:
        del keys[0]['curve']
    elif how != 'stepped':
        keys[0]['curve'] = [.2 + how[0], how[1], .2 + how[2], how[3]]
    character = moving(tmp_path, arm={'rotate': keys})
    move = Move('go', character.index, character.moves['go'])
    assert move.length == pytest.approx(1.2)
    # The last curve starts like a wall. Nobody sees 3 degrees for one frame.
    limit = 3 if how == [0, 80, 1, 0] else 1
    wrong = [t / 100 for t in range(120)
             if abs(move.pose_at(t / 100)[4]
                    - value_at(keys, 'value', t / 100)) > limit]
    # Only a sudden jump takes a moment: the first key, and after 'stepped'
    assert all(.18 < t < .2 or how == 'stepped' and t > 1.18 for t in wrong)


def test_the_body_moves(tmp_path):
    character = moving(tmp_path, root={
        'translate': [{}, {'time': 1, 'x': 40, 'y': -20}]})
    move = Move('go', character.index, character.moves['go'])
    assert move.pose_at(.5)[:2] == pytest.approx((20, -10), abs=.1)


def test_a_loop_ends_as_it_begins(tmp_path):
    there = moving(tmp_path, arm={'rotate': [{}, {'time': 1, 'value': 9}]})
    back = moving(tmp_path, arm={'rotate': [
        {}, {'time': 1, 'value': 9}, {'time': 2}]})
    assert not there.moves['go']['loop']
    assert back.moves['go']['loop'] and back.moves['go']['length'] == 2


def test_curve_is_a_real_bezier():
    # The same handles as a straight line
    assert curve((0, 3), (0, 6), [1, 2, 2, 4], 1.2) == pytest.approx(2.4)


def test_it_says_what_is_missing(tmp_path):
    character = read(toy(
        tmp_path, constraints=[{'type': 'physics', 'name': 'hair'}],
        animations={'go': {'bones': {'arm': {'scale': [{'x': 2}]}}}},
        skins=[{'name': 'default', 'attachments': {'arm': {
            'hand': {'type': 'mesh'}}}}]))
    assert character.notes == [
        'helper hair: physics does not work', 'picture hand: mesh is not drawn',
        'move go: scale of bone arm']


@pytest.mark.parametrize('line, words', [
    ('rotate: 90', 'Rotation'), ('offsets: 0, 0, 9, 9', 'Strip')])
def test_atlas_options_that_do_not_work(tmp_path, line, words):
    file = toy(tmp_path)
    (tmp_path / 'toy.atlas').write_text(ATLAS + line + '\n')
    with pytest.raises(ValueError, match=words):
        read(file)


# IK

LEG = [{'name': 'root'},
       {'name': 'hip', 'parent': 'root', 'y': 100},
       {'name': 'thigh', 'parent': 'hip', 'rotation': -80, 'length': 50},
       {'name': 'shin', 'parent': 'thigh', 'x': 50, 'rotation': -20,
        'length': 40},
       {'name': 'goal', 'parent': 'root', 'x': 10, 'y': 20}]


def leg(**more):
    return {'name': 'leg', 'bones': ['thigh', 'shin'], 'target': 'goal',
            **more}


def end(rig, *args):
    """Where the end of the leg is"""
    return rig.point(rig.pose(*args)[1]['shin'], 40)[:2]


def test_the_leg_reaches_its_target():
    assert end(Bones(LEG, [leg()])) == pytest.approx((10, 20), abs=1e-3)


def test_the_knee_bends_to_both_sides():
    left, right = (Bones(LEG, [leg(bendPositive=bend)]).pose()[1]['shin']
                   for bend in (True, False))
    assert left[0] < 5 < right[0]


def test_a_target_too_far_away():
    far = [*LEG[:4], {'name': 'goal', 'parent': 'root', 'x': 300, 'y': 100}]
    x, y = end(Bones(far, [leg()]))
    assert (x, y) == pytest.approx((90, 100), abs=.05)
    x, y = end(Bones(far, [leg(softness=30)]))
    assert 80 < x < 90


def test_mix_goes_from_the_pose_to_the_target():
    keys = [{'mix': 0}, {'time': 1}]
    assert ik_at(leg(), keys, .25)['mix'] == .25
    # Rigby2D doesn't hold the value here, and so we don't
    assert ik_at(leg(), [{'mix': 0, 'curve': 'stepped'}, {'time': 1}],
                 .25)['mix'] == .25
    move = {'ik': {'leg': keys}}
    rig = Bones(LEG, [leg()])
    assert end(rig, 0, move) == pytest.approx(end(Bones(LEG, [])))
    assert end(rig, 1, move) == pytest.approx((10, 20), abs=1e-3)
    # Before the first key, it is as it was set up
    assert ik_at(leg(mix=.3), [{'time': 1}], .5)['mix'] == .3


def test_one_bone_looks_at_its_target():
    rig = Bones(LEG, [leg(bones=['shin'])])
    x, y, angle = rig.pose()[1]['shin']
    assert rig.point((x, y, angle), 30)[1] < y
    assert shortest(angle - rig.pose()[1]['shin'][2]) == 0
    goal = rig.pose()[1]['goal']
    long = ((goal[0] - x) ** 2 + (goal[1] - y) ** 2) ** .5
    assert rig.point((x, y, angle), long)[:2] == pytest.approx(goal[:2])


def test_the_body_is_the_bone_that_moves(tmp_path):
    """The hip jumps, the root above it doesn't, and the target is gone"""
    character = read(toy(
        tmp_path, bones=LEG, ik=[leg()],
        slots=[{'name': 'arm', 'bone': 'thigh', 'attachment': 'hand'},
               {'name': 'head', 'bone': 'hip', 'attachment': 'hat'}],
        animations={'go': {'bones': {
            'root': {'translate': [{}, {'time': 1, 'x': 7}]},
            'hip': {'translate': [{}, {'time': 1, 'y': -30}]}}}}))
    assert character.notes == []
    assert [bone['name'] for bone in character.bones[:3]] == [
        'hip', 'thigh', 'shin']
    last = character.moves['go']['poses'][-1]
    assert (last['x'], last['y']) == pytest.approx((7, -30))


# In a game

@pytest.fixture
def world(make_world):
    yield make_world('position', 'skeleton', 'renderer')
    if 'toy.png' in texture_manager.loaded_textures:
        texture_manager.unload_texture('toy.png')


# The arm goes up to the middle, and there the hand becomes a fist
PUNCH = {'punch': {
    'bones': {'arm': {'rotate': [
        {}, {'time': .5, 'value': 90}, {'time': 1, 'value': 20}]}},
    'slots': {'arm': {'attachment': [
        {'time': .5, 'name': 'fist'}, {'time': .8, 'name': 'hand'}]}}},
    'turn': {'bones': {'arm': {'rotate': [
        {}, {'time': .5, 'value': 30}, {'time': 1}]}},
        'slots': {'arm': {'attachment': [{'time': .5, 'name': 'fist'}]}}}}


def add(world, move='punch', x=500, **more):
    entity_id = world['skeleton'].add_character('toy', (x, 0), move, **more)
    return world.gameworld.entities[entity_id]


def drawn(entity):
    """Numbers of the pictures that are seen"""
    corners = [vertex.pos for vertex in entity.renderer.model.vertices]
    return {i // 4 for i in range(0, len(corners), 4)
            if len({tuple(pos) for pos in corners[i:i + 4]}) > 1}


HAND, FIST, HAT = range(3)


def test_load_rig(world, tmp_path):
    skeleton = world['skeleton'].load_rig('toy', toy(
        tmp_path, animations=PUNCH))
    assert skeleton is world['skeleton'].skeletons['toy']
    assert list(skeleton.moves) == ['punch', 'turn']
    assert skeleton.skins == ['default', 'party']
    assert skeleton.notes == []
    body = add(world).skeleton
    assert body.point_on('arm', 5) == pytest.approx((10, 5), abs=1e-3)
    world.run(.5)
    assert body.point_on('arm', 5) == pytest.approx((5, 0), abs=.1)


def test_a_character_without_moves(world, tmp_path):
    skeleton = world['skeleton'].load_rig('toy', toy(tmp_path))
    assert list(skeleton.moves) == ['rest']
    assert drawn(add(world, 'rest')) == {HAND}


def test_pictures_change_by_themselves(world, tmp_path):
    world['skeleton'].load_rig('toy', toy(tmp_path, animations=PUNCH))
    one, other = add(world), add(world, 'turn')
    looks = []
    for _ in range(6):
        world.run(.15)
        looks.append((one.skeleton.time, drawn(one), drawn(other)))
    for time, first, second in looks:
        assert first == ({FIST} if .5 <= time < .8 else {HAND})
        assert second == ({FIST} if .5 <= time else {HAND})
    # Another move starts with its own pictures
    world['skeleton'].play(one.entity_id, 'turn')
    world.run(FRAME)
    assert drawn(one) == {HAND}
    # Backwards, a loop begins at its end
    world['skeleton'].play(one.entity_id, 'turn', rate=-1, restart=True)
    world.run(.2)
    assert drawn(one) == {FIST}


def test_wear(world, tmp_path):
    system = world['skeleton']
    system.load_rig('toy', toy(tmp_path, animations=PUNCH))
    one, other = add(world), add(world)
    system.wear(one.entity_id, 'party')
    assert (drawn(one), drawn(other)) == ({HAND, HAT}, {HAND})
    world.run(.6)
    assert (drawn(one), drawn(other)) == ({FIST, HAT}, {FIST})
    # What show has done stays when a picture changes
    system.show(one.entity_id, 'head/party/hat', False)
    world.run(.3)
    assert drawn(one) == {HAND}
    system.wear(one.entity_id)
    assert drawn(one) == {HAND}
    with pytest.raises(ValueError, match='no skin'):
        system.wear(one.entity_id, 'winter')


def test_a_new_character_starts_in_normal_clothes(world, tmp_path):
    system = world['skeleton']
    system.load_rig('toy', toy(tmp_path, animations=PUNCH))
    old = add(world).entity_id
    system.wear(old, 'party')
    world.gameworld.remove_entity(old)
    world.run(FRAME)
    new = add(world)
    assert new.entity_id == old and drawn(new) == {HAND}


@pytest.mark.parametrize('content, words', [
    ('{"armature": []}', 'can open files from: Rigby2D'),
    ('[1]', 'does not know'), ('<xml>', 'does not know'),
    ('{"bones": [], "parts": []}', 'load_skeleton')])
def test_other_files(world, tmp_path, content, words):
    file = tmp_path / 'other.json'
    file.write_text(content)
    with pytest.raises(ValueError, match=words):
        world['skeleton'].load_rig('toy', file)


def test_the_same_name_twice(world, tmp_path):
    file = toy(tmp_path)
    world['skeleton'].load_rig('toy', file)
    with pytest.raises(ValueError, match='already is a skeleton'):
        world['skeleton'].load_rig('toy', file)
    with pytest.raises(ValueError, match='already is a picture'):
        world['skeleton'].load_rig('other', file)
