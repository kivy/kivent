---
title: Game systems
description: All KivEnt game systems, what each one wants, and how they work with the GameWorld.
---

# Game systems

A **system** keeps all components of one kind, and works with them. The position system has all
positions. The renderer has everything that you can see. This page shows how they work together
with the `GameWorld`, and lists all of them.

## The GameWorld is the boss

The `GameWorld` is a normal Kivy widget. The systems are widgets too, and you put them inside
in the kv file:

```yaml
GameWorld:
    id: gameworld
    size_of_gameworld: 100 * 1024
    zones: {'general': 1000}
    PositionSystem2D:
        gameworld: gameworld
        zones: ['general']
    Renderer:
        gameworld: gameworld
        zones: ['general']
        shader_source: 'assets/glsl/positionshader.glsl'
```

| Line | Why |
|---|---|
| `size_of_gameworld` | How much memory, in KiB. [More about memory.](memory.md) |
| `zones` | How many entities can there be? |
| `gameworld: gameworld` | Every system must know its boss. |
| `zones: ['general']` | Entities of which zones may use this system? |

## How a game starts

```python
self.gameworld.init_gameworld(['position', 'renderer'], callback=self.start)
```

1. The `GameWorld` looks if all systems in your list are there. If not, it writes an error in the
   log and tries again after one second. **Seeing this one time is normal.** Seeing it forever
   means there is a typing mistake.
2. It takes one big piece of memory, and gives a part to each system.
3. It starts to call `update`.
4. It calls your `start`. **From now on** you can load models and make entities. Not before!

## What happens in every frame

<figure class="drawing" markdown="0">
<svg viewBox="0 0 760 210" role="img" aria-label="In every frame, the GameWorld updates the systems in order, removes entities, and then Kivy draws.">
<g class="sys"><rect x="10" y="50" width="130" height="64" rx="8"/><rect x="165" y="50" width="130" height="64" rx="8"/><rect x="320" y="50" width="130" height="64" rx="8"/><rect x="475" y="50" width="130" height="64" rx="8"/></g>
<g class="cell"><rect x="630" y="50" width="120" height="64"/></g>
<g class="t m"><text x="75" y="78" class="b">physics</text><text x="75" y="98" class="s">moves bodies</text><text x="230" y="78" class="b">your system</text><text x="230" y="98" class="s">thinks</text><text x="385" y="78" class="b">renderer</text><text x="385" y="98" class="s">collects pictures</text><text x="540" y="78" class="b">clean up</text><text x="540" y="98" class="s">removes entities</text><text x="690" y="78" class="b">Kivy</text><text x="690" y="98" class="s">draws it all</text></g>
<g class="line"><path d="M142 82H163M297 82H318M452 82H473M607 82H628"/><path d="M690 118V160H75V118"/></g>
<g class="t"><text x="10" y="28" class="b">One frame</text><text x="300" y="185" class="s">and again, 60 times each second</text></g>
</svg>
</figure>

- The systems are updated in the order of your list in `init_gameworld`.
- Only systems with `updateable: True` that aren't `paused` are updated.
- Each system has an `update_time`, and it starts as 1/60 of a second. If a frame was slow, the
  system does more than one step to catch up. So your game runs at the same speed on every
  computer. (The renderers don't do this. Drawing once is enough.)

## How systems work together

Systems never call each other. They **read and write components of the same entity**:

| Who | Reads | Writes |
|---|---|---|
| `CymunkPhysics` | its own body | `position`, `rotate` |
| `AnimationSystem` | its own animation | the picture in `renderer` |
| `RotateRenderer` | `position`, `rotate` | the screen |

The physics doesn't know that there is a renderer, and the renderer doesn't know that there is
physics. That's why you can put them together like building blocks: *with* a body it bumps, and
*without* it's only a picture.

Which components does a system need? That is in its `system_names`:

```yaml
RotateRenderer:
    system_names: ['rotate_renderer', 'position', 'rotate']
```

The first name is the system itself. The order is always the same, so if you use **another name**
for a system, change it here too. For example, two renderers of the same kind:

```yaml
Renderer:
    system_id: 'ground'
    system_names: ['ground', 'position']
    gameworld: gameworld
    zones: ['general']
    shader_source: 'assets/glsl/positionshader.glsl'
Renderer:
    system_id: 'people'
    system_names: ['people', 'position']
    gameworld: gameworld
    zones: ['general']
    shader_source: 'assets/glsl/positionshader.glsl'
```

## All systems

The first word is the `system_id`: the name you write in the dictionary of
[`init_entity`](init_entity.md).

### Remember something

| Name | System | Its message | What it does |
|---|---|---|---|
| `position` | [PositionSystem2D](../reference/data.md#PositionSystem2D) | `(x, y)` | Remembers where. |
| `rotate` | [RotateSystem2D](../reference/data.md#RotateSystem2D) | an angle in **radians** | Remembers which way. |
| `scale` | [ScaleSystem2D](../reference/data.md#ScaleSystem2D) | a number, or `(x, y)` | 2 is twice as big. |
| `color` | [ColorSystem](../reference/data.md#ColorSystem) | `(r, g, b, a)`, each from 0 to 255 | Remembers a color. |

These four only remember. They have no `update`.

Should the player go on tomorrow? The `saves` system puts your things into a file: [Saving a game](saving.md).

### Draw

| Name | System | Also needs |
|---|---|---|
| `renderer` | [Renderer](../reference/renderers.md#Renderer) | `position` |
| `rotate_renderer` | [RotateRenderer](../reference/renderers.md#RotateRenderer) | `position`, `rotate` |
| `rotate_scale_renderer` | [RotateScaleRenderer](../reference/renderers.md#RotateScaleRenderer) | `position`, `rotate`, `scale` |
| `rotate_color_renderer` | [RotateColorRenderer](../reference/renderers.md#RotateColorRenderer) | `position`, `rotate`, `color` |
| `rotate_color_scale_renderer` | [RotateColorScaleRenderer](../reference/renderers.md#RotateColorScaleRenderer) | all four |
| `color_renderer` | [ColorRenderer](../reference/renderers.md#ColorRenderer) | `position`, `color` |

They all want the same message:

```python
{'texture': 'asteroid1', 'size': (45, 45)}          # a picture, and how big
{'texture': 'asteroid1', 'model_key': 'asteroid1'}  # a picture, on a model you made
```

You can add `'render': False` to hide it, and `'copy': True` to give it its own model. The
renderers for shapes without a picture have `poly` in their name. They only want a `model_key`.
[More about drawing.](drawing.md)

### Change over time

| Name | System | Its message | What it does |
|---|---|---|---|
| `animation` | [AnimationSystem](../reference/animation.md#AnimationSystem) | `{'name': 'run', 'loop': True}` | Swaps pictures, and can play [a sound with one of them](managers.md#a-sound-for-one-picture). |
| `lifespan` | [LifespanSystem](../reference/data.md#LifespanSystem) | `{'lifespan': 5.}` | Removes the entity after 5 seconds. |
| `sound` | [SoundSystem](../reference/sound.md#SoundSystem) | `{'sound': 'waterfall', 'reach': 800}` | [Gets louder](managers.md#sounds-that-come-from-a-place) when you come closer. |
| `emitters` | [EmitterSystem](../reference/particles.md#EmitterSystem) | `['smoke', 'fire']` | Throws out particles. |
| `trail` | [TrailSystem](../reference/trails.md#TrailSystem) | `{'width': 20, 'seconds': .5}` | Draws a [trail](trails.md) behind it. |

### Bump and move

| Name | System | Its message | What it does |
|---|---|---|---|
| `cymunk_physics` | [CymunkPhysics](../reference/cymunk.md#CymunkPhysics) | [a big dictionary](init_entity.md#3-the-message-for-the-physics-system) | Moves, spins and bumps. |
| `cymunk_touch` | [CymunkTouchSystem](../reference/cymunk.md#CymunkTouchSystem) | you don't write it | Lets fingers grab bodies. |
| `steering` | [SteeringSystem](../reference/cymunk.md#SteeringSystem) | `{'target': (x, y), 'speed': 250.}` | Drives to a place. |
| `steering_ai` | [SteeringAISystem](../reference/cymunk.md#SteeringAISystem) | `{'target': entity_id}` | Follows another entity. |
| `path` | [PathSystem](../reference/paths.md#PathSystem) | `{'speed': 80}` | [Finds the way](paths.md) around walls. No physics needed. |
| `hero` | [HeroSystem](../reference/platformer.md#HeroSystem) | `{'width': 26, 'height': 66}` | [Runs and jumps](platformer.md) through your level. No physics needed. |

### Show the world

| Name | System | Its message |
|---|---|---|
| `default_gameview` | [GameView](../reference/camera.md#GameView) | none: it is [the camera](camera.md) |
| `background` | [BackgroundSystem](../reference/camera.md#BackgroundSystem) | none: it is [a picture that moves slower](camera.md#far-away-pictures-that-move-slower) |
| `default_map` | [GameMap](../reference/camera.md#GameMap) | none: it knows how big the world is |
| `tile_map` | [MapSystem](../reference/maps.md#MapSystem) | `init_entities_from_map` writes it [for you](maps.md) |
| `light` | [LightSystem](../reference/lighting.md#LightSystem) | `{'radius': 200}`: makes [night and lights](lighting.md) |
| `blocker` | [BlockerSystem](../reference/lighting.md#BlockerSystem) | `{'width': 40, 'height': 20}`: [stops the light](shadows.md#walls-that-stop-the-light) |
| `shadow` | [ShadowSystem](../reference/lighting.md#ShadowSystem) | `{'foot': -44}`: lays a [shadow](shadows.md) on the ground |
| `lit` | [LitSystem](../reference/lighting.md#LitSystem) | `{'foot': -44}`: makes a thing [bright or dark as a whole](shadows.md#bright-or-dark-as-a-whole) |

These have `do_components: False` or fill themselves. Asking an entity for its camera is an
error.

### Characters

| Name | System | Its message |
|---|---|---|
| `skeleton` | [SkeletonSystem](../reference/skeleton.md#SkeletonSystem) | `add_character` writes it [for you](skeleton.md) |

### Fight

| Name | System | Its message |
|---|---|---|
| `combat_stats` | [CombatStatsSystem](../reference/projectiles.md#CombatStatsSystem) | `{'health': 100., 'armor': 5.}` |
| `projectile_weapons` | [ProjectileWeaponSystem](../reference/projectiles.md#ProjectileWeaponSystem) | `{'weapons': ['laser']}` |
| `weapon_ai` | [WeaponAISystem](../reference/projectiles.md#WeaponAISystem) | `{'target_id': entity_id}` |
| `projectiles` | [ProjectileSystem](../reference/projectiles.md#ProjectileSystem) | you don't write it |

## Get a system in Python

```python
physics = self.gameworld.system_manager['cymunk_physics']
physics.gravity = (0, -500)
```

Or with its `id` from the kv file: `self.ids.physics`.

## Two families

| | `GameSystem` | `StaticMemGameSystem` |
|---|---|---|
| You write it in | Python | [Cython](../tutorial/cython.md) |
| A component is | a Python object: put in what you like | a C struct: only the fields it was made with |
| Good for | hundreds | many thousands |
| Zones | doesn't need them | needs them |

All systems that come with KivEnt are from the second family. Your own ones usually are from the
first. And they work together without any problem.

**Next:** [Make your own system.](own_system.md)
