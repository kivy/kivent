# kivent-core

**KivEnt is a 2D game engine for Python.** It adds fast graphics and animation to
[Kivy](https://kivy.org), a library for making apps with Python. You write your game in Python. KivEnt does the
heavy work, such as moving and drawing thousands of objects, in fast compiled code.

This package is the engine itself. These add more to it, and `kivent` installs all of them:

| Package | What it adds |
|---|---|
| `kivent-cymunk` | Physics: things fall, bump and bounce |
| `kivent-maps` | Maps made with Tiled |
| `kivent-particles` | Fire, smoke and sparks |
| `kivent-projectiles` | Weapons and bullets |

```bash
python -m pip install kivent-core
```

The [KivEnt page](https://github.com/kivy/kivent#documentation) has a tutorial, guides and examples.
