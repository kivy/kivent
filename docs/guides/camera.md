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
