# KivEnt

[![Build](https://github.com/kivy/kivent/actions/workflows/build.yml/badge.svg)](https://github.com/kivy/kivent/actions/workflows/build.yml)
[![Examples](https://github.com/kivy/kivent/actions/workflows/examples.yml/badge.svg)](https://github.com/kivy/kivent/actions/workflows/examples.yml)
[![Android](https://github.com/kivy/kivent/actions/workflows/android.yml/badge.svg)](https://github.com/kivy/kivent/actions/workflows/android.yml)

**KivEnt is a 2D game engine for Python.** It adds fast graphics, physics,
animation, particles and maps to [Kivy](https://kivy.org), a library for making
apps with Python.

You write your game in Python. KivEnt does the heavy work, such as moving and
drawing thousands of objects, in fast compiled code.

![Six KivEnt examples: physics, tiled maps, SVG images, particles, animation and shapes](docs/images/gallery.png)

## Install

```bash
python -m pip install "kivy>=2.3.1,<3" tmx six
python -m pip install --index-url https://kengoon.github.io/kivent/simple/ kivent
```

You need Python 3.11 to 3.14 on Windows, macOS or Linux. KivEnt works with Kivy 2
(2.3.1 or newer) and Kivy 3. It also runs on Android, and on iOS as an experiment.

KivEnt isn't on PyPI yet, so this gets ready-made [test builds][test-builds] from a
contributor's page. They are unofficial, and made from the newest code.

`kivent` brings all the modules. You can also install only
[some of them][install], such as `kivent-core kivent-cymunk`.

The [install page][install] explains every step, and how to use uv.

## Documentation

**[Read the documentation][docs]**

| | |
|---|---|
| [Install][install] | Step by step, for Windows, macOS and Linux |
| [Tutorial][tutorial] | Make your first game. Every line of code is explained. |
| [Guides][guides] | How KivEnt works inside |
| [Examples][examples] | 20 small games, and how they work |
| [Phones][phones] | Android and iOS |
| [Reference][reference] | Every class, variable and method |
| [Help][help] | When something goes wrong |

This is a temporary address, until the documentation has
[its own place](https://github.com/kivy/kivent/issues/316).

## Build it yourself

Do this if you want to change KivEnt. You need [Git](https://git-scm.com/downloads)
and a C compiler, and it takes a few minutes.

**macOS and Linux**

```bash
git clone https://github.com/kivy/kivent.git
cd kivent
python3 -m venv .venv
source .venv/bin/activate
scripts/install_all.sh
```

**Windows**

```powershell
git clone https://github.com/kivy/kivent.git
cd kivent
python -m venv .venv
.venv\Scripts\activate
python -m pip install "setuptools>=84.0.0" "wheel~=0.47.0" -r requirements.txt
python -m pip install kivy_deps.glew_dev kivy_deps.sdl2_dev
python -m pip install --no-build-isolation ./modules/core
python -m pip install --no-build-isolation ./modules/cymunk
python -m pip install --no-build-isolation ./modules/maps
python -m pip install --no-build-isolation ./modules/particles
python -m pip install --no-build-isolation ./modules/projectiles
python -m pip install --no-build-isolation ./modules/skeleton
python -m pip install --no-build-isolation ./modules/lighting
python -m pip install --no-build-isolation ./modules/paths
python -m pip install --no-build-isolation ./modules/platformer
```

The [install page][install] shows how to get a compiler, how to choose between
Kivy 2 and Kivy 3, and how to use uv.

## Run an example

The examples are in this repository.
[Download it](https://github.com/kivy/kivent/archive/refs/heads/master.zip) if you
didn't build KivEnt yourself, unpack it, and open a terminal in its folder:

```bash
cd examples/5_interacting_with_physics
python main.py
```

Press **Draw Some Stuff** to add 100 asteroids, then drag them around. Close the
window to stop.

![All the KivEnt examples running side by side](docs/images/examples.gif)

*All the examples running at the same time on one computer while being recorded,
which is why the FPS numbers drop. One example on its own runs much faster.*

Now [make your first game][first game]!

## Modules

KivEnt is split into modules, so a game only needs the ones it uses.

| Module | What it adds | Also needs |
|---|---|---|
| `kivent_core` | The game world, drawing, animation, sound and SVG | Kivy |
| `kivent_cymunk` | Physics, using [Cymunk](https://github.com/kivy/cymunk) | `kivent_core` |
| `kivent_maps` | Maps from the Tiled editor | `kivent_core`, tmx, six |
| `kivent_particles` | Particle effects, such as fire and smoke | `kivent_core` |
| `kivent_projectiles` | Weapons and bullets | `kivent_core`, `kivent_cymunk`, `kivent_particles` |
| `kivent_skeleton` | Characters made of bones, with smooth moves | `kivent_core` |
| `kivent_lighting` | Night, torches, other lights and shadows | `kivent_core` |
| `kivent_paths` | Many who find their way around walls | `kivent_core` |
| `kivent_platformer` | A hero who runs, jumps and climbs hills | `kivent_core` |

## Get help

- **Problems:** the [help page][help] has the most common ones.
- **Chat:** the [Kivy Discord](https://chat.kivy.org)
- **Bugs and ideas:** [GitHub issues](https://github.com/kivy/kivent/issues)

When you ask for help, say which system and Python version you use, and include
the whole error message.

## Contribute

Fixes, examples and better explanations are all welcome, and so are questions
about how to start. Kivy's
[contribution guide](https://kivy.org/doc/stable/contribute.html) explains how
the project works.

After you change the code, build and test it with:

```bash
scripts/install_all.sh
scripts/test_all.sh
python -m pip install pytest
python -m pytest tests
```

The second script opens every example for a few seconds. The [tests](tests) check
that the results are right, and take only a moment.

The documentation is in [`docs`](docs), and the lessons are made by a script in
[`scripts/lessons`](scripts/lessons). To see the pages while you change them:

```bash
python -m pip install -r docs/requirements.txt
mkdocs serve
```

## License

KivEnt is free to use, also in games you sell. Every module has the MIT license,
which is in the `LICENSE` file in its folder.

[docs]: https://kengoon.github.io/kivent/
[install]: https://kengoon.github.io/kivent/install/
[test-builds]: https://github.com/kivy/kivent/blob/master/docs/install.md#test-builds
[tutorial]: https://kengoon.github.io/kivent/tutorial/
[first game]: https://kengoon.github.io/kivent/tutorial/first_game/
[guides]: https://kengoon.github.io/kivent/guides/
[examples]: https://kengoon.github.io/kivent/examples/
[phones]: https://kengoon.github.io/kivent/phones/
[reference]: https://kengoon.github.io/kivent/reference/
[help]: https://kengoon.github.io/kivent/help/
