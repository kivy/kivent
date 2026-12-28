---
title: Install KivEnt
description: Install KivEnt with pip, check that it works, and play the first example.
---

# Install

It takes four steps and a few minutes, and you only do it once.

You need **Python 3.11 to 3.14** on Windows, macOS or Linux.

!!! tip "Don't want to build it yourself?"
    There are ready-made [test builds](#test-builds). They need no compiler and no Git.

## Step 1: Get the tools

Get [Python](https://www.python.org/downloads/) and
[Git](https://git-scm.com/downloads), and a *compiler*. A compiler turns KivEnt's
code into something your computer can run.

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

## Step 2: Download KivEnt

Open a terminal. That is the window where you type commands. On Windows it is
called PowerShell. Type:

```bash
git clone https://github.com/kivy/kivent.git
cd kivent
```

## Step 3: Make a room for KivEnt

This makes a private room, so KivEnt can't get in the way of your other projects.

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

You now see `(.venv)` at the start of the line. When you open a new terminal
later, type the **last** command again.

## Step 4: Build it

=== "Windows"

    ```powershell
    python -m pip install "setuptools>=84.0.0" "wheel~=0.47.0" -r requirements.txt
    python -m pip install kivy_deps.glew_dev kivy_deps.sdl2_dev
    python -m pip install --no-build-isolation ./modules/core
    python -m pip install --no-build-isolation ./modules/cymunk
    python -m pip install --no-build-isolation ./modules/maps
    python -m pip install --no-build-isolation ./modules/particles
    python -m pip install --no-build-isolation ./modules/projectiles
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

## Does it work?

```bash
cd examples/5_interacting_with_physics
python main.py
```

Press **Draw Some Stuff**, and drag the asteroids around. Now
[make your first game](tutorial/first_game.md)!

## Test builds

These are ready-made packages of KivEnt, so your computer doesn't have to build
anything.

!!! warning "Unofficial, and only for testing"
    They come from a contributor's page, not from the Kivy team. They are made
    from the newest code, so something can be broken. Old ones are deleted, and the
    page goes away when KivEnt has official packages.

**1.** Make a room for your game. Open a terminal in the folder of your game and do
[step 3](#step-3-make-a-room-for-kivent) there.

**2.** Install Kivy, and two small packages that KivEnt needs:

```bash
python -m pip install "kivy>=2.3.1,<3" tmx six
```

**3.** Install KivEnt:

```bash
python -m pip install --index-url https://kengoon.github.io/kivent/simple/ kivent-core kivent-cymunk
```

`--index-url` tells pip to look only on that page. That's why Kivy has to be there
already. You can add `kivent-maps`, `kivent-particles` and `kivent-projectiles` to
the end of the line. Cymunk comes along by itself.

**4.** Check that it works:

```bash
python -c "import kivent_core, kivent_cymunk; print('It works!')"
```

You see some lines from Kivy, and `It works!`. To try the examples too, [download
KivEnt](https://github.com/kivy/kivent/archive/refs/heads/master.zip) and unpack it.

To get a newer test build later, run the command from **3** again, with `--upgrade`
after `install`.

??? info "Do you use uv for your game?"
    Then you need only one command to install everything, also Kivy:

    ```bash
    uv init --python 3.14 my-game
    cd my-game
    uv add --index test-builds=https://kengoon.github.io/kivent/simple/ "kivent-core[kivy2]" kivent-cymunk
    ```

    `[kivy2]` gives you Kivy 2. `[kivy3]` works when Kivy 3 is released. Don't write
    `kivy` in this line, because uv would look for it on the page with the test
    builds.

    Check that it works:

    ```bash
    uv run python -c "import kivent_core, kivent_cymunk; print('It works!')"
    ```

    To get newer test builds later, run `uv sync --upgrade`. This also updates the
    other packages of your game.

??? warning "Do you want to keep or share your game?"
    Only the newest three test builds stay online. uv writes the exact versions into
    the file `uv.lock`. When they are gone, your game still works on your computer,
    but a new install, for example by a friend, stops with `404 Not Found`.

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
    same Python version. To install it later, install Kivy as in step **2**, and then:

    ```bash
    python -m pip install --no-index --find-links keep kivent-core kivent-cymunk
    ```

??? info "Python 3.15"
    There are test builds for Python 3.15 on macOS and Linux, but not on Windows.
    Kivy has no ready-made package for Python 3.15 yet, so step **2** has to build
    Kivy. For that you need a compiler and SDL2, which Kivy uses to open its
    window. On macOS you can get SDL2 with [Homebrew](https://brew.sh/), before
    step **2**:

    ```bash
    brew install sdl2 sdl2_image sdl2_mixer sdl2_ttf
    ```

    For Linux, see
    [Kivy's install page](https://kivy.org/doc/stable/gettingstarted/installation.html).
    Python 3.11 to 3.14 is easier.

## More ways to install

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

??? info "Do you use uv?"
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

??? info "Use KivEnt in your own project"
    Steps 1 to 4 put KivEnt in the `kivent` folder, which is best for trying the
    examples. If your game has its own folder and you use uv, `uv add` can fetch and
    build KivEnt for it. You still need the tools from
    [step 1](#step-1-get-the-tools), but you don't have to download KivEnt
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
        ```

    **Using pip?** `pip` can't install these modules straight from GitHub, because
    they need each other to build. Follow steps 1 to 4, and run your game with that
    environment active.
