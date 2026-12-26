---
title: A faster helper
description: Write a game system in Cython, and see what every line does.
---

# For big kids: a faster helper

**The same stars. But five times as many!**

This page is harder than the others. You don't need it to make a game, so come back later if you like.

## Play it

1. Go back to the example from [lesson 3](moving.md), and get the tools:

    ```bash
    cd examples/3_creating_a_gamesystem
    python -m pip install cython setuptools
    ```

2. Build the fast helper, and run the game:

    ```bash
    python setup.py build_ext --inplace
    python main_with_cython.py
    ```

## The idea

Python reads your code line by line, every time. That's easy for you, but slow for the computer. **Cython** looks almost like
Python, but it is *built* first. The computer turns it into its own language, and then it's very fast.

There are four files:

| File | What is in it? |
|---|---|
| `velocity.pxd` | A short list of what is coming |
| `velocity.pyx` | The helper |
| `setup.py` | How to build it |
| `main_with_cython.py` | The game that uses it |

## The code: `velocity.pxd`

{{ explain examples/3_creating_a_gamesystem/velocity_module/velocity.pxd cython }}

## The code: `velocity.pyx`

{{ explain examples/3_creating_a_gamesystem/velocity_module/velocity.pyx cython_pyx cython }}

## The code: `setup.py`

{{ explain examples/3_creating_a_gamesystem/setup.py cython_setup }}

## The code: `main_with_cython.py`

This is the game from [lesson 3](moving.md), without our Python helper. It gets the fast one instead, in line 14.

{{ explain examples/3_creating_a_gamesystem/main_with_cython.py cython }}

!!! success "Wow, you are fast!"
    KivEnt's own helpers are made in the same way.
