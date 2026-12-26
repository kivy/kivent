---
title: "The gem forest, part 4: the game"
description: Put all the objects together with one game system.
---

<!-- Written by scripts/lessons/write.py. Change scripts/lessons/pages/tutorial/objects/game.md instead. -->

# 4. The game

**One helper wakes up all our objects.**

Look at the class `Team`. It's a [system of our own](../../guides/own_system.md), but it has no components. It has
only one job: in every frame, it tells the hero and the ghosts to do something.

Why is that better than a clock for every ghost? When the game is over, we pause **one** system, and
everybody stops.

Open the files in `examples/19_gem_forest`, and read along.

```bash
cd examples/19_gem_forest
python main.py
```

## The code: `main.py`

### Get the tools

Look at the last two lines: here we fetch our own classes.

```python title="main.py" linenums="1"
"""Gem forest: a game made of classes"""
from os.path import join

import kivent_core
from kivent_core.managers.resource_managers import texture_manager
from kivent_core.systems.gamesystem import GameSystem
from kivy.app import App
from kivy.core.window import Window
from kivy.factory import Factory
from kivy.properties import NumericProperty, StringProperty
from kivy.uix.widget import Widget

from forest import ASSETS, CELL, HEIGHT, WIDTH, Forest
from hero import Hero

KEYS = {273: (0, 1), 274: (0, -1), 275: (1, 0), 276: (-1, 0)}  # the arrow keys
```

| Line | What it does |
|---|---|
| 1 | A note for people. |
| 2 | `join` puts the names of folders and files together. |
| 4 | Get **KivEnt**. This one line also tells Kivy about all of KivEnt's helpers. |
| 5 | `texture_manager` looks after all the pictures. |
| 6 | `GameSystem` is an empty helper. You can build your own helper on top of it. |
| 7 | `App` is an empty app. We build our game on top of it. |
| 8 | `Window` is the window of the game. It knows how wide and how high it is. |
| 9 | `Factory` is a list of names. We put our own helper on it, so the kv file can find it. |
| 10 | One holds a number, the other holds words. When they change, the screen changes too. |
| 11 | A `Widget` is an empty thing on the screen. Our game will be one. |
| 13 | Get our `Forest` from the file `forest.py`, and four numbers and names. |
| 14 | Get our `Hero` from the file `hero.py`. |
| 16 | Every key has a number. These four are the arrow keys: up, down, right and left. Next to each one is the way to go. |

### One helper for all our objects

This connects our classes with KivEnt. There is *one* helper, and it asks everybody to do their `update`. When the game is over, we let this one helper take a nap, and everybody stops.

```python title="main.py" linenums="19"
class Team(GameSystem):
    """One helper that wakes up all our own objects."""

    def update(self, dt):
        game = self.gameworld.parent
        game.hero.update(dt)
        for ghost in game.forest.ghosts:
            ghost.update(dt)
```

| Line | What it does |
|---|---|
| 19 | The plan of our helper. It starts as an empty `GameSystem`. |
| 20 | A note for people. |
| 22 | KivEnt calls this job again and again, 60 times each second. |
| 23 | The game world is in the game. So its `parent` is the game. |
| 24 | The hero does what she does. |
| 25 | And then every ghost... |
| 26 | ...does what it does. |

### Tell Kivy about our helper

```python title="main.py" linenums="29"
Factory.register('Team', cls=Team)
```

| Line | What it does |
|---|---|
| 29 | Tell Kivy the name of our helper. Now the kv file can use `Team`. |

### The game begins

```python title="main.py" linenums="32"
class Game(Widget):
    gems = NumericProperty(0)
    lives = NumericProperty(3)
    message = StringProperty('')

    def on_kv_post(self, base_widget):
        self.gameworld = self.ids.gameworld
        self.keys = set()
        self.gameworld.init_gameworld(
            ['position', 'animation', 'team', 'camera', 'ground', 'renderer'],
            callback=self.start)
```

| Line | What it does |
|---|---|
| 32 | The plan of our game. |
| 33 | Your gems. You start with 0. |
| 34 | Your lives. You start with 3. |
| 35 | The words in the middle of the screen. Empty at first. |
| 37 | Kivy calls this job by itself, when the kv file has been read. |
| 38 | Find the thing called `gameworld` in the kv file, and remember it. |
| 39 | An empty bag for the keys that you hold down. |
| 40 | Wake up the helpers: |
| 41 | these are their names. |
| 42 | When everybody is awake, do the job `start`. |

### When all is ready

```python title="main.py" linenums="44"
    def start(self):
        self.load_pictures()
        sounds = self.gameworld.sound_manager
        for name in ('gem', 'ouch'):
            sounds.load_sound(name, join(ASSETS, f'{name}.wav'))
        self.gameworld.add_state(
            state_name='main', screenmanager_screen='main',
            systems_added=['ground', 'renderer'],
            systems_unpaused=['team', 'animation'])
        self.gameworld.add_state(
            state_name='game over', screenmanager_screen='main',
            systems_paused=['team', 'animation'])
        Window.bind(on_key_down=self.on_key_down, on_key_up=self.on_key_up)
        self.play()
```

| Line | What it does |
|---|---|
| 44 | This is our to-do list. The jobs are done from top to bottom. |
| 45 | Get the pictures. |
| 46 | The sound manager looks after all the sounds. |
| 47 | Do the next line for two sounds. |
| 48 | Load the sound. We do it one time, here. A ghost must not load its own sound, or you load it 14 times! |
| 49 | Make a new state: |
| 50 | its name is `main`, and it shows the page `main`. |
| 51 | These two helpers may draw. |
| 52 | And these two must wake up. |
| 53 | Make a new state: |
| 54 | This one is called `game over`. It shows the same page. |
| 55 | These two must take a nap. Now nobody moves. |
| 56 | "Window, tell me when somebody presses a key, and when they let it go." |
| 57 | Start the game. |

### Get the pictures

```python title="main.py" linenums="59"
    def load_pictures(self):
        world = self.gameworld
        pictures = texture_manager.load_atlas(
            join(ASSETS, 'forest.atlas'), mag_filter='nearest')
        for name, key in pictures.items():
            width, height = texture_manager.get_size(key)
            world.model_manager.load_textured_rectangle(
                'vertex_format_4f', width, height, name, name)
            if name.startswith(('side', 'ghost')):  # look the other way
                world.model_manager.load_textured_rectangle(
                    'vertex_format_4f', width, height, name, f'{name}_left')
                model = world.model_manager.models[f'{name}_left']
                model.flip_textured_rectangle_horizontally()
```

| Line | What it does |
|---|---|
| 59 | The job that loads the pictures. |
| 60 | A short name for the game world. |
| 61 | Load a sheet of stickers. We get a list with their names. |
| 62 | This is the sheet. `nearest` keeps the little squares sharp when the picture is made bigger. |
| 63 | Do the lines below for every picture. `name` is its name, and `key` is its number. |
| 64 | How wide and how high is it? |
| 65 | Make a rectangle for it to stand on: |
| 66 | just as big, with this picture, and with the same name. |
| 67 | She only looks to the right in the pictures. The ghost too. So for these, we make a second rectangle. |
| 68 | Make another rectangle: |
| 69 | with the same picture, but it has `_left` at the end of its name. |
| 70 | Get it back. |
| 71 | Flip it, like in a mirror! Now she looks to the left. We didn't need a new picture. |

### Make the animations

```python title="main.py" linenums="72"
        for animation, picture, count, side in (
                ('stand', 'down', 1, ''), ('down', 'down', 4, ''), ('up', 'up', 4, ''),
                ('right', 'side', 4, ''), ('left', 'side', 4, '_left'), ('gem', 'gem', 7, ''),
                ('ghost_right', 'ghost', 4, ''), ('ghost_left', 'ghost', 4, '_left')):
            world.animation_manager.load_animation(animation, count, [
                {'texture': f'{picture}{n}', 'model': f'{picture}{n}{side}', 'duration': 120}
                for n in range(1, count + 1)])
```

| Line | What it does |
|---|---|
| 72 | Do the lines below for eight animations. We say its name, its picture, how many there are, and if it's flipped: |
| 73 | standing, walking down, walking up, |
| 74 | walking right, walking left, the gem that shines, |
| 75 | and the ghost to the right and to the left. |
| 76 | Make an animation, with this name and this many pictures: |
| 77 | this picture, on this rectangle, for 120 thousandths of a second. |
| 78 | `n` counts along: 1, 2, 3, up to the last picture. |

### Start to play

```python title="main.py" linenums="80"
    def play(self):
        self.gameworld.clear_entities()
        self.gems, self.lives, self.message = 0, 3, ''
        self.forest = Forest(self)
        self.hero = Hero(self, WIDTH * CELL / 2, HEIGHT * CELL / 2)
        self.ids.camera.entity_to_focus = self.hero.entity_id
        self.ids.camera.look_at((self.hero.x, self.hero.y))
        self.gameworld.state = 'main'
```

| Line | What it does |
|---|---|
| 80 | The job that starts a new game. We use it the first time, and also when you play again. |
| 81 | Throw all the old boxes away. |
| 82 | No gems, three lives, and no words. |
| 83 | Make a new forest. This one line makes all the grass, trees, stones, gems and ghosts! |
| 84 | Make the hero, in the middle. |
| 85 | Tell the camera to follow her. |
| 86 | And to look at her right now. |
| 87 | The game is now in the state `main`. Everybody wakes up. |

### A gem!

```python title="main.py" linenums="89"
    def found_gem(self):
        self.gems += 1
        self.gameworld.sound_manager.play('gem')
        if not self.forest.gems:
            self.stop('You found them all!')
```

| Line | What it does |
|---|---|
| 89 | The hero calls this job. |
| 90 | One more gem. |
| 91 | Play the sound. |
| 92 | Are there no gems left? |
| 93 | Then you win! |

### A ghost got you

```python title="main.py" linenums="95"
    def caught_by(self, ghost):
        self.lives -= 1
        self.gameworld.sound_manager.play('ouch')
        self.forest.ghosts = [other for other in self.forest.ghosts if other is not ghost]
        ghost.remove()
        if self.lives == 0:
            self.stop('The ghosts got you!')
```

| Line | What it does |
|---|---|
| 95 | The ghost calls this job. |
| 96 | One life less. |
| 97 | Play the sound. |
| 98 | Make a **new** list, with all the other ghosts. We don't take it out of the old list, because `Team` is still walking along that one right now. |
| 99 | Take its picture away. |
| 100 | Was that the last life? |
| 101 | Then the game is over. |

### The end

```python title="main.py" linenums="103"
    def stop(self, message):
        self.message = f'{message}\nTap to play again'
        self.gameworld.state = 'game over'
```

| Line | What it does |
|---|---|
| 103 | The job for the end of the game. |
| 104 | Show the words. `\n` means "go on in the next line". |
| 105 | Now the game is in the state `game over`. Everybody takes a nap. |

### When you tap

```python title="main.py" linenums="107"
    def on_touch_down(self, touch):
        if self.message:
            self.play()
        else:
            self.on_touch_move(touch)
```

| Line | What it does |
|---|---|
| 107 | Kivy calls this job when you tap. |
| 108 | Are there words on the screen? Then the game is over. |
| 109 | Play again. |
| 110 | If not: |
| 111 | do the same as when your finger moves. |

### Move it with your finger

```python title="main.py" linenums="113"
    def on_touch_move(self, touch):
        self.hero.go(touch.x - self.center_x, touch.y - self.center_y)

    def on_touch_up(self, touch):
        self.hero.go(0, 0)
```

| Line | What it does |
|---|---|
| 113 | Kivy calls this job when your finger moves. |
| 114 | She is always in the middle of the screen. So the way from the middle to your finger is the way to go! |
| 116 | Kivy calls this job when you let go. |
| 117 | Stand still. |

### When you press a key

```python title="main.py" linenums="119"
    def on_key_down(self, window, key, *more):
        if key in KEYS:
            self.keys.add(key)
            self.follow_keys()

    def on_key_up(self, window, key, *more):
        self.keys.discard(key)
        self.follow_keys()

    def follow_keys(self):
        arrows = [KEYS[key] for key in self.keys]
        self.hero.go(sum(x for x, y in arrows), sum(y for x, y in arrows))
```

| Line | What it does |
|---|---|
| 119 | The window calls this job. `*more` catches things that we don't need. |
| 120 | Is it an arrow key? |
| 121 | Put it in the bag of keys that you hold down. |
| 122 | And go that way. |
| 124 | The window calls this job when you let go of a key. |
| 125 | Take it out of the bag. If it's not in there, nothing happens. |
| 126 | And go that way. |
| 128 | Which way do all the keys together say? |
| 129 | Get the way of every key that you hold down. |
| 130 | Add them all up. Up and right together is a slanted way! |

### The app

The app is the program that you start. It opens the window, and puts the game in it.

```python title="main.py" linenums="133"
class YourAppNameApp(App):
    def build(self):
        Window.clearcolor = (.09, .31, .27, 1)
        return Game()
```

| Line | What it does |
|---|---|
| 133 | The plan of our app. Kivy looks for the file `yourappname.kv`. |
| 134 | Kivy calls this job when the app starts. |
| 135 | Paint the window dark green, like the forest. |
| 136 | Make our game, and hand it to Kivy. |

### Go!

These lines are in almost every Python program.

```python title="main.py" linenums="139"
if __name__ == '__main__':
    YourAppNameApp().run()
```

| Line | What it does |
|---|---|
| 139 | "Did somebody start this file?" Then do the next line. |
| 140 | Make the app and run it. The window opens! |

## The code: `yourappname.kv`

### Before we start

```yaml title="yourappname.kv" linenums="1"
#:import join os.path.join
#:import ASSETS forest.ASSETS
```

| Line | What it does |
|---|---|
| 1 | Get the tool `join`. |
| 2 | Get the way to our pictures, out of `forest.py`. |

### What is in the game?

```yaml title="yourappname.kv" linenums="4"
<Game>:
```

| Line | What it does |
|---|---|
| 4 | The rule for our game: "every `Game` looks like this". |

### The game world

This is the big box. All the helpers live in it.

```yaml title="yourappname.kv" linenums="5"
    GameWorld:
        id: gameworld
        gamescreenmanager: screens
        size_of_gameworld: 100 * 1024
        zones: {'general': 1000}
```

| Line | What it does |
|---|---|
| 5 | Make the game world. |
| 6 | Its name in this file. |
| 7 | This is the helper that shows the pages. We make it further down. |
| 8 | How much memory the game may use. |
| 9 | A **zone** is a room. We make one room called `general`, with place for 1000 things. |

### Helper: where is it?

Every helper gets a name, and a room to look after.

```yaml title="yourappname.kv" linenums="10"
        PositionSystem2D:
            gameworld: gameworld
            zones: ['general']
```

| Line | What it does |
|---|---|
| 10 | Make the helper that knows where things are. |
| 11 | It works for our game world. |
| 12 | It looks after the things in the room `general`. |

### Helper: play the animation

```yaml title="yourappname.kv" linenums="13"
        AnimationSystem:
            gameworld: gameworld
            zones: ['general']
```

| Line | What it does |
|---|---|
| 13 | Make the helper that swaps the pictures for us. |
| 14 | It works for our game world. |
| 15 | It looks after the things in the room `general`. |

### Our own helper

```yaml title="yourappname.kv" linenums="16"
        Team:
            system_id: 'team'
            gameworld: gameworld
            updateable: True
            do_components: False
```

| Line | What it does |
|---|---|
| 16 | Make our own helper. Kivy knows it because of `Factory.register`. |
| 17 | Its name is `team`. Python uses this name too. |
| 18 | It works for our game world. |
| 19 | "Yes, call me again and again!" It does its work many times each second. |
| 20 | It has no components. It only calls our own objects. |

### Helper: the camera

The world is big, and the camera sees one part of it.

```yaml title="yourappname.kv" linenums="21"
        GameView:
            id: camera
            system_id: 'camera'
            gameworld: gameworld
            size: root.size
            window_size: root.size
            camera_scale: 600 / max(1, root.height)
            camera_speed_multiplier: 5
            do_scroll_lock: False
            render_system_order: ['renderer', 'ground']
```

| Line | What it does |
|---|---|
| 21 | Make a camera. |
| 22 | Its name in this file. Python can say `self.ids.camera`. |
| 23 | Its name is `camera`. Python uses this name too. |
| 24 | It works for our game world. |
| 25 | The picture of the camera is as big as the game. |
| 26 | And so is the window. If you forget this line, you only see a small corner of the world! |
| 27 | How far away is the camera? With this sum you always see a piece of forest that is 600 high, on a big screen and on a small phone. |
| 28 | How fast does the camera follow her? 5 is quick, but still smooth. |
| 29 | The camera doesn't have to stop at the edge of a map. We have a fence of trees. |
| 30 | Who is drawn first? The *last* one in this list: the grass. Then comes everything else, on top of it. |

### Helper: draw it!

We need two of them: one for the grass at the back, and one for everything else.

```yaml title="yourappname.kv" linenums="31"
        Renderer:
            system_id: 'ground'
            system_names: ['ground', 'position']
            gameworld: gameworld
            gameview: 'camera'
            zones: ['general']
            shader_source: join(ASSETS, '..', '..', 'assets', 'glsl', 'positionshader.glsl')
        Renderer:
            gameworld: gameworld
            gameview: 'camera'
            zones: ['general']
            shader_source: join(ASSETS, '..', '..', 'assets', 'glsl', 'positionshader.glsl')
```

| Line | What it does |
|---|---|
| 31 | Make a helper that draws. |
| 32 | Its name is `ground`. Python uses this name too. |
| 33 | What does it need from the box? The picture and the place. |
| 34 | It works for our game world. |
| 35 | Look at the world through the camera called `camera`. |
| 36 | It looks after the things in the room `general`. |
| 37 | Which **shader**? A little program for the graphics card. `..` means "one folder up". |
| 38 | Make a helper that draws. |
| 39 | It works for our game world. |
| 40 | Look at the world through the camera called `camera`. |
| 41 | It looks after the things in the room `general`. |
| 42 | Which **shader**? A little program for the graphics card. `..` means "one folder up". |

### The pages

A game can have pages: a menu, the game, the end. This helper shows the right one.

```yaml title="yourappname.kv" linenums="43"
    GameScreenManager:
        id: screens
        size: root.size
        gameworld: gameworld
        GameScreen:
            name: 'main'
```

| Line | What it does |
|---|---|
| 43 | Make the helper that shows the pages. |
| 44 | Its name in this file. The game world used this name above. |
| 45 | As big as the game. |
| 46 | It works for our game world. |
| 47 | One page. |
| 48 | The name of the page. It's the same name as in `screenmanager_screen='main'`. |

### The words on the screen

```yaml title="yourappname.kv" linenums="49"
    Label:
        text: f'Gems {root.gems}     Lives {root.lives}'
        font_size: '24sp'
        size: self.texture_size
        pos: 20, root.height - self.height - 10
    Label:
        text: root.message
        font_size: '32sp'
        halign: 'center'
        center: root.center
```

| Line | What it does |
|---|---|
| 49 | A `Label` shows words. |
| 50 | The words. When your gems or your lives change, the words change by themselves. |
| 51 | How big are the letters? `sp` means they also look good on a phone. |
| 52 | The box is as big as the words. |
| 53 | Put it at the top, on the left. |
| 54 | A `Label` shows words. |
| 55 | The words. They are empty until the game is over. |
| 56 | Big letters! |
| 57 | The two lines of words are in the middle, one below the other. |
| 58 | Put the box in the middle of the game. |


## Now play with it!

**Fly like a bird.** In line 27 of `yourappname.kv`, change `600` to `1400`. Now you see nearly the whole forest.

!!! success "You made a game with classes!"
    It runs well. But why? [Let's measure it.](fast.md)
