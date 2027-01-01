---
title: Saving a game
description: Save everything in your world, and go on later. Also after the phone was off.
---

# Saving a game

The player closes your game. Tomorrow, the hero should stand at the same place, and the gems should still be gone.

## Three steps

**1.** Put a `SaveSystem` into your `GameWorld`, and add `'saves'` to the names in `init_gameworld`:

```yaml
SaveSystem:
    id: saves
    gameworld: gameworld
```

**2.** Make the things that should be saved with `saves.init_entity`, and not with `gameworld.init_entity`. Everything
else stays the same. You can also give them a name:

```python
self.hero = self.ids.saves.init_entity(
    {'position': (100, 200), 'health': {'points': 5}},
    ['position', 'health'], name='hero')
```

**3.** Save, and go back:

```python
self.ids.saves.write('slot 1', level=3, gems=14)
```

```python
values = self.ids.saves.read('slot 1')
if values is None:
    self.new_game()                                  # There is no save yet
else:
    self.level = values['level']
    self.hero = self.ids.saves.find('hero')[0]
```

- `write` saves all these things, and where they are now. `'slot 1'` is the name of the save. After it, you can add
  what you want to remember, such as `level=3`.
- `read` removes the things that are there now, and makes the saved ones. Then it gives you back `level` and `gems`.
- **The things have new numbers now.** So ask for your hero again: `find('hero')` is a list of everything with this name,
  and `[0]` is the first one.

## What should I save?

| Save it | Don't save it |
|---|---|
| the hero, monsters, gems, doors | the ground, trees, walls |
| everything that can change or disappear | everything that your game makes again when it starts |

So the ground comes from `gameworld.init_entity`, as always. `read` doesn't touch it.

## What is saved of a thing?

**Everything that is in its message, with the value it has now.** In the example, this is `points`. If a monster has hit
your hero, the 3 is saved and not the 5. This also works with [your own systems](own_system.md).

KivEnt also saves the place, the angle, the size and the color. With [Cymunk](cymunk.md), it saves how fast something
flies and turns.

Does your system have something else that you want to save? Say its name:

```python
self.ids.saves.parts = {'health': ['shield']}        # the system, and what it knows
```

You can save numbers, words, `True`, `False`, `None`, and lists, tuples, sets and dictionaries of them. If something
can't be saved, you get an error that says where it is.

## A menu with all saves

```python
for name in self.ids.saves.names():      # the newest is the first
    ...
self.ids.saves.delete('slot 1')
```

## Save by itself

On a phone, nobody closes a game. They just go away from it. Kivy tells your app, and then you save:

```python
class MyApp(App):
    def on_pause(self):
        self.root.ids.saves.write('last')
        return True
```

!!! tip "Good to know"
    - **The battery is empty while the game is saving?** Then the save from before is still good, and `read` takes it.
    - **Where are the files?** In a folder for your app that the computer or the phone has for this. Do you want another
      one? `self.ids.saves.folder = 'my_saves'`
    - **Does one thing remember the number of another?** For example, a ghost that follows the hero. The numbers are new
      after `read`, so tell the ghost again who the hero is.
    - **An animation** starts again with its first picture.
    - **You made a new version of your game?** Old saves still have the old messages. Save the version too,
      `write('slot 1', version=2)`, and then you know which one it is.
    - **Don't save a lot while somebody plays.** Once in a while is good, but not in every frame.
