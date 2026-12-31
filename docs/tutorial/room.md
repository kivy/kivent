---
title: "The room with the fire"
description: Pillars that stop the light, soft shadows, and a girl who gets dark when she walks behind a pillar.
---

<!-- Written by scripts/lessons/write.py. Change scripts/lessons/pages/tutorial/room.md instead. -->

# 20. The room with the fire

**A fire, four torches, and many shadows. Where can she hide?**

![A girl walks around a fire in a stone room. Behind the pillars it is dark, and she gets dark there too](../images/tutorial/room.gif){ .game }

## Play it

1. Type this:

    ```bash
    cd examples/22_stone_room
    python main.py
    ```

2. Click somewhere. She walks there.
3. Walk behind a pillar. All of her gets dark!
4. Press **Soft or sharp**, and look at the borders of the shadows.
5. Press **Shape or beam**, and look at **her** shadow.

## The idea

Hold your hand in front of a lamp. Behind it, the wall gets dark, because your hand **stops the light**. That's what the pillars do here.

And when **you** walk into a shadow, all of you gets dark. In the game, we look how much light is at her **feet**. Then we paint all of her that bright.

Did you play [Good night, forest!](night.md)? There you find out how a light works.

Open the file in your editor, and read along. The numbers next to the code are the same as the numbers there.

[Is this your first code? Read this first.](reading_code.md)

## The code: `main.py`

This file says what the game **does**.

### Get the tools

Python doesn't know how to make games. So first, we fetch tools that other people made. `import` means "go and get it".

```python title="main.py" linenums="1"
from math import hypot
from os.path import abspath, dirname, join

import kivent_core
import kivent_lighting
from kivent_core.managers.resource_managers import texture_manager
from kivent_core.systems.gamesystem import GameSystem
from kivy.app import App
from kivy.core.window import Window
from kivy.factory import Factory
from kivy.properties import NumericProperty
from kivy.uix.widget import Widget
```

| Line | What it does |
|---|---|
| 1 | A tool that says how far away something is. |
| 2 | Tools to find files on your computer. |
| 4 | Get **KivEnt**. This one line also tells Kivy about all of KivEnt's helpers. |
| 5 | The helper for lights and shadows. Loading it is enough: now the kv file knows all its systems. |
| 6 | `texture_manager` looks after all the pictures. |
| 7 | `GameSystem` is an empty helper. You can build your own helper on top of it. |
| 8 | `App` is an empty app. We build our game on top of it. |
| 9 | `Window` is the window of the game. It knows how wide and how high it is. |
| 10 | `Factory` is a list of names. We put our own helper on it, so the kv file can find it. |
| 11 | A number that the kv file can watch. |
| 12 | A `Widget` is an empty thing on the screen. Our game will be one. |

### The pictures

```python title="main.py" linenums="14"
HERE = dirname(abspath(__file__))
ROOM = join(HERE, 'assets', 'room.atlas')
FOREST = join(dirname(HERE), '19_gem_forest', 'assets', 'forest.atlas')
```

| Line | What it does |
|---|---|
| 14 | The folder of this file. |
| 15 | The pictures of the room: the floor, a wall, a pillar, the fire and a torch. |
| 16 | The girl comes from the gem forest. |

### Two kinds of light

```python title="main.py" linenums="18"
FIRE = {'radius': 430, 'color': (255, 190, 110), 'flicker': .1, 'glow': .12,
        'shadows': True, 'offset': (0, -20)}
TORCH = {'radius': 210, 'color': (255, 190, 110), 'strength': .8,
         'flicker': .15, 'glow': .15, 'shadows': True, 'offset': (0, -22)}
```

| Line | What it does |
|---|---|
| 18 | The fire shines 430 far. Its color is orange. It flickers a little, and the air around it shines a tiny bit. |
| 19 | **`shadows` means: things in this light throw shadows.** `offset` moves the light 20 down, to the bottom of the flames. |
| 20 | A torch shines less far, and it's a bit weaker than normal, which is 1. |
| 21 | It flickers more. Its light is a bit below the flame. |

### The helper that moves

```python title="main.py" linenums="24"
class Walker(GameSystem):
    def update(self, dt):
        self.gameworld.parent.move(dt)


Factory.register('Walker', cls=Walker)
```

| Line | What it does |
|---|---|
| 24 | Our own helper. KivEnt calls it again and again. |
| 25 | This job is done again and again, many times each second. `dt` is the time since the last time. It's very small, like 0.02 seconds. |
| 26 | Ask the game to move everyone. `dt` is the time that went by. |
| 29 | Tell the kv file about our helper. |

### This is our game

```python title="main.py" linenums="32"
class Room(Widget):
    softness = NumericProperty(1)
    hero = None

    def on_kv_post(self, base_widget):
        self.gameworld = self.ids.gameworld
        self.gameworld.init_gameworld(
            ['position', 'animation', 'walker', 'camera', 'ground', 'color',
             'lit', 'light', 'color_renderer', 'shadow', 'blocker'],
            callback=self.start)

    def start(self):
        self.load_pictures()
        self.gameworld.add_state(
            state_name='main', screenmanager_screen='main',
            systems_added=['ground', 'shadow', 'color_renderer', 'light'])
        self.gameworld.state = 'main'
        self.build_room()
```

| Line | What it does |
|---|---|
| 32 | One big widget for everything. |
| 33 | How soft are the shadows of the pillars? 0 is sharp, and 1 is very soft. |
| 34 | The girl. She isn't there yet. |
| 36 | Kivy calls this when the kv file is read. |
| 37 | Get the game world from the kv file. |
| 38 | Wake up the helpers. In the next line, we tell which ones. |
| 39 | ...these: who knows the places, who swaps the pictures, who walks, who looks, who draws the floor, who knows the colors... |
| 40 | ...who makes things bright or dark, who makes the lights, who draws the things, who makes the shadows, and who knows the walls. `light` comes before `color_renderer`, so the colors are ready when it draws. |
| 41 | Then call `start`. |
| 43 | When everything is ready, this happens. |
| 44 | Get the pictures. |
| 45 | A **state** is like a screen of the game. Make one: |
| 46 | its name is `main`, and it shows the screen `main`. |
| 47 | In this screen, you see the floor, the shadows on it, the things, and the light. |
| 48 | "The game is now in the state `main`." From here on, you see something. |
| 49 | Build the room, and light the fire. |

### Get the pictures

```python title="main.py" linenums="51"
    def load_pictures(self):
        world = self.gameworld
        pictures = texture_manager.load_atlas(ROOM, mag_filter='nearest')
        pictures.update(
            texture_manager.load_atlas(FOREST, mag_filter='nearest'))
        for name, key in pictures.items():
            width, height = texture_manager.get_size(key)
            world.model_manager.load_textured_rectangle(
                'vertex_format_4f', width, height, name, name)
        for name, picture, count in (
                ('stand', 'down', 1), ('walk', 'down', 4),
                ('burn', 'fire', 3)):
            world.animation_manager.load_animation(name, count, [
                {'texture': f'{picture}{n}', 'model': f'{picture}{n}',
                 'duration': 120} for n in range(1, count + 1)])
```

| Line | What it does |
|---|---|
| 51 | Our own piece of code, with a name. |
| 52 | A short name, so we have to type less. |
| 53 | Load the pictures of the room. `nearest` keeps the pixels sharp. |
| 54 | Put more pictures to them: |
| 55 | the ones from the forest. |
| 56 | Look at every picture, one after the other. |
| 57 | How big is it? |
| 58 | Make a rectangle for it... |
| 59 | ...with the same size and the same name. |
| 60 | Now the animations. Each one has a name, the name of its pictures, and how many there are: |
| 61 | she stands with one picture, and walks with four. |
| 62 | The fire has three pictures. |
| 63 | Make the animation: |
| 64 | the picture `down1`, then `down2`, and so on. |
| 65 | Show each one for 120 thousandths of a second. |

### Put something into the room

```python title="main.py" linenums="67"
    def make(self, picture, x, y, **more):
        box = {'position': (x, y), 'color': (255, 255, 255, 255),
               'color_renderer': {'texture': picture, 'model_key': picture}}
        box.update(more)
        entity_id = self.gameworld.init_entity(box, list(box))
        return self.gameworld.entities[entity_id]
```

| Line | What it does |
|---|---|
| 67 | Tell it which picture you want, and where. `**more` is everything else that this thing can do. |
| 68 | Everything about the new thing goes into a box. First its place, then its color. White means: the picture looks as it is. |
| 69 | Then its picture. The `color_renderer` can draw pictures in a color, and so it can make them dark. |
| 70 | Put the extras into the box, too. |
| 71 | Make it. You get its number. |
| 72 | Give back the thing with this number. |

### Build the room

```python title="main.py" linenums="74"
    def build_room(self):
        self.gameworld.init_entity({
            'position': (500, 330),
            'ground': {'texture': 'floor', 'model_key': 'floor'},
        }, ['position', 'ground'])
        for x in (300, 700):
            for y in (130, 485):
                self.make('wall', x, y, lit={'foot': -60},
                          blocker={'width': 42, 'height': 138})
        for x in (395, 605):
            for y in (235, 430):
                self.make('pillar', x, y, lit={'foot': -45},
                          blocker={'width': 44, 'height': 100})
        self.make('bowl', 500, 330, lit={'foot': -30},
                  shadow={'foot': -30, 'base': .5})
        self.make('fire1', 500, 368, light=FIRE,
                  animation={'name': 'burn', 'loop': True})
        for x, y in ((90, 585), (910, 585), (300, 440), (700, 440)):
            self.make('torch', x, y, light=TORCH)
        self.hero = self.make(
            'down1', 200, 300, animation={'name': 'stand', 'loop': True},
            lit={'foot': -44}, shadow={'foot': -44, 'base': .5})
        self.goal = (200, 300)
        self.ids.camera.look_at((500, 330))
```

| Line | What it does |
|---|---|
| 74 | Our own piece of code. |
| 75 | First, make the floor. |
| 76 | It's in the middle... |
| 77 | ...and it's one big picture. |
| 78 | First the place, then the picture. |
| 79 | Left and right... |
| 80 | ...below and above: |
| 81 | Put a piece of wall there. **`lit` means: it gets bright or dark as a whole.** `foot` says where it stands, 60 below its middle. |
| 82 | **A `blocker` stops the light.** It's an invisible box, as big as the wall. |
| 83 | Now the pillars. Again left and right... |
| 84 | ...below and above: |
| 85 | Each one gets bright or dark as a whole, too. |
| 86 | And it stops the light, so it's dark behind it. |
| 87 | The bowl for the fire stands in the middle. |
| 88 | It has a small shadow at its foot. |
| 89 | The fire! It carries our big light. It has no `lit`, because a fire is always bright. |
| 90 | It burns: three pictures, again and again. |
| 91 | Four places for torches: |
| 92 | Each torch carries a small light. |
| 93 | And here she comes: |
| 94 | She stands on the left. |
| 95 | **She gets dark as a whole when she walks behind a pillar. And her shadow has her shape.** Her feet are 44 below the middle, and half as wide as her picture. |
| 96 | The place where she wants to go. She is already there. |
| 97 | The camera looks at the middle of the room, and stays there. |

### She walks

```python title="main.py" linenums="99"
    def move(self, dt):
        if self.hero is None:
            return
        place = self.hero.position
        far_x, far_y = self.goal[0] - place.x, self.goal[1] - place.y
        far = hypot(far_x, far_y)
        name = 'walk' if far > 5 else 'stand'
        if name != self.hero.animation.animation:
            self.hero.animation.animation = name
        if far > 5:
            step = min(1, 200 * dt / far)
            place.pos = (place.x + far_x * step, place.y + far_y * step)
```

| Line | What it does |
|---|---|
| 99 | Our helper calls this again and again. |
| 100 | Is she not here yet? |
| 101 | Then wait. |
| 102 | Where is she now? |
| 103 | How far is it to the right, and how far up? |
| 104 | And how far straight? |
| 105 | If it's more than 5, she walks. If not, she stands. |
| 106 | Is she doing something else now? |
| 107 | Then change it. Only then, or she would start again with every step. |
| 108 | Does she still have to walk? |
| 109 | She walks 200 in a second. How big is this step, compared to the whole way? Never more than all of it, which is 1. |
| 110 | Do this step. |

### Walk to your finger

```python title="main.py" linenums="112"
    def on_touch_down(self, touch):
        if super().on_touch_down(touch):
            return True
        x, y = self.ids.camera.convert_from_screen_to_world(touch.pos)
        self.goal = (min(930, max(70, x)), min(560, max(90, y)))
        return True
```

| Line | What it does |
|---|---|
| 112 | Kivy calls this when you tap or click. |
| 113 | Did you press a button? |
| 114 | The tap is done, and nobody else has to look at it. |
| 115 | Ask the camera: which place in the room is under your finger? |
| 116 | Go there. `min` and `max` keep her inside of the room. |
| 117 | The tap is done, and nobody else has to look at it. |

### Soft or sharp

```python title="main.py" linenums="119"
    def change_softness(self):
        self.softness = 0 if self.softness else 1
```

| Line | What it does |
|---|---|
| 119 | The button **Soft or sharp** calls this. |
| 120 | Is it soft? Then make it sharp. If not, make it soft. |

### Shape or beam

```python title="main.py" linenums="122"
    def change_kind(self):
        shadow = self.hero.shadow
        shadow.kind = 'beam' if shadow.kind == 'shape' else 'shape'
```

| Line | What it does |
|---|---|
| 122 | The button **Shape or beam** calls this. |
| 123 | Get her shadow. |
| 124 | **`shape` looks like her. `beam` is a dark beam, like behind a pillar.** Change it to the other one. |

### The app

The app is the program that you start. It opens the window, and puts the game in it.

```python title="main.py" linenums="127"
class YourAppNameApp(App):
    def build(self):
        Window.clearcolor = (.02, .02, .04, 1)
        return Room()
```

| Line | What it does |
|---|---|
| 127 | The plan of our app. Kivy takes this name without `App`, in small letters, and looks for the file `yourappname.kv`. |
| 128 | Kivy calls this job to build the app. |
| 129 | The color around the room: almost black. |
| 130 | Make the game, and show it. |

### Go!

These lines are in almost every Python program.

```python title="main.py" linenums="133"
if __name__ == '__main__':
    YourAppNameApp().run()
```

| Line | What it does |
|---|---|
| 133 | "Did somebody start this file?" Then do the next line. |
| 134 | Make the app and run it. The window opens! |

## The code: `yourappname.kv`

This file says how things **look**.

### The game world

```yaml title="yourappname.kv" linenums="1"
<Room>:
    GameWorld:
        id: gameworld
        gamescreenmanager: screens
        size_of_gameworld: 100 * 1024
        system_count: 12
        zones: {'general': 400}
```

| Line | What it does |
|---|---|
| 1 | The rule for our game: "every `Room` looks like this". |
| 2 | Make the game world. |
| 3 | Its name in this file. |
| 4 | The screens are below, under this name. |
| 5 | How much memory the game may use: 100 × 1024 KiB. If your game gets much bigger, make this number bigger. |
| 6 | **There is normally room for 8 helpers with parts. We need more, so make room for 12.** |
| 7 | A **zone** is a room. We make one room called `general`, with place for 400 things. |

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
            system_names: ['animation', 'color_renderer']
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
| 11 | Make the helper that swaps the pictures for us. |
| 12 | It swaps the pictures of the `color_renderer`. Normally, it looks for one called `renderer`. |
| 13 | It works for our game world. |
| 14 | It looks after the things in the room `general`. |
| 15 | Our own helper from `main.py`. |
| 16 | Its name is `walker`. Python uses this name too. |
| 17 | A shortcut. Python can now say `self.gameworld`. |
| 18 | "Yes, call me again and again!" It does its work many times each second. |
| 19 | It has no part in the boxes of the things. It just asks the game to move them. |

### Helper: the camera

The world is big, and the camera sees one part of it.

```yaml title="yourappname.kv" linenums="20"
        GameView:
            id: camera
            system_id: 'camera'
            gameworld: gameworld
            size: root.size
            window_size: root.size
            camera_scale: max(1000 / max(1, root.width), 660 / max(1, root.height))
            do_scroll_lock: False
            do_scroll: False
            touch_pass_through: True
            render_system_order: ['color_renderer', 'light', 'shadow', 'ground']
```

| Line | What it does |
|---|---|
| 20 | Make a camera. |
| 21 | Python can find it with this name. |
| 22 | Its name is `camera`. Python uses this name too. |
| 23 | It works for our game world. |
| 24 | The picture of the camera is as big as the game. |
| 25 | And so is the window. If you forget this line, you only see a small corner of the world! |
| 26 | You always see the whole room, in every window. |
| 27 | The camera may go anywhere. With `True`, it must stay inside the map. |
| 28 | Your finger doesn't pull the camera. It tells her where to go. |
| 29 | The camera keeps no touch for itself. So `Night` hears where you tap. |
| 30 | What is in front? The first one. The light makes everything behind it dark: the floor and the shadows. The things are **in front of** the light, because `lit` makes them dark already. |

### Helper: draw it!

This one puts the pictures on the screen.

```yaml title="yourappname.kv" linenums="31"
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
| 31 | Make the helper that draws. |
| 32 | Its name is `ground`. Python uses this name too. |
| 33 | It draws only things with a `ground`, and asks `position` where they are. |
| 34 | It works for our game world. |
| 35 | It looks through the camera. |
| 36 | It looks after the things in the room `general`. |
| 37 | Use `positionshader.glsl`. That is a **shader**: a little program for the graphics card that puts the dots on the screen. You don't have to change it. |

### Helper: which color?

```yaml title="yourappname.kv" linenums="38"
        ColorSystem:
            gameworld: gameworld
            zones: ['general']
        LitSystem:
            gameworld: gameworld
            zones: ['general']
```

| Line | What it does |
|---|---|
| 38 | **The helper that knows the color of each thing.** |
| 39 | It works for our game world. |
| 40 | It looks after the things in the room `general`. |
| 41 | **The helper that makes things bright or dark as a whole.** It looks how much light is at the feet, and changes the color. |
| 42 | A shortcut. Python can now say `self.gameworld`. |
| 43 | It looks after the things in the room `general`. |

### Helper: draw it, in color!

```yaml title="yourappname.kv" linenums="44"
        ColorRenderer:
            gameworld: gameworld
            gameview: 'camera'
            zones: ['general']
            y_sort: True
            shader_source: '../assets/glsl/positioncolor.glsl'
        ShadowSystem:
            system_names: ['shadow', 'position', 'color_renderer']
            gameworld: gameworld
            gameview: 'camera'
            zones: ['general']
        BlockerSystem:
            gameworld: gameworld
            zones: ['general']
        LightSystem:
            gameworld: gameworld
            gameview: 'camera'
            zones: ['general']
            darkness: .16, .2, .32
            softness: root.softness
```

| Line | What it does |
|---|---|
| 44 | **Draws the things in their colors.** |
| 45 | It works for our game world. |
| 46 | It looks through the camera. |
| 47 | It looks after the things in the room `general`. |
| 48 | Who stands lower is in front. So she can walk behind a tree. |
| 49 | A little program for the graphics card. This one knows colors. |
| 50 | **The helper that makes shadows with the shape of a thing.** |
| 51 | It takes the shapes from the `color_renderer`. |
| 52 | A shortcut. Python can now say `self.gameworld`. |
| 53 | It looks through the camera, so the shadows stay with their things. |
| 54 | It looks after the things in the room `general`. |
| 55 | **The helper that knows what stops the light.** |
| 56 | A shortcut. Python can now say `self.gameworld`. |
| 57 | It looks after the things in the room `general`. |
| 58 | **The helper that makes night and lights.** |
| 59 | A shortcut. Python can now say `self.gameworld`. |
| 60 | It looks through the camera, so the lights stay with their things. |
| 61 | It looks after the things in the room `general`. |
| 62 | The color where no light is: dark blue. |
| 63 | It comes from `main.py`. When the number changes there, the shadows change. |

### The pages

A game can have pages: a menu, the game, the end. This helper shows the right one.

```yaml title="yourappname.kv" linenums="64"
    GameScreenManager:
        id: screens
        size: root.size
        gameworld: gameworld
        GameScreen:
            name: 'main'
    BoxLayout:
        size: root.width, '60sp'
        Button:
            text: 'Soft or sharp'
            on_press: root.change_softness()
        Button:
            text: 'Shape or beam'
            on_press: root.change_kind()
```

| Line | What it does |
|---|---|
| 64 | Make the helper that shows the pages. |
| 65 | The game world finds the screens with this name. |
| 66 | As big as the thing it is in. |
| 67 | A shortcut. Python can now say `self.gameworld`. |
| 68 | One page. |
| 69 | The name of the page. It's the same name as in `screenmanager_screen='main'`. |
| 70 | Puts the buttons next to each other. |
| 71 | As wide as the window, and high enough for a finger. |
| 72 | A button that you can press. |
| 73 | The word on the first button. |
| 74 | When you press it, call `change_softness` in `main.py`. |
| 75 | A button that you can press. |
| 76 | The word on the second button. |
| 77 | When you press it, call `change_kind` in `main.py`. |

The guide [Shadows](../guides/shadows.md) explains every word that a shadow knows.

## Now play with it!

Change one thing, save the file, run the game again, and look.

**A magic fire.** In line 18 of `main.py`, change the color to `(90, 200, 255)`. Now it's blue.

**The torches go out.** In line 20 of `main.py`, change `.8` to `0`. Now only the fire is left.

**She is a ghost.** In line 95 of `main.py`, write `'on': False` into the `shadow`, so it is `shadow={'foot': -44, 'base': .5, 'on': False}`. Ghosts have no shadow!

**One more pillar.** In line 83 of `main.py`, change `(395, 605)` to `(395, 605, 800)`.
