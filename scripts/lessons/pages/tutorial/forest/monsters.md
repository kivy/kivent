---
title: "The haunted forest, step 4: the monsters"
description: Send a hound, a ghost and a burning skull through the forest.
---

# 4. The monsters

**Something is in the forest...**

![The heroine jumps over a hound, a ghost and a burning skull](../../images/tutorial/forest_4.gif){ .game }

## Play it

1. Type this:

    ```bash
    cd examples/18_haunted_forest
    python step_4.py
    ```

2. Tap to jump over them. If you bump into one: poof!

## The idea

Every 1.6 seconds, a monster comes from the right. The helper from step 2 already moves it for us! We only need one new helper. It looks how close the monster is.

## The code: `step_4.py`

Here is every part that is new, or that has a change in it. We always show the whole part, so you can see where the new lines go. Open the file in your editor, and read along. The numbers next to the code are the same as the numbers there.

[Is this your first code? Read this first.](../reading_code.md)

{{ changes examples/18_haunted_forest/step_4.py }}

## Now play with it!

Change one thing, save the file, run the game again, and look.

**More monsters!** In {{ where examples/18_haunted_forest/step_4.py self.make_monster, 1.6 }}, change `self.make_monster, 1.6` to `self.make_monster, .8`. Good luck!

!!! success "Eek, monsters!"
    She needs something to fight them. [Get the sword!](sword.md)
