---
title: "Good night, forest!"
description: Make it dark, and give your hero a lantern. With fireflies, ghosts, shadows, and a sun that rises.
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
4. Walk around the wall, and look at the light in the gate.
5. Press **Night or day**. The sun rises. Look at the shadows! Press it again, and the sun sets.
6. Stand right in front of the wall when the sun rises or sets. Her shadow climbs up the bricks!

## The idea

Put a dark blue sheet of paper over a picture. Now everything is dark. Then cut a round hole into it: there you see the picture again.

That's how night works here. The **night** is the dark sheet. A **light** is a soft, round hole. She walks, and her hole walks with her.

A **shadow** is a place where the light doesn't come. There are two kinds in this forest:

- **A wall stops the light.** Behind it, the hole is cut off.
- **A thing lays its shape on the ground.** Near the light its shadow is short, and far away it is long. When it reaches the wall, it goes on up there.

Open the file in your editor, and read along. The numbers next to the code are the same as the numbers there.

[Is this your first code? Read this first.](reading_code.md)

## The code: `main.py`

This file says what the game **does**.

### Get the tools

Python doesn't know how to make games. So first, we fetch tools that other people made. `import` means "go and get it".

```python title="main.py" linenums="1"
from math import cos, hypot, pi, sin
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
from kivy.properties import ListProperty, NumericProperty
from kivy.uix.widget import Widget
```

| Line | What it does |
|---|---|
| 1 | Tools for circles and places. `cos`, `sin` and `pi` draw circles, and `hypot` says how far away something is. |
| 2 | Tools to find files on your computer. |
| 3 | A box of luck. With the same number, you always get the same luck. |
| 5 | Get **KivEnt**. This one line also tells Kivy about all of KivEnt's helpers. |
| 6 | The helper for night, lights and shadows. Loading it is enough: now the kv file knows `LightSystem`, `ShadowSystem` and `BlockerSystem`. |
| 7 | `texture_manager` looks after all the pictures. |
| 8 | `GameSystem` is an empty helper. You can build your own helper on top of it. |
| 9 | `Animation` changes something slowly. Here, it's the time of the day. |
| 10 | `App` is an empty app. We build our game on top of it. |
| 11 | `Window` is the window of the game. It knows how wide and how high it is. |
| 12 | `Factory` is a list of names. We put our own helper on it, so the kv file can find it. |
| 13 | A list and a number that others can watch. |
| 14 | A `Widget` is an empty thing on the screen. Our game will be one. |

### Pictures and colors

Some things that we need again and again get a name.

```python title="main.py" linenums="16"
EXAMPLES = dirname(dirname(abspath(__file__)))
PICTURES = join(EXAMPLES, '19_gem_forest', 'assets', 'forest.atlas')
WALL = join(dirname(abspath(__file__)), 'assets', 'wall.png')
NIGHT = (.15, .17, .32)
```

| Line | What it does |
|---|---|
| 16 | The folder `examples`: two steps up from this file. |
| 17 | The trees, the girl and the ghosts are the ones from the gem forest. |
| 18 | The picture of the old wall. It lies next to this file. |
| 19 | The color of the night: red, green and blue, from 0 to 1. A bit more blue looks like moonlight. |

### The colors of a day

A list of hours, and the color of the sky at each one.

```python title="main.py" linenums="20"
# The color of the sky at each hour. Between two hours, it slowly changes.
SKY = ((0, NIGHT), (5, NIGHT), (6.5, (1, .74, .66)), (9, (1, 1, 1)),
       (15, (1, 1, 1)), (17.5, (1, .66, .4)), (19.5, NIGHT), (24, NIGHT))
NOON, EVENING, MORNING = 12, 20, 5
```

| Line | What it does |
|---|---|
| 20 | A note for people. Python skips it. |
| 21 | At 0 and at 5 it's night. At half past 6 the sky is pink. At 9 it's a bright day: with 1 everywhere, the pictures look as they are. |
| 22 | At 15 it's still bright. At half past 17 the sky is orange. From half past 19 on, it's night. |
| 23 | Three hours get a name. |

### Three kinds of light

Each one is a small list of words.

```python title="main.py" linenums="25"
LANTERN = {'radius': 260, 'color': (255, 190, 110), 'strength': 1.3,
           'flicker': .12, 'glow': .1, 'shadows': True, 'height': 70}
GHOST_LIGHT = {'radius': 120, 'color': (150, 255, 190), 'strength': .8,
               'flicker': .3, 'glow': .12, 'shadows': True}
FIREFLY = {'radius': 26, 'color': (255, 240, 120), 'strength': 1.2,
           'flicker': .9, 'glow': 1}

# Where a thing stands on the ground, seen from the middle of its picture, and
# how wide it is there
```

| Line | What it does |
|---|---|
| 25 | The lantern shines 260 far. Its color is orange, here from 0 to 255. It's a bit stronger than normal, which is 1. |
| 26 | It flickers a little, like fire, and the air around it shines a tiny bit. **`shadows` means: things in this light throw shadows.** She holds it 70 above the ground. |
| 27 | A ghost has a small, green light. It's weaker than normal. |
| 28 | It flickers more. Brrr! And it makes shadows, too. |
| 29 | A firefly is a tiny, yellow light. |
| 30 | It goes almost off and on again. The air shines as much as possible, so you see it where nothing else is. |
| 32–33 | A note for people. Python skips it. |

### Where do things stand?

A shadow starts at the feet. So we say where the feet are, and how wide a thing is on the ground.

```python title="main.py" linenums="34"
SHADOWS = {
    'tree1': {'foot': -56, 'base': .15}, 'tree2': {'foot': -56, 'base': .15},
    'bush': {'foot': -18, 'base': .6}, 'stone': {'foot': -14, 'base': .8},
    'down1': {'foot': -44, 'base': .5}, 'wall': {}}

# Two pieces of an old wall, with a gate between them
```

| Line | What it does |
|---|---|
| 34 | A small dictionary for each picture: |
| 35 | `foot`: a tree touches the ground 56 below its middle. `base`: its trunk is thin, only .15 of the picture. |
| 36 | A bush and a stone are low, and wide on the ground. |
| 37 | The girl has her feet 44 below the middle. The wall fills its whole picture, so there is nothing to say. |
| 39 | A note for people. Python skips it. |

### An old wall

```python title="main.py" linenums="40"
WALLS = ((830, 880), (1090, 880))
```

| Line | What it does |
|---|---|
| 40 | The places of two pieces of wall. Between them is a gate. |

### The helper that moves

```python title="main.py" linenums="43"
class Walker(GameSystem):
    def update(self, dt):
        self.gameworld.parent.move(dt)


Factory.register('Walker', cls=Walker)


class Night(Widget):
    hour = NumericProperty(EVENING)
    sky = ListProperty(NIGHT)
    sun = ListProperty([1, 1])
    sun_length = NumericProperty(2)
    hero = None

    def on_kv_post(self, base_widget):
        self.gameworld = self.ids.gameworld
        self.gameworld.init_gameworld(
            ['position', 'animation', 'walker', 'camera', 'ground',
             'renderer', 'shadow', 'blocker', 'light'], callback=self.start)

    def start(self):
        self.load_pictures()
        self.gameworld.add_state(
            state_name='main', screenmanager_screen='main',
            systems_added=['ground', 'shadow', 'renderer', 'light'])
        self.gameworld.state = 'main'
        self.make_forest()
```

| Line | What it does |
|---|---|
| 43 | Our own helper. KivEnt calls it again and again. |
| 44 | This job is done again and again, many times each second. `dt` is the time since the last time. It's very small, like 0.02 seconds. |
| 45 | Ask the game to move everyone. `dt` is the time that went by. |
| 48 | Tell the kv file about our helper. |
| 51 | This is our game. |
| 52 | **What time is it?** It starts in the evening. |
| 53 | The color of the sky now. The light helper watches it. |
| 54 | Which way do the shadows of the sun fall? The first number is to the right, the second one is up. Here: right and up. |
| 55 | How long are they? 2 is twice as long as the thing is high. |
| 56 | The girl. She isn't there yet. |
| 58 | Kivy calls this when the kv file is read. |
| 59 | Get the game world from the kv file. |
| 60 | Wake up the helpers. In the next line, we tell which ones. |
| 61 | ...these: who knows the places, who swaps the pictures, who walks, who looks, who draws the grass... |
| 62 | ...who draws all the others, who makes the shadows, who knows the walls, and who makes the lights. Then call `start`. |
| 64 | When everything is ready, this happens. |
| 65 | Get the pictures. |
| 66 | A **state** is like a screen of the game. Make one: |
| 67 | its name is `main`, and it shows the screen `main`. |
| 68 | In this screen, you see the grass, the shadows on it, the others, and the light. |
| 69 | "The game is now in the state `main`." From here on, you see something. |
| 70 | Plant the trees, and let everyone in. |

### Get the pictures

```python title="main.py" linenums="72"
    def load_pictures(self):
        world = self.gameworld
        pictures = texture_manager.load_atlas(PICTURES, mag_filter='nearest')
        pictures['wall'] = texture_manager.load_image(WALL, 'nearest')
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
| 72 | Our own piece of code, with a name. |
| 73 | A short name, so we have to type less. |
| 74 | Load all pictures. `nearest` keeps the pixels sharp. |
| 75 | Put the picture of the wall to the others. |
| 76 | Look at every picture, one after the other. |
| 77 | How big is it? |
| 78 | Make a rectangle for it... |
| 79 | ...with the same size and the same name. |
| 80 | Now the animations. Each one has a name, the name of its pictures, and how many there are: |
| 81 | she stands with one picture, and walks with four. |
| 82 | A ghost has four, too. |
| 83 | Make the animation: |
| 84 | the picture `down1`, then `down2`, and so on. |
| 85 | Show each one for 120 thousandths of a second. |

### Put something into the forest

```python title="main.py" linenums="87"
    def make(self, picture, x, y, animation=None, light=None):
        box = {'position': (x, y),
               'renderer': {'texture': picture, 'model_key': picture}}
        if animation:
            box['animation'] = {'name': animation, 'loop': True}
        if light:
            box['light'] = light
        if picture == 'wall':
            box['blocker'] = {'width': 192, 'height': 90, 'front': 66}
        if picture in SHADOWS:
            box['shadow'] = SHADOWS[picture]
        entity_id = self.gameworld.init_entity(box, list(box))
        return self.gameworld.entities[entity_id]
```

| Line | What it does |
|---|---|
| 87 | Tell it which picture you want and where. An animation and a light are extra. |
| 88 | Everything about the new thing goes into a box. First its place... |
| 89 | ...then its picture. |
| 90 | Does it move its legs? |
| 91 | Then the animation goes into the box. `loop` means again and again. |
| 92 | Does it shine? |
| 93 | **Then the light goes into the box. That's all!** Now it carries its light wherever it goes. |
| 94 | Is it a wall? |
| 95 | **Then it stops the light.** A `blocker` is an invisible box, as wide and as high as the wall. Behind it, it stays dark. `front` is how high the side with the bricks is. **A shadow that reaches it climbs up there.** |
| 96 | Did we write down where it stands? |
| 97 | **Then it gets a shadow, with the shape of its picture.** |
| 98 | Make it. You get its number. |
| 99 | Give back the thing with this number. |

### Plant the forest

```python title="main.py" linenums="101"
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
                by_the_wall = abs(x2 - 960) < 300 and abs(y2 - 860) < 110
                if hypot(x2 - 960, y2 - 700) > 170 and not by_the_wall:
                    self.make(lucky.choice((
                        'tree1', 'tree2', 'bush', 'stone')), x2, y2)
```

| Line | What it does |
|---|---|
| 101 | Our own piece of code again. |
| 102 | Luck that is the same every time. So the forest always looks the same. |
| 103 | Go to the right in big steps... |
| 104 | ...and up in big steps. |
| 105 | In every place, make a piece of ground. |
| 106 | It's here... |
| 107 | ...and it's grass. |
| 108 | First the place, then the picture. |
| 109 | Now the trees. Go to the right again... |
| 110 | ...and up. |
| 111 | Move each one a bit, or they stand like soldiers. |
| 112 | Is this place at the wall? `abs` says how far away it is, no matter on which side. |
| 113 | Is it far enough from the middle, where the girl stands? And is no wall there? |
| 114 | Then plant one of these: |
| 115 | a tree, another tree, a bush or a stone. None of them has a light. |

### Build the wall

```python title="main.py" linenums="116"
        for x, y in WALLS:
            self.make('wall', x, y)
```

| Line | What it does |
|---|---|
| 116 | Look at both places... |
| 117 | ...and put a piece of the wall there. |

### Let the lights in

```python title="main.py" linenums="118"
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
| 118 | A list for everyone who flies. |
| 119 | Do this 70 times: |
| 120 | Pick a place. |
| 121 | Make a firefly. |
| 122 | It has only a place and a light. **A light doesn't need a picture.** |
| 123 | Write it into the list: |
| 124 | its place, the middle of its circle, how fast it flies, and how far. |
| 125 | Do this 7 times: |
| 126 | Pick a place. |
| 127 | Make a ghost, with its light. |
| 128 | It flies slower than a firefly, and in a larger circle. |
| 129 | Here she comes, with her lantern! |
| 130 | The place where she wants to go. She is already there. |
| 131 | A clock that starts at 0. |
| 132 | The camera follows her. |
| 133 | And it starts there. |

### Everybody moves

```python title="main.py" linenums="135"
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
| 135 | Our helper calls this again and again. |
| 136 | Is she not here yet? |
| 137 | Then wait. |
| 138 | Our clock ticks. |
| 139 | Look at everyone who flies. `number` counts them: 0, 1, 2... |
| 140 | Where on the circle is it now? The number makes everyone start somewhere else. |
| 141 | Put it there. `.6` makes the circle flat. **The light comes along by itself.** |
| 142 | Now the girl. |
| 143 | How far is it to the right, and how far up? |
| 144 | And how far straight? |
| 145 | If it's more than 5, she walks. If not, she stands. |
| 146 | Is she doing something else now? |
| 147 | Then change it. Only then, or she would start again with every step. |
| 148 | Does she still have to walk? |
| 149 | She walks 220 in a second. How big is this step, compared to the whole way? |
| 150 | Do this step. |

### Walk to your finger

```python title="main.py" linenums="152"
    def on_touch_down(self, touch):
        if super().on_touch_down(touch):
            return True
        self.goal = self.ids.camera.convert_from_screen_to_world(touch.pos)
        return True
```

| Line | What it does |
|---|---|
| 152 | Kivy calls this when you tap or click. |
| 153 | Did you press a button? |
| 154 | The tap is done, and nobody else has to look at it. |
| 155 | The camera has moved, so ask it: which place in the forest is under your finger? |
| 156 | The tap is done, and nobody else has to look at it. |

### Lantern on, lantern off

```python title="main.py" linenums="158"
    def switch_lantern(self):
        self.hero.light.on = not self.hero.light.on
```

| Line | What it does |
|---|---|
| 158 | The button **Lantern** calls this. |
| 159 | `not` turns it around: on becomes off, and off becomes on. |

### Let the time go on

```python title="main.py" linenums="161"
    def change_time(self):
        """Goes on to the next noon, or to the evening. Never backwards."""
        Animation.cancel_all(self, 'hour')
        if self.hour == EVENING:
            # The rest of the night looks the same, so nobody has to wait
            self.hour = MORNING
        goal = NOON if self.hour < NOON else EVENING
        Animation(hour=goal, d=goal - self.hour).start(self)
```

| Line | What it does |
|---|---|
| 161 | The button **Night or day** calls this. |
| 162 | A note about what it does. |
| 163 | Is the time still running? Then stop it. |
| 164 | Is it evening? |
| 165 | A note for people. Python skips it. |
| 166 | Then jump to the morning. It's still dark there, so nobody sees the jump. |
| 167 | Before noon, we go to noon. After that, we go to the evening. |
| 168 | Let the time run. One hour takes one second. |

### The sun and the sky

Everything comes from one number: the hour.

```python title="main.py" linenums="170"
    def on_hour(self, instance, hour):
        for (start, old), (end, new) in zip(SKY, SKY[1:]):
            if start <= hour <= end:
                part = (hour - start) / (end - start)
                self.sky = [a + (b - a) * part for a, b in zip(old, new)]
        # It rises at 6 on the right, and it sets at 18 on the left
        turn = pi * (min(18, max(6, hour)) - 6) / 12
        self.sun = -cos(turn), 1 - 2 * sin(turn)
        self.sun_length = 2 - 1.5 * sin(turn)
```

| Line | What it does |
|---|---|
| 170 | Kivy calls this by itself whenever `hour` changes. |
| 171 | Look at two neighbors in our list: an hour with its color, and the next one. |
| 172 | Is it between these two now? |
| 173 | How much of the way is done? 0 is the start, .5 is the middle, and 1 is the end. |
| 174 | Mix the two colors: this much of the way from the old one to the new one. |
| 175 | A note: 18 is 6 o'clock in the evening. |
| 176 | The way of the sun is half a circle. At 6 it's 0, and at 18 it's `pi`, which is half a circle. Before and after, it waits. |
| 177 | In the morning, the shadows fall to the left and up, so they can climb up a wall. At noon they fall down, and in the evening to the right and up. |
| 178 | In the morning and in the evening they are long: 2. At noon they are short: only .5. |

### The app

The app is the program that you start. It opens the window, and puts the game in it.

```python title="main.py" linenums="181"
class YourAppNameApp(App):
    def build(self):
        Window.clearcolor = (.09, .31, .27, 1)
        return Night()
```

| Line | What it does |
|---|---|
| 181 | The plan of our app. Kivy takes this name without `App`, in small letters, and looks for the file `yourappname.kv`. |
| 182 | Kivy calls this job to build the app. |
| 183 | The color behind everything: dark green. |
| 184 | Make the game, and show it. |

### Go!

These lines are in almost every Python program.

```python title="main.py" linenums="187"
if __name__ == '__main__':
    YourAppNameApp().run()
```

| Line | What it does |
|---|---|
| 187 | "Did somebody start this file?" Then do the next line. |
| 188 | Make the app and run it. The window opens! |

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
            render_system_order: ['light', 'renderer', 'shadow', 'ground']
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
| 29 | What is in front? The first one. The light has to be there, because it makes everything behind it dark. The shadows lie on the ground, and under the things. |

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
        ShadowSystem:
            gameworld: gameworld
            gameview: 'camera'
            zones: ['general']
            sun: root.sun
            sun_length: root.sun_length
        BlockerSystem:
            gameworld: gameworld
            zones: ['general']
        LightSystem:
            gameworld: gameworld
            gameview: 'camera'
            zones: ['general']
            darkness: root.sky
            softness: 1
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
| 43 | **The helper that makes shadows with the shape of a thing.** |
| 44 | A shortcut. Python can now say `self.gameworld`. |
| 45 | It looks through the camera, so the shadows stay with their things. |
| 46 | It looks after the things in the room `general`. |
| 47 | Which way the shadows of the sun fall. It comes from `main.py`. |
| 48 | How long they are. |
| 49 | **The helper that knows what stops the light.** |
| 50 | A shortcut. Python can now say `self.gameworld`. |
| 51 | It looks after the things in the room `general`. |
| 52 | **The helper that makes night and lights.** |
| 53 | A shortcut. Python can now say `self.gameworld`. |
| 54 | It looks through the camera, so the lights stay with their things. |
| 55 | It looks after the things in the room `general`. |
| 56 | The color of the night is `sky` from `main.py`. When `sky` changes, the night changes. |
| 57 | The shadows behind the wall get softer the farther away they are. 0 is sharp, and 1 is very soft. |

### The pages

A game can have pages: a menu, the game, the end. This helper shows the right one.

```yaml title="yourappname.kv" linenums="58"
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
| 58 | Make the helper that shows the pages. |
| 59 | The game world finds the screens with this name. |
| 60 | As big as the thing it is in. |
| 61 | A shortcut. Python can now say `self.gameworld`. |
| 62 | One page. |
| 63 | The name of the page. It's the same name as in `screenmanager_screen='main'`. |
| 64 | Puts the buttons next to each other. |
| 65 | As wide as the window, and high enough for a finger. |
| 66 | A button that you can press. |
| 67 | The word on the first button. |
| 68 | When you press it, call `switch_lantern` in `main.py`. |
| 69 | A button that you can press. |
| 70 | The word on the second button. |
| 71 | When you press it, call `change_time` in `main.py`. |

The guide [Night and lights](../guides/lighting.md) explains every word that a light knows, and [Shadows](../guides/shadows.md) does the same for shadows.

## Now play with it!

Change one thing, save the file, run the game again, and look.

**A magic lantern.** In line 25 of `main.py`, change the color to `(200, 80, 255)`. Now it's purple.

**A red night.** In line 19 of `main.py`, change the numbers to `(.3, .02, .02)`.

**Fireflies everywhere.** In line 119 of `main.py`, change `70` to `700`. There is room for 1000 things in this forest: `zones` in the kv file says so.

**A long evening.** In line 178 of `main.py`, change the first number from `2` to `4`. Now the shadows are very long when the sun is low.

**A violet sunset.** In line 22 of `main.py`, change `(1, .66, .4)` to `(.8, .5, 1)`.

**Close the gate.** In line 40 of `main.py`, change `1090` to `1022`. Now no light comes through.
