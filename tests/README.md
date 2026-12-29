# Tests

These tests check that KivEnt gives the right results: entities, physics, steering,
dragging, maps, particles, weapons, sounds and music.

Install KivEnt from this folder first, see
[Build it yourself](https://github.com/kivy/kivent#build-it-yourself). Then:

```bash
python -m pip install pytest
python -m pytest tests
```

You need a screen, because KivEnt needs a window. On Linux without a screen, put `xvfb-run -a` in front.

Every test makes its own small world with `make_world`, and moves the time forward with `world.run(seconds)`. So
the tests take only a moment, and a slow computer gets the same results. When you fix a bug, please add a test that
fails without your fix.
