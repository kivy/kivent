---
title: "The haunted forest, step 5: the sword"
description: Add a sword, points, lives, sounds and spooky music.
---

# 5. The sword

**Now it is a real game.**

![The heroine hits monsters with her sword, and the score goes up](../../images/tutorial/forest_5.gif){ .game }

## Play it

1. Type this:

    ```bash
    cd examples/18_haunted_forest
    python main.py
    ```

2. Tap the **left** side to jump, and the **right** side to swing the sword.

## The idea

Now we put everything together: a sword, points, lives, sounds, spooky music, and an end.

## The code: `main.py`

Here is every part that is new, or that has a change in it. We always show the whole part, so you can see where the new lines go. Open the file in your editor, and read along. The numbers next to the code are the same as the numbers there.

[Is this your first code? Read this first.](../reading_code.md)

{{ changes examples/18_haunted_forest/main.py }}

## Now play with it!

Change one thing, save the file, run the game again, and look.

**Make your own music.** [This page shows how.](sounds.md)

**A very fast skull.** In {{ where examples/18_haunted_forest/main.py 'skull': (126, 350) }}, change `'skull': (126, 350)` to `'skull': (126, 700)`. Jump!

**Your own ideas.** What about a bird? A boss? Two swords? You know how to do it now.

!!! success "You made a whole game!"
    You made a forest, a heroine, monsters and a sword. Show it to a friend! :tada:
