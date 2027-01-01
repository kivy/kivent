"""Save a game, and go on later."""
import json
import math
import os

import pytest
from conftest import SYSTEMS, World, physics
from kivent_core.systems.gamesystem import GameSystem
from kivent_core.systems.save_system import pack, unpack
from kivy.factory import Factory


class HealthSystem(GameSystem):
    """What a beginner would write"""


@pytest.fixture(autouse=True)
def health(monkeypatch):
    Factory.register('HealthSystem', cls=HealthSystem)
    monkeypatch.setitem(SYSTEMS, 'health', 'HealthSystem')
    yield
    Factory.unregister('HealthSystem')


class Game:
    def __init__(self, folder, *names):
        self.world = World('position', *names, 'saves')
        self.saves = self.world['saves']
        self.saves.folder = str(folder)

    def add(self, name='', **components):
        entity_id = self.saves.init_entity(
            components, list(components), name=name)
        return self.world.gameworld.entities[entity_id]

    def find(self, name):
        return [self.world.gameworld.entities[entity_id]
                for entity_id in self.saves.find(name)]


@pytest.fixture
def start(tmp_path):
    """Each call starts the app again. The files stay."""
    return lambda *names: Game(tmp_path, *names)


def test_go_on_after_a_new_start(start):
    game = start('health')
    hero = game.add('hero', position=(10, 20), health={'points': 5})
    hero.position.pos = 300, 40
    hero.health.points -= 2
    game.saves.write('slot 1', level=3, gems={'red', 'blue'})

    game = start('health')
    assert game.saves.read('slot 1') == {'level': 3, 'gems': {'red', 'blue'}}
    hero, = game.find('hero')
    assert hero.position.pos == (300, 40)
    assert hero.health.points == 3


def test_go_back_in_the_same_game(start):
    game = start('health')
    for n in range(5):
        game.add('ghost', position=(n, 0), health={'points': n})
    game.saves.write('a')
    for ghost in game.find('ghost')[:3]:
        game.world.gameworld.remove_entity(ghost.entity_id)
    game.add('ghost', position=(99, 0), health={'points': 99})
    game.add('bullet', position=(99, 0))
    game.saves.read('a')
    assert [ghost.health.points for ghost in game.find('ghost')] == [
        0, 1, 2, 3, 4]
    assert not game.find('bullet')
    assert game.world.count == 5


def test_the_rest_stays(start):
    """What comes from the gameworld itself is not touched"""
    game = start()
    tree = game.world.add(position=(1, 2))
    game.add(position=(3, 4))
    game.saves.write('a')
    tree.position.pos = 5, 6
    game.saves.read('a')
    assert game.world.count == 2
    assert tree.position.pos == (5, 6)


def test_removed_things_do_not_come_back(start):
    """Also if somebody else has the same number now"""
    game = start()
    gem = game.add('gem', position=(1, 1))
    game.world.gameworld.remove_entity(gem.entity_id)
    tree = game.world.add(position=(2, 2))
    assert tree.entity_id == gem.entity_id
    assert not game.find('gem')
    game.saves.write('a')
    game = start()
    game.saves.read('a')
    assert game.world.count == 0


def test_same_order(start):
    """What was made first is drawn first, also if numbers are used again"""
    game = start()
    things = [game.add(str(n), position=(n, 0)) for n in range(6)]
    for n in 1, 3:
        game.world.gameworld.remove_entity(things[n].entity_id)
    for n in 6, 7:
        game.add(str(n), position=(n, 0))
    game.saves.write('a')
    game = start()
    game.saves.read('a')
    assert [saved.name for saved in game.saves.saved()] == list('024567')


def test_physics_goes_on_exactly(start):
    """Two balls fly and bump. One game is saved in the middle of it."""
    def ball(x, speed):
        return physics((x, 100), 10, (speed, 30), .5, 2., 'circle', {
            'inner_radius': 0, 'outer_radius': 10, 'mass': 10,
            'offset': (0, 0)})

    def state(game):
        return [(*each.cymunk_physics.body.position,
                 *each.cymunk_physics.body.velocity,
                 each.cymunk_physics.body.angle,
                 each.cymunk_physics.body.angular_velocity)
                for each in game.find('ball')]

    names = 'rotate', 'cymunk_physics'
    game = start(*names)
    for x, speed in (100, 150), (300, -150):
        game.add('ball', position=(x, 100), rotate=.5,
                 cymunk_physics=ball(x, speed))
    game.world.run(.3)
    game.saves.write('a')
    before = state(game)
    game.world.run(1)
    later = state(game)
    game = start(*names)
    game.saves.read('a')
    assert state(game) == [pytest.approx(each) for each in before]
    assert game.find('ball')[0].position.x == pytest.approx(before[0][0])
    game.world.run(1)
    assert state(game) == [pytest.approx(each, abs=.01) for each in later]
    assert later[0][2] < 0 < later[1][2]


def test_systems_of_kivent(start, picture):
    game = start('rotate', 'scale', 'color', 'lifespan', 'renderer')
    thing = game.add(
        'x', position=(1, 2), rotate=0., scale=1., color=(1, 2, 3, 4),
        lifespan={'lifespan': 5.}, renderer={'texture': picture})
    thing.rotate.r = math.pi
    thing.scale.sx = 3
    thing.color.rgba = 9, 8, 7, 6
    thing.renderer.render = False
    game.world.run(1)
    game.saves.write('a')
    game = start('rotate', 'scale', 'color', 'lifespan', 'renderer')
    game.saves.read('a')
    thing, = game.find('x')
    assert thing.rotate.r == pytest.approx(math.pi)
    assert (thing.scale.sx, thing.scale.sy) == (3, 1)
    assert tuple(thing.color.rgba) == (9, 8, 7, 6)
    assert thing.renderer.render is False
    assert thing.lifespan.current_time == pytest.approx(1, abs=.02)
    game.world.run(4.1)
    assert game.world.count == 0


def test_a_part_that_is_not_in_the_message(start):
    game = start('health')
    game.saves.parts = {'health': ['shield']}
    hero = game.add('hero', position=(0, 0), health={'points': 1, 'shield': 0})
    hero.health.shield = 7
    game.saves.write('a')
    game = start('health')
    game.saves.read('a')
    assert game.find('hero')[0].health.shield == 7


def test_a_component_that_was_removed(start):
    game = start('health')
    hero = game.add('hero', position=(0, 0), health={'points': 1})
    game.world['health'].remove_component(
        hero.get_component_index('health'))
    hero.load_order.remove('health')
    game.saves.write('a')
    game = start('health')
    game.saves.read('a')
    assert game.find('hero')[0].load_order == ['position', 'saves']


def test_save_again_after_reading(start):
    game = start('health')
    game.add('hero', position=(0, 0), health={'points': 9})
    for points in 8, 7, 6:
        game.find('hero')[0].health.points = points
        game.saves.write('a')
        game = start('health')
        game.saves.read('a')
        assert game.find('hero')[0].health.points == points


def test_the_message_can_change_later(start):
    """A game often uses the same dictionary for many things"""
    game = start('health')
    message = {'position': (0, 0), 'health': {'points': 1, 'bag': []}}
    game.saves.init_entity(message, ['position', 'health'], name='a')
    message['health']['points'] = 50
    message['position'] = 7, 7
    game.saves.write('a')
    game.saves.read('a')
    thing, = game.find('a')
    assert thing.health.points == 1 and thing.position.pos == (0, 0)


def test_no_such_save(start):
    game = start()
    game.add('hero', position=(0, 0))
    assert game.saves.read('nothing') is None
    assert game.find('hero')


@pytest.mark.parametrize('broken', ['', '{"format": 1, "val', '[]', '{}'])
def test_the_computer_goes_off_while_saving(start, tmp_path, broken):
    game = start()
    game.saves.write('a', level=1)
    game.saves.write('a', level=2)
    # Only a part of the new file was written
    (tmp_path / 'a.json').write_text(broken)
    assert game.saves.read('a') == {'level': 1}
    # Or the old one was moved away, and the new one isn't there yet
    os.remove(tmp_path / 'a.json')
    assert game.saves.read('a') == {'level': 1}
    assert game.saves.names() == ['a']
    game.saves.write('a', level=3)
    assert game.saves.read('a') == {'level': 3}


def test_broken_and_nothing_else(start, tmp_path):
    game = start()
    hero = game.add('hero', position=(0, 0))
    (tmp_path / 'a.json').write_text('oh no')
    assert game.saves.read('a') is None
    assert game.find('hero')[0].entity_id == hero.entity_id


def test_from_a_newer_kivent(start, tmp_path):
    game = start()
    game.saves.write('a', level=1)
    data = json.loads((tmp_path / 'a.json').read_text())
    data['format'] = 99
    (tmp_path / 'a.json').write_text(json.dumps(data))
    assert game.saves.read('a') is None


def test_an_error_keeps_the_old_save(start):
    game = start()
    game.saves.write('a', level=1)
    with pytest.raises(TypeError, match=r"values\['hero'\] is a object"):
        game.saves.write('a', hero=object())
    assert game.saves.read('a') == {'level': 1}


def test_names_and_delete(start, tmp_path):
    game = start()
    assert game.saves.names() == []
    for n, slot in enumerate(['one', 'zwei 2', 'três']):
        game.saves.write(slot)
        os.utime(tmp_path / f'{slot}.json', (n, n))
    assert game.saves.names() == ['três', 'zwei 2', 'one']
    game.saves.write('one')
    assert game.saves.names()[0] == 'one'
    game.saves.delete('one')
    game.saves.delete('not there')
    assert game.saves.names() == ['três', 'zwei 2']
    assert game.saves.read('one') is None


@pytest.mark.parametrize('slot', ['', '../a', 'a/b', 'a.b', ' a', 'a\n'])
def test_wrong_names(start, slot):
    game = start()
    for call in game.saves.write, game.saves.read, game.saves.delete:
        with pytest.raises(ValueError, match='name of a save'):
            call(slot)


def test_can_not_be_saved(start):
    game = start('health')
    with pytest.raises(TypeError, match=r"health\['boss'\] is a Game"):
        game.add(position=(0, 0), health={'boss': game})
    assert game.world.count == 0


@pytest.mark.parametrize('value', [
    None, True, 3, 2.5, 'ü', (), (1, (2, [3])), {1, 2}, {'a': (1,)},
    {1: 'a', (2, 3): 'b'}, {'(tuple)': 1}, {'(pairs)': {'(set)': (1,)}}, {}])
def test_every_kind_of_value(value):
    again = unpack(json.loads(json.dumps(pack(value, 'x'))))
    assert again == value and type(again) is type(value)
