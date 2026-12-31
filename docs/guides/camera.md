---
title: Camera
description: Follow the hero, zoom, scroll, and find out where a finger touched the world.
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
| turn the world, but nobody falls over | [`upright: True`](#keep-everybody-standing) on the renderer |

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
