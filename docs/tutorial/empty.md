---
title: Start from nothing
description: "Two empty games to copy: one with only Kivy, and one with KivEnt."
---

<!-- Written by scripts/lessons/write.py. Change scripts/lessons/pages/tutorial/empty.md instead. -->

# Start from nothing

**Two empty examples. You see a black window, and that's right!**

Copy one of them when you start your own game.

## An empty Kivy app

```bash
cd examples/0_empty_kivy_app
python main.py
```

This is the smallest app there is. It has two files.

### Get the tools

Python doesn't know how to make games. So first, we fetch tools that other people made. `import` means "go and get it".

```python title="main.py" linenums="1"
import kivy
import kivent_core
from kivy.app import App
from kivy.uix.widget import Widget
```

| Line | What it does |
|---|---|
| 1 | Get **Kivy**. It opens the window, and it feels your fingers and your mouse. |
| 2 | Get **KivEnt**. This one line also tells Kivy about all of KivEnt's helpers. |
| 3 | `App` is an empty app. We build our game on top of it. |
| 4 | A `Widget` is an empty thing on the screen. Our game will be one. |

### The game begins

A **class** is a plan, like a drawing of a house. A **def** is one job in that plan. The lines that are moved to the right belong to it.

```python title="main.py" linenums="6"
class TestGame(Widget):
    pass
```

| Line | What it does |
|---|---|
| 6 | The plan of our game. It's a `Widget`: an empty thing on the screen. |
| 7 | "Do nothing." The game is still empty! |

### The app

The app is the program that you start. It opens the window, and puts the game in it.

```python title="main.py" linenums="9"
class YourAppNameApp(App):
    def build(self):
        pass
```

| Line | What it does |
|---|---|
| 9 | The plan of our app. Kivy takes this name without `App`, in small letters, and looks for the file `yourappname.kv`. |
| 10 | Kivy calls this job to build the app. |
| 11 | "Do nothing." The kv file already says that the game must be shown. |

### Go!

These lines are in almost every Python program.

```python title="main.py" linenums="13"
if __name__ == '__main__':
    YourAppNameApp().run()
```

| Line | What it does |
|---|---|
| 13 | "Did somebody start this file?" Then do the next line. |
| 14 | Make the app and run it. The window opens! |

### Before we start

This file describes how things look. It's written in **kv**, Kivy's own little language.

```yaml title="yourappname.kv" linenums="1"
#:kivy 1.11.0
```

| Line | What it does |
|---|---|
| 1 | We need Kivy 1.11 or newer. |

### Show the game

A name without `< >` means: "make one, and show it".

```yaml title="yourappname.kv" linenums="3"
TestGame:
```

| Line | What it does |
|---|---|
| 3 | Make our game, and put it in the window. |

### What is in the game?

A name between `< >` is a rule. It says: "every `TestGame` looks like this".

```yaml title="yourappname.kv" linenums="5"
<TestGame>:
```

| Line | What it does |
|---|---|
| 5 | A rule for our game. There is nothing in it yet. |

## An empty KivEnt game

```bash
cd examples/1_empty_kivent_app
python main.py
```

This one already has a game world. There is nothing in it, so you still see a black window.

### Get the tools

Python doesn't know how to make games. So first, we fetch tools that other people made. `import` means "go and get it".

```python title="main.py" linenums="1"
import kivy
from kivy.app import App
from kivy.uix.widget import Widget
import kivent_core
```

| Line | What it does |
|---|---|
| 1 | Get **Kivy**. It opens the window, and it feels your fingers and your mouse. |
| 2 | `App` is an empty app. We build our game on top of it. |
| 3 | A `Widget` is an empty thing on the screen. Our game will be one. |
| 4 | Get **KivEnt**. This one line also tells Kivy about all of KivEnt's helpers. |

### The game begins

A **class** is a plan, like a drawing of a house. A **def** is one job in that plan. The lines that are moved to the right belong to it.

```python title="main.py" linenums="6"
class TestGame(Widget):
    def on_kv_post(self, *args):
        self.gameworld.init_gameworld([], callback=self.init_game)
```

| Line | What it does |
|---|---|
| 6 | This is the plan of our game. `Widget` in the brackets means: "start with an empty thing on the screen, and add my own jobs". |
| 7 | Kivy calls this job by itself, when the kv file has been read. `self` means "this game". `*args` catches things that we don't need. |
| 8 | Wake up the game world. `[]` is an empty list: no helpers yet! When it is ready, do the job `init_game`. |

### When all is ready

This is our to-do list. The jobs are done from top to bottom.

```python title="main.py" linenums="10"
    def init_game(self):
        self.setup_states()
        self.set_state()
```

| Line | What it does |
|---|---|
| 10 | The job that starts when all the helpers are awake. |
| 11 | Tell the game what "playing" means. |
| 12 | Start playing! |

### What does "playing" mean?

A game can be in different **states**: a menu, playing, game over. We only have one, and it's called `main`.

```python title="main.py" linenums="14"
    def setup_states(self):
        self.gameworld.add_state(state_name='main',
            systems_added=[],
            systems_removed=[], systems_paused=[],
            systems_unpaused=[],
            screenmanager_screen='main')
```

| Line | What it does |
|---|---|
| 14 | A job that describes our states. |
| 15 | Make a new state, and call it `main`. |
| 16 | Which helpers may draw now? Nobody yet. |
| 17 | Which helpers must stop drawing? Which must take a nap? Nobody. |
| 18 | Which helpers must wake up from their nap? Nobody. |
| 19 | Which page do we show? The one called `main`. It is in the kv file. |

### Start playing

Now we switch the state on.

```python title="main.py" linenums="21"
    def set_state(self):
        self.gameworld.state = 'main'
```

| Line | What it does |
|---|---|
| 21 | The job that starts the game. |
| 22 | "The game is now in the state `main`." From here on, you see something. |

### The app

The app is the program that you start. It opens the window, and puts the game in it.

```python title="main.py" linenums="24"
class YourAppNameApp(App):
    def build(self):
        pass
```

| Line | What it does |
|---|---|
| 24 | The plan of our app. Kivy takes this name without `App`, in small letters, and looks for the file `yourappname.kv`. |
| 25 | Kivy calls this job to build the app. |
| 26 | "Do nothing." The kv file already says that the game must be shown. |

### Go!

These lines are in almost every Python program.

```python title="main.py" linenums="28"
if __name__ == '__main__':
    YourAppNameApp().run()
```

| Line | What it does |
|---|---|
| 28 | "Did somebody start this file?" Then do the next line. |
| 29 | Make the app and run it. The window opens! |

### Before we start

This file describes how things look. It's written in **kv**, Kivy's own little language.

```yaml title="yourappname.kv" linenums="1"
#:kivy 1.11.0
```

| Line | What it does |
|---|---|
| 1 | We need Kivy 1.11 or newer. |

### Show the game

A name without `< >` means: "make one, and show it".

```yaml title="yourappname.kv" linenums="3"
TestGame:
```

| Line | What it does |
|---|---|
| 3 | Make our game, and put it in the window. |

### What is in the game?

A name between `< >` is a rule. It says: "every `TestGame` looks like this".

```yaml title="yourappname.kv" linenums="5"
<TestGame>:
    gameworld: gameworld
```

| Line | What it does |
|---|---|
| 5 | The rule for our game. Everything below that is moved to the right belongs to it. |
| 6 | A shortcut. Python can now say `self.gameworld`. |

### The game world

This is the big box. All the helpers live in it.

```yaml title="yourappname.kv" linenums="7"
    GameWorld:
        id: gameworld
        gamescreenmanager: gamescreenmanager
        size_of_gameworld: 100*1024
        size_of_entity_block: 128
        system_count: 2
        zones: {'general': 10000}
```

| Line | What it does |
|---|---|
| 7 | Make the game world. |
| 8 | Its name in this file. |
| 9 | This is the helper that shows the pages. We make it further down. |
| 10 | How much memory the game may use: 100 × 1024 KiB. If your game gets much bigger, make this number bigger. |
| 11 | Memory is cut into blocks. This is how big the blocks for the entities are, in KiB. You can leave it like this. |
| 12 | About how many helpers we have. KivEnt keeps places free for them. |
| 13 | A **zone** is a room. We make one room called `general`, with place for 10000 things. |

### The pages

A game can have pages: a menu, the game, the end. This helper shows the right one.

```yaml title="yourappname.kv" linenums="14"
    GameScreenManager:
        id: gamescreenmanager
        size: root.size
        pos: root.pos
        gameworld: gameworld
        GameScreen:
            name: 'main'
```

| Line | What it does |
|---|---|
| 14 | Make the helper that shows the pages. |
| 15 | Its name in this file. The game world used this name above. |
| 16 | As big as the thing it is in. |
| 17 | At the same place as the thing it is in. |
| 18 | A shortcut. Python can now say `self.gameworld`. |
| 19 | One page. |
| 20 | The name of the page. It's the same name as in `screenmanager_screen='main'`. |

!!! success "Now it's your turn!"
    Go to [lesson 2](stars.md), and fill the empty game with stars.
