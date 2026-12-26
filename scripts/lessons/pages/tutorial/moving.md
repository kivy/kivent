---
title: Make the stars move
description: Write your own game system in Python, and let it move thousands of stars.
---

# 3. Make the stars move

**Make your own helper. Its job: push!**

![Small blue stars that fly in all directions](../images/tutorial/moving.gif){ .game }

## Play it

1. Type this:

    ```bash
    cd examples/3_creating_a_gamesystem
    python main.py
    ```

2. Watch the stars fly away.

## The idea

KivEnt has many helpers, but you can also make a **new** one. Ours has a very small job: many times each second, it gives every star a tiny push.

Open the file in your editor, and read along. The numbers next to the code are the same as the numbers there.

[Is this your first code? Read this first.](reading_code.md)

## The code: `main.py`

This file says what the game **does**.

{{ explain examples/3_creating_a_gamesystem/main.py }}

## The code: `yourappname.kv`

This file says how things **look**.

{{ explain examples/3_creating_a_gamesystem/yourappname.kv }}

!!! tip "For big kids: make it faster"
    Python is easy, but Cython is faster. [Make the same helper in Cython.](cython.md)

## Now play with it!

Change one thing, save the file, run the game again, and look.

**Make it snow.** In {{ where examples/3_creating_a_gamesystem/main.py 'vy': randint(-75, 75) }}, change `'vy': randint(-75, 75)` to `'vy': -100`. Less than zero means
down!

!!! success "You made a helper!"
    This is the biggest trick in KivEnt. We use it again in the haunted forest.
