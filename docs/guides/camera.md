---
title: Camera
description: Follow the hero, zoom, scroll, shake, put slow hills behind the world, and find out where a finger touched it.
---

# Camera

The world can be much bigger than the window. A `GameView` is the camera that looks at a part of
it. In the kv file:

```yaml
GameView:
    id: camera
    system_id: 'camera'
    gameworld: gameworld
    size: root.size
    window_size: root.size
    do_scroll_lock: False
    render_system_order: ['renderer', 'ground']
Renderer:
    gameworld: gameworld
    gameview: 'camera'
    zones: ['general']
    shader_source: 'assets/glsl/positionshader.glsl'
```

Two things are easy to forget:

- **`gameview: 'camera'`** in each renderer. Without it, the renderer doesn't use the camera.
- **`window_size: root.size`**. Without it, you only see a small corner of the world.

And `'camera'` must be in the list of `init_gameworld`, like every system.

## What do you want?

| I want to... | Do this |
|---|---|
| follow the hero | `camera.entity_to_focus = hero_id` |
| follow faster | `camera_speed_multiplier: 5`. A bigger number is faster. |
| stop following | `camera.entity_to_focus = None` |
| look at a place right now | `camera.look_at((x, y))` |
| see more of the world | `camera_scale: 2`. **Bigger** is farther away. |
| zoom with two fingers | `do_touch_zoom: True`, and `scale_min` and `scale_max` for the limits |
| not scroll with a finger | `do_scroll: False` |
| scroll only sideways | `allow_scroll_y: False` |
| turn the world | `camera_rotate`, in radians |
| shake everything | [`camera.shake(10, .3)`](#shake) |
| see hills that are far away | [`BackgroundSystem`](#far-away-pictures-that-move-slower) |
| turn the world, but nobody falls over | [`upright: True`](#keep-everybody-standing) on the renderer |

## Shake

Something explodes, or the hero lands hard? Let the whole picture tremble:

![A girl falls down and lands hard. The whole picture trembles, and then it is still again](../images/guides/shake.gif){ .game }

It's one line:

```python
self.ids.camera.shake(10, .3)
```

| Number | What it says |
|---|---|
| `10` | How strong it is. The picture moves up to 10 away from its place. |
| `.3` | How long it takes, in seconds. |

It gets weaker, and stops by itself. **Only the picture moves.** The camera still follows the hero, and a finger still
touches the right thing.

!!! tip "Not too much"
    Don't shake at every small thing. After a while, the player doesn't feel it any more, and some people get dizzy.
    Good numbers are 5 for a bump and 20 for an explosion. A switch in your menu to turn it off is kind.

Two bumps at the same time? Then the stronger one wins.

At the edge of the map, a shake can show a tiny bit of what is behind the edge. Let your ground go on a bit further there.

## Far-away pictures that move slower

Look out of the window of a train. The trees next to you fly by, but the hills far away hardly move. Your game can do
this too. It makes a flat world look deep:

![A girl runs to the right. The trees behind her move slower than the ground](../images/guides/background.gif){ .game }

Use one `BackgroundSystem` for each picture:

```yaml
GameView:
    id: camera
    system_id: 'camera'
    gameworld: gameworld
    size: root.size
    window_size: root.size
    do_scroll_lock: False
    render_system_order: ['renderer', 'trees', 'hills']
BackgroundSystem:
    system_id: 'hills'
    gameworld: gameworld
    gameview: 'camera'
    picture: 'hills'
    slow: .8
BackgroundSystem:
    system_id: 'trees'
    gameworld: gameworld
    gameview: 'camera'
    picture: 'trees'
    slow: .5
```

| Line | What it says |
|---|---|
| `render_system_order` | Who is in front. The first one is in front of all others, so the hills are last. |
| `system_id: 'hills'` | A name. Each background needs its own. |
| `gameview: 'camera'` | The name of the camera. Without it, you see no background. |
| `picture: 'hills'` | The name of the picture. |
| `slow: .8` | How slowly it moves. |

Add `'hills'` and `'trees'` to the names in `init_gameworld`. Then load the pictures, like all others:

```python
texture_manager.load_image('assets/hills.png')
texture_manager.load_image('assets/trees.png')
```

That's all! You don't make any entities. **The picture repeats by itself** from left to right, so it never ends. Its left
side should fit to its right side, or you see where the next one begins.

How slow should it be?

| `slow` | What it looks like | Good for |
|---|---|---|
| `0` | Moves like the ground | A wall right behind the hero |
| `.5` | Half as fast | Trees |
| `.8` | Very slow | Hills |
| `1` | Never moves | The sky, the moon |
| `-.5` | **Faster** than the ground | Grass in front of everything. Put it first in `render_system_order`. |

Is your picture at the wrong place?

| Write | What it does |
|---|---|
| `picture_scale: 2` | Twice as big. |
| `up: 50` | 50 higher. At first, the middle of the picture is in the middle of the screen. |
| `slow_y: .8` | Lets it also move a bit when the camera goes up or down. It is 1 at first, so the picture stays at the same height on the screen. |

## Keep everybody standing

In a game seen from above, you may want to turn the camera, to look behind a house. But then
everything on the screen turns: the floor, and also the people and the trees. They lie on their side,
or stand on their head.

![The same room twice, and the camera turns. Left, the girl, the pillars and the fire fall over. Right, they keep standing](../images/guides/upright.gif){ .game }

One line on their renderer helps:

```yaml
Renderer:
    system_id: 'ground'
    system_names: ['ground', 'position']
    gameworld: gameworld
    gameview: 'camera'
    zones: ['general']
    shader_source: 'assets/glsl/positionshader.glsl'
Renderer:
    system_id: 'people'
    system_names: ['people', 'position']
    gameworld: gameworld
    gameview: 'camera'
    zones: ['general']
    shader_source: 'assets/glsl/positionshader.glsl'
    y_sort: True
    upright: True
```

| Part | What it does |
|---|---|
| the first `Renderer` | Draws the floor. It has no `upright`, so it turns with the camera. |
| the second `Renderer` | Draws the people and the trees. |
| `gameview: 'camera'` | The name of the camera. **Without it, `upright` does nothing**, because the renderer doesn't know who turns. |
| `y_sort: True` | Whoever stands lower on the screen is in front. With `upright`, this is right for every direction of the camera. |
| `upright: True` | Every picture keeps standing on its feet. |

Then turn the camera, for example in `update`:

```python
self.ids.camera.camera_rotate += dt
```

This turns it by 1 radian in a second. That's about 57 degrees.

**Where are the feet?** At the lowest point of the picture, in the middle. Are they higher in your
picture? Say how much with `sort_offset`, the same number as for
[`y_sort`](drawing.md#3-with-y_sort). For a fire that burns in a bowl, use a negative number: how far
it is from the lowest point of the fire down to the foot of the bowl. So both turn around the same
place, and the fire stays in its bowl.

!!! tip "Four things to know"
    - **What lies on the ground** belongs into a renderer without `upright`: paths, water, a carpet.
    - **Only the picture stands up.** Its position and its physics stay where they are.
    - **Is one person made of several entities?** Then don't use it, because every part would turn
      around its own feet.
    - **The picture stays the same** from every side. If you want to see somebody's back, change the
      picture yourself.

## Where did the finger touch?

A touch has the place on the **screen**. Your things have a place in the **world**. The camera
knows how to change one into the other:

```python
def on_touch_down(self, touch):
    x, y = self.ids.camera.convert_from_screen_to_world(touch.pos)
```

## Always see the same

On a phone the window is small, and on a big screen it's huge. With this line, you always see a
piece of the world that is 600 high:

```yaml
camera_scale: 600 / max(1, root.height)
```

`max(1, ...)` is there because the height is 0 for a moment when the game starts.

## Stop at the edge of the map

A `GameMap` knows how big the world is:

```yaml
GameMap:
    id: map
    gameworld: gameworld
    map_size: 2000, 2000
GameView:
    currentmap: map
    do_scroll_lock: True
```

No map? Then write `do_scroll_lock: False`.

All details: [Camera and map](../reference/camera.md). Lessons: [Look around](../tutorial/looking.md),
[Turn the world](../tutorial/spinning.md).
