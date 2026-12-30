---
title: "Hello, robot!"
description: Make a robot out of bones that walks, waves, jumps and wears a party hat.
---

<!-- Written by scripts/lessons/write.py. Change scripts/lessons/pages/tutorial/robot.md instead. -->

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

### Get the tools

Python doesn't know how to make games. So first, we fetch tools that other people made. `import` means "go and get it".

```python title="main.py" linenums="1"
from pathlib import Path

from kivy.app import App
from kivy.core.window import Window
from kivy.uix.widget import Widget

import kivent_core
import kivent_skeleton
from kivent_core.managers.resource_managers import texture_manager
```

| Line | What it does |
|---|---|
| 1 | `Path` finds files on your computer. |
| 3 | `App` is an empty app. We build our game on top of it. |
| 4 | `Window` is the window of the game. It knows how wide and how high it is. |
| 5 | A `Widget` is an empty thing on the screen. Our game will be one. |
| 7 | Get **KivEnt**. This one line also tells Kivy about all of KivEnt's helpers. |
| 8 | The helper for characters with bones. Loading it is enough: now the kv file knows `SkeletonSystem`. |
| 9 | `texture_manager` looks after all the pictures. |

### Get the pictures

All parts of the robot are in one big picture. That is called an **atlas**.

```python title="main.py" linenums="11"
texture_manager.load_atlas('assets/robot.atlas')
```

| Line | What it does |
|---|---|
| 11 | Load the head, the arms, the legs and the hat. |

### The game begins

A **class** is a plan, like a drawing of a house. A **def** is one job in that plan. The lines that are moved to the right belong to it.

```python title="main.py" linenums="14"
class TestGame(Widget):
    robot = None
    target = 0
    has_hat = False

    def on_kv_post(self, base_widget):
        self.gameworld.init_gameworld(
            ['position', 'skeleton', 'renderer'], callback=self.init_game)
```

| Line | What it does |
|---|---|
| 14 | This is the plan of our game. `Widget` in the brackets means: "start with an empty thing on the screen, and add my own jobs". |
| 15 | The number of our robot. There is none yet. |
| 16 | The place it walks to. |
| 17 | Does it wear the party hat? Not now. |
| 19 | Kivy calls this when the kv file is read. |
| 20 | Wake up the helpers. In the next line, we tell which ones. |
| 21 | ...these three: one knows the place, one moves the bones, and one draws. Then call `init_game`. |

### When all is ready

This is our to-do list. The jobs are done from top to bottom.

```python title="main.py" linenums="23"
    def init_game(self):
        self.gameworld.add_state(
            state_name='main', screenmanager_screen='main',
            systems_added=['renderer'])
        self.gameworld.state = 'main'
        self.skeletons = self.ids.skeletons
        skeleton = self.skeletons.load_skeleton('robot', 'robot.json')
        for file in Path('moves').glob('*.json'):
            skeleton.load_move(file)
        self.target = self.width / 2
        self.robot = self.skeletons.add_character(
            'robot', (self.target, self.height * .25), 'stand',
            scale=self.height / 450)
```

| Line | What it does |
|---|---|
| 23 | The job that starts when all the helpers are awake. |
| 24 | A **state** is like a screen of the game. Make one: |
| 25 | its name is `main`, and it shows the screen `main`. |
| 26 | In this screen, the drawing helper is shown. |
| 27 | "The game is now in the state `main`." From here on, you see something. |
| 28 | Get the bone helper from the kv file, and give it a short name. |
| 29 | Read the bones from the file `robot.json`, and call them "robot". |
| 30 | Look at every file in the folder `moves`, one after the other. |
| 31 | Teach the robot this move. The move has the name of its file, such as `walk`. |
| 32 | The middle of the window. |
| 33 | Make a robot, and remember its number: |
| 34 | it has the bones "robot", its feet are in the middle, a quarter up, and it stands. |
| 35 | It is larger in a larger window. |

### Walk to your finger

```python title="main.py" linenums="37"
    def on_touch_down(self, touch):
        if super().on_touch_down(touch):
            return True
        if self.robot is not None:
            self.target = touch.x
            self.skeletons.play(self.robot, 'walk')
        return True
```

| Line | What it does |
|---|---|
| 37 | Kivy calls this when you tap or click. |
| 38 | Did you press a button? |
| 39 | Then the tap is done, and nobody else has to look at it. |
| 40 | Is there a robot already? |
| 41 | Remember where you tapped. `x` is how far to the right. |
| 42 | Walk! It goes over from any other move smoothly. |
| 43 | Then the tap is done, and nobody else has to look at it. |

### Are we there yet?

```python title="main.py" linenums="45"
    def look(self, dt):
        if self.robot is None:
            return
        entity = self.gameworld.entities[self.robot]
        if entity.skeleton.move != 'walk':
            return
        far = self.target - entity.position.x
        if abs(far) < 5:
            self.skeletons.play(self.robot, 'stand')
        else:
            entity.skeleton.facing = far
```

| Line | What it does |
|---|---|
| 45 | The bone helper calls this after every step. The kv file says so. `dt` is the time that went by. |
| 46 | No robot yet? |
| 47 | Then there is nothing to do. |
| 48 | Get the robot by its number. |
| 49 | Is it doing something else than walking? |
| 50 | Then there is nothing to do. |
| 51 | How far is it to the place? Less than 0 means: it is on the left. |
| 52 | `abs` forgets the minus. Is it closer than 5 pixels? |
| 53 | Then it has arrived, and stands. |
| 54 | If not... |
| 55 | ...look that way. More than 0 is right, and less than 0 is left. The walk moves it forward by itself. |

### Wave and jump

```python title="main.py" linenums="57"
    def play(self, move):
        self.skeletons.play(self.robot, move, then='stand')
```

| Line | What it does |
|---|---|
| 57 | The buttons call this with `'wave'` or `'jump'`. |
| 58 | Do it one time, and then stand again. |

### The party hat

```python title="main.py" linenums="60"
    def change_hat(self):
        self.has_hat = not self.has_hat
        self.skeletons.show(self.robot, 'hat', self.has_hat)
        self.skeletons.show(self.robot, 'antenna', not self.has_hat)
```

| Line | What it does |
|---|---|
| 60 | The button **Party hat** calls this. |
| 61 | `not` turns it around: yes becomes no, and no becomes yes. |
| 62 | Show the hat, or hide it. |
| 63 | The antenna doesn't fit under the hat, so it does the opposite. |

### The app

The app is the program that you start. It opens the window, and puts the game in it.

```python title="main.py" linenums="66"
class YourAppNameApp(App):
    def build(self):
        Window.clearcolor = (.62, .82, .93, 1)
        return TestGame()
```

| Line | What it does |
|---|---|
| 66 | The plan of our app. Kivy takes this name without `App`, in small letters, and looks for the file `yourappname.kv`. |
| 67 | Kivy calls this job to build the app. |
| 68 | The color of the sky: light blue. |
| 69 | Make the game, and show it. |

### Go!

These lines are in almost every Python program.

```python title="main.py" linenums="72"
if __name__ == '__main__':
    YourAppNameApp().run()
```

| Line | What it does |
|---|---|
| 72 | "Did somebody start this file?" Then do the next line. |
| 73 | Make the app and run it. The window opens! |

## The code: `yourappname.kv`

This file says how things **look**.

### What is in the game?

A name between `< >` is a rule. It says: "every `TestGame` looks like this".

```yaml title="yourappname.kv" linenums="1"
<TestGame>:
    gameworld: gameworld
```

| Line | What it does |
|---|---|
| 1 | The rule for our game. Everything below that is moved to the right belongs to it. |
| 2 | A shortcut. Python can now say `self.gameworld`. |

### The game world

This is the big box. All the helpers live in it.

```yaml title="yourappname.kv" linenums="3"
    GameWorld:
        id: gameworld
        gamescreenmanager: gamescreenmanager
        size_of_gameworld: 100 * 1024
        zones: {'general': 100}
```

| Line | What it does |
|---|---|
| 3 | Make the game world. |
| 4 | Its name in this file. |
| 5 | This is the helper that shows the pages. We make it further down. |
| 6 | How much memory the game may use: 100 × 1024 KiB. If your game gets much bigger, make this number bigger. |
| 7 | A **zone** is a room. We make one room called `general`, with place for 100 things. |

### Helper: where is it?

Every helper gets a name, and a room to look after.

```yaml title="yourappname.kv" linenums="8"
        PositionSystem2D:
            system_id: 'position'
            gameworld: gameworld
            zones: ['general']
        SkeletonSystem:
            id: skeletons
            system_id: 'skeleton'
            gameworld: gameworld
            zones: ['general']
            update_callback: root.look
```

| Line | What it does |
|---|---|
| 8 | Make the helper that knows where things are. |
| 9 | Its name is `position`. Python uses this name too. |
| 10 | It works for our game world. |
| 11 | It looks after the things in the room `general`. |
| 12 | The helper that moves the bones. |
| 13 | Python can find it with this name. |
| 14 | Its name in the game. |
| 15 | A shortcut. Python can now say `self.gameworld`. |
| 16 | It looks after the things in the room `general`. |
| 17 | After every step, call `look` in `main.py`. |

### Helper: draw it!

This one puts the pictures on the screen.

```yaml title="yourappname.kv" linenums="18"
        Renderer:
            system_id: 'renderer'
            gameworld: gameworld
            zones: ['general']
            shader_source: '../assets/glsl/positionshader.glsl'
```

| Line | What it does |
|---|---|
| 18 | The helper that draws. It comes after the bones, so the picture is never late. |
| 19 | Its name in the game. |
| 20 | It works for our game world. |
| 21 | It looks after the things in the room `general`. |
| 22 | Use `positionshader.glsl`. That is a **shader**: a little program for the graphics card that puts the dots on the screen. You don't have to change it. |

### The pages

A game can have pages: a menu, the game, the end. This helper shows the right one.

```yaml title="yourappname.kv" linenums="23"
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
| 23 | Make the helper that shows the pages. |
| 24 | Its name in this file. The game world used this name above. |
| 25 | As big as the thing it is in. |
| 26 | At the same place as the thing it is in. |
| 27 | A shortcut. Python can now say `self.gameworld`. |
| 28 | One page. |
| 29 | The name of the page. It's the same name as in `screenmanager_screen='main'`. |

### The buttons

```yaml title="yourappname.kv" linenums="30"
            BoxLayout:
                size_hint: 1, None
                height: '60sp'
                Button:
                    text: 'Wave'
                    on_release: root.play('wave')
                Button:
                    text: 'Jump'
                    on_release: root.play('jump')
                Button:
                    text: 'Party hat'
                    on_release: root.change_hat()
```

| Line | What it does |
|---|---|
| 30 | Puts the buttons next to each other. |
| 31 | As wide as the window. The next line says how high. |
| 32 | High enough for a finger. |
| 33 | A button that you can press. |
| 34 | The word on the first button. |
| 35 | Let go of it, and the robot waves. |
| 36 | A button that you can press. |
| 37 | The word on the second button. |
| 38 | This one makes it jump. |
| 39 | A button that you can press. |
| 40 | The word on the third button. |
| 41 | And this one is for the hat. |

## The other files

| File | What is in it |
|---|---|
| `assets/robot.atlas` | Where every part of the robot is in the big picture |
| `robot.json` | The bones, and the pictures on them |
| `moves/stand.json`, `walk.json`, `wave.json`, `jump.json` | The poses of each move |

The guide [Characters made of bones](../guides/skeleton.md) explains every word in them.

## Now play with it!

Change one thing, save the file, run the game again, and look.

**Make a giant.** In line 35 of `main.py`, change `450` to `250`.

**Give it a wobbly head.** In `robot.json`, find the bone `head`, and change `"follow": 4` to `"follow": 1.5`.

**Wave faster.** In `moves/wave.json`, change the times.

!!! success "You know all the tricks!"
    Now use them. The [haunted forest](forest/index.md) is waiting...
