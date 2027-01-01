---
title: "Good night, forest!"
description: Make it dark, and give your hero a lantern. With fireflies, ghosts, shadows, and a sun that rises.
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
4. Walk around the wall, and look at the light in the gate.
5. Press **Night or day**. The sun rises. Look at the shadows! Press it again, and the sun sets.
6. Stand right in front of the wall when the sun rises or sets. Her shadow climbs up the bricks!

## The idea

Put a dark blue sheet of paper over a picture. Now everything is dark. Then cut a round hole into it: there you see the picture again.

That's how night works here. The **night** is the dark sheet. A **light** is a soft, round hole. She walks, and her hole walks with her.

A **shadow** is a place where the light doesn't come. There are two kinds in this forest:

- **A wall stops the light.** Behind it, the hole is cut off.
- **A thing lays its shape on the ground.** Near the light its shadow is short, and far away it is long. When it reaches the wall, it goes on up there.

Open the file in your editor, and read along. The numbers next to the code are the same as the numbers there.

[Is this your first code? Read this first.](reading_code.md)

## The code: `main.py`

This file says what the game **does**.

{{ explain examples/21_night/main.py lesson_19 }}

## The code: `yourappname.kv`

This file says how things **look**.

{{ explain examples/21_night/yourappname.kv lesson_19 }}

The guide [Night and lights](../guides/lighting.md) explains every word that a light knows, and [Shadows](../guides/shadows.md) does the same for shadows.

## Now play with it!

Change one thing, save the file, run the game again, and look.

**A magic lantern.** In {{ where examples/21_night/main.py LANTERN = {'radius': 260, 'color': (255, 190, 110), 'strength': 1.3, }}, change the color to `(200, 80, 255)`. Now it's purple.

**A red night.** In {{ where examples/21_night/main.py NIGHT = (.15, .17, .32) }}, change the numbers to `(.3, .02, .02)`.

**Fireflies everywhere.** In {{ where examples/21_night/main.py for _ in range(70): }}, change `70` to `700`. There is room for 1000 things in this forest: `zones` in the kv file says so.

**A long evening.** In {{ where examples/21_night/main.py self.sun_length = 2 - 1.5 * sin(turn) }}, change the first number from `2` to `4`. Now the shadows are very long when the sun is low.

**A violet sunset.** In {{ where examples/21_night/main.py (15, (1, 1, 1)), (17.5, (1, .66, .4)), (19.5, NIGHT), (24, NIGHT)) }}, change `(1, .66, .4)` to `(.8, .5, 1)`.

**Close the gate.** In {{ where examples/21_night/main.py WALLS = ((830, 880), (1090, 880)) }}, change `1090` to `1022`. Now no light comes through.
