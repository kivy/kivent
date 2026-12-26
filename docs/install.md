---
title: Install KivEnt
description: Install KivEnt with pip, check that it works, and play the first example.
---

# Install

It takes four steps and a few minutes, and you only do it once.

You need **Python 3.11 to 3.14** on Windows, macOS or Linux.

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
