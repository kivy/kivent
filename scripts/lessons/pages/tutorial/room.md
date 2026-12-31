---
title: "The room with the fire"
description: Pillars that stop the light, soft shadows, and a girl who gets dark when she walks behind a pillar.
---

# 20. The room with the fire

**A fire, four torches, and many shadows. Where can she hide?**

![A girl walks around a fire in a stone room. Behind the pillars it is dark, and she gets dark there too](../images/tutorial/room.gif){ .game }

## Play it

1. Type this:

    ```bash
    cd examples/22_stone_room
    python main.py
    ```

2. Click somewhere. She walks there.
3. Walk behind a pillar. All of her gets dark!
4. Press **Soft or sharp**, and look at the borders of the shadows.
5. Press **Shape or beam**, and look at **her** shadow.

## The idea

Hold your hand in front of a lamp. Behind it, the wall gets dark, because your hand **stops the light**. That's what the pillars do here.

And when **you** walk into a shadow, all of you gets dark. In the game, we look how much light is at her **feet**. Then we paint all of her that bright.

Did you play [Good night, forest!](night.md)? There you find out how a light works.

Open the file in your editor, and read along. The numbers next to the code are the same as the numbers there.

[Is this your first code? Read this first.](reading_code.md)

## The code: `main.py`

This file says what the game **does**.

{{ explain examples/22_stone_room/main.py lesson_20 lesson_19 }}

## The code: `yourappname.kv`

This file says how things **look**.

{{ explain examples/22_stone_room/yourappname.kv lesson_20 lesson_19 }}

The guide [Shadows](../guides/shadows.md) explains every word that a shadow knows.

## Now play with it!

Change one thing, save the file, run the game again, and look.

**A magic fire.** In {{ where examples/22_stone_room/main.py FIRE = {'radius': 430, 'color': (255, 190, 110), 'flicker': .1, 'glow': .12, }}, change the color to `(90, 200, 255)`. Now it's blue.

**The torches go out.** In {{ where examples/22_stone_room/main.py TORCH = {'radius': 210, 'color': (255, 190, 110), 'strength': .8, }}, change `.8` to `0`. Now only the fire is left.

**She is a ghost.** In {{ where examples/22_stone_room/main.py lit={'foot': -44}, shadow={'foot': -44, 'base': .5}) }}, write `'on': False` into the `shadow`, so it is `shadow={'foot': -44, 'base': .5, 'on': False}`. Ghosts have no shadow!

**One more pillar.** In {{ where examples/22_stone_room/main.py for x in (395, 605): }}, change `(395, 605)` to `(395, 605, 800)`.
