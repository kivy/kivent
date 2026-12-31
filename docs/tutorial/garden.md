---
title: "The garden of the ghosts"
description: Ghosts find their way through a garden of hedges to a girl. How path finding works, for one ghost or a thousand.
---

<!-- Written by scripts/lessons/write.py. Change scripts/lessons/pages/tutorial/garden.md instead. -->

# 21. The garden of the ghosts

**The ghosts know every way through the hedges. How long can you run?**

![A girl runs through a garden of hedges, and many ghosts find their way to her. Then small arrows on the floor show how they do it](../images/tutorial/garden.gif){ .game }

## Play it

1. Type this:

    ```bash
    cd examples/23_ghost_garden
    python main.py
    ```

2. Click somewhere. She runs there, and the ghosts come after her.
3. Press **Signs**. Now you see what the ghosts see.
4. Press **Click: run**, and click on the grass. A hedge grows there! Click on it again, and it's gone.
5. Press **+100 ghosts** a few times.

## The idea

Think of a big forest where you look for the ice cream shop. On every corner is a **sign**: "Ice cream, this way". You don't need a map. You only read the next sign.

That's how the ghosts do it. The floor is cut into squares, and each square has a sign that points to the girl. When she comes to another square, all signs are written again.

The best thing: the signs are only written **once for everybody**. So it doesn't matter much if 20 ghosts read them, or 1000.

Open the file in your editor, and read along. The numbers next to the code are the same as the numbers there.

[Is this your first code? Read this first.](reading_code.md)

## The code: `main.py`

This file says what the game **does**.

### Get the tools

Python doesn't know how to make games. So first, we fetch tools that other people made. `import` means "go and get it".

```python title="main.py" linenums="1"
from math import atan2, hypot
from os.path import abspath, dirname, join
from random import choice, uniform

import kivent_core
import kivent_paths
from kivent_core.managers.resource_managers import texture_manager
from kivent_core.systems.gamesystem import GameSystem
from kivy.app import App
from kivy.factory import Factory
from kivy.properties import BooleanProperty, NumericProperty
from kivy.uix.widget import Widget
```

| Line | What it does |
|---|---|
| 1 | `atan2` tells how much an arrow is turned, and `hypot` how far away something is. |
| 2 | Tools to find files on your computer. |
| 3 | `choice` picks one thing out of many, and `uniform` a number between two others. |
| 5 | Get **KivEnt**. This one line also tells Kivy about all of KivEnt's helpers. |
| 6 | The helper that finds the way. Loading it is enough: now the kv file knows `PathSystem`. |
| 7 | `texture_manager` looks after all the pictures. |
| 8 | `GameSystem` is an empty helper. You can build your own helper on top of it. |
| 9 | `App` is an empty app. We build our game on top of it. |
| 10 | `Factory` is a list of names. We put our own helper on it, so the kv file can find it. |
| 11 | Switches and numbers that the kv file can watch. |
| 12 | A `Widget` is an empty thing on the screen. Our game will be one. |

### The pictures

```python title="main.py" linenums="14"
HERE = dirname(abspath(__file__))
FOREST = join(dirname(HERE), '19_gem_forest', 'assets', 'forest.atlas')
SIGN = join(HERE, 'assets', 'sign.png')
```

| Line | What it does |
|---|---|
| 14 | The folder of this file. |
| 15 | The girl, the ghosts, the grass and the bushes come from the gem forest. |
| 16 | A small arrow. It points to the right. |

### The garden

You can draw your own garden here. It's only letters!

```python title="main.py" linenums="18"
# x is a hedge, and G is where the girl starts
GARDEN = '''
xxxxxxxxxxxxxxxxxxxxxxxxxxxxxx
x............xx..............x
x..xxxx..xx......xx..xxxxx...x
x..x......x..xx..x.......x...x
x..x..xx..x...x..x..xxx..x...x
x.....x...xx..x.....x........x
xxx..xx.......x..xx.x..xx.xx.x
x.......xxx......x.....x...x.x
x..xx.....x..xx..x..xx.x.x.x.x
x...x.xx.....x......x....x...x
x.x.x..x..x....G..x...xxxx.x.x
x.x.xx.x..x..xx..xx.x......x.x
x.x........x..x.....x..xx..x.x
x.xxx..xx..x..x..xx.x...x....x
x......x.........x..xx..x.xx.x
x..xx..x..xxx..x.....x....x..x
x...x.......x..xx..x.x.xx.x..x
x.x.xxxx.x..x......x....x....x
x........x.....xx....x.......x
xxxxxxxxxxxxxxxxxxxxxxxxxxxxxx
'''.split()
ROWS, COLUMNS = len(GARDEN), len(GARDEN[0])
SQUARE = 48
WIDTH, HEIGHT = COLUMNS * SQUARE, ROWS * SQUARE
```

| Line | What it does |
|---|---|
| 18 | A note for people. Python skips it. |
| 19–39 | Here the garden starts. You look at it from above. |
| 40 | `split` cuts it into lines. Now we have a list with 20 lines. |
| 41 | Count the lines, and the letters in the first line: 20 rows and 30 columns. |
| 42 | Each letter is a square of the floor, 48 wide and 48 high. |
| 43 | So the whole garden is 1440 wide and 960 high. |

### How they walk

```python title="main.py" linenums="45"
GIRL = {'speed': 170, 'radius': 14, 'foot': -44}
GHOST = {'radius': 13, 'foot': -16}
```

| Line | What it does |
|---|---|
| 45 | She walks 170 far in a second. She needs 14 of space to each side. Her feet are 44 below the middle of her picture. |
| 46 | Ghosts are smaller. They get their speed later, because each one is different. |

### The rules of the game

```python title="main.py" linenums="49"
class Rules(GameSystem):
    def update(self, dt):
        self.gameworld.parent.play(dt)


Factory.register('Rules', cls=Rules)
```

| Line | What it does |
|---|---|
| 49 | A tiny system of our own. |
| 50 | KivEnt calls this in every step of the game. |
| 51 | In every step, call `play` of our garden. It's further down. |
| 54 | Tell Kivy the name of our helper. Now the kv file can use `Rules`. |

### This is our game

```python title="main.py" linenums="57"
class Garden(Widget):
    time = NumericProperty(0)
    best = NumericProperty(0)
    count = NumericProperty(0)
    planting = BooleanProperty(False)
    show_signs = BooleanProperty(False)
    girl = None

    def on_kv_post(self, base_widget):
        self.gameworld = self.ids.gameworld
        self.gameworld.init_gameworld(
            ['position', 'rotate', 'animation', 'girl_path', 'ghost_path',
             'rules', 'camera', 'ground', 'signs', 'renderer'],
            callback=self.start)

    def start(self):
        self.girl_path = self.ids.girl_path
        self.ghost_path = self.ids.ghost_path
        self.gameworld.add_state(
            state_name='main', screenmanager_screen='main',
            systems_added=['ground', 'signs', 'renderer'])
        self.gameworld.state = 'main'
        self.load_pictures()
        self.build_garden()
        self.ids.camera.fbind('camera_scale', self.look_at_garden)
        self.look_at_garden()

    def load_pictures(self):
        world = self.gameworld
        texture_manager.load_image(SIGN)
        pictures = texture_manager.load_atlas(FOREST, mag_filter='nearest')
        for name in [*pictures, 'sign']:
            width, height = texture_manager.get_size_by_name(name)
            if name.startswith('ghost'):
                width, height = width / 2, height / 2
            elif name == 'bush':
                width, height = width * 1.2, height * 1.2
            world.model_manager.load_textured_rectangle(
                'vertex_format_4f', width, height, name, name)
        for name, picture, count in (
                ('stand', 'down', 1), ('down', 'down', 4), ('up', 'up', 4),
                ('side', 'side', 4), ('float', 'ghost', 4)):
            world.animation_manager.load_animation(name, count, [
                {'texture': f'{picture}{n}', 'model': f'{picture}{n}',
                 'duration': 120} for n in range(1, count + 1)])
```

| Line | What it does |
|---|---|
| 57 | One big widget for everything. |
| 58 | For how many seconds did nobody catch her? |
| 59 | The longest time so far. |
| 60 | How many ghosts are there? |
| 61 | What does a click do? `False`: she runs there. `True`: a hedge grows there. |
| 62 | Can you see the signs on the floor? |
| 63 | There's no girl yet. |
| 65 | Kivy calls this when the kv file is ready. |
| 66 | Give the game world a short name. |
| 67 | Wake up the helpers. In the next line, we tell which ones. |
| 68 | ...these: who knows the places, who turns things, who swaps the pictures, who finds the way for the girl, who finds it for the ghosts... |
| 69 | ...the rules, who looks, who draws the floor, who draws the signs, and who draws the rest. |
| 70 | Then call `start`. |
| 72 | The game world is ready. Now we fill it. |
| 73 | Give the two path finders short names. This one is for the girl... |
| 74 | ...and this one for all the ghosts. **There are two, because they want to go to two different places.** |
| 75 | Make a screen for the game: |
| 76 | it is called `main`, and it uses the screen `main` of the kv file. |
| 77 | In this screen, you see the floor, the signs on it, and the things. |
| 78 | "The game is now in the state `main`." From here on, you see something. |
| 79 | Get all pictures ready. |
| 80 | Plant the garden. |
| 81 | When you make the window bigger, look at the garden again. |
| 82 | Look at it now, too. |
| 84 | This loads all pictures. |
| 85 | A short name, so we type less. |
| 86 | Load the arrow. |
| 87 | Load the forest. `nearest` keeps the pixels sharp. |
| 88 | Take every picture, and the arrow too. |
| 89 | How big is it? |
| 90 | Is it a ghost? |
| 91 | Then make it half as big, so it fits between the hedges. |
| 92 | Is it a bush? |
| 93 | Then make it a bit bigger, so the bushes touch, and we have a hedge. |
| 94 | Make a shape for the picture: |
| 95 | a rectangle that is as big as this, with the picture on it. |
| 96 | These are our moving pictures: their name, which pictures they use, and how many. |
| 97 | She stands, walks down, walks up... |
| 98 | ...and walks to the side. A ghost only floats. |
| 99 | Make the moving picture. It is a list: |
| 100 | `down1`, `down2`, `down3`, `down4`... |
| 101 | Each picture stays for 120 milliseconds. |

### Put something into the garden

```python title="main.py" linenums="103"
    def make(self, picture, x, y, renderer='renderer', **more):
        box = {'position': (x, y), **more,
               renderer: {'texture': picture, 'model_key': picture}}
        # An animation needs a picture that is already there
        order = sorted(box, key=lambda name: name == 'animation')
        entity_id = self.gameworld.init_entity(box, order)
        return self.gameworld.entities[entity_id]
```

| Line | What it does |
|---|---|
| 103 | Tell it which picture you want, where, and who draws it. `**more` is everything else that this thing can do. |
| 104 | Everything about the new thing goes into a box. First its place, then the rest. |
| 105–106 | Then its picture. |
| 107 | Make the parts in this order: everything as it is in the box, but the animation last. |
| 108 | Make it. We get its number. |
| 109 | Give the finished thing back. |

### Plant the garden

```python title="main.py" linenums="111"
    def build_garden(self):
        for x in range(240, WIDTH + 240, 480):
            for y in range(240, HEIGHT + 240, 480):
                self.make('grass', x, y, 'ground')
        self.hedges, self.free, self.signs, self.ghosts = {}, set(), [], []
        for row, line in enumerate(reversed(GARDEN)):
            for column, letter in enumerate(line):
                x, y = (column + .5) * SQUARE, (row + .5) * SQUARE
                self.signs.append(self.make('sign', x, y, 'signs', rotate=0))
                self.free.add((column, row))
                if letter == 'x':
                    self.plant(column, row)
                elif letter == 'G':
                    self.girl_path.goal = x, y
        x, y = self.girl_path.goal
        self.girl = self.make(
            'down1', x, y - GIRL['foot'], girl_path=GIRL,
            animation={'name': 'stand', 'loop': True})
        self.ghost_path.target = self.girl.entity_id
        self.ghost_path.target_foot = GIRL['foot']
        self.ghost_path.fbind('written', self.turn_signs)
        self.add_ghosts(20)
        self.turn_signs()
```

| Line | What it does |
|---|---|
| 111 | This plants everything. |
| 112 | A piece of grass is 480 wide. So go to the right in big steps... |
| 113 | ...and up in big steps... |
| 114 | ...and lay grass everywhere. `ground` draws it, so it's below everything else. |
| 115 | Four lists: where hedges are, which squares are free, all signs, and all ghosts. |
| 116 | Take each line. We start with the last one, because in a game, 0 is at the bottom. |
| 117 | Take each letter of this line. |
| 118 | Where is the middle of this square? `.5` is half a square. |
| 119 | Every square gets a sign. We turn it later. |
| 120 | The square is free again. |
| 121 | Is the letter an x? |
| 122 | Then plant a hedge. |
| 123 | Is it a G? |
| 124 | Then she runs there. **She finds the way by herself.** |
| 125 | Go to this place. |
| 126 | Make the girl there. |
| 127 | Her **feet** are on the square, so her middle is higher up. `girl_path` lets her walk. |
| 128 | She stands still. |
| 129 | **This is the whole trick: the ghosts follow the girl.** We only say who she is. |
| 130 | They go to her feet, and not to her belly. |
| 131 | When the signs get new arrows, call `turn_signs`. |
| 132 | Here come 20 ghosts! |
| 133 | Show them, or hide them. |

### A hedge comes or goes

```python title="main.py" linenums="135"
    def plant(self, column, row):
        x, y = (column + .5) * SQUARE, (row + .5) * SQUARE
        wall = (column, row) in self.free
        if wall:
            self.free.remove((column, row))
            self.hedges[column, row] = self.make('bush', x, y).entity_id
        else:
            self.free.add((column, row))
            self.gameworld.remove_entity(self.hedges.pop((column, row)))
        for path in self.girl_path, self.ghost_path:
            path.set_wall(x, y, wall)
```

| Line | What it does |
|---|---|
| 135 | This plants a hedge, or takes it away. |
| 136 | Where is the middle of this square? `.5` is half a square. |
| 137 | Is this square free? Then we want a wall there. |
| 138 | If we want one: |
| 139 | The square isn't free any more. |
| 140 | Plant a bush, and remember its number. |
| 141 | If not: |
| 142 | The square is free again. |
| 143 | Take the bush out of the game. |
| 144 | Tell both path finders: |
| 145 | here is a wall now, or here is none. **A picture of a bush alone stops nobody.** |

### The ghosts come

```python title="main.py" linenums="147"
    def far_away(self):
        girl_x, girl_y = self.girl_path.goal
        far = []
        for column, row in self.free:
            x, y = (column + .5) * SQUARE, (row + .5) * SQUARE
            if hypot(x - girl_x, y - girl_y) > 9 * SQUARE:
                far.append((x, y - GHOST['foot']))
        return far

    def add_ghosts(self, count):
        places = self.far_away()
        for _ in range(count):
            ghost = self.make(
                'ghost1', *choice(places),
                ghost_path={'speed': uniform(55, 95), **GHOST},
                animation={'name': 'float', 'loop': True})
            self.ghosts.append(ghost.entity_id)
        self.count = len(self.ghosts)

    def remove_ghosts(self, count):
        for _ in range(min(count, len(self.ghosts))):
            self.gameworld.remove_entity(self.ghosts.pop())
        self.count = len(self.ghosts)
```

| Line | What it does |
|---|---|
| 147 | This finds good places for ghosts. |
| 148 | Where is the girl going? |
| 149 | An empty list for the places. |
| 150 | Look at each free square. |
| 151 | Where is the middle of this square? `.5` is half a square. |
| 152 | Is it more than 9 squares away from her? |
| 153 | Then it's a good place. |
| 154 | Give all good places back. |
| 156 | This makes new ghosts. |
| 157 | Find the good places. |
| 158 | Do this for each ghost: |
| 159 | Make a ghost... |
| 160 | ...at one of the good places. |
| 161 | **This lets it find its way.** Some are slow, and some are fast. |
| 162 | It floats. |
| 163 | Remember its number. |
| 164 | Count the ghosts, for the text at the top. |
| 166 | This sends ghosts away. |
| 167 | Not more than there are. |
| 168 | Take the last one from the list, and out of the game. |
| 169 | Count the ghosts, for the text at the top. |

### In every step

```python title="main.py" linenums="171"
    def play(self, dt):
        if self.girl is None:
            return
        self.time += dt
        if self.ghost_path.arrived and self.time > 1:
            self.caught()
        right, up = self.girl.girl_path.velocity
        if hypot(right, up) < 20:
            name = 'stand'
        elif abs(up) > abs(right):
            name = 'up' if up > 0 else 'down'
        else:
            name = 'side'
        if name != self.girl.animation.animation:
            self.girl.animation.animation = name

    def caught(self):
        self.best = max(self.best, self.time)
        self.time = 0
        places = self.far_away()
        for ghost in self.ghosts:
            self.gameworld.entities[ghost].position.pos = choice(places)
```

| Line | What it does |
|---|---|
| 171 | This happens about 60 times in a second. |
| 172 | Is the girl not there yet? |
| 173 | Then wait. |
| 174 | A bit of time has passed. |
| 175 | Has a ghost arrived at her? In the first second, nobody can catch her. |
| 176 | Oh no! |
| 177 | How fast does she walk to the right, and how fast up? |
| 178 | Almost not at all? |
| 179 | Then she stands. |
| 180 | More up or down than to the side? |
| 181 | Then show her back, or her face. |
| 182 | If not: |
| 183 | If not, she walks to the side. |
| 184 | Is this a new one? |
| 185 | Then change it. |
| 187 | A ghost has her. |
| 188 | Was this the longest time? Then remember it. |
| 189 | The clock starts again. |
| 190 | Find the good places. |
| 191 | And every ghost... |
| 192 | ...has to go back, far away. |

### The signs on the floor

```python title="main.py" linenums="194"
    def on_show_signs(self, instance, value):
        self.turn_signs()

    def turn_signs(self, *args):
        for sign in self.signs:
            way = self.ghost_path.sign_at(*sign.position.pos)
            sign.signs.render = self.show_signs and way not in (None, (0, 0))
            if way is not None:
                sign.rotate.r = atan2(way[1], way[0])
```

| Line | What it does |
|---|---|
| 194 | Kivy calls this when you press **Signs**. |
| 195 | Show them, or hide them. |
| 197 | This turns all arrows. |
| 198 | Take each sign. |
| 199 | **Ask: which way do the ghosts go from here?** |
| 200 | Show it only if you want to see signs. `None` means there's no way from here, and `0, 0` is where the girl is. |
| 201 | If there is a way: |
| 202 | Turn the arrow, so it points there. |

### Look at the garden

```python title="main.py" linenums="204"
    def look_at_garden(self, *args):
        camera = self.ids.camera
        lower = (self.ids.buttons.height - self.ids.score.height) / 2
        camera.look_at((WIDTH / 2, HEIGHT / 2 - lower * camera.camera_scale))
```

| Line | What it does |
|---|---|
| 204 | This puts the garden into the middle of the window. |
| 205 | Get the camera. |
| 206 | The buttons at the bottom are higher than the text at the top. So look a bit lower. |
| 207 | Look at the middle of the garden. |

### You click

```python title="main.py" linenums="209"
    def on_touch_down(self, touch):
        if super().on_touch_down(touch):
            return True
        x, y = self.ids.camera.convert_from_screen_to_world(touch.pos)
        column, row = int(x // SQUARE), int(y // SQUARE)
        inside = 0 < column < COLUMNS - 1 and 0 < row < ROWS - 1
        if self.planting and inside:
            self.plant(column, row)
        elif (column, row) in self.free:
            self.girl_path.goal = x, y
        return True
```

| Line | What it does |
|---|---|
| 209 | You click or tap somewhere. |
| 210 | Was it a button? |
| 211 | Then we are done with this click. |
| 212 | Where in the garden is this? |
| 213 | On which square? `//` counts how many whole squares fit. |
| 214 | Is it inside? The hedge around the garden has to stay. |
| 215 | Do you want to plant? |
| 216 | Then plant a hedge. |
| 217 | If not, is the square free? |
| 218 | Then she runs there. **She finds the way by herself.** |
| 219 | Then we are done with this click. |

### Move it with your finger

```python title="main.py" linenums="221"
    def on_touch_move(self, touch):
        return False if self.planting else self.on_touch_down(touch)
```

| Line | What it does |
|---|---|
| 221 | You move your finger, or the mouse. |
| 222 | She follows your finger. But hedges only grow when you click. |

### The app

The app is the program that you start. It opens the window, and puts the game in it.

```python title="main.py" linenums="225"
class YourAppNameApp(App):
    def build(self):
        return Garden()
```

| Line | What it does |
|---|---|
| 225 | The plan of our app. Kivy takes this name without `App`, in small letters, and looks for the file `yourappname.kv`. |
| 226 | Kivy calls this job to build the app. |
| 227 | Our game is the garden. |

### Go!

These lines are in almost every Python program.

```python title="main.py" linenums="230"
if __name__ == '__main__':
    YourAppNameApp().run()
```

| Line | What it does |
|---|---|
| 230 | "Did somebody start this file?" Then do the next line. |
| 231 | Make the app and run it. The window opens! |

## The code: `yourappname.kv`

This file says how things **look**.

### The world and its systems

```yaml title="yourappname.kv" linenums="1"
<Garden>:
```

| Line | What it does |
|---|---|
| 1 | What our garden is made of. |

### The game world

This is the big box. All the helpers live in it.

```yaml title="yourappname.kv" linenums="2"
    GameWorld:
        id: gameworld
        gamescreenmanager: screens
        size_of_gameworld: 100 * 1024
        system_count: 12
        zones: {'general': 4000}
```

| Line | What it does |
|---|---|
| 2 | Make the game world. |
| 3 | Its name in this file. |
| 4 | The helper that shows the pages. It's further down. |
| 5 | How much memory the game may use: 100 MB. |
| 6 | There are not more than 12 systems. |
| 7 | Space for 4000 things. That's enough for many ghosts. |

### Helper: where is it?

Every helper gets a name, and a room to look after.

```yaml title="yourappname.kv" linenums="8"
        PositionSystem2D:
            gameworld: gameworld
            zones: ['general']
```

| Line | What it does |
|---|---|
| 8 | Make the helper that knows where things are. |
| 9 | It works for our game world. |
| 10 | It looks after the things in the room `general`. |

### Helper: which way does it point?

```yaml title="yourappname.kv" linenums="11"
        RotateSystem2D:
            gameworld: gameworld
            zones: ['general']
```

| Line | What it does |
|---|---|
| 11 | Make the helper that knows which way things point. |
| 12 | It works for our game world. |
| 13 | It looks after the things in the room `general`. |

### Helper: play the animation

```yaml title="yourappname.kv" linenums="14"
        AnimationSystem:
            system_names: ['animation', 'renderer']
            gameworld: gameworld
            zones: ['general']
```

| Line | What it does |
|---|---|
| 14 | Make the helper that swaps the pictures for us. |
| 15 | It swaps the pictures that the `renderer` draws. |
| 16 | It works for our game world. |
| 17 | It looks after the things in the room `general`. |

### Two path finders

```yaml title="yourappname.kv" linenums="18"
        PathSystem:
            id: girl_path
            system_id: 'girl_path'
            system_names: ['girl_path', 'position']
            gameworld: gameworld
            zones: ['general']
            square: 48
            map_size: 1440, 960
        PathSystem:
            id: ghost_path
            system_id: 'ghost_path'
            system_names: ['ghost_path', 'position']
            gameworld: gameworld
            zones: ['general']
            square: 48
            map_size: 1440, 960
            near: 12
```

| Line | What it does |
|---|---|
| 18 | A path finder. The first one is for the girl, and the second one for the ghosts. |
| 19 | Our name for it, so `main.py` can find it. |
| 20 | Its name in the game. |
| 21 | It needs its own part of the girl, and her place. Its own name comes first. |
| 22 | A shortcut. Python can now say `self.gameworld`. |
| 23 | It looks after the things in the room `general`. |
| 24 | How big a square of the floor is. It's the same number as `SQUARE` in `main.py`. |
| 25 | How big the garden is. |
| 26–28 | A path finder. The first one is for the girl, and the second one for the ghosts. |
| 29 | The same for the ghosts. |
| 30 | A shortcut. Python can now say `self.gameworld`. |
| 31 | It looks after the things in the room `general`. |
| 32 | How big a square of the floor is. It's the same number as `SQUARE` in `main.py`. |
| 33 | How big the garden is. |
| 34 | A ghost has arrived when it is very close to her. |

### The rules and the camera

```yaml title="yourappname.kv" linenums="35"
        Rules:
            system_id: 'rules'
            gameworld: gameworld
            updateable: True
            do_components: False
```

| Line | What it does |
|---|---|
| 35 | Our own small system. |
| 36 | Its name in the game. |
| 37 | A shortcut. Python can now say `self.gameworld`. |
| 38 | Call it in every step. |
| 39 | Nothing in the game has a part of it. |

### Helper: the camera

The world is big, and the camera sees one part of it.

```yaml title="yourappname.kv" linenums="40"
        GameView:
            id: camera
            system_id: 'camera'
            gameworld: gameworld
            size: root.size
            window_size: root.size
            camera_scale: max(1440 / max(1, root.width), 960 / max(1, root.height - score.height - buttons.height))
            do_scroll_lock: False
            do_scroll: False
            touch_pass_through: True
            render_system_order: ['renderer', 'signs', 'ground']
```

| Line | What it does |
|---|---|
| 40 | Make a camera. |
| 41 | Our name for it. |
| 42 | Its name is `camera`. Python uses this name too. |
| 43 | It works for our game world. |
| 44 | The picture of the camera is as big as the game. |
| 45 | And so is the window. If you forget this line, you only see a small corner of the world! |
| 46 | Go so far away that the whole garden fits between the text and the buttons. |
| 47 | The camera may look over the edge. |
| 48 | Your finger doesn't move the camera. |
| 49 | The camera leaves your clicks to us. |
| 50 | The first one is in front: the things, then the signs, then the grass. |

### Helper: draw it!

This one puts the pictures on the screen.

```yaml title="yourappname.kv" linenums="51"
        Renderer:
            system_id: 'ground'
            system_names: ['ground', 'position']
            gameworld: gameworld
            gameview: 'camera'
            zones: ['general']
            shader_source: '../assets/glsl/positionshader.glsl'
```

| Line | What it does |
|---|---|
| 51 | Make the helper that draws. |
| 52 | Its name is `ground`. Python uses this name too. |
| 53 | It needs a picture and a place. |
| 54 | It works for our game world. |
| 55 | It draws what the camera sees. |
| 56 | It looks after the things in the room `general`. |
| 57 | Use `positionshader.glsl`. That is a **shader**: a little program for the graphics card that puts the dots on the screen. You don't have to change it. |

### Helper: draw it, also when it is turned!

```yaml title="yourappname.kv" linenums="58"
        RotateRenderer:
            system_id: 'signs'
            system_names: ['signs', 'position', 'rotate']
            gameworld: gameworld
            gameview: 'camera'
            zones: ['general']
            shader_source: '../assets/glsl/positionrotateshader.glsl'
```

| Line | What it does |
|---|---|
| 58 | Make the helper that draws things that can turn. |
| 59 | Its name is `signs`. Python uses this name too. |
| 60 | It needs a picture, a place, and how much it is turned. |
| 61 | It works for our game world. |
| 62 | It draws what the camera sees. |
| 63 | It looks after the things in the room `general`. |
| 64 | Use `positionrotateshader.glsl`. That is a **shader**: a little program for the graphics card that puts the dots on the screen. You don't have to change it. |

### Helper: draw it!

This one puts the pictures on the screen.

```yaml title="yourappname.kv" linenums="65"
        Renderer:
            gameworld: gameworld
            gameview: 'camera'
            zones: ['general']
            y_sort: True
            shader_source: '../assets/glsl/positionshader.glsl'
```

| Line | What it does |
|---|---|
| 65 | Make the helper that draws. |
| 66 | It works for our game world. |
| 67 | It draws what the camera sees. |
| 68 | It looks after the things in the room `general`. |
| 69 | **Who stands further down is in front.** So she can walk behind a hedge. |
| 70 | Use `positionshader.glsl`. That is a **shader**: a little program for the graphics card that puts the dots on the screen. You don't have to change it. |

### The pages

A game can have pages: a menu, the game, the end. This helper shows the right one.

```yaml title="yourappname.kv" linenums="71"
    GameScreenManager:
        id: screens
        size: root.size
        gameworld: gameworld
        GameScreen:
            name: 'main'
```

| Line | What it does |
|---|---|
| 71 | Make the helper that shows the pages. |
| 72 | Our name for the helper that shows the pages. |
| 73 | As big as the thing it is in. |
| 74 | A shortcut. Python can now say `self.gameworld`. |
| 75 | One page. |
| 76 | The name of the page. It's the same name as in `screenmanager_screen='main'`. |

### The text and the buttons

```yaml title="yourappname.kv" linenums="77"
    Label:
        id: score
        size: root.width, '34sp'
        top: root.height
        text: f'Not caught for {root.time:.0f} s     Best: {root.best:.0f} s     {root.count} ghosts'
    BoxLayout:
        id: buttons
        size: root.width, '50sp'
        Button:
            text: '+100 ghosts'
            on_press: root.add_ghosts(100)
        Button:
            text: '-100 ghosts'
            on_press: root.remove_ghosts(100)
        Button:
            text: 'Click: hedges' if root.planting else 'Click: run'
            on_press: root.planting = not root.planting
        Button:
            text: 'Signs: on' if root.show_signs else 'Signs: off'
            on_press: root.show_signs = not root.show_signs
```

| Line | What it does |
|---|---|
| 77 | A `Label` shows words. |
| 78 | Our name for it. |
| 79 | As wide as the window, and 34 high. |
| 80 | At the top. |
| 81 | It changes by itself when the numbers change. `:.0f` leaves out everything after the point. |
| 82 | Puts the buttons next to each other. |
| 83 | Our name for the row of buttons. |
| 84 | As wide as the window, and 50 high. |
| 85 | A button that you can press. |
| 86 | What the button says. |
| 87 | 100 more ghosts! |
| 88 | A button that you can press. |
| 89 | What the button says. |
| 90 | 100 ghosts go away. |
| 91 | A button that you can press. |
| 92 | It says what a click does now. |
| 93 | `not` turns yes into no, and no into yes. |
| 94 | A button that you can press. |
| 95 | It says if you can see the signs. |
| 96 | Show them, or hide them. |

The guide [Finding the way](../guides/paths.md) explains every word that a path finder knows.

## Now play with it!

Change one thing, save the file, run the game again, and look.

**Your own garden.** Change some letters in line 19 of `main.py` and the lines below it. Every line needs 30 letters, and you need one `G`.

**Fast ghosts.** In line 161 of `main.py`, change `uniform(55, 95)` to `uniform(150, 200)`. Run!

**They run away from her... or do they?** Delete line 129 of `main.py`. Now all ghosts go to the corner at the bottom left, because that's place `0, 0`. But a hedge is there! So there's no way, and they wait.

**Tiny ghosts.** In line 46 of `main.py`, change `13` to `4`. Now they walk through each other, because they need less space.
