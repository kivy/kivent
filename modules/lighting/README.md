# kivent-lighting

Night, torches and other lights for [KivEnt](https://github.com/kivy/kivent).

```bash
python -m pip install kivent-lighting
```

Until KivEnt 3 is on PyPI, build it from this folder.

Put a `LightSystem` into your GameWorld, in front of the renderers:

```yaml
LightSystem:
    system_id: 'light'
    gameworld: gameworld
    gameview: 'camera'
    zones: ['general']
    darkness: .1, .1, .25
```

`darkness` is the color of the night. `1, 1, 1` is a bright day.

Then anything with a position can be a light:

```python
'light': {'radius': 200, 'color': (255, 180, 90), 'flicker': .1}
```

| Setting | What it does |
|---|---|
| `radius` | How far the light reaches |
| `color` | Red, green and blue, from 0 to 255 |
| `strength` | How bright it is. 1 is normal |
| `flicker` | How unsteady it is. 0 is a lamp, 0.2 is a torch |
| `glow` | How much the air around it shines, from 0 to 1 |
| `offset` | Moves the light away from the position |
| `on` | False turns it off |

You can change all of them in the game, such as `entity.light.on = False`.

Try `examples/21_night`.
