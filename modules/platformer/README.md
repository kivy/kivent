# kivent-platformer

A hero for platform games made with [KivEnt](https://github.com/kivy/kivent): run, jump, walk up slopes and stand on
planks. It needs no physics.

```bash
python -m pip install kivent-platformer
```

Until KivEnt 3 is on PyPI, build it from this folder.

Put a `HeroSystem` into your GameWorld:

```yaml
HeroSystem:
    id: hero
    gameworld: gameworld
    zones: ['general']
    square: 48
    map_size: 5904, 672
```

Say where the ground is:

```python
self.ids.hero.set_square(100, 20)
self.ids.hero.set_square(148, 20, 'up')
self.ids.hero.set_square(300, 200, 'plank')
```

Make a hero, and say what the player wants:

```python
'hero': {'width': 26, 'height': 66}
```

```python
girl.hero.go = 1
girl.hero.jump = True
```

| Setting | What it does |
|---|---|
| `width`, `height` | How big the body is |
| `foot` | Where the feet are, seen from the position |
| `speed` | How far it runs in a second |
| `jump_height` | How high it jumps |

Try `examples/24_jumping_hero`.
