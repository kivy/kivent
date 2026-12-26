---
title: States and screens
description: Make a menu, a pause and a game over with the states of the GameWorld.
---

# States and screens

A game is more than playing. There is a menu, a pause, and a game over. Each of them is a
**state**. A state says four things:

| Name | What it means |
|---|---|
| `systems_added` | Which renderers may draw? |
| `systems_removed` | Which renderers must stop drawing? |
| `systems_unpaused` | Which systems work? |
| `systems_paused` | Which systems take a nap? |

And it says which page of the `GameScreenManager` you see.

```python
self.gameworld.add_state(
    state_name='menu', screenmanager_screen='menu',
    systems_removed=['renderer'], systems_paused=['cymunk_physics'])
self.gameworld.add_state(
    state_name='play', screenmanager_screen='play',
    systems_added=['renderer'], systems_unpaused=['cymunk_physics'])
self.gameworld.add_state(
    state_name='pause', screenmanager_screen='pause',
    systems_added=['renderer'], systems_paused=['cymunk_physics'])
```

Now you change everything with one line:

```python
self.gameworld.state = 'play'
```

!!! warning "Nothing to see?"
    A renderer that isn't in `systems_added` of the state doesn't draw. That is the most common
    reason for an empty window.

!!! note "A state only changes what it names"
    If `play` doesn't say anything about the animations, they stay as they were: sleeping, if the
    state before put them to sleep. So if one state pauses a system, another one must wake it up.

## The pages

They are normal Kivy screens. Put buttons and labels in them:

```yaml
GameScreenManager:
    id: screens
    size: root.size
    gameworld: gameworld
    GameScreen:
        name: 'menu'
        Button:
            text: 'Play'
            size_hint: .3, .2
            pos_hint: {'center_x': .5, 'center_y': .5}
            on_release: gameworld.state = 'play'
    GameScreen:
        name: 'play'
    GameScreen:
        name: 'pause'
```

The `GameWorld` must know it: `gamescreenmanager: screens`. And don't change the page yourself.
Change `gameworld.state`, and the page follows.

## Do something when the state changes

```python
def on_change(state, before):
    print('It was', before, 'and now it is', state)

self.gameworld.add_state(state_name='play', on_change_callback=on_change)
```

## Start again

```python
self.gameworld.clear_entities()   # all entities are gone
self.make_level()                 # your own job, makes new ones
self.gameworld.state = 'play'
```

Pictures, models and sounds are still loaded. Don't load them again.

All details: [GameWorld](../reference/gameworld.md#GameWorld), [Screens](../reference/screens.md).
