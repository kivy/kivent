---
title: Install KivEnt
description: Install KivEnt with pip or uv, check that it works, and play the first example.
---

# Install

=== "pip"

    ```bash
    python -m pip install "kivy>=2.3.1,<3" tmx six
    python -m pip install --index-url https://kengoon.github.io/kivent/simple/ kivent
    ```

=== "uv"

    ```bash
    uv add --index test-builds=https://kengoon.github.io/kivent/simple/ "kivent[kivy2]"
    ```

That's all, if you already have Python and a project. You don't need a compiler or
Git.

**New to this?** Follow the three steps below. They take a few minutes.

You need **Python 3.11 to 3.14** on Windows, macOS or Linux.

!!! warning "These are test builds"
    KivEnt isn't on PyPI yet, the place where `pip` normally looks. Until then, you
    get ready-made packages of the newest code from a contributor's page. They are
    not official, and something can be broken. The page goes away when KivEnt has
    official packages.

## Step 1: Get Python

Get it from [python.org](https://www.python.org/downloads/) and install it. On
Windows, tick **Add python.exe to PATH** if the installer asks.

## Step 2: Make a room for your game

Open a terminal. That is the window where you type commands. On Windows it is
called PowerShell. These commands make a folder for your game, and a private room
in it, so KivEnt can't get in the way of your other projects.

=== "Windows"

    ```powershell
    mkdir my-game
    cd my-game
    python -m venv .venv
    .venv\Scripts\activate
    ```

=== "macOS"

    ```bash
    mkdir my-game
    cd my-game
    python3 -m venv .venv
    source .venv/bin/activate
    ```

=== "Linux (Ubuntu or Debian)"

    ```bash
    sudo apt update
    sudo apt install python3-venv
    mkdir my-game
    cd my-game
    python3 -m venv .venv
    source .venv/bin/activate
    ```

You now see `(.venv)` at the start of the line. When you open a new terminal
later, go into the folder and type the **last** command again.

## Step 3: Install KivEnt

First Kivy, and two small packages that KivEnt needs:

```bash
python -m pip install "kivy>=2.3.1,<3" tmx six
```

Then KivEnt, with all its modules:

```bash
python -m pip install --index-url https://kengoon.github.io/kivent/simple/ kivent
```

`--index-url` tells pip to look only on the page with the test builds. That's why
Kivy has to be there already.

??? info "Do you have a Mac?"
    The Mac packages of a new test build sometimes come later than the others. Then pip takes the newest build
    that has them, so yours can be some days old. A new module can be missing in it, such as `kivent-platformer`.
    This shows what you have:

    ```bash
    python -m pip list
    ```

    The numbers after `dev` are the day of the build: `dev202612281515` is from 28 December 2026. Do you need
    something newer? [Build it yourself](#build-it-yourself), or try again later with `--upgrade` after
    `install`.

??? info "Do you only want some of the modules?"
    `kivent` brings all seven. You can also name the ones you need. `kivent-core` is
    the engine, and always comes along:

    ```bash
    python -m pip install --index-url https://kengoon.github.io/kivent/simple/ kivent-core kivent-cymunk
    ```

    | Module | What it does |
    |---|---|
    | `kivent-core` | The engine: graphics and animation |
    | `kivent-cymunk` | Physics: things fall, bump and bounce |
    | `kivent-maps` | Maps made with Tiled |
    | `kivent-particles` | Fire, smoke and sparks |
    | `kivent-projectiles` | Weapons and bullets |
    | `kivent-skeleton` | Characters made of bones |
    | `kivent-lighting` | Night, torches and other lights |
    | `kivent-paths` | Many who find their way around walls |
    | `kivent-platformer` | A hero who runs, jumps and climbs hills |

    With uv: `uv add --index test-builds=https://kengoon.github.io/kivent/simple/ "kivent-core[kivy2]" kivent-cymunk`

??? info "Do you use uv?"
    [uv](https://docs.astral.sh/uv/) is a faster alternative to `pip`. You don't
    need it, but if you have it, use these commands instead of steps 2 and 3. They
    install everything, also Kivy:

    ```bash
    uv init --python 3.14 my-game
    cd my-game
    uv add --index test-builds=https://kengoon.github.io/kivent/simple/ "kivent[kivy2]"
    ```

    `[kivy2]` gives you Kivy 2. `[kivy3]` works when Kivy 3 is released. Don't write
    `kivy` in this line, because uv would look for it on the page with the test
    builds.

    Put `uv run` in front of the commands that start with `python`, for example
    `uv run python main.py`.

    **Does uv say that there is no wheel for macOS?** The Mac packages of a new test build sometimes come
    some hours later. Add this to the end of your `pyproject.toml`, and run `uv add` again. uv then takes
    the newest build that has them:

    ```toml
    [tool.uv]
    required-environments = ["sys_platform == 'darwin'"]
    ```

## Does it work?

```bash
python -c "import kivent_core, kivent_cymunk; print('It works!')"
```

You see some lines from Kivy, and `It works!`. Now
[make your first game](tutorial/first_game.md)!

**Do you want to play the examples?**
[Download KivEnt](https://github.com/kivy/kivent/archive/refs/heads/master.zip),
unpack it in the folder of your game, and start one:

```bash
cd kivent-master/examples/5_interacting_with_physics
python main.py
```

Press **Draw Some Stuff**, and drag the asteroids around.

## Test builds

There is a new test build after every day with changes. To get the newest one, run
the last command of [step 3](#step-3-install-kivent) again, with `--upgrade` after
`install`. With uv, run `uv sync --upgrade`, which also updates the other packages
of your game.

??? warning "Do you want to keep or share your game?"
    Only the newest three test builds of each platform stay online. uv writes the exact
    versions into the file `uv.lock`. When they are gone, your game still works on your
    computer, but a new install, for example by a friend, stops with `404 Not Found`.

    **To repair it,** take the newest test build, and try your game again afterwards,
    because the code is newer:

    ```bash
    uv sync --upgrade
    ```

    **To be safe,** keep a copy of the packages. This needs pip, and puts them in the
    folder `keep`:

    ```bash
    python -m pip download --no-deps -d keep --index-url https://kengoon.github.io/kivent/simple/ kivent-core kivent-cymunk cymunk
    ```

    Add the other modules if you use them. The copy only fits the same system and the
    same Python version. To install it later, install Kivy as in
    [step 3](#step-3-install-kivent), and then:

    ```bash
    python -m pip install --no-index --find-links keep kivent-core kivent-cymunk
    ```

??? info "Python 3.15"
    There are test builds for Python 3.15 on macOS and Linux, but not on Windows.
    Kivy has no ready-made package for Python 3.15 yet, so your computer has to build
    Kivy in [step 3](#step-3-install-kivent). For that you need a compiler and SDL2,
    which Kivy uses to open its window. On macOS you can get SDL2 with [Homebrew](https://brew.sh/), before
    that step:

    ```bash
    brew install sdl2 sdl2_image sdl2_mixer sdl2_ttf
    ```

    For Linux, see
    [Kivy's install page](https://kivy.org/doc/stable/gettingstarted/installation.html).
    Python 3.11 to 3.14 is easier.

## Build it yourself

Do this if you want to change KivEnt, or if there is no test build for your
computer. A *compiler* turns KivEnt's code into something your computer can run.

### 1. Get the tools

Get [Python](https://www.python.org/downloads/) and
[Git](https://git-scm.com/downloads), and a compiler.

=== "Windows"

    1. Install Python and Git from the links above. In the Python installer, tick
       **Add python.exe to PATH** if it asks.
    2. Install the
       [Microsoft C++ Build Tools](https://visualstudio.microsoft.com/visual-cpp-build-tools/)
       and select **Desktop development with C++**.

=== "macOS"

    1. Install Python from the link above.
    2. Open the Terminal app and run this. It installs the compiler and Git:

       ```bash
       xcode-select --install
       ```

=== "Linux (Ubuntu or Debian)"

    ```bash
    sudo apt update
    sudo apt install git build-essential python3-dev python3-venv \
        libgl1-mesa-dev libmtdev1
    ```

### 2. Download KivEnt

Open a terminal and type:

```bash
git clone https://github.com/kivy/kivent.git
cd kivent
```

### 3. Make a room for KivEnt

=== "Windows"

    ```powershell
    python -m venv .venv
    .venv\Scripts\activate
    ```

=== "macOS"

    ```bash
    python3 -m venv .venv
    source .venv/bin/activate
    ```

=== "Linux (Ubuntu or Debian)"

    ```bash
    python3 -m venv .venv
    source .venv/bin/activate
    ```

### 4. Build it

=== "Windows"

    ```powershell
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

=== "macOS"

    ```bash
    scripts/install_all.sh
    ```

=== "Linux (Ubuntu or Debian)"

    ```bash
    scripts/install_all.sh
    ```

Get a drink while it works. :coffee:

### More ways to build

??? info "Kivy 2 or Kivy 3?"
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

??? info "Build with uv"
    [uv](https://docs.astral.sh/uv/) is a faster alternative to `pip`. You don't
    need it, but if you have it, use these commands instead of parts 3 and 4:

    ```bash
    uv venv --python 3.14
    uv pip install "setuptools>=84.0.0" "wheel~=0.47.0" -r requirements.txt
    uv pip install --no-build-isolation ./modules/core
    uv pip install --no-build-isolation ./modules/cymunk
    uv pip install --no-build-isolation ./modules/maps
    uv pip install --no-build-isolation ./modules/particles
    uv pip install --no-build-isolation ./modules/projectiles
    uv pip install --no-build-isolation ./modules/skeleton
    uv pip install --no-build-isolation ./modules/lighting
    uv pip install --no-build-isolation ./modules/paths
    uv pip install --no-build-isolation ./modules/platformer
    ```

    On Windows, also run this after the second command:

    ```powershell
    uv pip install kivy_deps.glew_dev kivy_deps.sdl2_dev
    ```

    Then activate the environment as in part 3, with `source .venv/bin/activate` or
    `.venv\Scripts\activate`.

??? info "Build it for your own project"
    Parts 1 to 4 put KivEnt in the `kivent` folder, which is best for trying the
    examples. If your game has its own folder and you use uv, `uv add` can fetch and
    build KivEnt for it. You still need the tools from
    [part 1](#1-get-the-tools), but you don't have to download KivEnt
    yourself.

    ```bash
    uv init my-game
    cd my-game
    uv add "kivent-core @ git+https://github.com/kivy/kivent#subdirectory=modules/core"
    uv add "kivent-cymunk @ git+https://github.com/kivy/kivent#subdirectory=modules/cymunk"
    ```

    Only add the [modules](https://github.com/kivy/kivent#modules) you use. For the others, change both names:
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

    ??? warning "On Windows, do this first"
        KivEnt needs some extra files to build on Windows. Add this to the end of your
        `pyproject.toml` before you run `uv add`:

        ```toml
        [tool.uv.extra-build-dependencies]
        kivent-core = ["kivy_deps.glew_dev", "kivy_deps.sdl2_dev"]
        kivent-cymunk = ["kivy_deps.glew_dev", "kivy_deps.sdl2_dev"]
        kivent-maps = ["kivy_deps.glew_dev", "kivy_deps.sdl2_dev"]
        kivent-particles = ["kivy_deps.glew_dev", "kivy_deps.sdl2_dev"]
        kivent-projectiles = ["kivy_deps.glew_dev", "kivy_deps.sdl2_dev"]
        kivent-skeleton = ["kivy_deps.glew_dev", "kivy_deps.sdl2_dev"]
        kivent-lighting = ["kivy_deps.glew_dev", "kivy_deps.sdl2_dev"]
        kivent-paths = ["kivy_deps.glew_dev", "kivy_deps.sdl2_dev"]
        kivent-platformer = ["kivy_deps.glew_dev", "kivy_deps.sdl2_dev"]
        ```

    **Using pip?** `pip` can't install these modules straight from GitHub, because
    they need each other to build. Follow parts 1 to 4, and run your game with that
    environment active.
