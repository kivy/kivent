---
title: Night and lights
description: Make your game dark, and give your hero a lantern. Lights with a color that flicker, glow and move.
---

# Night and lights

Your game can be dark, with a torch on the wall, a lantern in a hand and fireflies in the air.

![A girl walks through a dark forest with a lantern, between fireflies and ghosts, until the day comes](../images/tutorial/night.gif){ .game }

You can play with this forest in [Good night, forest!](../tutorial/night.md). This page explains every word that a
light knows.

## What you need

```bash
python -m pip install kivent-lighting
```

Until KivEnt 3 is on PyPI, add the address of the [test builds](../install.md). Is it not there yet?
Then [build it yourself](../install.md#build-it-yourself).

## Make it dark

Write this at the top of your `main.py`:

```python
import kivent_lighting
```

Loading it is enough: now the kv file knows `LightSystem`. Put one into your `GameWorld`:

```yaml
LightSystem:
    system_id: 'light'
    gameworld: gameworld
    gameview: 'camera'
    zones: ['general']
    darkness: .1, .1, .25
```

| Line | What it says |
|---|---|
| `system_id: 'light'` | Its name in the game. |
| `gameworld: gameworld` | The world it belongs to. |
| `gameview: 'camera'` | The [camera](camera.md) it looks through. Leave this line out if you have no camera. |
| `zones: ['general']` | Where its [memory](memory.md) is. Use the zone of your things. |
| `darkness: .1, .1, .25` | The color of the night: red, green and blue, from 0 to 1. |

Add `'light'` to the names in `init_gameworld`, after `'position'`, and to `systems_added` of your
[state](states.md).

## What gets dark?

Everything **behind** the light system gets dark. Everything in front of it stays bright. So it has to be in front of
your renderers.

**With a camera**, write the order into the `GameView`. The first one is in front:

```yaml
GameView:
    system_id: 'camera'
    gameworld: gameworld
    render_system_order: ['light', 'renderer', 'ground']
```

**Without a camera**, put it last in the state. There, the last one is in front:

```python
self.gameworld.add_state(
    state_name='main', screenmanager_screen='main',
    systems_added=['ground', 'renderer', 'light'])
```

- `add_state` makes a screen of the game.
- `state_name` is its name, and `screenmanager_screen` is the screen that it shows.
- `systems_added` says what is drawn: first the ground, then the things on it, and then the lights over both.

Buttons, scores and health bars are outside of the `GameWorld`. They stay bright.

## Make a light

Everything with a position can shine. Add one word to its dictionary:

```python
torch = self.gameworld.init_entity({
    'position': (300, 200),
    'light': {'radius': 200, 'color': (255, 180, 90), 'flicker': .1},
}, ['position', 'light'])
```

- `init_entity` makes a thing, and gives you its number. See [init_entity](init_entity.md).
- `'position'` says where it is.
- `'light'` says how it shines: 200 far, orange, and it flickers a little.
- The last line says in which order the systems get their part. The position has to come before the light.

This torch has no picture, only a light. Add a renderer, and you see the torch too. When the thing moves, its
light comes along by itself.

| Word | What it says | If you leave it out |
|---|---|---|
| `radius` | How far the light reaches. | You need this one. |
| `color` | Red, green and blue, from 0 to 255. | White |
| `strength` | How bright it is. 0.5 is half as bright. | 1 |
| `flicker` | How much it flickers, from 0 to 1. 0 is a lamp, 0.1 is a torch. | 0 |
| `glow` | How much the air around it shines, from 0 to 1. | 0 |
| `offset` | Moves the light away from the position, such as `(20, 40)` for a lantern in a hand. | `(0, 0)` |
| `on` | `False` makes a light that is still off. | `True` |
| `shadows` | `True` makes [shadows](shadows.md). | `False` |
| `height` | How high above the ground it is. Only for shadows: a high light makes short ones. | Half of the `radius` |

## Light or glow?

A **light** shows what is there. Where nothing is, you see nothing: a black wall stays black.

**Glow** adds some light on top, like fog around a street lamp. You see it even in front of a black wall. A little is
enough: try `'glow': .1`. For a magic ball or a firefly, take more. By day, the glow fades by itself.

## Change a light

You can change everything while you play:

```python
light = self.gameworld.entities[torch].light
light.on = False
light.radius = 350
light.color = (120, 160, 255)
```

- The first line gets the light of the torch by its number.
- `on = False` turns it off. `True` turns it on again.
- `radius` makes it larger.
- `color` makes it blue.

The light goes out when you remove its thing with `remove_entity`.

## Let the sun rise

Change `darkness`, and the night changes. An `Animation` does it slowly:

```python
from kivy.animation import Animation

light_system = self.gameworld.system_manager['light']
Animation(darkness=(1, 1, 1), d=10).start(light_system)
```

- `Animation` changes a value bit by bit.
- `system_manager['light']` is the light system.
- `darkness=(1, 1, 1)` is a bright day: your pictures look as they always do. `d=10` means that it takes 10 seconds.

The sun can have [shadows](shadows.md#the-sun) too.

| `darkness` | It looks like |
|---|---|
| `(1, 1, 1)` | Day |
| `(.9, .6, .45)` | Evening |
| `(.1, .1, .25)` | A night with a moon |
| `(0, 0, 0)` | A cave: without a light, you see nothing |

## How it works inside

1. KivEnt fills a small, hidden picture with the color of the night.
2. It draws every light into it, as a soft circle. Where two lights meet, it gets brighter.
3. It lays this picture over your game, and multiplies the colors. White times a picture is the same picture. Black
   times a picture is black.
4. It draws the glow on top.

That's also why a light can't make a picture brighter than you have painted it.

## Is it fast?

Yes. Lights outside of the window are skipped. On a Mac with an M chip, 1000 lights in the window needed about
1 millisecond per picture. A game with 60 pictures per second has 16 for each one.

Is your phone too slow? Then make the hidden picture smaller. It's soft anyway:

```yaml
LightSystem:
    detail: .25
```

`detail` is its size: 1 is as large as the window, and .5 is the normal value.

## What next?

Walls that stop the light, a shadow for your hero, and a sun: go on with [Shadows](shadows.md).

Everything about these classes: [Lights](../reference/lighting.md).
