---
title: "Good night, forest!"
description: Make it dark, and give your hero a lantern. With fireflies, ghosts, and a day that comes back.
---

# 19. Good night, forest!

**It is dark. Good that you have a lantern!**

![A girl walks through a dark forest with a lantern, between fireflies and ghosts, until the day comes](../images/tutorial/night.gif){ .game }

## Play it

1. Type this:

    ```bash
    cd examples/21_night
    python main.py
    ```

2. Click somewhere. She walks there.
3. Press **Lantern**. It goes off. Press it again, and it's back.
4. Press **Night or day**. Slowly, it becomes day.

## The idea

Put a dark blue sheet of paper over a picture. Now everything is dark. Then cut a round hole into it: there you see the picture again.

That's how night works here. The **night** is the dark sheet. A **light** is a soft, round hole. She walks, and her hole walks with her.

Open the file in your editor, and read along. The numbers next to the code are the same as the numbers there.

[Is this your first code? Read this first.](reading_code.md)

## The code: `main.py`

This file says what the game **does**.

{{ explain examples/21_night/main.py lesson_19 }}

## The code: `yourappname.kv`

This file says how things **look**.

{{ explain examples/21_night/yourappname.kv lesson_19 }}

The guide [Night and lights](../guides/lighting.md) explains every word that a light knows.

## Now play with it!

Change one thing, save the file, run the game again, and look.

**A magic lantern.** In {{ where examples/21_night/main.py LANTERN = {'radius': 260, 'color': (255, 190, 110), 'strength': 1.3, }}, change the color to `(200, 80, 255)`. Now it's purple.

**A red night.** In {{ where examples/21_night/main.py NIGHT = (.07, .08, .2) }}, change the numbers to `(.3, .02, .02)`.

**Fireflies everywhere.** In {{ where examples/21_night/main.py for _ in range(70): }}, change `70` to `700`. There is room for 1000 things in this forest: `zones` in the kv file says so.
