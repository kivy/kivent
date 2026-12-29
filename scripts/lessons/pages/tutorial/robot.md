---
title: "Hello, robot!"
description: Make a robot out of bones that walks, waves, jumps and wears a party hat.
---

# 18. Hello, robot!

**A robot with bones, and it can wave.**

![A robot walks, waves, puts on a party hat and jumps](../images/tutorial/robot.gif){ .game }

## Play it

1. Type this:

    ```bash
    cd examples/20_robot
    python main.py
    ```

2. Tap somewhere. The robot walks there.
3. Press **Wave**, **Jump** and **Party hat**.

## The idea

Lift your arm. Your hand comes along, because it hangs on your arm. This robot works in the same way: it has **bones**, and every bone hangs on another one. On each bone is one small picture.

A **move** is a list of poses: "arm down, arm up, arm down". The robot works out everything in between. That's why it is so smooth, and there is only one picture of its arm.

Open the file in your editor, and read along. The numbers next to the code are the same as the numbers there.

[Is this your first code? Read this first.](reading_code.md)

## The code: `main.py`

This file says what the game **does**.

{{ explain examples/20_robot/main.py lesson_18 }}

## The code: `yourappname.kv`

This file says how things **look**.

{{ explain examples/20_robot/yourappname.kv lesson_18 }}

## The other files

| File | What is in it |
|---|---|
| `assets/robot.atlas` | Where every part of the robot is in the big picture |
| `robot.json` | The bones, and the pictures on them |
| `moves/stand.json`, `walk.json`, `wave.json`, `jump.json` | The poses of each move |

The guide [Characters made of bones](../guides/skeleton.md) explains every word in them.

## Now play with it!

Change one thing, save the file, run the game again, and look.

**Make a giant.** In {{ where examples/20_robot/main.py scale=self.height / 450 }}, change `450` to `250`.

**Give it a wobbly head.** In `robot.json`, find the bone `head`, and change `"follow": 4` to `"follow": 1.5`.

**Wave faster.** In `moves/wave.json`, change the times.

!!! success "You know all the tricks!"
    Now use them. The [haunted forest](forest/index.md) is waiting...
