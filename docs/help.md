---
title: Help
description: "Something doesn't work? Find common problems with KivEnt, and where to ask."
---

# Help

## Something went wrong

Click on what you see.

??? question "The build says `GL/gl.h` or `-lGL` is missing (Linux)"
    Install the OpenGL files with `sudo apt install libgl1-mesa-dev`, then build
    again.

??? question "The build says Microsoft Visual C++ is required (Windows)"
    Install the C++ Build Tools from [step 1](install.md#step-1-get-the-tools). Make sure
    that **Desktop development with C++** is selected.

??? question "`No module named 'kivent_core'`"
    The virtual environment isn't active. Look for `(.venv)` in your terminal, and
    run the second command of [step 3](install.md#step-3-make-a-room-for-kivent) if it
    isn't there.

??? question "`GameWorldOutOfSpaceError`"
    The game world needs more memory than it was given. Add a bigger
    `size_of_gameworld` under `GameWorld:` in your kv code. The number is in KiB, so
    `100 * 1024` is 100 MiB.

??? question "`System_id: ... not attached retrying in 1 sec`"
    Once or twice when the game starts is normal: a system wasn't ready yet. If it
    keeps coming, a name in your `init_gameworld` list doesn't match any system in
    your kv code.

## Ask a question

- **Chat:** the [Kivy Discord](https://chat.kivy.org)
- **Bugs and ideas:** [GitHub issues](https://github.com/kivy/kivent/issues)

When you ask for help, say which system and Python version you use, and include
the whole error message.

## Help us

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

**Do you want to change these pages?** This shows them on your own computer, and updates them while
you write:

```bash
python -m pip install -r docs/requirements.txt
mkdocs serve
```

The lessons are made by a script. [Read how to change them.](https://github.com/kivy/kivent/tree/master/scripts/lessons)
