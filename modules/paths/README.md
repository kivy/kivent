# kivent-paths

Path finding for [KivEnt](https://github.com/kivy/kivent): many ghosts, zombies or soldiers find their way around walls.

```bash
python -m pip install kivent-paths
```

Until KivEnt 3 is on PyPI, build it from this folder.

Put a `PathSystem` into your GameWorld:

```yaml
PathSystem:
    id: path
    gameworld: gameworld
    zones: ['general']
    square: 48
    map_size: 1440, 960
```

Say where the walls are, and whom to follow:

```python
path.set_wall(100, 200)
path.target = hero.entity_id
```

Then everything with a position can find its way:

```python
'path': {'speed': 80, 'radius': 14}
```

| Setting | What it does |
|---|---|
| `speed` | How far it goes in a second |
| `radius` | How much space it needs |
| `foot` | Where its feet are, seen from its position |
| `grip` | How quickly it gets to its speed |
| `on` | False lets it wait |

The way is only looked for once for everybody, so a thousand walkers are no problem.

If they have physics, write `physics_system: 'cymunk_physics'` into the kv file. Then something can knock them away.

Try `examples/23_ghost_garden`.
