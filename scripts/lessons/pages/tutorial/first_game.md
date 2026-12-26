---
title: Your first game
description: Tap the window, and asteroids fly and bump. Your first KivEnt game, line by line.
---

# 1. Your first game

**Tap the screen. Pop! An asteroid.**

![Asteroids appear where you tap, and bounce off each other](../images/tutorial/first_game.gif){ .game }

## Play it

1. Copy this code into a new file. Name it `first_game.py`, and put it in the
   `examples` folder.

    ??? example "The whole game"
        ```python
        --8<-- "first_game.py"
        ```

2. Type this:

    ```bash
    cd examples
    python first_game.py
    ```

3. Tap the window. :tada:

## The idea

A game is a box full of things, and a few helpers that look after them. We need four helpers here: one knows **where** things are, one knows which way they **point**, one **draws** them, and one makes them **bump**.

## The code: `first_game.py`

Now we read the whole game together, part by part. The numbers next to the code are the same as the numbers in your file.

[Is this your first code? Read this first.](reading_code.md)

{{ explain docs/code/first_game.py first_game }}

## Now play with it!

Change one thing, save the file, run the game again, and look.

**Make them fall.** Go to line 33, and add a new line under it:

```text hl_lines="4"
        CymunkPhysics:
            gameworld: gameworld
            zones: ['general']
            gravity: 0, -500
```

![The asteroids fall down](../images/tutorial/first_game_gravity.gif){ .game }

**Make them huge.** In {{ where docs/code/first_game.py 90, 90 }}, change `90, 90` to `180, 180`. In {{ where docs/code/first_game.py 'outer_radius': 40 }}, change `'outer_radius': 40` to
`'outer_radius': 80`. The first is the picture, and the second is the part that bumps.

!!! success "You made a game!"
    You know entities, components and systems now. Everything else in KivEnt is
    more of the same.
