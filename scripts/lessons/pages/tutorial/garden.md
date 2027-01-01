---
title: "The garden of the ghosts"
description: Ghosts find their way through a garden of hedges to a girl. How path finding works, for one ghost or a thousand.
---

# 21. The garden of the ghosts

**The ghosts know every way through the hedges. How long can you run?**

![A girl runs through a garden of hedges, and many ghosts find their way to her. Then small arrows on the floor show how they do it](../images/tutorial/garden.gif){ .game }

## Play it

1. Type this:

    ```bash
    cd examples/23_ghost_garden
    python main.py
    ```

2. Click somewhere. She runs there, and the ghosts come after her.
3. Press **Signs**. Now you see what the ghosts see.
4. Press **Click: run**, and click on the grass. A hedge grows there! Click on it again, and it's gone.
5. Press **+100 ghosts** a few times.

## The idea

Think of a big forest where you look for the ice cream shop. On every corner is a **sign**: "Ice cream, this way". You don't need a map. You only read the next sign.

That's how the ghosts do it. The floor is cut into squares, and each square has a sign that points to the girl. When she comes to another square, all signs are written again.

The best thing: the signs are only written **once for everybody**. So it doesn't matter much if 20 ghosts read them, or 1000.

Open the file in your editor, and read along. The numbers next to the code are the same as the numbers there.

[Is this your first code? Read this first.](reading_code.md)

## The code: `main.py`

This file says what the game **does**.

{{ explain examples/23_ghost_garden/main.py lesson_21 }}

## The code: `yourappname.kv`

This file says how things **look**.

{{ explain examples/23_ghost_garden/yourappname.kv lesson_21 }}

The guide [Finding the way](../guides/paths.md) explains every word that a path finder knows.

## Now play with it!

Change one thing, save the file, run the game again, and look.

**Your own garden.** Change some letters in {{ where examples/23_ghost_garden/main.py GARDEN = ''' }} and the lines below it. Every line needs 30 letters, and you need one `G`.

**Fast ghosts.** In {{ where examples/23_ghost_garden/main.py ghost_path={'speed': uniform(55, 95), **GHOST}, }}, change `uniform(55, 95)` to `uniform(150, 200)`. Run!

**They run away from her... or do they?** Delete {{ where examples/23_ghost_garden/main.py self.ghost_path.target = self.girl.entity_id }}. Now all ghosts go to the corner at the bottom left, because that's place `0, 0`. But a hedge is there! So there's no way, and they wait.

**Tiny ghosts.** In {{ where examples/23_ghost_garden/main.py GHOST = {'radius': 13, 'foot': -16} }}, change `13` to `4`. Now they walk through each other, because they need less space.
