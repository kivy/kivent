---
title: The gem forest
description: "A whole game made of classes: find the gems, and run from the ghosts."
---

# The gem forest

**Find all the gems. But don't wake the ghosts!**

![A girl runs through a forest and takes blue gems. Purple ghosts fly after her.](../../images/tutorial/gem_forest.gif){ .game }

```bash
cd examples/19_gem_forest
python main.py
```

Hold your finger where she should go, or use the arrow keys. When a ghost catches you, you lose a life.

## Why this game?

In the other lessons, we called `init_entity` for each thing. That's fine for a small game. But a big
game has heroes, monsters, trees and gems, and all of them need the same big dictionary again and again.

So here we make a **class** for each kind of thing. A class is a plan. Then the game reads nearly like
English:

```python
self.hero = Hero(self, 960, 720)
self.hero.go(1, 0)
self.hero.show('stand')
```

No dictionary, no numbers of entities. All of that is inside the class. This is called
**object-oriented programming**, or OOP.

## The plan

<figure class="drawing" markdown="0">
<svg viewBox="0 0 760 270" role="img" aria-label="Hero and Ghost are built on Character. Character is built on Sprite. A Sprite wraps one KivEnt entity.">
<g class="sys"><rect x="20" y="20" width="200" height="64" rx="8"/><rect x="20" y="180" width="200" height="64" rx="8"/><rect x="290" y="100" width="200" height="64" rx="8"/><rect x="545" y="100" width="200" height="64" rx="8"/></g>
<g class="t m"><text x="120" y="48" class="b">Hero</text><text x="120" y="70" class="s">takes gems</text><text x="120" y="208" class="b">Ghost</text><text x="120" y="230" class="s">thinks, and flies after you</text><text x="390" y="128" class="b">Character</text><text x="390" y="150" class="s">can walk</text><text x="645" y="128" class="b">Sprite</text><text x="645" y="150" class="s">wraps one entity</text></g>
<g class="line"><path d="M222 52C260 52 250 120 286 124"/><path d="M222 212C260 212 250 146 286 142"/><path d="M492 132H541"/></g>
<g class="t m"><text x="516" y="92" class="s">is a</text></g>
</svg>
</figure>

A hero **is a** character, and a character **is a** sprite. So a hero can do everything that a sprite can,
and we don't have to write it again. Trees, stones and gems are plain sprites. They can't walk.

| Part | The files | What you learn |
|---|---|---|
| [1. The sprite](sprite.md) | `sprite.py` | Put a box in a class |
| [2. The hero and the ghosts](people.md) | `character.py`, `hero.py`, `ghost.py` | Build one class on another |
| [3. The forest](forest.md) | `forest.py` | Find things without looking for them |
| [4. The game](game.md) | `main.py`, `yourappname.kv` | One helper for all objects |
| [5. Is it fast?](fast.md) | `speed_test.py` | Measure it yourself |

## Be careful: Python is slow

Classes are nice to read. But with classes it's also easy to give Python **too much to do**. KivEnt can move
thousands of things, and Python can't.

So look for the word **"only"** in this game. She looks for trees *only* when she walks. Ghosts think
*only* sometimes. An animation changes *only* when it is a new one. These small words make the game fast.
