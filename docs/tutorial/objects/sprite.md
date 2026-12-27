---
title: "The gem forest, part 1: the sprite"
description: Wrap a KivEnt entity in a Python class, with one init_entity for the whole game.
---

<!-- Written by scripts/lessons/write.py. Change scripts/lessons/pages/tutorial/objects/sprite.md instead. -->

# 1. The sprite

**One class that knows about boxes, so nobody else has to.**

A sprite is one thing that you can see. The class does two jobs:

- It **hides** the hard part: the dictionary, the order and the number of the entity.
- It **remembers** what it needs again and again, so it doesn't have to ask KivEnt each time.

Do you want to know more about the dictionary? [Here it is explained.](../../guides/init_entity.md)

Open the files in `examples/19_gem_forest`, and read along.

```bash
cd examples/19_gem_forest
python main.py
```

## The code

### One thing in the game

Everything you see is a `Sprite`: the grass, the trees, the gems, the ghosts and the hero. A sprite **wraps** a toy box: it makes the box, remembers its number, and has jobs with easy names. So the rest of the game never has to think about boxes.

```python title="sprite.py" linenums="1"
"""One thing in the game: its box, and what you can do with it."""


class Sprite:
    __slots__ = ('game', 'entity_id', 'place', 'animation', 'showing', 'x', 'y')
```

| Line | What it does |
|---|---|
| 1 | Three quotes make a note for people. Python skips it. |
| 4 | The plan of a sprite. |
| 5 | "A sprite remembers only these seven things." Python then needs less memory for each one, and finds them faster. It also tells you when you make a typing mistake. |

### Make the box

```python title="sprite.py" linenums="7"
    def __init__(self, game, picture, x, y, renderer='renderer', animation=None):
        self.game = game
        self.x, self.y = x, y
        box = {
            'position': (x, y),
            renderer: {'texture': picture, 'model_key': picture},
        }
        order = ['position', renderer]
        if animation:
            box['animation'] = {'name': animation, 'loop': True}
            order.append('animation')
        self.entity_id = game.gameworld.init_entity(box, order)
        entity = game.gameworld.entities[self.entity_id]
        self.place = entity.position  # ask once, and remember it
        self.animation = entity.animation if animation else None
        self.showing = animation
```

| Line | What it does |
|---|---|
| 7 | This job runs when you write `Sprite(...)`. If you don't say which `renderer`, it's the one called `renderer`. If you don't say an `animation`, there is none. |
| 8 | Remember the game. We need it later. |
| 9 | Remember where it is. |
| 10 | The toy box. Now we put the components in: |
| 11 | where it is, |
| 12–13 | and what it looks like. There are no quotes around this `renderer`, because it's not the word itself. It's the name that we got above. |
| 14 | In this order the helpers look at the box. |
| 15 | Does it have an animation? |
| 16 | Then put that in the box too... |
| 17 | ...and at the end of the order. |
| 18 | Give the box to the game world, and remember its number. This is the only `init_entity` in the whole game! |
| 19 | Get the box back. |
| 20 | Remember its place. Asking `entity.position` again and again is slow, so we ask only once. |
| 21 | Remember its animation too, if it has one. `None` means "nothing". |
| 22 | Remember the new one. |

### Put it somewhere else

```python title="sprite.py" linenums="24"
    def move_to(self, x, y):
        self.x, self.y = x, y
        self.place.pos = (x, y)
```

| Line | What it does |
|---|---|
| 24 | A job with an easy name. |
| 25 | Remember where it is. |
| 26 | And tell KivEnt. Both numbers go in one time. |

### Show another animation

```python title="sprite.py" linenums="28"
    def show(self, animation):
        if animation != self.showing:  # only when it is a new one
            self.showing = animation
            self.animation.animation = animation
```

| Line | What it does |
|---|---|
| 28 | A job with an easy name. |
| 29 | Do we see another one now? If it's the same one, we do nothing. That saves time. It also keeps the animation from starting again and again. |
| 30 | Remember the new one. |
| 31 | And tell KivEnt. |

### Is somebody close?

```python title="sprite.py" linenums="33"
    def is_near(self, other, distance):
        dx, dy = other.x - self.x, other.y - self.y
        return dx * dx + dy * dy < distance * distance
```

| Line | What it does |
|---|---|
| 33 | Ask a sprite: "is this `other` one closer than `distance`?" |
| 34 | How far is it sideways, and how far up? |
| 35 | Say yes or no. This is the rule of the triangle with a square corner. We compare the squares, so the computer doesn't need the slow sum with the root. |

### Take it away

```python title="sprite.py" linenums="37"
    def remove(self):
        if self.place:  # never remove the same box twice
            self.game.gameworld.remove_entity(self.entity_id)
            self.place = self.animation = None
```

| Line | What it does |
|---|---|
| 37 | A job with an easy name. |
| 38 | Is it still there? This question is important! KivEnt uses the numbers of old boxes again. If our number already belongs to a new box, we would throw *that* one away. |
| 39 | Throw the box away. |
| 40 | And forget its place and its animation. They will belong to somebody else soon. |


## Now play with it!

**Everything is a stone!** In line 12 of `sprite.py`, change `'model_key': picture` to `'model_key': 'stone'`. The
model also knows which piece of the big picture file to show. So now all trees look like stones! Only the
hero, the ghosts and the gems look right, because their animation brings its own models.

!!! success "You have a sprite!"
    Now it learns to walk. [Here come the hero and the ghosts.](people.md)
