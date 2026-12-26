---
title: Smoke and fire
description: Set up emitters and particles, and make your own effects.
---

# Smoke and fire

Smoke is many small pictures that grow and fade. Each of them is a **particle**. You don't make them
yourself. An **emitter** throws them out.

## Three systems

| System | Its job |
|---|---|
| `EmitterSystem` | Sits on your entity, and makes new particles. |
| `ParticleSystem` | Moves the particles, changes their color and size, and removes them. |
| `ParticleRenderer` | Draws them. |

A particle is a normal entity! It has a position, an angle, a scale and a color. So you need these
four systems too. Give the particles their own [zone](memory.md), so they don't take the places of
your other things:

```yaml
GameWorld:
    zones: {'general': 1000, 'particles': 5000}
    PositionSystem2D:
        gameworld: gameworld
        zones: ['general', 'particles']
    RotateSystem2D:
        gameworld: gameworld
        zones: ['general', 'particles']
    ScaleSystem2D:
        gameworld: gameworld
        zones: ['general', 'particles']
    ColorSystem:
        gameworld: gameworld
        zones: ['general', 'particles']
    ParticleSystem:
        id: particles
        gameworld: gameworld
        zones: ['particles']
        particle_zone: 'particles'
    ParticleRenderer:
        gameworld: gameworld
        zones: ['particles']
        shader_source: 'assets/glsl/positionrotatecolorscale.glsl'
    EmitterSystem:
        id: emitter
        gameworld: gameworld
        zones: ['general']
        particle_system: particles.__self__
```

In the list of `init_gameworld` they are called `emitters`, `particles` and `particle_renderer`.

## Make an effect

An effect is a dictionary with settings. Load it one time, and give it a name:

```python
self.ids.emitter.load_effect_from_data({
    'texture': 'star', 'number_of_particles': 100, 'life_span': 2.,
    'speed': 80., 'emit_angle_variance': 360.,
    'start_scale': 1., 'end_scale': .1,
    'start_color': (255, 200, 0, 255), 'end_color': (255, 0, 0, 0),
}, 'fire')
```

Then put it on an entity. The message is a **list of names**, because one entity can have up to 8
effects:

```python
self.gameworld.init_entity(
    {'position': (300, 200), 'rotate': 0, 'emitters': ['fire']},
    ['position', 'rotate', 'emitters'])
```

## What can you change?

| Setting | What it does |
|---|---|
| `number_of_particles` | How many are alive at the same time |
| `life_span` | How many seconds each one lives |
| `speed` | How fast they fly |
| `emit_angle_offset` | Which way they fly, in degrees |
| `start_scale`, `end_scale` | How big they are at the start and at the end |
| `start_color`, `end_color` | Their color at the start and at the end |
| `gravity` | `(0, -100)` pulls them down, for sparks |
| `emitter_type` | 0 throws them out, 1 lets them circle around |

For most of them there is also one with `_variance` at the end. That's how much **luck** is in it: with
`speed` 80 and `speed_variance` 20, each one is a bit different. Without luck, fire looks like a
machine.

## Change it while you play

```python
effects = self.gameworld.entities[ship].emitters.emitters
effects[0].paused = True      # stop the fire
```

A list with 8 places. The empty ones are `None`.

Try it in [Sparkles](../tutorial/sparkles.md). All settings: [Particles](../reference/particles.md).
