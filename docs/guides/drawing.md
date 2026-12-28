---
title: Drawing
description: Pick the right renderer, understand shared models, and draw many things quickly.
---

# Drawing

A thing that you can see needs three parts:

| Part | What it is |
|---|---|
| **Texture** | The picture |
| **Model** | The shape that the picture sits on. For pictures, that's a rectangle. |
| **Renderer** | The system that draws it |

## Pick a renderer

Take the smallest one that can do what you need. It sends less data to the graphics card.

| Your things... | Renderer | Shader in `examples/assets/glsl` |
|---|---|---|
| only move | `Renderer` | `positionshader.glsl` |
| also turn | `RotateRenderer` | `positionrotateshader.glsl` |
| move and change color | `ColorRenderer` | `positioncolorshader.glsl` |
| turn and change color | `RotateColorRenderer` | `positioncolorrotateshader.glsl` |
| can do everything | `RotateColorScaleRenderer` | `positioncolorrotatescaleshader.glsl` |
| have no picture, only colors | the ones with `Poly` in their name | `poscolorshader.glsl`, in `examples/12_drawing_shapes` |

!!! warning "The shader must fit"
    A **shader** is a small program for the graphics card. Each kind of renderer sends other data,
    so each needs its own shader. If you see nothing, or only garbage, look at `shader_source`
    first.

## Models are shared

When you write `'size': (45, 45)`, KivEnt makes a model for this picture. The next entity with the
same picture gets the **same** model. That saves memory, but:

```python
rock = self.gameworld.entities[rock_id]
rock.rotate_renderer.width = 90    # ALL rocks with this picture are bigger now!
```

What to do:

| You want | Do this |
|---|---|
| all the same size | nothing, it's perfect |
| a few sizes | give each size a name: `'size': (90, 90), 'copy_name': 'big_rock'` |
| every one has its own size | a renderer with `scale` in its name |
| only this one is different | `'copy': True` in the dictionary |

You can also make the models yourself, one time, when the game starts. The gem forest does that:

```python
models = self.gameworld.model_manager
models.load_textured_rectangle('vertex_format_4f', 45, 45, 'asteroid1', 'small_rock')
models.load_textured_rectangle('vertex_format_4f', 90, 90, 'asteroid1', 'big_rock')
```

```python
'rotate_renderer': {'texture': 'asteroid1', 'model_key': 'big_rock'}
```

With `model_key`, the model must already be there, and the size comes from the model. A `'size'` next to
it does nothing.

You say the format, the width, the height, the picture, and then a name that you choose. The
format is in `model_format` of [your renderer](../reference/renderers.md). For all renderers with
pictures, it's `vertex_format_4f`.

## Look the other way

A hero who can look right can also look left. You don't need a second picture:

```python
models.load_textured_rectangle('vertex_format_4f', 96, 96, 'hero', 'hero_left')
models.models['hero_left'].flip_textured_rectangle_horizontally()
```

## What is in front?

- **Two renderers:** the camera has a list, `render_system_order`. The **first** in it is in front.
- **In the same renderer:** things that were made later are usually in front. But don't count on it
  when you make and remove many. Use two renderers, or `y_sort`.

### In front of the tree, and behind it

In a game seen from above, the hero can walk around a tree. When she stands below it, she is in
front. When she stands above it, the tree covers her. One line does that:

```yaml
Renderer:
    y_sort: True
```

Now whoever stands lower on the screen is in front. KivEnt looks at the *feet*, which is the lowest
point of the picture. Put everything that can cover each other into this one renderer: the hero, the
trees and the monsters. The ground stays in its own renderer.

**Are the feet not at the bottom of the picture?** Then say how much higher they are, with
`sort_offset`. Here a tree has long roots, and the hero may stand on them:

```python
'renderer': {'texture': 'tree', 'model_key': 'tree', 'sort_offset': 24}
```

A negative number brings something to the front. That's good for smoke, or for a bird in the air. You
can change it later too: `entity.renderer.sort_offset = -50`. It never moves the picture.

!!! tip "Three things to know"
    - **Set `y_sort` in the kv file.** After `init_gameworld` it's too late.
    - **One atlas is the fastest.** Several picture files work too, but then KivEnt has to change
      between them again and again.
    - **More than 1000 things?** Make `size_of_batches` bigger, so that they fit in one batch.

If one drawing is made of several entities on top of each other, don't sort it: its parts could
change places.

## How it works inside

Asking the graphics card to draw something takes time. Asking 1000 times takes 1000 times as
long. So the renderer collects everything with the same picture file in one **batch**, and asks
only one time.

!!! tip "The best trick for speed"
    Put all your pictures in one **atlas**. One atlas is one picture file, so everything fits in one
    batch.

Each renderer reserves memory for its batches when the game starts:

| Name | What it is |
|---|---|
| `size_of_batches` | How big is one batch, in KiB? |
| `max_batches` | How many batches can there be? |
| `frame_count` | How many copies of each? With 2, the graphics card can read one while KivEnt writes the other. |

Together: `max_batches × size_of_batches × frame_count × 2` KiB. If you have many renderers, this
is most of your memory. Give the small ones a small `max_batches`.

**Things that never move**, like the ground, don't have to be written again in every frame:

```yaml
Renderer:
    static_rendering: True
    force_update: True
```

All classes: [Renderers](../reference/renderers.md), [Inside the drawing](../reference/drawing.md).
