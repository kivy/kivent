---
title: Pictures, animations and sounds
description: Load pictures, models, animations, sounds and music with the KivEnt managers.
---

# Pictures, animations and sounds

A **manager** looks after one kind of thing for the whole game. You load everything **one time**,
when the game starts. After that, you only use the names.

| Manager | How to get it | Looks after |
|---|---|---|
| `texture_manager` | `from kivent_core.managers.resource_managers import texture_manager` | pictures |
| `model_manager` | `gameworld.model_manager` | shapes |
| `animation_manager` | `gameworld.animation_manager` | animations |
| `sound_manager` | `gameworld.sound_manager` | sounds and music |
| `system_manager` | `gameworld.system_manager` | [systems](game_systems.md) |
| `entity_manager` | `gameworld.entity_manager` | the rows of [entities](init_entity.md) |

There is only one `texture_manager` for your whole program. So you can load pictures before
there is a `GameWorld`. For the others, wait until the callback of `init_gameworld`.

## Pictures

```python
texture_manager.load_image('assets/star.png')          # its name is now 'star'
texture_manager.load_atlas('assets/people.atlas')      # many pictures in one file
```

- The name of a picture is the name of the file, without `.png`.
- Two pictures can't have the same name. You get a `KeyError`. That also happens if you load the
  same picture again. Loading the same atlas again is fine: KivEnt uses the one it already has.
- For pixel pictures, add `mag_filter='nearest'`. Then they stay sharp when they are big.
- How big is it? `texture_manager.get_size_by_name('star')`

Kivy can make an atlas for you: `python -m kivy.atlas people 512x512 *.png`

## Models

A model is the shape a picture sits on. [The page about drawing](drawing.md#models-are-shared) shows
when you need your own.

## Animations

An animation is a list of pictures. For each one you say how long it stays, in **thousandths of a
second**:

```python
self.gameworld.animation_manager.load_animation('run', 2, [
    {'texture': 'run1', 'model': 'run1', 'duration': 100},
    {'texture': 'run2', 'model': 'run2', 'duration': 100},
])
```

The 2 says how many there are. `model` is the name of a model that you loaded before.

```python
'animation': {'name': 'run', 'loop': True}                  # in the dictionary
self.gameworld.entities[hero].animation.animation = 'jump'  # change it later
```

!!! warning "Only change it when it is a new one"
    Each time you write `animation.animation = 'run'`, it starts again with the first picture. If
    you do that in every frame, your hero never moves her legs!

!!! warning "Animations want a renderer with the name `renderer`"
    If yours has another name, write it in the kv file:

    ```yaml
    AnimationSystem:
        system_names: ['animation', 'rotate_renderer']
    ```

### A sound for one picture

Your hero runs, and you want to hear her steps. When? Exactly when her foot touches the ground! Look at your pictures,
and find the ones where the foot comes down. Then write a `sound` into them:

```python
self.gameworld.sound_manager.load_sound('step', 'assets/step.wav')
self.gameworld.animation_manager.load_animation('run', 4, [
    {'texture': 'run1', 'model': 'run1', 'duration': 80},
    {'texture': 'run2', 'model': 'run2', 'duration': 80, 'sound': 'step', 'volume': .4},
    {'texture': 'run3', 'model': 'run3', 'duration': 80},
    {'texture': 'run4', 'model': 'run4', 'duration': 80, 'sound': 'step', 'volume': .4},
])
```

| Line | What it says |
|---|---|
| `load_sound('step', ...)` | Load the sound **first**. If you forget it, KivEnt tells you which one is missing. |
| `'sound': 'step'` | Play this sound in the moment the picture begins. |
| `'volume': .4` | How loud it is. 0 is silent, and 1 is the loudest. You can leave it out, then it's 1. |

That's all. She runs, and you hear each step. She stops, and it's quiet. You don't have to count anything.

It's good for more than steps: a sword that swings, a door that closes, a bird that flaps its wings. Put a sound on the
**first** picture of an explosion, and you hear it at once.

**Too many monsters, too much noise?** Each one has its own volume:

```python
monster.animation.volume = .2   # It is far away
monster.animation.volume = 0    # You can't hear it at all
```

If many monsters step at the very same moment, KivEnt plays the sound only once, as loud as the loudest of them.

## Sounds

```python
sounds = self.gameworld.sound_manager
sounds.load_sound('jump', 'assets/jump.wav')
sounds.play('jump')
sounds.play('jump', volume=.5)
```

- KivEnt loads each sound 4 times, so you can hear it 4 times at once. Do you only need it once?
  `track_count=1`
- So never load a sound for each monster! Load it one time, and let all monsters use the name.
- You hear nothing? Look at the log. If the file isn't there, it says `There is no sound file`.

## Music

```python
sounds.load_music('forest', 'assets/forest.ogg')
sounds.loop_music = True      # start again at the end
sounds.music_volume = .5
sounds.play_track('forest')
sounds.stop_current_track()
```

All details: [Pictures](../reference/pictures.md), [Animation](../reference/animation.md),
[Sound](../reference/sound.md), [Managers](../reference/managers.md).
