"""Sounds that belong to a picture of an animation."""
import json

import pytest
from conftest import FRAME
from kivent_core.managers import sound_manager as module

try:
    from kivy.core.audio_output import Sound
except ImportError:     # Kivy 2
    from kivy.core.audio import Sound

STEP = .05


class Speaker:
    """Writes down what is played, and is silent"""

    def __init__(self):
        self.heard = []

    def load(self, path):
        speaker = self

        class PretendSound(Sound):
            def play(self):
                speaker.heard.append((path, round(self.volume, 3)))
        return PretendSound(source=path)


@pytest.fixture
def speaker(monkeypatch):
    speaker = Speaker()
    monkeypatch.setattr(module, 'SoundLoader', speaker)
    return speaker


@pytest.fixture
def stage(make_world, speaker, picture):
    return Stage(make_world, speaker, picture)


class Stage:
    def __init__(self, make_world, speaker, picture):
        self.world = make_world('position', 'renderer', 'animation')
        self.speaker = speaker
        self.picture = picture
        world = self.world.gameworld
        world.sound_manager.sound_volume = 1
        for name in 'step', 'boom':
            world.sound_manager.load_sound(name, name)
        world.model_manager.load_textured_rectangle(
            'vertex_format_4f', 8, 8, picture, 'box')
        # The second of three pictures has a sound
        self.load('walk', {}, {'sound': 'step'}, {})

    def load(self, name, *frames):
        self.world.gameworld.animation_manager.load_animation(
            name, len(frames), [
                {'texture': self.picture, 'model': 'box',
                 'duration': 100, **frame} for frame in frames])

    def add(self, name='walk', loop=True, **more):
        return self.world.add(
            position=(0, 0),
            renderer={'texture': self.picture, 'model_key': 'box'},
            animation={'name': name, 'loop': loop, **more})

    def hear(self, times, dt=STEP):
        """What is heard in each step"""
        steps = []
        for _ in range(times):
            self.world['animation'].update(dt)
            steps.append(self.speaker.heard[:])
            self.speaker.heard.clear()
        return steps


def when(steps):
    return [n for n, heard in enumerate(steps) if heard]


def test_the_sound_comes_with_its_picture(stage):
    entity = stage.add()
    shown = []
    for _ in range(40):
        before = entity.animation.current_frame_index
        heard, = stage.hear(1)
        now = entity.animation.current_frame_index
        assert bool(heard) is (now == 1 and before != 1)
        shown += heard
    # Three pictures take .3 seconds, and we waited for 2
    assert len(shown) in (6, 7)
    assert set(shown) == {('step', 1)}


def test_the_first_picture(stage):
    """An explosion is heard at once"""
    stage.load('explode', {'sound': 'boom'}, {})
    stage.add('explode', loop=False)
    steps = stage.hear(20)
    assert when(steps) == [0]


def test_again_when_it_starts_over(stage):
    stage.load('explode', {'sound': 'boom'}, {})
    entity = stage.add('explode')
    assert 3 <= len(when(stage.hear(16))) <= 4
    entity.animation.loop = False
    stage.hear(20)
    assert not when(stage.hear(10))
    entity.animation.loop = True
    assert when(stage.hear(2)) == [0]


def test_only_one_picture(stage):
    stage.load('clock', {'sound': 'step'})
    stage.add('clock')
    assert 4 <= len(when(stage.hear(11))) <= 6


def test_another_animation(stage):
    entity = stage.add()
    stage.load('explode', {'sound': 'boom'}, {})
    stage.hear(1)
    entity.animation.animation = 'explode'
    assert stage.hear(1) == [[('boom', 1)]]


def test_time_stands_still(stage):
    stage.load('explode', {'sound': 'boom'}, {})
    stage.add('explode')
    assert not when(stage.hear(5, dt=0))
    assert when(stage.hear(1)) == [0]


def test_volume(stage):
    stage.load('soft', {'sound': 'step', 'volume': .5}, {})
    entity = stage.add('soft', volume=.5)
    assert stage.hear(1) == [[('step', .25)]]
    entity.animation.animation = 'soft'
    entity.animation.volume = 1
    assert stage.hear(1) == [[('step', .5)]]
    entity.animation.animation = 'soft'
    entity.animation.volume = 0
    assert stage.hear(1) == [[]]


def test_many_at_the_same_moment(stage):
    """It is heard once, as loud as the loudest"""
    for volume in .2, .8, .4:
        for _ in range(20):
            stage.add(volume=volume)
    heard = [each for each in stage.hear(5) if each]
    assert heard == [[('step', .8)]]


def test_different_sounds_at_the_same_moment(stage):
    stage.load('explode', {}, {'sound': 'boom'}, {})
    stage.add()
    stage.add('explode')
    heard = [sorted(each) for each in stage.hear(5) if each]
    assert heard == [[('boom', 1), ('step', 1)]]


def test_the_next_entity_starts_loud(stage):
    entity = stage.add(volume=0)
    stage.world.gameworld.remove_entity(entity.entity_id)
    assert stage.add().animation.volume == 1


def test_change_a_sound_later(stage):
    frames = stage.world.gameworld.animation_manager.animations['walk'].frames
    assert [frame.sound for frame in frames] == [None, 'step', None]
    assert [frame.volume for frame in frames] == [1, 1, 1]
    frames[1].volume = .5
    frames[1].sound = 'boom'
    frames[0].volume = .3   # It has no sound, so nothing happens
    stage.add()
    assert [each for each in stage.hear(5) if each] == [[('boom', .5)]]
    frames[1].sound = None
    assert not when(stage.hear(10))


def test_save_and_load(stage, tmp_path):
    stage.load('soft', {'sound': 'step', 'volume': .5}, {})
    manager = stage.world.gameworld.animation_manager
    path = tmp_path / 'moves.json'
    manager.save_to_json(['soft'], str(path))
    first, second = json.loads(path.read_text())['soft']
    assert (first['sound'], first['volume']) == ('step', .5)
    # A file without sounds looks like before
    assert set(second) == {'model', 'texture', 'duration'}
    manager.load_json(str(path))
    assert [(frame.sound, frame.volume)
            for frame in manager.animations['soft'].frames] == [
                ('step', .5), (None, 1)]


def test_a_sound_that_is_not_there(stage):
    with pytest.raises(KeyError, match="needs the sound 'stepp'"):
        stage.load('wrong', {'sound': 'stepp'})


def test_in_a_running_game(stage):
    """60 updates in a second, through the GameWorld"""
    stage.add()
    for _ in range(int(3 / FRAME)):
        stage.world.gameworld.update(FRAME)
    assert 9 <= len(stage.speaker.heard) <= 10
