---
title: "Good night, forest!"
description: Make it dark, and give your hero a lantern. With fireflies, ghosts, and a day that comes back.
---

<!-- Written by scripts/lessons/write.py. Change scripts/lessons/pages/tutorial/night.md instead. -->

# 19. Good night, forest!

**It is dark. Good that you have a lantern!**

![A girl walks through a dark forest with a lantern, between fireflies and ghosts, until the day comes](../images/tutorial/night.gif){ .game }

## Play it

1. Type this:

    ```bash
    cd examples/21_night
    python main.py
    ```

2. Click somewhere. She walks there.
3. Press **Lantern**. It goes off. Press it again, and it's back.
4. Press **Night or day**. Slowly, it becomes day.

## The idea

Put a dark blue sheet of paper over a picture. Now everything is dark. Then cut a round hole into it: there you see the picture again.

That's how night works here. The **night** is the dark sheet. A **light** is a soft, round hole. She walks, and her hole walks with her.

Open the file in your editor, and read along. The numbers next to the code are the same as the numbers there.

[Is this your first code? Read this first.](reading_code.md)

## The code: `main.py`

This file says what the game **does**.

### Get the tools

Python doesn't know how to make games. So first, we fetch tools that other people made. `import` means "go and get it".

```python title="main.py" linenums="1"
from math import cos, hypot, sin
from os.path import abspath, dirname, join
from random import Random

import kivent_core
import kivent_lighting
from kivent_core.managers.resource_managers import texture_manager
from kivent_core.systems.gamesystem import GameSystem
from kivy.animation import Animation
from kivy.app import App
from kivy.core.window import Window
from kivy.factory import Factory
from kivy.properties import ListProperty
from kivy.uix.widget import Widget
```

| Line | What it does |
|---|---|
| 1 | Three tools for places. `cos` and `sin` draw circles, and `hypot` says how far away something is. |
| 2 | Tools to find files on your computer. |
| 3 | A box of luck. With the same number, you always get the same luck. |
| 5 | Get **KivEnt**. This one line also tells Kivy about all of KivEnt's helpers. |
| 6 | The helper for night and lights. Loading it is enough: now the kv file knows `LightSystem`. |
| 7 | `texture_manager` looks after all the pictures. |
| 8 | `GameSystem` is an empty helper. You can build your own helper on top of it. |
| 9 | `Animation` changes something slowly, for example from night to day. |
| 10 | `App` is an empty app. We build our game on top of it. |
| 11 | `Window` is the window of the game. It knows how wide and how high it is. |
| 12 | `Factory` is a list of names. We put our own helper on it, so the kv file can find it. |
| 13 | A list that the kv file can watch. |
| 14 | A `Widget` is an empty thing on the screen. Our game will be one. |

### Pictures and colors

Some things that we need again and again get a name.

```python title="main.py" linenums="16"
EXAMPLES = dirname(dirname(abspath(__file__)))
PICTURES = join(EXAMPLES, '19_gem_forest', 'assets', 'forest.atlas')
NIGHT = (.07, .08, .2)
DAY = (1, 1, 1)
```

| Line | What it does |
|---|---|
| 16 | The folder `examples`: two steps up from this file. |
| 17 | The trees, the girl and the ghosts are the ones from the gem forest. |
| 18 | The color of the night: red, green and blue, from 0 to 1. A bit of blue looks like moonlight. |
| 19 | The color of the day. With 1 everywhere, the pictures look as they are. |

### Three kinds of light

Each one is a small list of words.

```python title="main.py" linenums="21"
LANTERN = {'radius': 260, 'color': (255, 190, 110), 'strength': 1.3,
           'flicker': .12, 'glow': .1}
GHOST_LIGHT = {'radius': 120, 'color': (150, 255, 190), 'strength': .8,
               'flicker': .3, 'glow': .12}
FIREFLY = {'radius': 26, 'color': (255, 240, 120), 'strength': 1.2,
           'flicker': .9, 'glow': 1}
```

| Line | What it does |
|---|---|
| 21 | The lantern shines 260 far. Its color is orange, here from 0 to 255. It's a bit stronger than normal, which is 1. |
| 22 | It flickers a little, like fire. And the air around it shines a tiny bit. |
| 23 | A ghost has a small, green light. It's weaker than normal. |
| 24 | It flickers more. Brrr! |
| 25 | A firefly is a tiny, yellow light. |
| 26 | It goes almost off and on again. The air shines as much as possible, so you see it where nothing else is. |

### The helper that moves

```python title="main.py" linenums="29"
class Walker(GameSystem):
    def update(self, dt):
        self.gameworld.parent.move(dt)


Factory.register('Walker', cls=Walker)


class Night(Widget):
    sky = ListProperty(NIGHT)
    hero = None

    def on_kv_post(self, base_widget):
        self.gameworld = self.ids.gameworld
        self.gameworld.init_gameworld(
            ['position', 'animation', 'walker', 'camera', 'ground',
             'renderer', 'light'], callback=self.start)

    def start(self):
        self.load_pictures()
        self.gameworld.add_state(
            state_name='main', screenmanager_screen='main',
            systems_added=['ground', 'renderer', 'light'])
        self.gameworld.state = 'main'
        self.make_forest()
```

| Line | What it does |
|---|---|
| 29 | Our own helper. KivEnt calls it again and again. |
| 30 | This job is done again and again, many times each second. `dt` is the time since the last time. It's very small, like 0.02 seconds. |
| 31 | Ask the game to move everyone. `dt` is the time that went by. |
| 34 | Tell the kv file about our helper. |
| 37 | This is our game. |
| 38 | The color of the sky now. It starts with night. The light helper watches it. |
| 39 | The girl. She isn't there yet. |
| 41 | Kivy calls this when the kv file is read. |
| 42 | Get the game world from the kv file. |
| 43 | Wake up the helpers. In the next line, we tell which ones. |
| 44 | ...these: who knows the places, who swaps the pictures, who walks, who looks, who draws the grass... |
| 45 | ...who draws all the others, and who makes the lights. Then call `start`. |
| 47 | When everything is ready, this happens. |
| 48 | Get the pictures. |
| 49 | A **state** is like a screen of the game. Make one: |
| 50 | its name is `main`, and it shows the screen `main`. |
| 51 | In this screen, you see the grass, the others and the light. |
| 52 | "The game is now in the state `main`." From here on, you see something. |
| 53 | Plant the trees, and let everyone in. |

### Get the pictures

```python title="main.py" linenums="55"
    def load_pictures(self):
        world = self.gameworld
        pictures = texture_manager.load_atlas(PICTURES, mag_filter='nearest')
        for name, key in pictures.items():
            width, height = texture_manager.get_size(key)
            world.model_manager.load_textured_rectangle(
                'vertex_format_4f', width, height, name, name)
        for name, picture, count in (
                ('stand', 'down', 1), ('walk', 'down', 4),
                ('ghost', 'ghost', 4)):
            world.animation_manager.load_animation(name, count, [
                {'texture': f'{picture}{n}', 'model': f'{picture}{n}',
                 'duration': 120} for n in range(1, count + 1)])
```

| Line | What it does |
|---|---|
| 55 | Our own piece of code, with a name. |
| 56 | A short name, so we have to type less. |
| 57 | Load all pictures. `nearest` keeps the pixels sharp. |
| 58 | Look at every picture, one after the other. |
| 59 | How big is it? |
| 60 | Make a rectangle for it... |
| 61 | ...with the same size and the same name. |
| 62 | Now the animations. Each one has a name, the name of its pictures, and how many there are: |
| 63 | she stands with one picture, and walks with four. |
| 64 | A ghost has four, too. |
| 65 | Make the animation: |
| 66 | the picture `down1`, then `down2`, and so on. |
| 67 | Show each one for 120 thousandths of a second. |

### Put something into the forest

```python title="main.py" linenums="69"
    def make(self, picture, x, y, animation=None, light=None):
        box = {'position': (x, y),
               'renderer': {'texture': picture, 'model_key': picture}}
        if animation:
            box['animation'] = {'name': animation, 'loop': True}
        if light:
            box['light'] = light
        entity_id = self.gameworld.init_entity(box, list(box))
        return self.gameworld.entities[entity_id]
```

| Line | What it does |
|---|---|
| 69 | Tell it which picture you want and where. An animation and a light are extra. |
| 70 | Everything about the new thing goes into a box. First its place... |
| 71 | ...then its picture. |
| 72 | Does it move its legs? |
| 73 | Then the animation goes into the box. `loop` means again and again. |
| 74 | Does it shine? |
| 75 | **Then the light goes into the box. That's all!** Now it carries its light wherever it goes. |
| 76 | Make it. You get its number. |
| 77 | Give back the thing with this number. |

### Plant the forest

```python title="main.py" linenums="79"
    def make_forest(self):
        lucky = Random(5)
        for x in range(240, 1920, 480):
            for y in range(240, 1440, 480):
                self.gameworld.init_entity({
                    'position': (x, y),
                    'ground': {'texture': 'grass', 'model_key': 'grass'},
                }, ['position', 'ground'])
        for x in range(100, 1900, 190):
            for y in range(100, 1400, 210):
                x2, y2 = x + lucky.randrange(90), y + lucky.randrange(90)
                if hypot(x2 - 960, y2 - 700) > 170:
                    self.make(lucky.choice((
                        'tree1', 'tree2', 'bush', 'stone')), x2, y2)
```

| Line | What it does |
|---|---|
| 79 | Our own piece of code again. |
| 80 | Luck that is the same every time. So the forest always looks the same. |
| 81 | Go to the right in big steps... |
| 82 | ...and up in big steps. |
| 83 | In every place, make a piece of ground. |
| 84 | It's here... |
| 85 | ...and it's grass. |
| 86 | First the place, then the picture. |
| 87 | Now the trees. Go to the right again... |
| 88 | ...and up. |
| 89 | Move each one a bit, or they stand like soldiers. |
| 90 | Is it far enough from the middle? The girl stands there. |
| 91 | Then plant one of these: |
| 92 | a tree, another tree, a bush or a stone. None of them has a light. |

### Let the lights in

```python title="main.py" linenums="93"
        self.flying = []
        for _ in range(70):
            x, y = lucky.randrange(100, 1800), lucky.randrange(100, 1350)
            firefly = self.gameworld.init_entity(
                {'position': (x, y), 'light': FIREFLY}, ['position', 'light'])
            self.flying.append(
                (self.gameworld.entities[firefly].position, x, y, .9, 45))
        for _ in range(7):
            x, y = lucky.randrange(200, 1700), lucky.randrange(200, 1250)
            ghost = self.make('ghost1', x, y, 'ghost', GHOST_LIGHT)
            self.flying.append((ghost.position, x, y, .5, 150))
        self.hero = self.make('down1', 960, 700, 'stand', LANTERN)
        self.goal = (960, 700)
        self.time = 0
        self.ids.camera.entity_to_focus = self.hero.entity_id
        self.ids.camera.look_at((960, 700))
```

| Line | What it does |
|---|---|
| 93 | A list for everyone who flies. |
| 94 | Do this 70 times: |
| 95 | Pick a place. |
| 96 | Make a firefly. |
| 97 | It has only a place and a light. **A light doesn't need a picture.** |
| 98 | Write it into the list: |
| 99 | its place, the middle of its circle, how fast it flies, and how far. |
| 100 | Do this 7 times: |
| 101 | Pick a place. |
| 102 | Make a ghost, with its light. |
| 103 | It flies slower than a firefly, and in a larger circle. |
| 104 | Here she comes, with her lantern! |
| 105 | The place where she wants to go. She is already there. |
| 106 | A clock that starts at 0. |
| 107 | The camera follows her. |
| 108 | And it starts there. |

### Everybody moves

```python title="main.py" linenums="110"
    def move(self, dt):
        if self.hero is None:
            return
        self.time += dt
        for number, (place, x, y, speed, far) in enumerate(self.flying):
            turn = self.time * speed + number
            place.pos = (x + far * cos(turn), y + far * .6 * sin(turn))
        place = self.hero.position
        far_x, far_y = self.goal[0] - place.x, self.goal[1] - place.y
        far = hypot(far_x, far_y)
        name = 'walk' if far > 5 else 'stand'
        if name != self.hero.animation.animation:
            self.hero.animation.animation = name
        if far > 5:
            step = 220 * dt / far
            place.pos = (place.x + far_x * step, place.y + far_y * step)
```

| Line | What it does |
|---|---|
| 110 | Our helper calls this again and again. |
| 111 | Is she not here yet? |
| 112 | Then wait. |
| 113 | Our clock ticks. |
| 114 | Look at everyone who flies. `number` counts them: 0, 1, 2... |
| 115 | Where on the circle is it now? The number makes everyone start somewhere else. |
| 116 | Put it there. `.6` makes the circle flat. **The light comes along by itself.** |
| 117 | Now the girl. |
| 118 | How far is it to the right, and how far up? |
| 119 | And how far straight? |
| 120 | If it's more than 5, she walks. If not, she stands. |
| 121 | Is she doing something else now? |
| 122 | Then change it. Only then, or she would start again with every step. |
| 123 | Does she still have to walk? |
| 124 | She walks 220 in a second. How big is this step, compared to the whole way? |
| 125 | Do this step. |

### Walk to your finger

```python title="main.py" linenums="127"
    def on_touch_down(self, touch):
        if super().on_touch_down(touch):
            return True
        self.goal = self.ids.camera.convert_from_screen_to_world(touch.pos)
        return True
```

| Line | What it does |
|---|---|
| 127 | Kivy calls this when you tap or click. |
| 128 | Did you press a button? |
| 129 | The tap is done, and nobody else has to look at it. |
| 130 | The camera has moved, so ask it: which place in the forest is under your finger? |
| 131 | The tap is done, and nobody else has to look at it. |

### Lantern on, lantern off

```python title="main.py" linenums="133"
    def switch_lantern(self):
        self.hero.light.on = not self.hero.light.on
```

| Line | What it does |
|---|---|
| 133 | The button **Lantern** calls this. |
| 134 | `not` turns it around: on becomes off, and off becomes on. |

### Night and day

```python title="main.py" linenums="136"
    def change_time(self):
        is_night = self.sky[0] < .5
        Animation(sky=DAY if is_night else NIGHT, d=2).start(self)
```

| Line | What it does |
|---|---|
| 136 | The button **Night or day** calls this. |
| 137 | Is the sky dark now? |
| 138 | Then change it to day, or else to night. It takes 2 seconds, like a small sunrise. |

### The app

The app is the program that you start. It opens the window, and puts the game in it.

```python title="main.py" linenums="141"
class YourAppNameApp(App):
    def build(self):
        Window.clearcolor = (.09, .31, .27, 1)
        return Night()
```

| Line | What it does |
|---|---|
| 141 | The plan of our app. Kivy takes this name without `App`, in small letters, and looks for the file `yourappname.kv`. |
| 142 | Kivy calls this job to build the app. |
| 143 | The color behind everything: dark green. |
| 144 | Make the game, and show it. |

### Go!

These lines are in almost every Python program.

```python title="main.py" linenums="147"
if __name__ == '__main__':
    YourAppNameApp().run()
```

| Line | What it does |
|---|---|
| 147 | "Did somebody start this file?" Then do the next line. |
| 148 | Make the app and run it. The window opens! |

## The code: `yourappname.kv`

This file says how things **look**.

### The game world

```yaml title="yourappname.kv" linenums="1"
<Night>:
    GameWorld:
        id: gameworld
        gamescreenmanager: screens
        size_of_gameworld: 100 * 1024
        zones: {'general': 1000}
```

| Line | What it does |
|---|---|
| 1 | The rule for our game: "every `Night` looks like this". |
| 2 | Make the game world. |
| 3 | Its name in this file. |
| 4 | The screens are below, under this name. |
| 5 | How much memory the game may use: 100 × 1024 KiB. If your game gets much bigger, make this number bigger. |
| 6 | A **zone** is a room. We make one room called `general`, with place for 1000 things. |

### Helper: where is it?

Every helper gets a name, and a room to look after.

```yaml title="yourappname.kv" linenums="7"
        PositionSystem2D:
            gameworld: gameworld
            zones: ['general']
```

| Line | What it does |
|---|---|
| 7 | Make the helper that knows where things are. |
| 8 | It works for our game world. |
| 9 | It looks after the things in the room `general`. |

### Helper: play the animation

```yaml title="yourappname.kv" linenums="10"
        AnimationSystem:
            gameworld: gameworld
            zones: ['general']
        Walker:
            system_id: 'walker'
            gameworld: gameworld
            updateable: True
            do_components: False
```

| Line | What it does |
|---|---|
| 10 | Make the helper that swaps the pictures for us. |
| 11 | It works for our game world. |
| 12 | It looks after the things in the room `general`. |
| 13 | Our own helper from `main.py`. |
| 14 | Its name is `walker`. Python uses this name too. |
| 15 | A shortcut. Python can now say `self.gameworld`. |
| 16 | "Yes, call me again and again!" It does its work many times each second. |
| 17 | It has no part in the boxes of the things. It just asks the game to move them. |

### Helper: the camera

The world is big, and the camera sees one part of it.

```yaml title="yourappname.kv" linenums="18"
        GameView:
            id: camera
            system_id: 'camera'
            gameworld: gameworld
            size: root.size
            window_size: root.size
            camera_scale: 600 / max(1, root.height)
            camera_speed_multiplier: 5
            do_scroll_lock: False
            do_scroll: False
            touch_pass_through: True
            render_system_order: ['light', 'renderer', 'ground']
```

| Line | What it does |
|---|---|
| 18 | Make a camera. |
| 19 | Python can find it with this name. |
| 20 | Its name is `camera`. Python uses this name too. |
| 21 | It works for our game world. |
| 22 | The picture of the camera is as big as the game. |
| 23 | And so is the window. If you forget this line, you only see a small corner of the world! |
| 24 | You always see 600 of the forest from bottom to top, in every window. |
| 25 | How fast the camera follows her. |
| 26 | The camera may go anywhere. With `True`, it must stay inside the map. |
| 27 | Your finger doesn't pull the camera. It tells her where to go. |
| 28 | The camera keeps no touch for itself. So `Night` hears where you tap. |
| 29 | What is in front? The first one. The light has to be there, because it makes everything behind it dark. |

### Helper: draw it!

This one puts the pictures on the screen.

```yaml title="yourappname.kv" linenums="30"
        Renderer:
            system_id: 'ground'
            system_names: ['ground', 'position']
            gameworld: gameworld
            gameview: 'camera'
            zones: ['general']
            shader_source: '../assets/glsl/positionshader.glsl'
        Renderer:
            gameworld: gameworld
            gameview: 'camera'
            zones: ['general']
            y_sort: True
            shader_source: '../assets/glsl/positionshader.glsl'
        LightSystem:
            gameworld: gameworld
            gameview: 'camera'
            zones: ['general']
            darkness: root.sky
```

| Line | What it does |
|---|---|
| 30 | Make the helper that draws. |
| 31 | Its name is `ground`. Python uses this name too. |
| 32 | It draws only things with a `ground`, and asks `position` where they are. |
| 33 | It works for our game world. |
| 34 | It looks through the camera. |
| 35 | It looks after the things in the room `general`. |
| 36 | Use `positionshader.glsl`. That is a **shader**: a little program for the graphics card that puts the dots on the screen. You don't have to change it. |
| 37 | Make the helper that draws. |
| 38 | It works for our game world. |
| 39 | It looks through the camera. |
| 40 | It looks after the things in the room `general`. |
| 41 | Who stands lower is in front. So she can walk behind a tree. |
| 42 | Use `positionshader.glsl`. That is a **shader**: a little program for the graphics card that puts the dots on the screen. You don't have to change it. |
| 43 | **The helper that makes night and lights.** |
| 44 | A shortcut. Python can now say `self.gameworld`. |
| 45 | It looks through the camera, so the lights stay with their things. |
| 46 | It looks after the things in the room `general`. |
| 47 | The color of the night is `sky` from `main.py`. When `sky` changes, the night changes. |

### The pages

A game can have pages: a menu, the game, the end. This helper shows the right one.

```yaml title="yourappname.kv" linenums="48"
    GameScreenManager:
        id: screens
        size: root.size
        gameworld: gameworld
        GameScreen:
            name: 'main'
    BoxLayout:
        size: root.width, '60sp'
        Button:
            text: 'Lantern'
            on_press: root.switch_lantern()
        Button:
            text: 'Night or day'
            on_press: root.change_time()
```

| Line | What it does |
|---|---|
| 48 | Make the helper that shows the pages. |
| 49 | The game world finds the screens with this name. |
| 50 | As big as the thing it is in. |
| 51 | A shortcut. Python can now say `self.gameworld`. |
| 52 | One page. |
| 53 | The name of the page. It's the same name as in `screenmanager_screen='main'`. |
| 54 | Puts the buttons next to each other. |
| 55 | As wide as the window, and high enough for a finger. |
| 56 | A button that you can press. |
| 57 | The word on the first button. |
| 58 | When you press it, call `switch_lantern` in `main.py`. |
| 59 | A button that you can press. |
| 60 | The word on the second button. |
| 61 | When you press it, call `change_time` in `main.py`. |

The guide [Night and lights](../guides/lighting.md) explains every word that a light knows.

## Now play with it!

Change one thing, save the file, run the game again, and look.

**A magic lantern.** In line 21 of `main.py`, change the color to `(200, 80, 255)`. Now it's purple.

**A red night.** In line 18 of `main.py`, change the numbers to `(.3, .02, .02)`.

**Fireflies everywhere.** In line 94 of `main.py`, change `70` to `700`. There is room for 1000 things in this forest: `zones` in the kv file says so.
