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

**Contents:**
[What you need](#what-you-need) ·
[Install](#install) ·
[Run an example](#run-an-example) ·
[How KivEnt works](#how-kivent-works) ·
[Your first game](#your-first-game) ·
[Examples](#examples) ·
[Modules](#modules) ·
[Android](#android) ·
[iOS](#ios) ·
[Problems](#if-something-goes-wrong) ·
[Help](#get-help) ·
[Contribute](#contribute)

## What you need

| | |
|---|---|
| **Python** | 3.11 to 3.14. Python 3.15 is being tested, on Linux only. |
| **Kivy** | Kivy 2 (2.3.1 or newer) or Kivy 3. It is installed for you, and you can [choose which one](#kivy-2-or-kivy-3). |
| **Computer** | Windows, macOS or Linux |
| **Phones** | Android. [iOS](#ios) is experimental and needs Kivy 3. |

It helps to know some Python. If you have never used Kivy, its
[first app tutorial](https://kivy.org/doc/stable/tutorials/firstwidget.html) is
a good start.

## Install

KivEnt can't be installed with a single `pip install kivent` yet. For now, you
download its code and your computer builds it. That takes a few minutes, and you
only need to do it once.

### Step 1: Install the tools

You need [Python](https://www.python.org/downloads/),
[Git](https://git-scm.com/downloads), which downloads the code, and a
**C compiler**, which turns it into something your computer can run.

<details>
<summary><b>Windows</b></summary>

1. Install Python and Git from the links above. In the Python installer, tick
   **Add python.exe to PATH** if it asks.
2. Install the
   [Microsoft C++ Build Tools](https://visualstudio.microsoft.com/visual-cpp-build-tools/)
   and select **Desktop development with C++**.

</details>

<details>
<summary><b>macOS</b></summary>

1. Install Python from the link above.
2. Open the Terminal app and run this. It installs the compiler and Git:

   ```bash
   xcode-select --install
   ```

</details>

<details>
<summary><b>Linux (Ubuntu or Debian)</b></summary>

```bash
sudo apt update
sudo apt install git build-essential python3-dev python3-venv \
    libgl1-mesa-dev libmtdev1
```

</details>

### Step 2: Download KivEnt

Open a terminal (PowerShell on Windows) and run:

```bash
git clone https://github.com/kivy/kivent.git
cd kivent
```

Stay in this `kivent` folder for the next steps.

### Step 3: Make a virtual environment

A virtual environment is a private folder for the packages of one project, so
they can't get in the way of your other projects.

**macOS and Linux**

```bash
python3 -m venv .venv
source .venv/bin/activate
```

**Windows**

```powershell
python -m venv .venv
.venv\Scripts\activate
```

Your terminal now shows `(.venv)` at the start of the line. When you open a new
terminal later, run the second command again.

### Step 4: Build and install

**macOS and Linux**

```bash
scripts/install_all.sh
```

**Windows**

```powershell
python -m pip install "setuptools>=84.0.0" "wheel~=0.47.0" -r requirements.txt
python -m pip install kivy_deps.glew_dev kivy_deps.sdl2_dev
python -m pip install --no-build-isolation ./modules/core
python -m pip install --no-build-isolation ./modules/cymunk
python -m pip install --no-build-isolation ./modules/maps
python -m pip install --no-build-isolation ./modules/particles
python -m pip install --no-build-isolation ./modules/projectiles
```

The order matters, because the modules use each other. That's it, KivEnt is
installed!

#### Kivy 2 or Kivy 3?

KivEnt works with both, and your game can stay on the one you choose. If you
don't choose, you get the newest released version, or keep the one you already
have. Kivy 3 isn't released yet, so for now that is Kivy 2.

**macOS and Linux:** put `KIVY=2` or `KIVY=3` in front of the script:

```bash
KIVY=3 scripts/install_all.sh
```

**Windows:** install the Kivy you want before the other commands. This gets the
development version of Kivy 3:

```powershell
python -m pip install --pre --only-binary kivy --extra-index-url https://kivy.org/downloads/simple/ "kivy>=3.0.0.dev0,<4"
```

Kivy 3 can still change before its release, so use Kivy 2 for a game that you
want to publish now.

<details>
<summary><b>Do you use uv?</b></summary>

[uv](https://docs.astral.sh/uv/) is a faster alternative to `pip`. You don't
need it, but if you have it, use these commands instead of steps 3 and 4:

```bash
uv venv --python 3.14
uv pip install "setuptools>=84.0.0" "wheel~=0.47.0" -r requirements.txt
uv pip install --no-build-isolation ./modules/core
uv pip install --no-build-isolation ./modules/cymunk
uv pip install --no-build-isolation ./modules/maps
uv pip install --no-build-isolation ./modules/particles
uv pip install --no-build-isolation ./modules/projectiles
```

On Windows, also run this after the second command:

```powershell
uv pip install kivy_deps.glew_dev kivy_deps.sdl2_dev
```

Then activate the environment as in step 3, with `source .venv/bin/activate` or
`.venv\Scripts\activate`.

</details>

### Use KivEnt in your own project

The steps above put KivEnt in the `kivent` folder, which is best for trying the
examples. If your game has its own folder and you use uv, `uv add` can fetch and
build KivEnt for it. You still need the tools from
[step 1](#step-1-install-the-tools), but you don't have to download KivEnt
yourself.

```bash
uv init my-game
cd my-game
uv add "kivent-core @ git+https://github.com/kivy/kivent#subdirectory=modules/core"
uv add "kivent-cymunk @ git+https://github.com/kivy/kivent#subdirectory=modules/cymunk"
```

Only add the [modules](#modules) you use. For the others, change both names:
`kivent-maps` is in `modules/maps`, and so on. The first one takes a few minutes.

uv writes them into your `pyproject.toml`, so anyone who works on your game can
install the same modules with `uv sync`:

```toml
[project]
dependencies = [
    "kivent-core",
    "kivent-cymunk",
]

[tool.uv.sources]
kivent-core = { git = "https://github.com/kivy/kivent", subdirectory = "modules/core" }
kivent-cymunk = { git = "https://github.com/kivy/kivent", subdirectory = "modules/cymunk" }
```

To make sure that your game stays on Kivy 2 when Kivy 3 is released, add
`[kivy2]` to the first name:

```bash
uv add "kivent-core[kivy2] @ git+https://github.com/kivy/kivent#subdirectory=modules/core"
```

Every module has `[kivy2]` and `[kivy3]`, but choosing once is enough, because
they all share one Kivy.

<details>
<summary><b>On Windows, do this first</b></summary>

KivEnt needs some extra files to build on Windows. Add this to the end of your
`pyproject.toml` before you run `uv add`:

```toml
[tool.uv.extra-build-dependencies]
kivent-core = ["kivy_deps.glew_dev", "kivy_deps.sdl2_dev"]
kivent-cymunk = ["kivy_deps.glew_dev", "kivy_deps.sdl2_dev"]
kivent-maps = ["kivy_deps.glew_dev", "kivy_deps.sdl2_dev"]
kivent-particles = ["kivy_deps.glew_dev", "kivy_deps.sdl2_dev"]
kivent-projectiles = ["kivy_deps.glew_dev", "kivy_deps.sdl2_dev"]
```

</details>

**Using pip?** `pip` can't install these modules straight from GitHub, because
they need each other to build. Follow steps 1 to 4, and run your game with that
environment active.

## Run an example

```bash
cd examples/5_interacting_with_physics
python main.py
```

Press **Draw Some Stuff** to add 100 asteroids, then drag them around. Close the
window to stop.

## How KivEnt works

KivEnt builds a game from three kinds of parts:

| Part | What it is | Example |
|---|---|---|
| **Entity** | One thing in your game | An asteroid |
| **Component** | One piece of information about that thing | Its position, its picture, its weight |
| **System** | The code that handles one kind of component | The physics system moves everything that has physics |

The **GameWorld** holds them all together, and runs the systems again and again
while the game is open.

Think of an entity as an empty box, and components as what you put in it. Put in
a position and a picture, and it shows up on the screen. Add physics, and it
bumps into other things. You don't need a new class for every kind of object.

This is called an *entity component system*. It is also why KivEnt is fast: a
system can go through thousands of components of the same kind in one go.

## Your first game

Tap the window, and asteroids appear and bounce off each other.

![Asteroids on a black background, with the text "Tap to add an asteroid"](docs/images/first_game.png)

Save this as `first_game.py` in the `examples` folder, because it uses the
pictures in `examples/assets`:

```python
from random import randint

import kivent_core
import kivent_cymunk
from kivent_core.managers.resource_managers import texture_manager
from kivy.app import App
from kivy.lang import Builder
from kivy.uix.widget import Widget

# 1. Load the pictures
texture_manager.load_atlas('assets/background_objects.atlas')

# 2. Describe the game world and its systems
Builder.load_string('''
<Game>:
    GameWorld:
        id: gameworld
        gamescreenmanager: screens
        size_of_gameworld: 100 * 1024  # KiB of memory for the game
        zones: {'general': 1000}
        PositionSystem2D:
            gameworld: gameworld
            zones: ['general']
        RotateSystem2D:
            gameworld: gameworld
            zones: ['general']
        RotateRenderer:
            gameworld: gameworld
            zones: ['general']
            shader_source: 'assets/glsl/positionrotateshader.glsl'
        CymunkPhysics:
            gameworld: gameworld
            zones: ['general']
    GameScreenManager:
        id: screens
        size: root.size
        gameworld: gameworld
        GameScreen:
            name: 'main'
    Label:
        text: 'Tap to add an asteroid'
        size: root.width, 80
''')


class Game(Widget):
    # 3. Start the systems, then call start_game
    def on_kv_post(self, base_widget):
        self.gameworld = self.ids.gameworld
        self.gameworld.init_gameworld(
            ['position', 'rotate', 'rotate_renderer', 'cymunk_physics'],
            callback=self.start_game)

    def start_game(self):
        self.gameworld.add_state(
            state_name='main', screenmanager_screen='main',
            systems_added=['rotate_renderer'])
        self.gameworld.state = 'main'

    # 4. Add an asteroid: one entity made of four components
    def on_touch_down(self, touch):
        circle = {
            'shape_type': 'circle', 'collision_type': 1,
            'elasticity': 0.8, 'friction': 0.5,
            'shape_info': {'inner_radius': 0, 'outer_radius': 40,
                           'mass': 10, 'offset': (0, 0)}}
        components = {
            'position': touch.pos,
            'rotate': 0,
            'rotate_renderer': {'texture': 'asteroid1', 'size': (90, 90)},
            'cymunk_physics': {
                'main_shape': 'circle', 'col_shapes': [circle], 'mass': 10,
                'position': touch.pos, 'angle': 0, 'angular_velocity': 1,
                'velocity': (randint(-200, 200), randint(-200, 200))}}
        self.gameworld.init_entity(
            components,
            ['position', 'rotate', 'rotate_renderer', 'cymunk_physics'])


class FirstGameApp(App):
    def build(self):
        return Game()


if __name__ == '__main__':
    FirstGameApp().run()
```

Then run it from that folder:

```bash
cd examples
python first_game.py
```

**What each part does**

1. **Load the pictures.** An *atlas* is one image file that holds many small
   pictures. `asteroid1` is one of them.
2. **Describe the game world.** This text is in Kivy's own language, *kv*. It
   lists the systems: position, rotation, drawing and physics. `zones` says how
   many entities to make room for.
3. **Start the systems.** `init_gameworld` waits until every system in the list
   is ready, then calls `start_game`. A *state* says which systems are drawn.
4. **Add an asteroid.** `init_entity` makes one entity from its components. The
   list at the end gives the order to create them in, and physics comes last
   because it needs the others.

**Things to try**

- Change `elasticity` to `0.1`. Do the asteroids still bounce?
- Make them bigger. Change both `outer_radius` and `size`.
- Add `gravity: 0, -500` under `CymunkPhysics:`, lined up with `gameworld:`.

## Examples

![All the KivEnt examples running side by side](docs/images/examples.gif)

*All the examples running at the same time on one computer while being recorded,
which is why the FPS numbers drop. One example on its own runs much faster.*

Each folder in [`examples`](examples) is a small game. The numbers go roughly
from simple to advanced. To run one, open its folder and run `python main.py`.

| Example | What it shows |
|---|---|
| `0_empty_kivy_app`, `1_empty_kivent_app` | The smallest possible apps. Their windows are empty on purpose. |
| `2_basic_app` | Drawing many pictures |
| `3_creating_a_gamesystem` | Writing your own system, first in Python and then in faster Cython |
| `4_adding_physics_objects` | Objects that move and collide |
| `5_interacting_with_physics` | Dragging objects |
| `6_controlling_the_viewing_area` | Moving the camera |
| `7_star_fade` | Changing colors over time |
| `8_simple_animation`, `9_twinkling_stars` | Animated pictures |
| `10_particles_demo` | Particle effects |
| `11_svg_demo` | Drawing SVG files |
| `12_drawing_shapes` | Circles, rectangles and triangles |
| `13_tilemap` | A map made of tiles |
| `14_tmx_loader` | A map made with the [Tiled](https://www.mapeditor.org) editor |
| `15_camera_rotate` | Turning the camera |
| `16_svg_phys_objects` | SVG files with physics |
| `17_joints` | Objects joined together |

## Modules

KivEnt is split into modules, so a game only needs the ones it uses.

| Module | What it adds | Also needs |
|---|---|---|
| `kivent_core` | The game world, drawing, animation, sound and SVG | Kivy |
| `kivent_cymunk` | Physics, using [Cymunk](https://github.com/kivy/cymunk) | `kivent_core` |
| `kivent_maps` | Maps from the Tiled editor | `kivent_core`, tmx, six |
| `kivent_particles` | Particle effects, such as fire and smoke | `kivent_core` |
| `kivent_projectiles` | Weapons and bullets | `kivent_core`, `kivent_cymunk`, `kivent_particles` |

## Android

KivEnt runs on Android, on phones and tablets with a 64-bit ARM processor and on
the emulator. Get your game working on your computer first. This part takes more
experience.

[KivyForge](https://github.com/ElliotGarbus/kivyforge) turns a Kivy project into
an Android app. It is new and still in beta. Start with its
[Android guide](https://elliotgarbus.github.io/kivyforge/get-started/quickstart-android/),
which builds an app without KivEnt.

KivEnt then has to be built for Android too:

1. Open the latest green run of the
   [Android workflow](https://github.com/kivy/kivent/actions/workflows/android.yml?query=branch%3Amaster+is%3Asuccess)
   and download the `android-wheels` files. You need to be signed in to GitHub,
   and they are deleted after 7 days.
2. Unzip them into a `wheels` folder in your project.
3. Point KivyForge at that folder, and list the KivEnt modules you use.

[`.github/android`](.github/android) is a small, complete app that does this. Our
tests build it and run it in the emulator, so copy its `pyproject.toml` if you
get stuck.

## iOS

**This is experimental.** KivEnt runs on the iPhone and in its simulator, but only
with Kivy 3, which isn't released yet. You need a Mac with an Apple processor and
[Xcode](https://developer.apple.com/xcode/).

KivyForge makes iOS apps too. Start with its
[iOS guide](https://elliotgarbus.github.io/kivyforge/get-started/quickstart-ios/),
which builds an app without KivEnt. Then add KivEnt:

1. Open the latest green run of the
   [Build workflow](https://github.com/kivy/kivent/actions/workflows/build.yml?query=branch%3Amaster+is%3Asuccess)
   and download the `ios-wheels` file. You need to be signed in to GitHub, and it
   is deleted after 7 days.
2. Unzip it into a `wheels` folder in your project.
3. Copy the settings you need from
   [`.github/ios/pyproject.toml`](.github/ios/pyproject.toml), our own test app.
   It has the right version of Kivy and points KivyForge at that folder.

To run your game on your own iPhone, you also need an Apple account. A free one is
enough for testing.

## If something goes wrong

<details>
<summary><b>The build says <code>GL/gl.h</code> or <code>-lGL</code> is missing (Linux)</b></summary>

Install the OpenGL files with `sudo apt install libgl1-mesa-dev`, then build
again.

</details>

<details>
<summary><b>The build says Microsoft Visual C++ is required (Windows)</b></summary>

Install the C++ Build Tools from [step 1](#step-1-install-the-tools). Make sure
that **Desktop development with C++** is selected.

</details>

<details>
<summary><b><code>No module named 'kivent_core'</code></b></summary>

The virtual environment isn't active. Look for `(.venv)` in your terminal, and
run the second command of [step 3](#step-3-make-a-virtual-environment) if it
isn't there.

</details>

<details>
<summary><b><code>GameWorldOutOfSpaceError</code></b></summary>

The game world needs more memory than it was given. Add a bigger
`size_of_gameworld` under `GameWorld:` in your kv code. The number is in KiB, so
`100 * 1024` is 100 MiB.

</details>

<details>
<summary><b><code>System_id: ... not attached retrying in 1 sec</code></b></summary>

Once or twice when the game starts is normal: a system wasn't ready yet. If it
keeps coming, a name in your `init_gameworld` list doesn't match any system in
your kv code.

</details>

## Get help

- **Chat:** the [Kivy Discord](https://chat.kivy.org)
- **Bugs and ideas:** [GitHub issues](https://github.com/kivy/kivent/issues)
- **Tutorials:** the [KivEnt wiki](https://github.com/kivy/kivent/wiki). It is
  from 2017, so some of its code is out of date.
- **API reference:** [kivent.org/docs](http://www.kivent.org/docs/). It is for
  version 2.2, and this is 3.0.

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
```

The second script opens every example for a few seconds.

## License

KivEnt is free to use, also in games you sell. Every module has the MIT license,
which is in the `LICENSE` file in its folder.
