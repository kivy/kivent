---
title: "The haunted forest: make the sounds"
description: Make sounds and music for a game with nothing but Python.
---

# For big kids: make the sounds

**No microphone. No piano. Only numbers!**

The sounds and the spooky music are made by a small program. You don't need this page to play or change the game.

## Play it

```bash
cd examples/18_haunted_forest
python assets/make_sounds.py
```

It makes four files in the folder `assets`: `jump.wav`, `hit.wav`, `ouch.wav` and `forest.wav`.

## The code: `make_sounds.py`

{{ explain examples/18_haunted_forest/assets/make_sounds.py forest_sounds }}

## Now play with it!

Change some of the notes, run the program again, and start the game. These are good numbers to use:

| Note | C | D | E | F | G | A | B |
|---|---|---|---|---|---|---|---|
| Number | 523.25 | 587.33 | 659.25 | 698.46 | 783.99 | 880 | 987.77 |

!!! success "You made music!"
    Now your forest has its own song.
