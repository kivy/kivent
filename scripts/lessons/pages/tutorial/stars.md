---
title: A sky full of stars
description: Draw 2000 pictures at once, and learn what an entity is.
---

# 2. A sky full of stars

**One star is easy. How about 2000?**

![A black sky full of small blue stars](../images/tutorial/stars.gif){ .game }

## Play it

1. Type this:

    ```bash
    cd examples/2_basic_app
    python main.py
    ```

2. Look at all the stars! :star:

## The idea

One star is a toy box with a place and a picture in it. We make 2000 of those boxes. Two helpers do the rest: one knows where the stars are, and one draws them.

Open the file in your editor, and read along. The numbers next to the code are the same as the numbers there.

[Is this your first code? Read this first.](reading_code.md)

## The code: `main.py`

This file says what the game **does**.

{{ explain examples/2_basic_app/main.py }}

## The code: `yourappname.kv`

This file says how things **look**.

{{ explain examples/2_basic_app/yourappname.kv }}

!!! tip "Do you want to start from nothing?"
    Two examples are empty on purpose. [Look at them here.](empty.md)

## Now play with it!

Change one thing, save the file, run the game again, and look.

**Make big stars.** In {{ where examples/2_basic_app/main.py 7., 7. }}, change `7., 7.` to `30., 30.`

**Make fewer stars.** In {{ where examples/2_basic_app/main.py range(2000) }}, change `range(2000)` to `range(50)`.

!!! success "You filled the sky!"
    One box or 2000 boxes, the code is almost the same.
