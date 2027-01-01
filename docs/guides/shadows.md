---
title: Shadows
description: Walls that stop the light, shadows with the shape of your hero, and a sun that rises and sets.
---

# Shadows

A lantern is nice. A lantern that throws shadows is much nicer!

![A girl walks through a forest with a lantern. The light falls through a gate, and then the sun rises and sets](../images/tutorial/night.gif){ .game }

You can play with this forest in [Good night, forest!](../tutorial/night.md), and with pillars and a fire in
[The room with the fire](../tutorial/room.md). Shadows are a part of `kivent_lighting`, so read [Night and lights](lighting.md) first.

## Which one do I need?

| You want | Use | How it looks |
|---|---|---|
| A wall, a pillar or a house that stops the light | [`blocker`](#walls-that-stop-the-light) | Behind it, it's dark as far as the light reaches |
| A shadow of a person, a tree or a stone | [`shadow`](#a-shadow-with-the-shape-of-a-thing) | The shape of the picture lies on the ground |
| Shadows by day | [`sun`](#the-sun) | All shadows fall in the same direction |
| Someone who gets dark behind a wall | [`lit`](#bright-or-dark-as-a-whole) | The whole person gets dark, and not only a part |

You don't have to use all of them. Take what you need.

## First: a light with shadows

A light only makes shadows if you say so. Add `'shadows': True`:

```python
'light': {'radius': 260, 'color': (255, 190, 110), 'shadows': True}
```

So a small firefly without shadows costs nothing extra.

## Walls that stop the light

Put a `BlockerSystem` into your `GameWorld`:

```yaml
BlockerSystem:
    gameworld: gameworld
    zones: ['general']
```

- `BlockerSystem` knows everything that stops the light.
- `gameworld` is the world it belongs to, and `zones` is where its [memory](memory.md) is.

Add `'blocker'` to the names in `init_gameworld`. It draws nothing by itself, so it doesn't belong into
`systems_added`. Then give your wall a `blocker`:

```python
self.gameworld.init_entity({
    'position': (400, 300),
    'renderer': {'texture': 'wall', 'model_key': 'wall'},
    'blocker': {'width': 192, 'height': 90},
}, ['position', 'renderer', 'blocker'])
```

- `'position'` says where the wall is, and `'renderer'` which picture it has.
- `'blocker'` is an invisible box around the position. No light with shadows gets through it.
- The last line says in which order the systems get their part.

The wall itself stays bright, so you can see it. Only what is **behind** it gets dark.

**Is your thing not a box?** Choose one of these:

| Shape | Write |
|---|---|
| A box | `{'width': 192, 'height': 90}` |
| Round, like a pillar | `{'radius': 20}` |
| Any other shape | `{'points': [(-30, -20), (30, -20), (0, 40)]}`: 3 to 16 corners, seen from the position. No corner may point inwards. |

Two more words work with every shape:

- `'offset': (0, -40)` moves the box away from the position, for example down to the feet of a tree.
- `'on': False` switches it off. A door that opens does this while you play:
  `self.gameworld.entities[door].blocker.on = False`

### Sharp or soft?

![A girl walks around a fire in a stone room. The shadows of the pillars change from soft to sharp and back](../images/tutorial/room.gif){ .game }

```yaml
LightSystem:
    softness: 1
```

`softness` goes from 0 to 1. With 0, the border of the shadow is sharp. That's the normal value. With 1, it's sharp near
the wall, and gets softer the farther away it is, like by a fire. Both are equally fast.

## A shadow with the shape of a thing

![The girl walks away from a fire and comes back. Her shadow always points away from the fire, and it gets longer when she is farther away](../images/guides/shadow_fire.gif){ .game }

Put a `ShadowSystem` into your `GameWorld`:

```yaml
ShadowSystem:
    gameworld: gameworld
    gameview: 'camera'
    zones: ['general']
```

- `ShadowSystem` lays the picture of a thing on the ground, as a shadow.
- `gameview` is the [camera](camera.md) it looks through. Leave this line out if you have no camera.

Then do two things:

1. Add `'shadow'` to the names in `init_gameworld`.
2. Say that shadows lie **on the ground** and **under the things**. With a camera, write this into the `GameView`:

    ```yaml
    render_system_order: ['light', 'renderer', 'shadow', 'ground']
    ```

    Without a camera, the order goes the other way around: `systems_added=['ground', 'shadow', 'renderer', 'light']`.

Now give your hero a `shadow`. It has to come after the `renderer`:

```python
hero = self.gameworld.init_entity({
    'position': (400, 300),
    'renderer': {'texture': 'girl', 'model_key': 'girl'},
    'shadow': {'foot': -44, 'base': .5},
}, ['position', 'renderer', 'shadow'])
```

| Word | What it says | If you leave it out |
|---|---|---|
| `foot` | Where the feet are, seen from the position. -44 is 44 below it. | The lower border of the picture |
| `base` | How wide the thing is on the ground. 1 is as wide as the picture. A tree with a thin trunk needs about .15. | 1 |
| `kind` | `'shape'` or `'beam'`, see below. | `'shape'` |
| `on` | `False` takes the shadow away. | `True` |

!!! tip "The shadow doesn't touch the feet?"
    Many pictures have some empty space below the feet. Count it, and write it into `foot`.

The shadow gets short when a light comes near, and long when it goes away. A light that is high up makes short shadows.
You choose this with `height` in the light:

```python
'light': {'radius': 260, 'shadows': True, 'height': 70}
```

Without `height`, it's half of the `radius`.

### Shape or beam?

`'kind': 'beam'` makes a shadow like behind a pillar: a dark beam that begins at the feet, and is as long as the light
reaches.

```python
'shadow': {'foot': -44, 'base': .5, 'kind': 'beam'}
```

| | `'shape'` | `'beam'` |
|---|---|---|
| Looks like | The picture | A dark beam |
| How long | Short near the light, and long far away | As far as the light reaches |
| How soft | `blur` of the `ShadowSystem`. The normal value is good. | `softness` of the `LightSystem` |

You can also change it while you play: `self.gameworld.entities[hero].shadow.kind = 'beam'`

## A shadow that climbs up a wall

![The girl walks along an old wall when the sun rises. Her shadow lies on the grass, bends at the foot of the wall, and goes up the bricks](../images/guides/shadow_wall.gif){ .game }

In real life, a shadow doesn't stop at a wall. It bends, and goes up. For that, tell KivEnt how high the side is that you
see:

```python
'blocker': {'width': 192, 'height': 90, 'front': 66}
```

- `'width'` and `'height'` are the box that stops the light, as before.
- `'front'` starts at the lower border of this box. The wall in the forest is 90 high in the picture. The lower 66 are the
  side with the bricks, and the rest is its upper side. So `front` is 66.

That's all. It works for the sun and for lamps. On the wall, the shadow of a lamp gets bigger the farther away the wall
is, like in real life.

**Can someone walk behind the wall?** Then the wall has to be in the same renderer as the people, with
[`y_sort: True`](drawing.md#3-with-y_sort). KivEnt draws the shadow on the wall, and under everybody who stands in front of it.
Is the wall only a part of the ground? Then you don't have to do anything.

You can change it while you play: `self.gameworld.entities[wall].blocker.front = 0`. Now shadows lie flat on the ground again,
and the wall covers them.

**Five things to know:**

- **The light has to come from the front**, so the shadow must fall up on the screen. For the sun, the second number of
  `sun` has to be more than 0.
- **It's for straight walls** that you see from the front. It doesn't work for round pillars, for trees or for people.
- **Only shadows with a shape** climb up. The dark beam behind a pillar goes on in a straight line.
- **When the camera is turned** and your things [keep standing](#when-the-camera-turns), the shadow of a lamp still climbs up, but it
  doesn't get bigger.
- **The front is a box.** If the upper border of your wall is broken, make `front` a bit smaller.

## The sun

![From the morning to the evening: the shadows of the girl and of a wall are long, get short at noon, and then grow to the other side](../images/guides/shadow_sun.gif){ .game }

By day, there is one light for everything: the sun. You say which way its shadows fall, and how long they are:

```yaml
ShadowSystem:
    sun: -1, -.3
    sun_length: 2
```

- `sun` is the direction of the shadows. The first number is to the right, the second one is up. So this is left, and a
  bit down. When the second number is more than 0, shadows can [climb up a wall](#a-shadow-that-climbs-up-a-wall).
- `sun_length` says how long they are. 1 is as long as the thing is high.

| Time | `sun` | `sun_length` | `darkness` of the `LightSystem` |
|---|---|---|---|
| Sunrise | `(-1, 1)` | 2 | `(1, .74, .66)`, pink |
| Noon | `(0, -1)` | .5 | `(1, 1, 1)`, bright |
| Sunset | `(1, 1)` | 2 | `(1, .66, .4)`, orange |
| Night | It doesn't matter | It doesn't matter | `(.15, .17, .32)`, dark blue |

**KivEnt never moves the sun by itself.** You change these values, and the shadows follow. When it gets dark, the shadows
of the sun fade by themselves.

Do you want a whole day? The forest in [lesson 19](../tutorial/night.md) has one. All of it comes from one number, the
hour. You may copy it.

## Bright or dark as a whole

When someone walks into the shadow of a wall, the border of the shadow runs across the body. Sometimes it looks better
when the whole person gets dark. That's what `LitSystem` does: it looks how much light is at the feet, and colors the
whole picture with it.

It needs a renderer that knows colors. Put these into your `GameWorld`:

```yaml
ColorSystem:
    gameworld: gameworld
    zones: ['general']
LitSystem:
    gameworld: gameworld
    zones: ['general']
ColorRenderer:
    gameworld: gameworld
    gameview: 'camera'
    zones: ['general']
    shader_source: 'assets/glsl/positioncolor.glsl'
```

- `ColorSystem` keeps a color for each thing.
- `LitSystem` changes this color, so that it fits to the light.
- `ColorRenderer` draws pictures in this color. The file is in `examples/assets/glsl`. Copy it into
  the folder `assets/glsl` of your game.

These things get dark by `lit`. So they have to be **in front of** the light, or they get dark twice:

```yaml
render_system_order: ['color_renderer', 'light', 'shadow', 'ground']
```

Add `'color'`, `'lit'` and `'color_renderer'` to the names in `init_gameworld`. Write `'light'` before `'color_renderer'`,
so that the colors are ready when it draws. Then add `'color_renderer'` to `systems_added`, and make your hero:

```python
hero = self.gameworld.init_entity({
    'position': (400, 300),
    'color': (255, 255, 255, 255),
    'color_renderer': {'texture': 'girl', 'model_key': 'girl'},
    'lit': {'foot': -44},
}, ['position', 'color', 'color_renderer', 'lit'])
```

- `'color'` is white at first. `LitSystem` changes it all the time.
- `'color_renderer'` says which picture she has.
- `'lit'` says that she gets bright or dark as a whole. `foot` is where her feet are.

| Word | What it says | If you leave it out |
|---|---|---|
| `foot` | Where the feet are, seen from the position. | 0 |
| `back` | How much you still see when the light is **behind** the thing. 1 is everything, and 0 is nothing. | .35 |

The [room with the fire](../tutorial/room.md) does exactly this. You may copy it.

**Three things to know:**

- **Shadows and animations** look for `renderer`. Tell them the new name:

    ```yaml
    ShadowSystem:
        system_names: ['shadow', 'position', 'color_renderer']
    AnimationSystem:
        system_names: ['animation', 'color_renderer']
    ```

- **Do you see the error `TooManySystemsError`?** A `GameWorld` has room for 8 systems with components. Write
  `system_count: 12` into it.
- **A thing without `lit`** stays bright in the `ColorRenderer`, such as a fire.

## When the camera turns

Do your things [keep standing](camera.md#keep-everybody-standing) with `upright: True`? Then you don't
have to do anything more. A shadow with the shape of a thing starts at the feet, a beam too, and a lamp
in somebody's hand stays in the hand. The sun stays at its place in the world.

Only a **blocker** lies on the ground and turns with it, because it's a part of the world. So put it
right at the feet, and make it flat. Else the shadow doesn't begin at the thing when you see it from
behind. Here is one for a pillar that is 40 wide, and whose feet are 60 below its position:

```python
'blocker': {'width': 40, 'height': 14, 'offset': (0, -60)}
```

## How it works inside

**Walls.** For every side of a wall, the graphics card asks: how much of the lamp can this place still see? All of it is
bright, nothing is dark, and a part of it is the soft border. The idea comes from
[Super Fast Soft Shadows](https://slembcke.github.io/SuperFastSoftShadows) by Scott Lembcke.

**Shapes.** The graphics card lays the picture on the ground, away from the light. The feet stay where they are, and the
body turns with the light.

**More than one light.** A shadow only takes away the light of its own lamp. Where two lamps shine, a shadow is brighter.

## Is it fast?

Yes. These are times on a Mac with an M chip. A game with 60 pictures per second has 16 milliseconds for each one.

| What | Time for one picture |
|---|---|
| 8 lights and 50 walls | About 1 millisecond |
| 50 lights and 300 walls | About 3 milliseconds |
| 300 things with a shadow of the sun | About 1 millisecond |
| 1000 things with a shadow of the sun | About 4 milliseconds |

A phone is slower. If your game is too slow, try these, one after the other:

1. Take `'shadows': True` away from small lights.
2. Give small things, such as grass, no `shadow`.
3. Write `detail: .25` into the `LightSystem`. This helps with walls.

## What it can't do

- A shadow lies on the ground, or on a [wall with a `front`](#a-shadow-that-climbs-up-a-wall). It doesn't fall onto other
  people or things.
- Where two shadows of the sun meet, it gets a bit too dark.
- A `blocker` only stops light. If your hero should stop too, use [physics](cymunk.md).
- A `blocker` doesn't turn with its thing.

Everything about these classes: [Lights](../reference/lighting.md).
