"""Sounds and music. Most tests use pretend sounds, so nothing is heard, and
a sound ends when the test says so."""
import time

import pytest
from conftest import ASSETS
from kivent_core.managers import sound_manager as module
from kivy.clock import Clock

try:
    from kivy.core.audio_output import Sound
except ImportError:     # Kivy 2
    from kivy.core.audio import Sound

FOREST = ASSETS.parent / '18_haunted_forest' / 'assets'
JUMP = str(FOREST / 'jump.wav')


class PretendSound(Sound):
    """Does what a sound of Kivy does, but without a speaker"""

    def end(self):
        """The sound is over"""
        if self.loop:
            # What Kivy 2 does when a sound starts over
            self.dispatch('on_stop')
        else:
            self.stop()


class PretendLoader:
    def __init__(self):
        self.loaded = []

    def load(self, path):
        if path.endswith('.txt'):
            return None
        self.loaded.append(PretendSound(source=path))
        return self.loaded[-1]


@pytest.fixture
def loader(monkeypatch):
    loader = PretendLoader()
    monkeypatch.setattr(module, 'SoundLoader', loader)
    return loader


@pytest.fixture
def sounds(loader):
    manager = module.SoundManager()
    manager.sound_volume = .5
    manager.music_volume = .4
    # The next music starts right away
    manager.max_wait_for_music = 0
    yield manager
    manager.stop_current_track()


def playing(loader):
    return [each.state == 'play' for each in loader.loaded]


def test_every_game_world_has_one(make_world):
    gameworld = make_world('position').gameworld
    assert isinstance(gameworld.sound_manager, module.SoundManager)
    assert gameworld.managers['sound_manager'] is gameworld.sound_manager


def test_numbers_of_sounds(sounds, loader):
    assert sounds.load_sound('jump', JUMP) == 0
    assert sounds.load_sound('hit', JUMP, track_count=2) == 1
    assert len(loader.loaded) == 4 + 2
    assert sounds.play_direct(1, 1) is loader.loaded[4]


def test_play_at_the_same_time(sounds, loader):
    """Two copies are loaded, so only two can be heard"""
    sounds.load_sound('jump', JUMP, track_count=2)
    first, second = loader.loaded
    assert sounds.play('jump') is first
    assert sounds.play('jump') is second
    assert sounds.play('jump') is None
    first.end()
    assert sounds.play('jump') is first


def test_volume(sounds):
    sounds.load_sound('jump', JUMP)
    assert sounds.play('jump').volume == pytest.approx(.5)
    assert sounds.play('jump', .5).volume == pytest.approx(.25)
    assert sounds.play_loop('jump', .2).volume == pytest.approx(.1)


def test_too_quiet(sounds, loader):
    sounds.load_sound('jump', JUMP)
    assert sounds.play('jump', sounds.cutoff) is None
    assert sounds.play_loop('jump', 0) is None
    assert not any(playing(loader))


def test_play_later(sounds, loader):
    sounds.load_sound('jump', JUMP)
    sounds.schedule_play('jump', .5, 1 / 60)
    assert playing(loader) == [True, False, False, False]
    assert loader.loaded[0].volume == pytest.approx(.25)


def test_loop_and_stop(sounds, loader):
    sounds.load_sound('rain', JUMP, track_count=2)
    rain = sounds.play_loop('rain')
    assert rain is loader.loaded[0]
    assert rain.loop
    rain.end()
    assert rain.state == 'play'
    sounds.play('rain')
    sounds.stop('rain')
    assert playing(loader) == [False, False]
    assert not rain.loop


def test_play_once_after_a_loop(sounds):
    """The game stopped the looping sound itself. It must not loop now."""
    sounds.load_sound('rain', JUMP, track_count=1)
    rain = sounds.play_loop('rain')
    rain.stop()
    assert sounds.play('rain') is rain
    rain.end()
    assert rain.state == 'stop'


@pytest.fixture
def music(sounds, loader):
    """Two tracks: forest and cave"""
    assert sounds.load_music('forest', JUMP) == 'forest'
    assert sounds.load_music('cave', JUMP) == 'cave'
    return loader.loaded


def test_one_track_at_a_time(sounds, music):
    forest, cave = music
    assert sounds.current_track is None
    sounds.play_track('forest')
    assert (sounds.current_track, forest.state) == ('forest', 'play')
    assert forest.volume == pytest.approx(.4)
    sounds.play_track('cave')
    assert (sounds.current_track, forest.state) == ('cave', 'stop')
    sounds.stop_current_track()
    assert (sounds.current_track, cave.state) == (None, 'stop')


def test_change_the_music_volume(sounds, music):
    forest, cave = music
    sounds.music_volume = .1    # Nothing is playing
    sounds.play_track('forest')
    assert forest.volume == pytest.approx(.1)
    sounds.music_volume = .7
    assert forest.volume == pytest.approx(.7)
    sounds.play_track('cave')
    assert cave.volume == pytest.approx(.7)


def test_music_ends(sounds, music):
    sounds.play_track('forest')
    music[0].end()
    assert sounds.current_track is None
    Clock.tick()
    assert sounds.current_track is None


def test_music_goes_on(sounds, music):
    sounds.loop_music = True
    heard = set()
    sounds.play_track('forest')
    for _ in range(50):
        playing_now = sounds.music_dict[sounds.current_track]['track']
        playing_now.end()
        assert sounds.current_track is None
        Clock.tick()
        assert sounds.current_track is not None
        heard.add(sounds.current_track)
        assert sum(each.state == 'play' for each in music) == 1
    # It is random, but not 50 times the same one
    assert heard == {'forest', 'cave'}


@pytest.mark.parametrize('stop', ['stop_current_track', 'loop_music'])
def test_no_music_after_stop(sounds, music, stop):
    """The track is over, and the next one was going to start"""
    sounds.loop_music = True
    sounds.play_track('forest')
    music[0].end()
    if stop == 'loop_music':
        sounds.loop_music = False
    else:
        sounds.stop_current_track()
    Clock.tick()
    assert sounds.current_track is None
    assert not any(each.state == 'play' for each in music)


def test_stop_does_not_start_the_next_track(sounds, music):
    sounds.loop_music = True
    sounds.play_track('forest')
    sounds.play_track('cave')
    sounds.stop_current_track()
    Clock.tick()
    assert sounds.current_track is None


def test_track_with_its_own_loop(sounds, music):
    """It starts over by itself, so no other track may start"""
    sounds.loop_music = True
    sounds.play_track('forest')
    music[0].loop = True
    music[0].end()
    Clock.tick()
    assert sounds.current_track == 'forest'
    assert music[1].state == 'stop'


@pytest.fixture
def warnings(monkeypatch):
    warnings = []
    monkeypatch.setattr(module.Logger, 'warning', warnings.append)
    return warnings


def test_file_that_is_no_sound(sounds, loader, warnings, tmp_path):
    """The game goes on without this sound"""
    path = tmp_path / 'sound.txt'
    path.touch()
    sounds.load_sound('broken', str(path))
    sounds.load_music('broken', str(path))
    assert len(warnings) == 2 and "Can't load" in warnings[0]
    assert sounds.play('broken') is None
    assert sounds.play_loop('broken') is None
    sounds.stop('broken')
    sounds.load_music('forest', JUMP)
    sounds.play_track('broken')
    assert sounds.current_track is None
    # And it is never chosen as the next track
    sounds.loop_music = True
    sounds.play_track('forest')
    for _ in range(20):
        loader.loaded[-1].end()
        Clock.tick()
        assert sounds.current_track == 'forest'


def test_file_that_is_not_there(sounds, warnings):
    sounds.load_sound('jump', 'jmup.wav')
    assert warnings == ['KivEnt: There is no sound file jmup.wav']


def test_file_that_is_there(sounds, warnings):
    sounds.load_sound('jump', JUMP)
    sounds.load_music('jump', JUMP)
    assert warnings == []


def test_real_sound():
    """With the real sounds of Kivy, but without volume"""
    sounds = module.SoundManager()
    sounds.sound_volume = 0
    sounds.load_sound('jump', JUMP, track_count=1)
    jump = sounds.play('jump')
    if jump is None:
        pytest.skip('Kivy has nothing to play sounds with')
    assert jump.state == 'play'
    assert sounds.play('jump') is None
    # It is .18 seconds long
    end = time.monotonic() + 5
    while jump.state == 'play' and time.monotonic() < end:
        Clock.tick()
        time.sleep(.01)
    assert jump.state == 'stop'
    assert sounds.play('jump') is jump
    sounds.stop('jump')
    assert jump.state == 'stop'
