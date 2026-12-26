---
title: Draw shapes
description: Draw triangles, boxes and circles without any picture.
---

<!-- Written by scripts/lessons/write.py. Change scripts/lessons/pages/tutorial/shapes.md instead. -->

# 12. Draw shapes

**No pictures. Only corners and colors!**

![Circles, rectangles and triangles appear on a white page](../images/tutorial/shapes.gif){ .game }

## Play it

1. Type this:

    ```bash
    cd examples/12_drawing_shapes
    python main.py
    ```

2. Press a shape on the left. Then tap the white part.

## The idea

Every shape is made of triangles, because that is all a graphics card can draw. A triangle is three corners. For each corner we say where it is, and which color it has. The colors mix in the middle, all by themselves.

Open the file in your editor, and read along. The numbers next to the code are the same as the numbers there.

[Is this your first code? Read this first.](reading_code.md)

## The code: `main.py`

This file says what the game **does**.

### Get the tools

Python doesn't know how to make games. So first, we fetch tools that other people made. `import` means "go and get it".

```python title="main.py" linenums="1"
import kivy
from kivy.app import App
from kivy.uix.widget import Widget
import kivent_core
from kivy.properties import NumericProperty
from math import pi, cos, sin
```

| Line | What it does |
|---|---|
| 1 | Get **Kivy**. It opens the window, and it feels your fingers and your mouse. |
| 2 | `App` is an empty app. We build our game on top of it. |
| 3 | A `Widget` is an empty thing on the screen. Our game will be one. |
| 4 | Get **KivEnt**. This one line also tells Kivy about all of KivEnt's helpers. |
| 5 | A tool that holds a number. |
| 6 | Tools for circles. You will see them below. |

### A triangle

A shape is a list of corners. This job writes that list for a triangle.

```python title="main.py" linenums="9"
def get_triangle_data(side_length):
    return {
        'vertices': {0: {'pos': (-side_length/2., -side_length/2.),
                         'v_color': (255, 0, 0, 255)},
                     1: {'pos': (side_length/2., -side_length/2.),
                         'v_color': (0, 255, 0, 255)},
                     2: {'pos': (0., side_length/2.),
                         'v_color': (0, 0, 255, 255)},
                    },
        'indices': [0, 1, 2],
        'vertex_count': 3,
        'index_count': 3,
        }
```

| Line | What it does |
|---|---|
| 9 | `side_length` says how big it must be. |
| 10 | Give back a list with names: |
| 11 | Corner 0 is on the left, at the bottom. The middle of the triangle is 0, so left and down are less than 0. |
| 12 | It is red. The numbers are red, green, blue, and how solid it is. They go from 0 to 255. |
| 13 | Corner 1 is on the right, at the bottom. |
| 14 | It is green. |
| 15 | Corner 2 is in the middle, at the top. |
| 16–17 | It is blue. |
| 18 | Join the corners like in a dot-to-dot book: 0, 1, 2. |
| 19 | How many corners? 3. |
| 20–21 | How many numbers are in the dot-to-dot list? 3. |

### A rectangle

A rectangle has four corners. It's made of **two** triangles.

```python title="main.py" linenums="23"
def get_rectangle_data(height, width):
    return {
        'vertices': {0: {'pos': (-width/2., -height/2.),
                         'v_color': (255, 0, 0, 255)},
                     1: {'pos': (-width/2., height/2.),
                         'v_color': (0, 255, 0, 255)},
                     2: {'pos': (width/2., height/2.),
                         'v_color': (0, 0, 255, 255)},
                     3: {'pos': (width/2., -height/2.),
                         'v_color': (255, 0, 255, 255)}
                    },
        'indices': [0, 1, 2, 2, 3, 0],
        'vertex_count': 4,
        'index_count': 6,
        }
```

| Line | What it does |
|---|---|
| 23 | Tell it how high and how wide. |
| 24 | Give back a list with names: |
| 25 | Corner 0: left, at the bottom. |
| 26 | It is red. |
| 27 | Corner 1: left, at the top. |
| 28 | It is green. |
| 29 | Corner 2: right, at the top. |
| 30 | It is blue. |
| 31 | Corner 3: right, at the bottom. |
| 32–33 | It is pink: red and blue together. |
| 34 | Two triangles! The first one is 0, 1, 2. The second one is 2, 3, 0. |
| 35 | How many corners? 4. |
| 36–37 | How many numbers are in the dot-to-dot list? 6. |

### A circle

Think of a pizza. :pizza: Every slice is a thin triangle. All the slices together make a circle.

```python title="main.py" linenums="39"
def get_regular_polygon(sides, r, middle_color, edge_color, pos=(0., 0.)):
    x, y = pos
    angle = 2 * pi / sides
    all_verts = {}
    all_verts[0] = {'pos': pos, 'v_color': middle_color}

    i = 0
    indices = []
    vert_count = 1
    ind_count = 0
    ind_ext = indices.extend
    c = 1
    for s in range(sides):
        new_pos = [x + (r * sin(s * angle)), y + (r * cos(s * angle))]
        all_verts[vert_count] = {'pos': new_pos, 'v_color': edge_color}
        vert_count += 1
        if c < sides:
            ind_ext((c, 0, c+1))
        else:
            ind_ext((c, 0, 1))
        ind_count += 3
        c += 1
    return {'indices': indices, 'vertices': all_verts,
            'vertex_count': vert_count, 'index_count': ind_count}
```

| Line | What it does |
|---|---|
| 39 | How many slices, how big, which color in the middle, which color at the edge, and where is the middle? If you don't say where, it's `(0., 0.)`. |
| 40 | `x` and `y` are the middle of the pizza. |
| 41 | How wide is one slice? `2 * pi` is a full turn, and we share it between all the slices. |
| 42 | An empty list for the corners. |
| 43 | Corner 0 is the middle of the pizza. |
| 45 | A counter. This job doesn't use it. |
| 46 | An empty dot-to-dot list. |
| 47 | We have 1 corner now. |
| 48 | And no numbers in the dot-to-dot list yet. |
| 49 | `extend` adds a few numbers to a list. We give it a short name. |
| 50 | Which corner are we at? Number 1. |
| 51 | Go around the edge, one slice at a time. |
| 52 | Where is the next corner on the edge? `sin` and `cos` do the hard sum: they turn an angle into left-right and up-down. |
| 53 | Write down that corner, with the color of the edge. |
| 54 | One more corner. |
| 55 | Is this *not* the last slice? |
| 56 | Then make a slice: this corner, the middle, and the next corner. |
| 57 | Is it the last one? |
| 58 | Then join it to corner 1, where we began. The pizza is round! |
| 59 | Three more numbers in the dot-to-dot list. |
| 60 | Go to the next corner. |
| 61 | Give back the dot-to-dot list and the corners... |
| 62 | ...and how many there are of both. |

### A circle with rings

This is the hardest part of all the lessons. It's fine to skip it! It makes a pizza, and then puts **rings** around it. We use it to give the circle a soft edge.

```python title="main.py" linenums="64"
def get_layered_regular_polygon(levels, sides, middle_color,
                                radius_color_dict, pos=(0., 0.)):
    '''
    radius_color_dict = {level#: (r, (r,g,b,a))}
    '''
    x, y = pos
    angle = 2 * pi / sides
    all_verts = {}
    all_verts[0] = {'pos': pos, 'v_color': middle_color}
    r_total = 0
    i = 0
    indices = []
    vert_count = 1
    ind_count = 0
    ind_ext = indices.extend
    for count in range(levels):
        level = i + 1
        r, color = radius_color_dict[level]
        for s in range(sides):
            new_pos = list((x + (r + r_total) * sin(s * angle),
                y + (r + r_total) * cos(s * angle)))
            all_verts[vert_count] = {'pos': new_pos, 'v_color': color}
            vert_count += 1
        r_total +=  r
        c = 1 #side number we are on in loop
        if level == 1:
            for each in range(sides):
                if c < sides:
                    ind_ext((c, 0, c+1))
                else:
                    ind_ext((c, 0, 1))
                ind_count += 3
                c += 1
        else:
            for each in range(sides):
                offset = sides*(i-1)
                if c < sides:
                    ind_ext((c+sides+offset, c+sides+1+offset, c+offset))
                    ind_ext((c+offset, c+1+offset, c+sides+1+offset))
                else:
                    ind_ext((c+sides+offset, sides+1+offset, sides+offset))
                    ind_ext((sides+offset, 1+offset, sides+1+offset))
                ind_count += 6
                c += 1
        i += 1
    return {'indices': indices, 'vertices': all_verts,
            'vertex_count': vert_count, 'index_count': ind_count}
```

| Line | What it does |
|---|---|
| 64 | How many rings, how many slices, which color in the middle... |
| 65 | ...how wide is every ring and which color does it have, and where is the middle? |
| 66 | A note for people starts and ends with three quotes. |
| 67 | The note says how to write the rings: the number of the ring, how wide it is, and its color. |
| 68 | A note for people starts and ends with three quotes. |
| 69 | `x` and `y` are the middle of the pizza. |
| 70 | How wide is one slice? `2 * pi` is a full turn, and we share it between all the slices. |
| 71 | An empty list for the corners. |
| 72 | Corner 0 is the middle of the pizza. |
| 73 | How far from the middle are we? 0, we are just starting. |
| 74 | Which ring are we at? |
| 75 | An empty dot-to-dot list. |
| 76 | We have 1 corner now. |
| 77 | And no numbers in the dot-to-dot list yet. |
| 78 | `extend` adds a few numbers to a list. We give it a short name. |
| 79 | Do the lines below for every ring. |
| 80 | People count rings from 1, not from 0. |
| 81 | How wide is this ring, and which color does it have? |
| 82 | Go around the edge, one slice at a time. |
| 83 | Where is the next corner? The same sum as for the pizza, but further from the middle: left-right... |
| 84 | ...and up-down. |
| 85 | Write down that corner, with the color of this ring. |
| 86 | One more corner. |
| 87 | The next ring starts where this one ends. |
| 88 | Start again at corner 1 of this ring. |
| 89 | Is this the first ring? Then it's a normal pizza. |
| 90 | Go around, one slice at a time. |
| 91 | Is this *not* the last slice? |
| 92 | Then make a slice: this corner, the middle, and the next corner. |
| 93 | Is it the last slice? |
| 94 | Then join it to corner 1, where we began. The pizza is round! |
| 95 | Three more numbers in the dot-to-dot list. |
| 96 | Go to the next corner. |
| 97 | If it is not the first ring, it goes *around* the pizza. |
| 98 | Go around, one slice at a time. |
| 99 | Where in the list do the corners of the ring before this one start? |
| 100 | Is this *not* the last slice? |
| 101 | A piece of a ring has four corners, so it needs two triangles. This is the first: two corners outside, one inside. |
| 102 | And this is the second: two corners inside, one outside. |
| 103 | Is it the last piece of this ring? |
| 104 | The last piece joins the first one. Triangle one... |
| 105 | ...and triangle two. |
| 106 | Six more numbers in the dot-to-dot list. |
| 107 | Go to the next corner. |
| 108 | Go to the next ring. |
| 109 | Give back the dot-to-dot list and the corners... |
| 110 | ...and how many there are of both. |

### The game begins

A **class** is a plan, like a drawing of a house. A **def** is one job in that plan. The lines that are moved to the right belong to it.

```python title="main.py" linenums="114"
class TestGame(Widget):
    entity_id = NumericProperty(None)


    def on_kv_post(self, *args):
        self.shapes = {}
        self.gameworld.init_gameworld(
            ['position', 'poly_renderer'],
            callback=self.init_game)
```

| Line | What it does |
|---|---|
| 114 | This is the plan of our game. `Widget` in the brackets means: "start with an empty thing on the screen, and add my own jobs". |
| 115 | A place for a number. This example doesn't use it. |
| 118 | Kivy calls this job by itself, when the kv file has been read. `self` means "this game". `*args` catches things that we don't need. |
| 119 | An empty list for our shapes. We look them up by their name. |
| 120 | Wake up the helpers. In the next line, we tell which ones. |
| 121 | The names of the helpers. `poly_renderer` draws shapes that are made of triangles. |
| 122 | "When everybody is awake, do the job `init_game`." |

### When all is ready

This is our to-do list. The jobs are done from top to bottom.

```python title="main.py" linenums="125"
    def init_game(self):
        self.setup_states()
        self.set_state()
        self.load_shapes()
```

| Line | What it does |
|---|---|
| 125 | The job that starts when all the helpers are awake. |
| 126 | Tell the game what "playing" means. |
| 127 | Start playing! |
| 128 | Make the four shapes. |

### Put a shape on the page

Another toy box!

```python title="main.py" linenums="130"
    def create_shape(self, pos, shape_name):
        create_dict = {
            'position': pos,
            'poly_renderer': {'model_key': self.shapes[shape_name]},
            }
        return self.gameworld.init_entity(create_dict,
                                          ['position', 'poly_renderer'])
```

| Line | What it does |
|---|---|
| 130 | The job needs a place, and the name of a shape. |
| 131 | Open the box. Now we put the components in: |
| 132 | its place, |
| 133–134 | and its shape. |
| 135 | Give the box to the game, and give back its number. |
| 136 | In this order the helpers look at it. |

### When you tap

```python title="main.py" linenums="138"
    def on_touch_down(self, touch):
        super(TestGame, self).on_touch_down(touch)
        if not self.ids.button_tray.collide_point(touch.x, touch.y):
            shape = self.get_chosen_shape()
            if shape is not None:
                self.create_shape(touch.pos, shape)
```

| Line | What it does |
|---|---|
| 138 | Kivy calls this job when you tap. `touch` knows where your finger is. |
| 139 | First let the buttons feel the tap. |
| 140 | Did you tap somewhere that is *not* on the buttons? |
| 141 | Which button is pressed? |
| 142 | Is there one? |
| 143 | Then put that shape under your finger. |

### Which button is pressed?

```python title="main.py" linenums="145"
    def get_chosen_shape(self):
        for button in self.ids.button_tray.children:
            # Kivy 3 has activated instead of state
            if getattr(button, 'activated', False) or (
                    getattr(button, 'state', None) == 'down'):
                return getattr(button, 'shape', None)
```

| Line | What it does |
|---|---|
| 145 | The job that finds out. |
| 146 | Look at all the buttons, one by one. |
| 147 | A note for people: Kivy 2 and Kivy 3 have different words for "pressed". |
| 148 | Is it pressed? This is the word in Kivy 3... |
| 149 | ...and this is the word in Kivy 2. |
| 150 | Then give back its shape. The button `Clear` has no shape, so that gives `None`: nothing. |

### Clean the page

```python title="main.py" linenums="152"
    def clear(self):
        self.gameworld.clear_entities()
```

| Line | What it does |
|---|---|
| 152 | The job for the button `Clear`. |
| 153 | Throw all the boxes away. |

### Make the four shapes

Now we use the jobs from the top of the file. We do the same thing four times: write the list, make the shape, and remember it.

```python title="main.py" linenums="155"
    def load_shapes(self):
        model_manager = self.gameworld.model_manager
        init_entity = self.gameworld.init_entity
        triangle_data = get_triangle_data(150.)
        triangle_model = model_manager.load_model(
                                            'vertex_format_2f4ub',
                                            triangle_data['vertex_count'],
                                            triangle_data['index_count'],
                                            'triangle',
                                            indices=triangle_data['indices'],
                                            vertices=triangle_data['vertices']
                                            )
        self.shapes['triangle_model'] = triangle_model
        rectangle_data = get_rectangle_data(100., 150.)
        rectangle_model = model_manager.load_model(
                                            'vertex_format_2f4ub',
                                            rectangle_data['vertex_count'],
                                            rectangle_data['index_count'],
                                            'rectangle',
                                            indices=rectangle_data['indices'],
                                            vertices=rectangle_data['vertices']
                                            )
        self.shapes['rectangle_model'] = rectangle_model
        circle_data = get_regular_polygon(32, 150., (255, 255, 0, 255),
                                          (45, 0, 125, 255))
        circle_model = model_manager.load_model(
                                            'vertex_format_2f4ub',
                                            circle_data['vertex_count'],
                                            circle_data['index_count'],
                                            'circle',
                                            indices=circle_data['indices'],
                                            vertices=circle_data['vertices'],
                                            )
        self.shapes['circle_model'] = circle_model
        layered_circle_data = get_layered_regular_polygon(
                                            2, 32,
                                            (255, 0, 255, 255),
                                            {1: (75., (255, 0, 0, 255)),
                                             2: (5., (255, 255, 255, 0))}
                                            )
        layered_circle_model = model_manager.load_model(
                                    'vertex_format_2f4ub',
                                    layered_circle_data['vertex_count'],
                                    layered_circle_data['index_count'],
                                    'layered_circle',
                                    vertices=layered_circle_data['vertices'],
                                    indices=layered_circle_data['indices']
                                    )
        self.shapes['layered_circle_model'] = layered_circle_model
```

| Line | What it does |
|---|---|
| 155 | The job that makes all the shapes. |
| 156 | The model manager looks after all the shapes. We give it a short name. |
| 157 | A short name. This job doesn't use it. |
| 158 | Write the list for a triangle of 150. |
| 159 | Make the real shape. It needs six things: |
| 160 | what we know about each corner: two numbers for its place, and four for its color, |
| 161 | how many corners, |
| 162 | how many numbers in the dot-to-dot list, |
| 163 | the name of the shape, |
| 164 | the dot-to-dot list, |
| 165–166 | and the corners. |
| 167 | Remember it, under the name `triangle_model`. |
| 168 | Write the list for a rectangle: 100 high and 150 wide. |
| 169 | Make the real shape. It needs six things: |
| 170 | what we know about each corner: two numbers for its place, and four for its color, |
| 171 | how many corners, |
| 172 | how many numbers in the dot-to-dot list, |
| 173 | the name of the shape, |
| 174 | the dot-to-dot list, |
| 175–176 | and the corners. |
| 177 | Remember it, under the name `rectangle_model`. |
| 178 | Write the list for a circle: 32 slices, 150 from the middle to the edge, yellow in the middle... |
| 179 | ...and purple at the edge. |
| 180 | Make the real shape. It needs six things: |
| 181 | what we know about each corner: two numbers for its place, and four for its color, |
| 182 | how many corners, |
| 183 | how many numbers in the dot-to-dot list, |
| 184 | the name of the shape, |
| 185 | the dot-to-dot list, |
| 186–187 | and the corners. |
| 188 | Remember it, under the name `circle_model`. |
| 189 | Write the list for the circle with rings: |
| 190 | 2 rings, 32 slices, |
| 191 | pink in the middle, |
| 192 | ring 1 is 75 wide, and red, |
| 193–194 | ring 2 is only 5 wide, and its last number is 0: you can't see it. So the red slowly goes away, and the edge is soft. |
| 195 | Make the real shape. It needs six things: |
| 196 | what we know about each corner: two numbers for its place, and four for its color, |
| 197 | how many corners, |
| 198 | how many numbers in the dot-to-dot list, |
| 199 | the name of the shape, |
| 200 | and the corners. |
| 201–202 | the dot-to-dot list, |
| 203 | Remember it, under the name `layered_circle_model`. |

### What does "playing" mean?

A game can be in different **states**: a menu, playing, game over. We only have one, and it's called `main`.

```python title="main.py" linenums="206"
    def setup_states(self):
        self.gameworld.add_state(state_name='main',
            systems_added=[],
            systems_removed=[], systems_paused=[],
            systems_unpaused=[],
            screenmanager_screen='main')
```

| Line | What it does |
|---|---|
| 206 | A job that describes our states. |
| 207 | Make a new state, and call it `main`. |
| 208 | Which helpers may draw now? Nobody yet. |
| 209 | Which helpers must stop drawing? Which must take a nap? Nobody. |
| 210 | Which helpers must wake up from their nap? Nobody. |
| 211 | Which page do we show? The one called `main`. It is in the kv file. |

### Start playing

Now we switch the state on.

```python title="main.py" linenums="213"
    def set_state(self):
        self.gameworld.state = 'main'
```

| Line | What it does |
|---|---|
| 213 | The job that starts the game. |
| 214 | "The game is now in the state `main`." From here on, you see something. |

### The app

The app is the program that you start. It opens the window, and puts the game in it.

```python title="main.py" linenums="217"
class YourAppNameApp(App):
    def build(self):
        pass
```

| Line | What it does |
|---|---|
| 217 | The plan of our app. Kivy takes this name without `App`, in small letters, and looks for the file `yourappname.kv`. |
| 218 | Kivy calls this job to build the app. |
| 219 | "Do nothing." The kv file already says that the game must be shown. |

### Go!

These lines are in almost every Python program.

```python title="main.py" linenums="222"
if __name__ == '__main__':
    YourAppNameApp().run()
```

| Line | What it does |
|---|---|
| 222 | "Did somebody start this file?" Then do the next line. |
| 223 | Make the app and run it. The window opens! |

## The code: `yourappname.kv`

This file says how things **look**.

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

### Paint the page white

```yaml title="yourappname.kv" linenums="7"
    canvas.before:
        Color:
            rgb: (1., 1., 1.)
        Rectangle:
            size: self.size
            pos: self.pos
```

| Line | What it does |
|---|---|
| 7 | "Paint this first, behind everything else." |
| 8 | Pick a color... |
| 9 | ...white! The numbers are red, green and blue. All of them at 1 is white. |
| 10 | Paint a rectangle... |
| 11 | ...as big as the game... |
| 12 | ...and at the same place. |

### The game world

This is the big box. All the helpers live in it.

```yaml title="yourappname.kv" linenums="13"
    GameWorld:
        id: gameworld
        gamescreenmanager: gamescreenmanager
        size_of_gameworld: 2000*1024
        size_of_entity_block: 128
        system_count: 8
        zones: {'general': 1000000}
        model_format_allocations: {'vertex_format_2f4ub': (100000*1024, 100000*1024)}
```

| Line | What it does |
|---|---|
| 13 | Make the game world. |
| 14 | Its name in this file. |
| 15 | This is the helper that shows the pages. We make it further down. |
| 16 | How much memory the game may use: 2000 × 1024 KiB. If your game gets much bigger, make this number bigger. |
| 17 | Memory is cut into blocks. This is how big the blocks for the entities are, in KiB. You can leave it like this. |
| 18 | About how many helpers we have. KivEnt keeps places free for them. |
| 19 | A **zone** is a room. This one is huge: it has place for a million things. |
| 20 | How much memory the shapes may use, in KiB. Shapes with many corners need more. |

### Helper: where is it?

Every helper gets a name, and a room to look after.

```yaml title="yourappname.kv" linenums="21"
        PositionSystem2D:
            system_id: 'position'
            gameworld: gameworld
            zones: ['general']
            size_of_component_block: 512
```

| Line | What it does |
|---|---|
| 21 | Make the helper that knows where things are. |
| 22 | Its name is `position`. Python uses this name too. |
| 23 | It works for our game world. |
| 24 | It looks after the things in the room `general`. |
| 25 | How big its blocks of memory are, in KiB. You can leave it like this. |

### Helper: draw shapes!

```yaml title="yourappname.kv" linenums="26"
        PolyRenderer:
            gameworld: gameworld
            zones: ['general']
            frame_count: 2
            updateable: True
            size_of_batches: 786
            max_batches: 400
            size_of_component_block: 786
            shader_source: 'poscolorshader.glsl'
```

| Line | What it does |
|---|---|
| 26 | Make the helper that draws shapes made of triangles. |
| 27 | It works for our game world. |
| 28 | It looks after the things in the room `general`. |
| 29 | Use 2 copies of the drawing list. While the screen shows one, we get the next one ready. That keeps things that move smooth. |
| 30 | "Yes, call me again and again!" It does its work many times each second. |
| 31 | It draws things in groups. This is how big a group may be, in KiB. |
| 32 | And this is how many of those groups there may be. |
| 33 | How big its blocks of memory are, in KiB. You can leave it like this. |
| 34 | Use `poscolorshader.glsl`. That is a **shader**: a little program for the graphics card that puts the dots on the screen. You don't have to change it. |

### The pages

A game can have pages: a menu, the game, the end. This helper shows the right one.

```yaml title="yourappname.kv" linenums="35"
    GameScreenManager:
        id: gamescreenmanager
        size: root.size
        pos: root.pos
        gameworld: gameworld
```

| Line | What it does |
|---|---|
| 35 | Make the helper that shows the pages. |
| 36 | Its name in this file. The game world used this name above. |
| 37 | As big as the thing it is in. |
| 38 | At the same place as the thing it is in. |
| 39 | A shortcut. Python can now say `self.gameworld`. |

### The page with the buttons

```yaml title="yourappname.kv" linenums="40"
        GameScreen:
            name: 'main'
            BoxLayout:
                id: button_tray
                orientation: 'vertical'
                size_hint: (.15, .8)
                pos_hint: {'y': .1}
                ToggleButton:
                    text: 'Layered Circle'
                    shape: 'layered_circle_model'
                    group: 'shape_buttons'
                ToggleButton:
                    text: 'Rectangle'
                    shape: 'rectangle_model'
                    group: 'shape_buttons'
                ToggleButton:
                    text: 'Triangle'
                    shape: 'triangle_model'
                    group: 'shape_buttons'
                ToggleButton:
                    text: 'Circle'
                    shape: 'circle_model'
                    group: 'shape_buttons'
                Button:
                    text: 'Clear'
                    on_release: root.clear()
```

| Line | What it does |
|---|---|
| 40 | One page. |
| 41 | The name of the page. It's the same name as in `screenmanager_screen='main'`. |
| 42 | A box that puts things in a row. |
| 43 | Its name in this file. Python uses it to find the buttons. |
| 44 | Put them under each other. |
| 45 | It is 0.15 of the page wide, and 0.8 high. |
| 46 | It starts at 0.1 of the page from the bottom. |
| 47 | A button that stays down when you press it. |
| 48 | The words on the button: `Layered Circle`. |
| 49 | Our own word. It says which shape belongs to this button. |
| 50 | These buttons are one team. Only one of them can be down. |
| 51 | A button that stays down when you press it. |
| 52 | The words on the button: `Rectangle`. |
| 53 | Our own word. It says which shape belongs to this button. |
| 54 | These buttons are one team. Only one of them can be down. |
| 55 | A button that stays down when you press it. |
| 56 | The words on the button: `Triangle`. |
| 57 | Our own word. It says which shape belongs to this button. |
| 58 | These buttons are one team. Only one of them can be down. |
| 59 | A button that stays down when you press it. |
| 60 | The words on the button: `Circle`. |
| 61 | Our own word. It says which shape belongs to this button. |
| 62 | These buttons are one team. Only one of them can be down. |
| 63 | A normal button. |
| 64 | The words on the button. |
| 65 | When you let go of it, clean the page. |



## Now play with it!

Change one thing, save the file, run the game again, and look.

**Make a giant triangle.** In line 158 of `main.py`, change `get_triangle_data(150.)` to `get_triangle_data(300.)`.

!!! success "You are an artist!"
    Every shape in every game is made of triangles.
