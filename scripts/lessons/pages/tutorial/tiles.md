---
title: A floor of tiles
description: Build a floor from many small squares.
---

# 13. A floor of tiles

**Put little squares next to each other. Now you have a floor!**

![A floor of colored tiles; the view moves over it](../images/tutorial/tiles.gif){ .game }

## Play it

1. Type this:

    ```bash
    cd examples/13_tilemap
    python main.py
    ```

2. Hold the window and pull, to walk over the floor.

## The idea

A big floor is many small squares next to each other. We make a list of rows, and each row is a list of tiles.

Open the file in your editor, and read along. The numbers next to the code are the same as the numbers there.

[Is this your first code? Read this first.](reading_code.md)

## The code: `main.py`

This file says what the game **does**.

{{ explain examples/13_tilemap/main.py lesson_13 }}

## The code: `yourappname.kv`

This file says how things **look**.

{{ explain examples/13_tilemap/yourappname.kv lesson_13 }}



## Now play with it!

Change one thing, save the file, run the game again, and look.

**Make more tiles blink.** In {{ where examples/13_tilemap/main.py randint(0,100) < 10 }}, change `randint(0,100) < 10` to `randint(0,100) < 50`.

!!! success "What a big floor!"
    Next, you use a map that somebody *drew*.
