"""Sounds that come from a place. They are pretend sounds, so it is silent."""
import pytest
from conftest import FRAME
from kivent_core.managers import sound_manager as module

try:
    from kivy.core.audio_output import Sound
except ImportError:     # Kivy 2
    from kivy.core.audio import Sound


class Speaker:
    def __init__(self):
        self.sounds = []

    def load(self, path):
        self.sounds.append(Sound(source=path))
        return self.sounds[-1]

    def heard(self):
        """How loud everything is that plays now"""
        return sorted((sound.source, round(sound.volume, 2))
                      for sound in self.sounds if sound.state == 'play')


@pytest.fixture
def speaker(monkeypatch):
    speaker = Speaker()
    monkeypatch.setattr(module, 'SoundLoader', speaker)
    return speaker


class Place:
    def __init__(self, make_world, speaker):
        self.world = make_world('position', 'sound')
        self.speaker = speaker
        self.manager = self.world.gameworld.sound_manager
        self.manager.sound_volume = 1
        for name in 'water', 'fire', 'boom':
            self.manager.load_sound(name, name)
        self.system = self.world['sound']
        self.system.reach = 100
        self.hero = self.world.add(position=(0, 0))
        self.system.listener = self.hero.entity_id

    def add(self, x=0, y=0, sound='water', **more):
        return self.world.add(
            position=(x, y), sound={'sound': sound, **more})

    def hear(self, x=None, y=0):
        if x is not None:
            self.hero.position.pos = x, y
        self.world.gameworld.update(FRAME)
        return self.speaker.heard()


@pytest.fixture
def place(make_world, speaker):
    return Place(make_world, speaker)


@pytest.mark.parametrize('pos, volume', [
    ((0, 0), 1), ((50, 0), .25), ((-50, 0), .25), ((0, 20), .64),
    ((30, -40), .25), ((80, 0), .04)])
def test_louder_when_you_are_closer(place, pos, volume):
    place.add(500, 300)
    assert place.hear(500 + pos[0], 300 + pos[1]) == [('water', volume)]


def test_walk_past_it(place):
    place.add(0, 0)
    heard = [place.hear(x) for x in range(-200, 201, 10)]
    assert heard[0] == heard[10] == heard[-1] == []
    volumes = [each[0][1] if each else 0 for each in heard]
    assert volumes == volumes[::-1]
    assert volumes[:21] == sorted(volumes[:21]) and max(volumes) == 1
    # It was always the same sound, and not started again and again
    assert len({sound for sound in place.speaker.sounds
                if sound.volume != 1}) == 1


def test_its_own_reach_and_volume(place):
    place.add(0, 0, reach=1000, volume=.5)
    assert place.hear(500) == [('water', .12)]
    assert place.hear(0) == [('water', .5)]
    assert place.hear(1001) == []


def test_many_with_the_same_sound(place):
    """The closest one is heard, and only once"""
    entities = [place.add(x * 50, 0) for x in range(40)]
    assert place.hear(500) == [('water', 1)]
    place.world.gameworld.remove_entity(entities[10].entity_id)
    assert place.hear(500) == [('water', .25)]


def test_two_different_sounds(place):
    place.add(0, 0)
    place.add(50, 0, 'fire')
    assert place.hear(0) == [('fire', .25), ('water', 1)]
    assert place.hear(120) == [('fire', .09)]


def test_removed(place):
    entity = place.add()
    assert place.hear()
    place.world.gameworld.remove_entity(entity.entity_id)
    assert not place.hear()
    place.add()
    assert place.hear()
    place.world.gameworld.clear_entities()
    assert not place.hear()


def test_change_it_later(place):
    entity = place.add()
    place.hear()
    assert (entity.sound.sound, entity.sound.volume, entity.sound.reach) == (
        'water', 1, 100)
    entity.sound.sound = 'fire'
    entity.sound.volume = .5
    entity.sound.reach = 200
    assert entity.sound.sound == 'fire'
    assert place.hear(100) == [('fire', .12)]
    entity.sound.sound = None
    assert entity.sound.sound is None
    assert not place.hear(0)


def test_it_moves(place):
    entity = place.add(500, 0)
    assert not place.hear()
    entity.position.x = 50
    assert place.hear() == [('water', .25)]


def test_silent_in_a_break(place):
    place.add()
    assert place.hear()
    place.system.paused = True
    assert not place.speaker.heard()
    assert not place.hear()
    place.system.paused = False
    assert place.hear() == [('water', 1)]


def test_silent_when_the_system_is_gone(place):
    place.add()
    assert place.hear()
    place.world.gameworld.delete_system('sound')
    assert not place.speaker.heard()


def test_the_volume_of_all_sounds(place):
    place.add()
    place.hear()
    place.manager.sound_volume = .5
    assert place.hear() == [('water', .5)]


def test_somebody_else_stops_it(place):
    place.add()
    place.hear()
    place.manager.stop('water')
    assert place.hear() == [('water', 1)]


def test_somebody_else_uses_the_copy(place):
    """A short sound took our copy. Then it's theirs, and we don't touch it"""
    place.add(50, 0)
    place.hear()
    place.manager.stop('water')
    assert place.manager.play('water', .9)
    assert place.hear() == [('water', .25), ('water', .9)]
    assert place.hear(500) == [('water', .9)]


def test_play_once(place):
    assert place.system.play('boom', (50, 0)).volume == .25
    assert place.speaker.heard() == [('boom', .25)]
    assert place.system.play('boom', (100, 0)) is None
    assert place.system.play('boom', (100, 0), .8, reach=200).volume == (
        pytest.approx(.2))
    # It ends by itself
    assert not any(sound.loop for sound in place.speaker.sounds)


def test_how_loud(place):
    assert place.system.how_loud((50, 0)) == .25
    assert place.system.how_loud((50, 0), reach=500) == pytest.approx(.81)
    place.hero.position.pos = 50, 0
    assert place.system.how_loud((50, 0)) == 1


def test_ears_without_a_listener(place):
    place.add(500, 0)
    place.system.listener = None
    assert not place.hear()
    place.system.ears = 500, 50
    assert place.hear() == [('water', .25)]


def test_the_listener_is_gone(place):
    place.add(500, 0)
    assert place.hear(500) == [('water', 1)]
    place.world.gameworld.remove_entity(place.hero.entity_id)
    for _ in range(3):
        place.world.gameworld.update(FRAME)
    assert place.speaker.heard() == [('water', 1)]
    assert place.system.listener is None


def test_a_sound_that_is_loaded_later(place):
    place.add()
    place.hear()
    place.manager.load_sound('wind', 'wind')
    place.add(0, 0, 'wind')
    assert place.hear() == [('water', 1), ('wind', 1)]


def test_wrong_values(place):
    with pytest.raises(KeyError, match="no sound 'wter'"):
        place.add(sound='wter')
    with pytest.raises(ValueError, match='loud'):
        place.add(loud=3)
    with pytest.raises(ValueError, match='reach'):
        place.add(reach=0)
    entity = place.add()
    with pytest.raises(KeyError, match="no sound 'wter'"):
        entity.sound.sound = 'wter'
    with pytest.raises(ValueError, match='reach'):
        entity.sound.reach = -1
