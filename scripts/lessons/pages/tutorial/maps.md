---
title: Draw your own map
description: Draw a map in the Tiled editor, and show it in your game.
---

# 14. Draw your own map

**Draw a world with your mouse. Then walk in it.**

![A small map with grass, water and a path](../images/tutorial/maps.gif){ .game }

## Play it

1. Type this:

    ```bash
    cd examples/14_tmx_loader
    python main.py
    ```

2. Hold the window and pull, to look around.

## The idea

[Tiled](https://www.mapeditor.org) is a free app to draw maps. It saves them as `.tmx` files. KivEnt reads the file, and makes a toy box for every tile.

Open the file in your editor, and read along. The numbers next to the code are the same as the numbers there.

[Is this your first code? Read this first.](reading_code.md)

## The code: `main.py`

This file says what the game **does**.

{{ explain examples/14_tmx_loader/main.py lesson_14 }}

## The code: `yourappname.kv`

This file says how things **look**.

{{ explain examples/14_tmx_loader/yourappname.kv lesson_14 }}



## Now play with it!

Change one thing, save the file, run the game again, and look.

**Try tiles with six sides.** In {{ where examples/14_tmx_loader/main.py 'orthogonal.tmx' }}, change `'orthogonal.tmx'` to `'hexagonal.tmx'`.

**Draw your own.** Open `examples/assets/maps/orthogonal.tmx` in Tiled, paint something, save it, and
run the game again.

!!! success "You made a world!"
    Now somebody needs to live in it.
