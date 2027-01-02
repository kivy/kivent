---
title: "The jumping hero"
description: Run, jump, walk up hills and climb planks. How to make a platform game with a level that you draw with letters.
---

<!-- Written by scripts/lessons/write.py. Change scripts/lessons/pages/tutorial/jumping.md instead. -->

# 22. The jumping hero

**A forest full of gems. Can you get them all, and find the flag?**

![A girl runs over a hill, jumps over a hole, climbs planks, and takes blue gems](../images/tutorial/jumping.gif){ .game }

## Play it

1. Type this:

    ```bash
    cd examples/24_jumping_hero
    python main.py
    ```

2. Run with the **arrow keys**. Jump with the **space bar**. Or use the buttons.
3. Tap the space bar for a small jump. **Hold** it for a high one.
4. Jump through a plank from below. Then press **down** and the space bar together, and you fall through it.

## The idea

The level is a **text file**! Open `assets/level.txt` in your editor. You see the whole level, drawn with letters:

```
................===.....
...../##\........==.....
..../####\..............
#############...########
```

| Letter | What it is |
|---|---|
| `#` | The ground, or a wall |
| `/` and `\` | A slope |
| `=` | A plank: jump through it from below, and stand on it |
| `*` | A gem |
| `F` | The flag |
| `.` | Nothing |

We give this to the **hero system**, and it does the hard part: it moves the girl, and stops her where the ground is. We only say what **you** want: left, right, or jump.

Open the file `main.py` in your editor, and read along. The numbers next to the code are the same as the numbers there.

[Is this your first code? Read this first.](reading_code.md)

## The code: `main.py`

This file says what the game **does**.

### Get the tools

Python doesn't know how to make games. So first, we fetch tools that other people made. `import` means "go and get it".

```python title="main.py" linenums="1"
from os.path import abspath, dirname, join

import kivent_core
import kivent_platformer
from kivent_core.managers.resource_managers import texture_manager
from kivent_core.systems.gamesystem import GameSystem
from kivy.app import App
from kivy.core.window import Window
from kivy.factory import Factory
from kivy.properties import NumericProperty, StringProperty
from kivy.uix.widget import Widget
```

| Line | What it does |
|---|---|
| 1 | Tools to find files on your computer. |
| 3 | Get **KivEnt**. This one line also tells Kivy about all of KivEnt's helpers. |
| 4 | The helper for heroes. Loading it is enough: now the kv file knows `HeroSystem`. |
| 5 | `texture_manager` looks after all the pictures. |
| 6 | `GameSystem` is an empty helper. You can build your own helper on top of it. |
| 7 | `App` is an empty app. We build our game on top of it. |
| 8 | The window. It tells us which keys you press. |
| 9 | `Factory` is a list of names. We put our own helper on it, so the kv file can find it. |
| 10 | Numbers and words that the kv file can watch. |
| 11 | A `Widget` is an empty thing on the screen. Our game will be one. |

### The level

```python title="main.py" linenums="13"
HERE = dirname(abspath(__file__))
FOREST = join(dirname(HERE), '18_haunted_forest', 'assets')
GEMS = join(dirname(HERE), '19_gem_forest', 'assets')

# The first line of the file is the sky, so we turn the lines around
with open(join(HERE, 'assets', 'level.txt')) as file:
    LEVEL = file.read().split()[::-1]
SQUARE = 48
WIDTH, HEIGHT = len(LEVEL[0]) * SQUARE, len(LEVEL) * SQUARE
KINDS = {'#': 'wall', '/': 'up', '\\': 'down', '=': 'plank'}
VIEW = 576
```

| Line | What it does |
|---|---|
| 13 | The folder of this file. |
| 14 | The girl and the trees come from the haunted forest. |
| 15–17 | The sound of the gems comes from the gem forest. |
| 18 | Open the file with the level. |
| 19 | Read it, and cut it into lines. `[::-1]` turns them around, because in a game, 0 is at the bottom. |
| 20 | Each letter is a square, 48 wide and 48 high. |
| 21 | So this is how big the level is. |
| 22 | What do the letters mean? A wall, two kinds of slopes, and a plank. (`'\\'` is only one `\`.) |
| 23 | How much of the level you see from below to above. |

### How she is

```python title="main.py" linenums="25"
GIRL = {'speed': 270, 'jump_height': 152, 'width': 26, 'height': 66,
        'foot': -55}
KEYS = {276: 'left', 275: 'right', 274: 'down', 273: 'jump', 32: 'jump'}
```

| Line | What it does |
|---|---|
| 25 | She runs 270 far in a second, and jumps 152 high. That's a bit more than three squares. Her body is 26 wide and 66 high. |
| 26 | Her feet are 55 below the middle of her picture. |
| 27 | Each key has a number. These are the arrow keys, and 32 is the space bar. |

### The rules of the game

```python title="main.py" linenums="30"
class Rules(GameSystem):
    def update(self, dt):
        self.gameworld.parent.play(dt)


Factory.register('Rules', cls=Rules)
```

| Line | What it does |
|---|---|
| 30 | A tiny system of our own. |
| 31 | KivEnt calls this in every step of the game. |
| 32 | In every step, call `play` of our game. It's further down. |
| 35 | Tell Kivy the name of our helper. Now the kv file can use `Rules`. |

### This is our game

```python title="main.py" linenums="38"
class Game(Widget):
    gems = NumericProperty(0)
    all_gems = NumericProperty(0)
    message = StringProperty('')
    girl = None

    def on_kv_post(self, base_widget):
        self.keys = set()
        self.gameworld = self.ids.gameworld
        self.gameworld.init_gameworld(
            ['position', 'animation', 'hero', 'rules', 'camera', 'scenery',
             'ground', 'renderer'], callback=self.start)

    def start(self):
        self.gameworld.add_state(
            state_name='main', screenmanager_screen='main',
            systems_added=['scenery', 'ground', 'renderer'])
        self.gameworld.state = 'main'
        Window.bind(on_key_down=self.on_key_down, on_key_up=self.on_key_up)
        self.load_pictures()
        for name, folder in ('jump', FOREST), ('ouch', FOREST), ('gem', GEMS):
            self.gameworld.sound_manager.load_sound(
                name, join(folder, f'{name}.wav'))
        self.build_level()

    def load_pictures(self):
        models = self.gameworld.model_manager
        for atlas in (join(FOREST, 'scenery.atlas'),
                      join(FOREST, 'actors.atlas'),
                      join(HERE, 'assets', 'tiles.atlas')):
            for name in texture_manager.load_atlas(
                    atlas, mag_filter='nearest'):
                width, height = texture_manager.get_size_by_name(name)
                if name in ('back', 'middle'):
                    width, height = width * 1.25, height * 1.25
                models.load_textured_rectangle(
                    'vertex_format_4f', width, height, name, name)
                models.load_textured_rectangle(
                    'vertex_format_4f', -width, height, name, f'{name}_left')
        for side in '', '_left':
            self.load_animation(f'stand{side}', ['attack1'], side)
            self.load_animation(
                f'run{side}', [f'run{n}' for n in range(1, 8)], side)
            self.load_animation(f'rise{side}', ['jump2'], side)
            self.load_animation(f'fall{side}', ['jump4'], side)
        self.load_animation('gem', [f'jewel{n}' for n in range(1, 5)])

    def load_animation(self, name, pictures, side=''):
        self.gameworld.animation_manager.load_animation(name, len(pictures), [
            {'texture': picture, 'model': f'{picture}{side}', 'duration': 80}
            for picture in pictures])
```

| Line | What it does |
|---|---|
| 38 | One big widget for everything. |
| 39 | How many gems do you have? |
| 40 | And how many are there? |
| 41 | The big words in the middle. At first, there are none. |
| 42 | There's no girl yet. |
| 44 | Kivy calls this when the kv file is ready. |
| 45 | An empty bag for the keys and buttons that are down. |
| 46 | Give the game world a short name. |
| 47 | Wake up the helpers. In the next line, we tell which ones. |
| 48 | ...these: who knows the places, who swaps the pictures, who moves the girl, the rules, who looks, who draws the trees far away... |
| 49 | ...who draws the ground, and who draws the rest. Then call `start`. |
| 51 | The game world is ready. Now we fill it. |
| 52 | Make a screen for the game: |
| 53 | it is called `main`, and it uses the screen `main` of the kv file. |
| 54 | In this screen, you see the trees, the ground before them, and the things in front. |
| 55 | "The game is now in the state `main`." From here on, you see something. |
| 56 | When you press a key or let it go, tell us. |
| 57 | Get all pictures ready. |
| 58 | Three sounds, and where they are. |
| 59 | Load each one... |
| 60 | ...from its file. |
| 61 | Build the level. |
| 63 | This loads all pictures. |
| 64 | A short name, so we type less. |
| 65 | Three files with many pictures: the trees... |
| 66 | ...the girl... |
| 67 | ...and the ground, the flag and the gems. |
| 68 | Load the file, and take each picture. |
| 69 | `nearest` keeps the pixels sharp. |
| 70 | How big is it? |
| 71 | Is it one of the big pictures with trees? |
| 72 | Then make it bigger, so it fills the window. |
| 73 | Make a shape for the picture: |
| 74 | a rectangle that is as big as this, with the picture on it. |
| 75 | Make a shape for the picture: |
| 76 | And the same again as in a mirror. **A minus in front of `width` turns it around.** Now she can look to the left. |
| 77 | Do this for both sides. |
| 78 | She stands. One picture is enough. |
| 79 | She runs: |
| 80 | seven pictures, `run1` to `run7`. |
| 81 | She goes up. |
| 82 | She comes down. |
| 83 | A gem turns around. It has four pictures. |
| 85 | Our own small helper for moving pictures. |
| 86 | Make the moving picture. It is a list: |
| 87 | each picture, its shape, and that it stays for 80 milliseconds. |
| 88 | Do this for each picture. |

### Put something into the level

```python title="main.py" linenums="90"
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
| 90 | Tell it which picture you want, where, and who draws it. `**more` is everything else that this thing can do. |
| 91 | Everything about the new thing goes into a box. First its place, then the rest. |
| 92–93 | Then its picture. |
| 94 | Make the parts in this order: everything as it is in the box, but the animation last. |
| 95 | Make it. We get its number. |
| 96 | Give the finished thing back. |

### Build the level

```python title="main.py" linenums="98"
    def build_level(self):
        self.scenery = [
            (self.make(name, 0, 0, 'scenery'), n, slow)
            for name, slow in (('back', .8), ('middle', .55))
            for n in range(4)]
        self.gem_places, self.gem_ids = [], {}
        for row, line in enumerate(LEVEL):
            for column, letter in enumerate(line):
                x, y = (column + .5) * SQUARE, (row + .5) * SQUARE
                if letter in KINDS:
                    self.ids.hero.set_square(x, y, KINDS[letter])
                    picture = KINDS[letter]
                    if letter == '#':
                        above = LEVEL[row + 1][column]
                        picture = 'earth' if above in '#/\\' else 'turf'
                    self.make(picture, x, y, 'ground')
                elif letter == '*':
                    self.gem_places.append((x, y))
                elif letter == 'F':
                    self.flag = x
                    self.make('flag', x, y + SQUARE / 2, 'ground')
        self.all_gems = len(self.gem_places)
        self.girl = self.make(
            'attack1', 0, 0, hero=GIRL,
            animation={'name': 'stand', 'loop': True})
        self.jumps = 0
        self.eye = [0, VIEW / 2]
        self.again()
```

| Line | What it does |
|---|---|
| 98 | This turns the letters into a world. |
| 99 | First the trees far away: |
| 100 | a picture, its number, and how slow it moves, |
| 101 | for the trees at the back and in the middle. **What is far away moves slower.** |
| 102 | Four of each, side by side. |
| 103 | Where gems belong, and which are there now. |
| 104 | Take each line, from below to above. |
| 105 | Take each letter of this line. |
| 106 | Where is the middle of this square? `.5` is half a square. |
| 107 | Is it something to stand on? |
| 108 | **Tell the hero system what is here.** A picture alone holds nobody. |
| 109 | A slope and a plank have a picture with their own name. |
| 110 | Is it a wall? |
| 111 | Then look at the letter above it. |
| 112 | Is there ground above? Then it's brown earth. If not, grass grows on it. |
| 113 | Put the picture there. |
| 114 | Is it a star? |
| 115 | Then a gem belongs here. |
| 116 | Is it an F? |
| 117 | This is where the flag is. |
| 118 | It's two squares high, so its middle is a bit higher. |
| 119 | Count the gems. |
| 120 | Make the girl. |
| 121 | **`hero` lets her run and jump.** Her place comes later. |
| 122 | She stands still. |
| 123 | How often did she jump? |
| 124 | Where the camera looks. |
| 125 | And go! |

### Start again

```python title="main.py" linenums="127"
    def again(self):
        for gem in self.gem_ids:
            self.gameworld.remove_entity(gem)
        self.gem_ids = {}
        for place in self.gem_places:
            gem = self.make(
                'jewel1', *place, animation={'name': 'gem', 'loop': True})
            self.gem_ids[gem.entity_id] = place
        self.gems, self.message = 0, ''
        self.safe = 2.5 * SQUARE, 2 * SQUARE - GIRL['foot']
        self.back_to_safe()

    def back_to_safe(self):
        self.girl.position.pos = self.safe
        self.girl.hero.velocity = 0, 0
```

| Line | What it does |
|---|---|
| 127 | This happens at the start, and when you press **Again**. |
| 128 | Take each gem that is still there... |
| 129 | ...out of the game. |
| 130 | Now there are none. |
| 131 | For each place: |
| 132 | make a new gem. |
| 133 | It turns around, again and again. |
| 134 | Remember its number, and where it is. |
| 135 | You have no gems, and there are no words. |
| 136 | The safe place is at the start. Her **feet** are on the ground, so her middle is higher up. |
| 137 | Put her there. |
| 139 | This puts her on the last safe place. |
| 140 | Here she is. |
| 141 | And she doesn't move. |

### Keys and buttons

```python title="main.py" linenums="143"
    def on_key_down(self, window, key, *more):
        self.keys.add(KEYS.get(key))

    def on_key_up(self, window, key, *more):
        self.keys.discard(KEYS.get(key))

    def wants(self, name):
        return name in self.keys
```

| Line | What it does |
|---|---|
| 143 | You press a key. |
| 144 | Put its name into the bag. |
| 146 | You let it go. |
| 147 | Take it out again. |
| 149 | Do you want to go left, right, down, or jump? |
| 150 | Yes, if its name is in the bag. The buttons on the screen put their names into it too. |

### In every step

```python title="main.py" linenums="152"
    def play(self, dt):
        if self.girl is None:
            return
        hero = self.girl.hero
        hero.go = self.wants('right') - self.wants('left')
        hero.jump = self.wants('jump')
        hero.down = self.wants('down')
        if hero.jumps != self.jumps:
            self.jumps = hero.jumps
            self.gameworld.sound_manager.play('jump', volume=.3)
        x, y = self.girl.position.pos
        self.remember_safe_place(x, y)
        if y < -150:
            self.gameworld.sound_manager.play('ouch', volume=.3)
            self.back_to_safe()
        self.take_gems(x, y)
        if abs(x - self.flag) < 30:
            self.message = f'You made it, with {self.gems} gems!'
        self.show(hero)
        self.look(x + hero.look * 90, y, dt)
```

| Line | What it does |
|---|---|
| 152 | This happens about 60 times in a second. |
| 153 | Is the girl not there yet? |
| 154 | Then wait. |
| 155 | A short name for the part of her that runs and jumps. |
| 156 | **Where to?** Right is 1, left is -1. Both or none is 0, and she stops. |
| 157 | **Is the jump button down?** We only pass it on. The hero system knows when she can jump. |
| 158 | With this, a jump goes down through a plank. |
| 159 | Did she jump just now? |
| 160 | Remember it... |
| 161 | ...and play the sound. `.3` is not very loud. |
| 162 | Where is she? |
| 163 | Is it safe there? |
| 164 | Did she fall into a hole? |
| 165 | Ouch! |
| 166 | Put her there. |
| 167 | Is a gem here? |
| 168 | Is she at the flag? |
| 169 | Hooray! |
| 170 | Choose her picture. |
| 171 | Move the camera. It looks 90 ahead of her, so you see what comes. |

### Safe places and gems

```python title="main.py" linenums="173"
    def remember_safe_place(self, x, y):
        hero, level = self.girl.hero, self.ids.hero
        below = y + GIRL['foot'] - 5
        if hero.on_ground and not hero.on_slope and all(
                level.is_wall(x + side, below) for side in (-40, 0, 40)):
            self.safe = x, y

    def take_gems(self, x, y):
        for gem, (gem_x, gem_y) in list(self.gem_ids.items()):
            if abs(gem_x - x) < 34 and abs(gem_y - y + 20) < 50:
                self.gameworld.remove_entity(gem)
                del self.gem_ids[gem]
                self.gems += 1
                self.gameworld.sound_manager.play('gem', volume=.3)
```

| Line | What it does |
|---|---|
| 173 | When she falls into a hole, she comes back to the last safe place. |
| 174 | Two short names. |
| 175 | A tiny bit below her feet. |
| 176 | Does she stand, and not on a slope? And is there... |
| 177 | ...ground below her, and also 40 to the left and to the right? |
| 178 | Then it's safe here. |
| 180 | This looks for gems near her. |
| 181 | Look at each gem. |
| 182 | Is it close to her body? |
| 183 | ...out of the game. |
| 184 | Forget it. |
| 185 | One more for you! |
| 186 | Pling! |

### Which picture?

```python title="main.py" linenums="188"
    def show(self, hero):
        right, up = hero.velocity
        if not hero.on_ground:
            name = 'rise' if up > 0 else 'fall'
        else:
            name = 'run' if abs(right) > 40 else 'stand'
        if hero.look < 0:
            name += '_left'
        if name != self.girl.animation.animation:
            self.girl.animation.animation = name
```

| Line | What it does |
|---|---|
| 188 | This chooses her moving picture. |
| 189 | How fast does she go to the right, and how fast up? |
| 190 | Is she in the air? |
| 191 | Up, or down again? |
| 192 | If not: |
| 193 | Is she fast? Then she runs. If not, she stands. |
| 194 | Does she look to the left? |
| 195 | Then take the picture from the mirror. |
| 196 | Is this a new one? |
| 197 | Then change it. |

### The camera runs after her

```python title="main.py" linenums="199"
    def look(self, x, y, dt):
        wide = VIEW * self.width / self.height
        turn = min(1, 4 * dt)
        self.eye[0] += (x - self.eye[0]) * turn
        self.eye[1] += (max(VIEW / 2, y - 40) - self.eye[1]) * turn
        eye_x = max(wide / 2, min(WIDTH - wide / 2, self.eye[0]))
        eye_y = min(HEIGHT - VIEW / 2 + 60, self.eye[1])
        self.ids.camera.look_at((eye_x, eye_y))
        for thing, n, slow in self.scenery:
            begin = eye_x * slow
            first = (eye_x - wide / 2 - begin) // 880
            thing.position.pos = begin + (first + n + .5) * 880, eye_y + 10
```

| Line | What it does |
|---|---|
| 199 | This moves the camera. |
| 200 | How much of the level do you see from left to right? |
| 201 | The camera is a bit lazy. In every step, it goes only a small part of the way. |
| 202 | A bit closer to the left or to the right... |
| 203 | ...and a bit up or down, but not below the ground. |
| 204 | Don't look over the left or the right end of the level. |
| 205 | And not too far up. |
| 206 | Look there. |
| 207 | Now the trees far away. |
| 208 | They run after the camera, but slower. |
| 209 | Which picture is the first that you can see? One is 880 wide. |
| 210 | Put them side by side. So the forest never ends. |

### The app

The app is the program that you start. It opens the window, and puts the game in it.

```python title="main.py" linenums="213"
class YourAppNameApp(App):
    def build(self):
        return Game()
```

| Line | What it does |
|---|---|
| 213 | The plan of our app. Kivy takes this name without `App`, in small letters, and looks for the file `yourappname.kv`. |
| 214 | Kivy calls this job to build the app. |
| 215 | Our game is the level. |

### Go!

These lines are in almost every Python program.

```python title="main.py" linenums="218"
if __name__ == '__main__':
    YourAppNameApp().run()
```

| Line | What it does |
|---|---|
| 218 | "Did somebody start this file?" Then do the next line. |
| 219 | Make the app and run it. The window opens! |

## The code: `yourappname.kv`

This file says how things **look**.

### The world and its systems

```yaml title="yourappname.kv" linenums="1"
<Game>:
```

| Line | What it does |
|---|---|
| 1 | What our game is made of. |

### The game world

This is the big box. All the helpers live in it.

```yaml title="yourappname.kv" linenums="2"
    GameWorld:
        id: gameworld
        gamescreenmanager: screens
        size_of_gameworld: 100 * 1024
        system_count: 10
        zones: {'general': 2000}
```

| Line | What it does |
|---|---|
| 2 | Make the game world. |
| 3 | Its name in this file. |
| 4 | The helper that shows the pages. It's further down. |
| 5 | How much memory the game may use: 100 MB. |
| 6 | There are not more than 10 systems. |
| 7 | Space for 2000 things. |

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

### Helper: play the animation

```yaml title="yourappname.kv" linenums="11"
        AnimationSystem:
            system_names: ['animation', 'renderer']
            gameworld: gameworld
            zones: ['general']
```

| Line | What it does |
|---|---|
| 11 | Make the helper that swaps the pictures for us. |
| 12 | It swaps the pictures that the `renderer` draws. |
| 13 | It works for our game world. |
| 14 | It looks after the things in the room `general`. |

### The hero system

```yaml title="yourappname.kv" linenums="15"
        HeroSystem:
            id: hero
            gameworld: gameworld
            zones: ['general']
            square: 48
            map_size: 5904, 672
```

| Line | What it does |
|---|---|
| 15 | It moves everybody who runs and jumps. |
| 16 | Our name for it, so `main.py` can find it. |
| 17 | A shortcut. Python can now say `self.gameworld`. |
| 18 | It looks after the things in the room `general`. |
| 19 | How big a square is. It's the same number as `SQUARE` in `main.py`. |
| 20 | How big the level is: 123 letters wide and 14 lines high, times 48. |

### The rules and the camera

```yaml title="yourappname.kv" linenums="21"
        Rules:
            system_id: 'rules'
            gameworld: gameworld
            updateable: True
            do_components: False
```

| Line | What it does |
|---|---|
| 21 | Our own small system. |
| 22 | Its name in the game. |
| 23 | A shortcut. Python can now say `self.gameworld`. |
| 24 | Call it in every step. |
| 25 | Nothing in the game has a part of it. |

### Helper: the camera

The world is big, and the camera sees one part of it.

```yaml title="yourappname.kv" linenums="26"
        GameView:
            id: camera
            system_id: 'camera'
            gameworld: gameworld
            size: root.size
            window_size: root.size
            camera_scale: 576 / max(1, root.height)
            do_scroll_lock: False
            do_scroll: False
            touch_pass_through: True
            render_system_order: ['renderer', 'ground', 'scenery']
```

| Line | What it does |
|---|---|
| 26 | Make a camera. |
| 27 | Our name for it. |
| 28 | Its name is `camera`. Python uses this name too. |
| 29 | It works for our game world. |
| 30 | The picture of the camera is as big as the game. |
| 31 | And so is the window. If you forget this line, you only see a small corner of the world! |
| 32 | You always see 576 from below to above, however big the window is. |
| 33 | The camera may look over the edge. |
| 34 | Your finger doesn't move the camera. |
| 35 | The camera leaves your clicks to us. |
| 36 | The first one is in front: the girl, then the ground, then the trees. |

### Helper: draw it!

This one puts the pictures on the screen.

```yaml title="yourappname.kv" linenums="37"
        Renderer:
            system_id: 'scenery'
            system_names: ['scenery', 'position']
            gameworld: gameworld
            gameview: 'camera'
            zones: ['general']
            shader_source: '../assets/glsl/positionshader.glsl'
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
            shader_source: '../assets/glsl/positionshader.glsl'
```

| Line | What it does |
|---|---|
| 37 | Make the helper that draws. |
| 38 | The one that draws the trees. |
| 39 | It needs a picture and a place. |
| 40 | It works for our game world. |
| 41 | It draws what the camera sees. |
| 42 | It looks after the things in the room `general`. |
| 43 | Use `positionshader.glsl`. That is a **shader**: a little program for the graphics card that puts the dots on the screen. You don't have to change it. |
| 44 | Make the helper that draws. |
| 45 | Its name is `ground`. Python uses this name too. |
| 46 | It needs a picture and a place. |
| 47 | It works for our game world. |
| 48 | It draws what the camera sees. |
| 49 | It looks after the things in the room `general`. |
| 50 | Use `positionshader.glsl`. That is a **shader**: a little program for the graphics card that puts the dots on the screen. You don't have to change it. |
| 51 | Make the helper that draws. |
| 52 | It works for our game world. |
| 53 | It draws what the camera sees. |
| 54 | It looks after the things in the room `general`. |
| 55 | Use `positionshader.glsl`. That is a **shader**: a little program for the graphics card that puts the dots on the screen. You don't have to change it. |

### The pages

A game can have pages: a menu, the game, the end. This helper shows the right one.

```yaml title="yourappname.kv" linenums="56"
    GameScreenManager:
        id: screens
        size: root.size
        gameworld: gameworld
        GameScreen:
            name: 'main'
```

| Line | What it does |
|---|---|
| 56 | Make the helper that shows the pages. |
| 57 | Our name for the helper that shows the pages. |
| 58 | As big as the thing it is in. |
| 59 | A shortcut. Python can now say `self.gameworld`. |
| 60 | One page. |
| 61 | The name of the page. It's the same name as in `screenmanager_screen='main'`. |

### The words and the buttons

```yaml title="yourappname.kv" linenums="62"
    Label:
        size: root.width, '34sp'
        top: root.height
        text: f'Gems: {root.gems} of {root.all_gems}'
    Label:
        size: root.size
        text: root.message
        font_size: '34sp'
        outline_width: 3
    BoxLayout:
        size: root.width, '60sp'
        opacity: .6
        Button:
            text: '<'
            always_release: True
            on_press: root.keys.add('left')
            on_release: root.keys.discard('left')
        Button:
            text: '>'
            always_release: True
            on_press: root.keys.add('right')
            on_release: root.keys.discard('right')
        Button:
            text: 'Again'
            on_press: root.again()
        Button:
            text: 'Down'
            always_release: True
            on_press: root.keys.add('down')
            on_release: root.keys.discard('down')
        Button:
            text: 'Jump'
            always_release: True
            on_press: root.keys.add('jump')
            on_release: root.keys.discard('jump')
```

| Line | What it does |
|---|---|
| 62 | A `Label` shows words. |
| 63 | As wide as the window, and 34 high. |
| 64 | At the top. |
| 65 | It changes by itself when the numbers change. |
| 66 | A `Label` shows words. |
| 67 | As big as the thing it is in. |
| 68 | The big words in the middle. |
| 69 | Big letters. |
| 70 | A black line around the letters, so you can read them on every color. |
| 71 | Puts the buttons next to each other. |
| 72 | As wide as the window, and high enough for a finger. |
| 73 | You can look through the buttons a bit. |
| 74 | A button that you can press. |
| 75 | What the button says. |
| 76 | Tell us when the finger goes up, **even if it slid off the button**. If not, she would run on and on. |
| 77 | Your finger is on the button: put its name into the bag, like a key. |
| 78 | Your finger is gone: take it out again. |
| 79–80 | A button that you can press. |
| 81 | Tell us when the finger goes up, **even if it slid off the button**. If not, she would run on and on. |
| 82–83 | The same for the right... |
| 84–85 | A button that you can press. |
| 86 | Start again. |
| 87–88 | A button that you can press. |
| 89 | Tell us when the finger goes up, **even if it slid off the button**. If not, she would run on and on. |
| 90–91 | ...for down... |
| 92–93 | A button that you can press. |
| 94 | Tell us when the finger goes up, **even if it slid off the button**. If not, she would run on and on. |
| 95–96 | ...and for the jump. |

The guide [Running and jumping](../guides/platformer.md) explains every word that a hero knows.

## Now play with it!

Change one thing, save the file, run the game again, and look.

**Your own level.** Open `assets/level.txt`, and draw a bridge, a tower or more gems. All lines need the same length. Leave the first line empty, with only dots.

**Jump like a frog.** In line 25 of `main.py`, change `152` to `300`.

**On the moon.** In line 19 of `yourappname.kv`, press Enter after it, and write `gravity: 500` in the new line. It needs the same space in front. Now a jump takes much longer.

**A trampoline.** In line 158 of `main.py`, press Enter after it, and write `if hero.on_plank and not hero.down: hero.velocity = hero.velocity[0], 1000`. Now every plank throws her up.
