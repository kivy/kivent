---
title: A faster helper
description: Write a game system in Cython, and see what every line does.
---

<!-- Written by scripts/lessons/write.py. Change scripts/lessons/pages/tutorial/cython.md instead. -->

# For big kids: a faster helper

**The same stars. But five times as many!**

This page is harder than the others. You don't need it to make a game, so come back later if you like.

## Play it

1. Go back to the example from [lesson 3](moving.md), and get the tools:

    ```bash
    cd examples/3_creating_a_gamesystem
    python -m pip install cython setuptools
    ```

2. Build the fast helper, and run the game:

    ```bash
    python setup.py build_ext --inplace
    python main_with_cython.py
    ```

## The idea

Python reads your code line by line, every time. That's easy for you, but slow for the computer. **Cython** looks almost like
Python, but it is *built* first. The computer turns it into its own language, and then it's very fast.

There are four files:

| File | What is in it? |
|---|---|
| `velocity.pxd` | A short list of what is coming |
| `velocity.pyx` | The helper |
| `setup.py` | How to build it |
| `main_with_cython.py` | The game that uses it |

## The code: `velocity.pxd`

### Get the tools

`cimport` is like `import`, but for Cython.

```cython title="velocity.pxd" linenums="1"
from kivent_core.systems.staticmemgamesystem cimport (StaticMemGameSystem,
    MemComponent)
```

| Line | What it does |
|---|---|
| 1 | `StaticMemGameSystem` is an empty helper, but a fast one. |
| 2 | `MemComponent` is an empty component. |

### What do we write down?

Python puts every number in its own little box, all over the place. That's slow. Here we say: put these three next to each other.

```cython title="velocity.pxd" linenums="5"
ctypedef struct VelocityStruct2D:
    unsigned int entity_id
    float vx
    float vy
```

| Line | What it does |
|---|---|
| 5 | Make a form with three empty places. It's called `VelocityStruct2D`. |
| 6 | The number of the toy box. `unsigned int` is a whole number that's never less than 0. |
| 7 | The speed sideways. `float` is a number with a dot in it, like 2.5. |
| 8 | The speed up and down. |

### Say what is coming

This is like the list at the front of a book.

```cython title="velocity.pxd" linenums="11"
cdef class VelocityComponent2D(MemComponent):
    pass


cdef class VelocitySystem2D(StaticMemGameSystem):
    pass
```

| Line | What it does |
|---|---|
| 11 | There will be a component with this name. `cdef` means: "made by Cython, so it's fast". |
| 12 | More about it in the other file. |
| 15 | There will be a helper with this name. |
| 16 | More about it in the other file. |

## The code: `velocity.pyx`

### Get the tools

`cimport` is like `import`, but for Cython.

```cython title="velocity.pyx" linenums="1"
from kivent_core.systems.staticmemgamesystem cimport (StaticMemGameSystem,
    MemComponent)
from kivent_core.memory_handlers.zone cimport MemoryZone
from kivy.factory import Factory
from kivy.properties import (ObjectProperty, NumericProperty, ListProperty,
    BooleanProperty, StringProperty)
from kivent_core.systems.position_systems cimport PositionStruct2D
```

| Line | What it does |
|---|---|
| 1 | `StaticMemGameSystem` is an empty helper, but a fast one. |
| 2 | `MemComponent` is an empty component. |
| 3 | A `MemoryZone` is one of our rooms. |
| 4 | The list of names, so the kv file can find our helper. |
| 5 | Things that Kivy can look at: anything, a number, a list... |
| 6 | ...yes or no, and words. |
| 7 | The form of the place. It has an `x` and a `y`. |

### The component

The numbers are in the computer's memory. Python can't look there by itself. This part is a little window: Python can read the numbers through it, and change them.

```cython title="velocity.pyx" linenums="10"
cdef class VelocityComponent2D(MemComponent):

    @property
    def entity_id(self):
        cdef VelocityStruct2D* data = <VelocityStruct2D*>self.pointer
        return data.entity_id

    @property
    def vx(self):
        cdef VelocityStruct2D* data = <VelocityStruct2D*>self.pointer
        return data.vx

    @vx.setter
    def vx(self, float value):
        cdef VelocityStruct2D* data = <VelocityStruct2D*>self.pointer
        data.vx = value

    @property
    def vy(self):
        cdef VelocityStruct2D* data = <VelocityStruct2D*>self.pointer
        return data.vy

    @vy.setter
    def vy(self, float value):
        cdef VelocityStruct2D* data = <VelocityStruct2D*>self.pointer
        data.vy = value

    @property
    def vel(self):
        cdef VelocityStruct2D* data = <VelocityStruct2D*>self.pointer
        return (data.vx, data.vy)

    @vel.setter
    def vel(self, tuple new_vel):
        cdef VelocityStruct2D* data = <VelocityStruct2D*>self.pointer
        data.vx = new_vel[0]
        data.vy = new_vel[1]
```

| Line | What it does |
|---|---|
| 10 | The plan of our component. |
| 12 | The next job looks like a number from the outside. You write `component.vx`, not `component.vx()`. |
| 13 | Which toy box is it in? |
| 14 | Find our form in the memory. A **pointer** (with a `*`) is an arrow that says: "it's over there". |
| 15 | Read the number of the box, and give it back. |
| 17 | The next job looks like a number from the outside. You write `component.vx`, not `component.vx()`. |
| 18 | How fast does it go sideways? |
| 19 | Find our form in the memory. A **pointer** (with a `*`) is an arrow that says: "it's over there". |
| 20 | Read it, and give it back. |
| 22 | The next job is done when you *change* `vx`. |
| 23 | `value` is the new number. |
| 24 | Find our form in the memory. A **pointer** (with a `*`) is an arrow that says: "it's over there". |
| 25 | Write it down. |
| 27 | The next job looks like a number from the outside. You write `component.vx`, not `component.vx()`. |
| 28 | How fast does it go up? |
| 29 | Find our form in the memory. A **pointer** (with a `*`) is an arrow that says: "it's over there". |
| 30 | Read it, and give it back. |
| 32 | The next job is done when you *change* `vy`. |
| 33 | `value` is the new number. |
| 34 | Find our form in the memory. A **pointer** (with a `*`) is an arrow that says: "it's over there". |
| 35 | Write it down. |
| 37 | The next job looks like a number from the outside. You write `component.vx`, not `component.vx()`. |
| 38 | Both speeds at the same time. |
| 39 | Find our form in the memory. A **pointer** (with a `*`) is an arrow that says: "it's over there". |
| 40 | Read both, and give them back. |
| 42 | The next job is done when you *change* `vel`. |
| 43 | `new_vel` is two numbers. |
| 44 | Find our form in the memory. A **pointer** (with a `*`) is an arrow that says: "it's over there". |
| 45 | Write down the first one... |
| 46 | ...and the second one. |

### The helper: what does it need?

```cython title="velocity.pyx" linenums="49"
cdef class VelocitySystem2D(StaticMemGameSystem):
    system_id = StringProperty('velocity')
    processor = BooleanProperty(True)
    type_size = NumericProperty(sizeof(VelocityStruct2D))
    component_type = ObjectProperty(VelocityComponent2D)
    system_names = ListProperty(['velocity','position'])
```

| Line | What it does |
|---|---|
| 49 | The plan of our helper. |
| 50 | Its name is `velocity`. |
| 51 | "I look after many things in one go." |
| 52 | How big is one form? `sizeof` measures it. |
| 53 | This is the little window that belongs to it. |
| 54 | It needs two things from each box: the speed and the place. |

### A new thing comes in

```cython title="velocity.pyx" linenums="56"
    def init_component(self, unsigned int component_index,
        unsigned int entity_id, str zone, args):
        cdef float vx = args[0]
        cdef float vy = args[1]
        cdef MemoryZone memory_zone = self.imz_components.memory_zone
        cdef VelocityStruct2D* component = <VelocityStruct2D*>(
            memory_zone.get_pointer(component_index))
        component.entity_id = entity_id
        component.vx = vx
        component.vy = vy
        return self.entity_components.add_entity(entity_id, zone)
```

| Line | What it does |
|---|---|
| 56 | KivEnt calls this job when somebody makes a new box with a speed. We get the number of an empty form... |
| 57 | ...the number of the box, the name of the room, and the two speeds. |
| 58 | The first number is the speed sideways. |
| 59 | The second one is the speed up. |
| 60 | Where do all our forms live? |
| 61 | Find the empty form... |
| 62 | ...with this number. |
| 63 | Fill it in: the box, |
| 64 | the speed sideways, |
| 65 | and the speed up. |
| 66 | Put it on the list of things that we look after. |

### Make a form empty

```cython title="velocity.pyx" linenums="68"
    def clear_component(self, unsigned int component_index):
        cdef MemoryZone memory_zone = self.imz_components.memory_zone
        cdef VelocityStruct2D* pointer = <VelocityStruct2D*>(
            memory_zone.get_pointer(component_index))
        pointer.entity_id = -1
        pointer.vx = 0.
        pointer.vy = 0.
```

| Line | What it does |
|---|---|
| 68 | KivEnt calls this job to clean a form. |
| 69 | Where do all our forms live? |
| 70 | Find the form... |
| 71 | ...with this number. |
| 72 | It belongs to nobody now. (-1 becomes the biggest number there is, and that means "nobody".) |
| 73 | No speed sideways... |
| 74 | ...and no speed up. |

### A thing goes away

```cython title="velocity.pyx" linenums="76"
    def remove_component(self, unsigned int component_index):
        cdef VelocityComponent2D component = self.components[component_index]
        self.entity_components.remove_entity(component.entity_id)
        super().remove_component(component_index)
```

| Line | What it does |
|---|---|
| 76 | KivEnt calls this job when a box is thrown away. |
| 77 | Get the component with this number. |
| 78 | Take it off our list. |
| 79 | And let `StaticMemGameSystem` do its own cleaning. |

### Push!

This is the same as in the Python helper, but very fast.

```cython title="velocity.pyx" linenums="81"
    def update(self, dt):
        gameworld = self.gameworld
        cdef void** component_data = <void**>(
            self.entity_components.memory_block.data)
        cdef unsigned int component_count = self.entity_components.count
        cdef unsigned int count = self.entity_components.memory_block.count
        cdef unsigned int i, real_index
        cdef PositionStruct2D* pos_comp
        cdef VelocityStruct2D* vel_comp

        for i in range(count):
            real_index = i*component_count
            if component_data[real_index] == NULL:
                continue
            vel_comp = <VelocityStruct2D*>component_data[real_index]
            pos_comp = <PositionStruct2D*>component_data[real_index+1]
            pos_comp.x += vel_comp.vx * dt
            pos_comp.y += vel_comp.vy * dt
```

| Line | What it does |
|---|---|
| 81 | This job is done again and again, many times each second. |
| 82 | A short name. This job doesn't use it. |
| 83 | Get the list with arrows to all the forms... |
| 84 | ...it's here, in the memory. |
| 85 | How many arrows belong to one thing? Two: its speed and its place. |
| 86 | How many things can be in the list? |
| 87 | Two empty places for counting. |
| 88 | An empty arrow for the place... |
| 89 | ...and one for the speed. |
| 91 | Look at all the things, one by one. |
| 92 | Where do its two arrows start? |
| 93 | `NULL` is an arrow that goes nowhere. Is this place empty? |
| 94 | Then go on with the next one. |
| 95 | The first arrow goes to its speed. |
| 96 | The second one goes to its place. |
| 97 | Push it a tiny bit sideways... |
| 98 | ...and a tiny bit up. |

### Tell Kivy its name

```cython title="velocity.pyx" linenums="101"
Factory.register('VelocitySystem2D', cls=VelocitySystem2D)
```

| Line | What it does |
|---|---|
| 101 | Tell Kivy the name of our helper. Now the kv file can use `VelocitySystem2D`. |

## The code: `setup.py`

### Get the tools

```python title="setup.py" linenums="1"
from os import environ, remove
from os.path import dirname, join, isfile
from setuptools import Extension, setup
try:
    from Cython.Build import cythonize
    from Cython.Distutils import build_ext
    have_cython = True
except ImportError:
    have_cython = False
import sys
```

| Line | What it does |
|---|---|
| 1 | `environ` knows the settings of your computer, and `remove` deletes a file. |
| 2 | Tools for files. We only need `isfile`: "is there a file with this name?" |
| 3 | Tools that build things for Python. |
| 4 | Try this: |
| 5 | get the tool that turns Cython into C, a very fast language, |
| 6 | and another tool. (A job with the same name takes its place below.) |
| 7 | It worked! We have Cython. |
| 8 | Didn't it work? |
| 9 | Then remember that we don't have Cython. |
| 10 | A tool that knows about your computer. |

### Which computer is this?

```python title="setup.py" linenums="12"
platform = sys.platform
if platform == 'win32':
    cstdarg = '-std=gnu99'
else:
    cstdarg = '-std=c99'
```

| Line | What it does |
|---|---|
| 12 | Is it Windows, a Mac or Linux? |
| 13 | Is it Windows? |
| 14 | Then use this kind of C. |
| 15 | If not... |
| 16 | ...use this kind. |

### What do we build?

```python title="setup.py" linenums="18"
do_clear_existing = True



velocity_modules = {
    'velocity_module.velocity': ['velocity_module/velocity.pyx',],
    }

velocity_modules_c = {
    'velocity_module.velocity': ['velocity_module/velocity.c',],
    }

check_for_removal = ['velocity_module/velocity.c',]
```

| Line | What it does |
|---|---|
| 18 | Yes, throw the old files away first. |
| 22 | The list of what we build: |
| 23–24 | our helper, from the Cython file. |
| 26 | The same list, for when you don't have Cython: |
| 27–28 | our helper, from the C file. |
| 30 | This old file must go away first. |

### Describe one thing to build

```python title="setup.py" linenums="32"
def build_ext(ext_name, files, include_dirs=[]):
    return Extension(ext_name, files, include_dirs,
        extra_compile_args=[cstdarg, '-ffast-math',])

extensions = []
velocity_extensions = []
cmdclass = {}
```

| Line | What it does |
|---|---|
| 32 | The job needs a name, and the files. |
| 33 | Give back a card that says what to build... |
| 34 | ...and how: with this kind of C, and with fast sums. |
| 36 | An empty list. Nobody uses it. |
| 37 | An empty list for the cards. |
| 38 | An empty list for extra commands. We have none. |

### With Cython

```python title="setup.py" linenums="40"
def build_extensions_for_modules_cython(ext_list, modules):
    ext_a = ext_list.append
    for module_name in modules:
        ext = build_ext(module_name, modules[module_name])
        if environ.get('READTHEDOCS', None) == 'True':
            ext.pyrex_directives = {'embedsignature': True}
        ext_a(ext)
    return cythonize(ext_list, compiler_directives={'language_level': '3'})
```

| Line | What it does |
|---|---|
| 40 | The job for when you have Cython. |
| 41 | `append` puts something at the end of a list. We give it a short name. |
| 42 | Do this for everything in our list. There is only one. |
| 43 | Make the card. |
| 44 | Is this the computer of the website Read the Docs? Yours isn't, so the next line is skipped. |
| 45 | It would add some extra text for the website. |
| 46 | Put the card in the list. |
| 47 | Turn the Cython files into C. `3` means: they are written like Python 3. |

### Without Cython

```python title="setup.py" linenums="49"
def build_extensions_for_modules(ext_list, modules):
    ext_a = ext_list.append
    for module_name in modules:
        ext = build_ext(module_name, modules[module_name])
        if environ.get('READTHEDOCS', None) == 'True':
            ext.pyrex_directives = {'embedsignature': True}
        ext_a(ext)
    return ext_list
```

| Line | What it does |
|---|---|
| 49 | The same job, for when you don't have Cython. |
| 50 | `append` puts something at the end of a list. We give it a short name. |
| 51 | Do this for everything in our list. There is only one. |
| 52 | Make the card. |
| 53 | Is this the computer of the website Read the Docs? Yours isn't, so the next line is skipped. |
| 54 | It would add some extra text for the website. |
| 55 | Put the card in the list. |
| 56 | Give the list back. Here, there is nothing to turn into C. |

### Now do it

```python title="setup.py" linenums="58"
if have_cython:
    if do_clear_existing:
        for file_name in check_for_removal:
            if isfile(file_name):
                remove(file_name)
    velocity_extensions = build_extensions_for_modules_cython(
        velocity_extensions, velocity_modules)
else:
    velocity_extensions = build_extensions_for_modules(velocity_extensions,
        velocity_modules_c)
```

| Line | What it does |
|---|---|
| 58 | Do we have Cython? |
| 59 | Must the old files go? |
| 60 | Then look at each of them... |
| 61 | ...is it there? |
| 62 | Delete it. |
| 63 | Use the job "with Cython"... |
| 64 | ...on our list. |
| 65 | If not... |
| 66 | Use the job "without Cython"... |
| 67 | ...on the other list. |

### Build it!

```python title="setup.py" linenums="70"
setup(
    name='KivEnt Velocity Module',
    description='''A game engine for the Kivy Framework.
        https://github.com/Kovak/KivEnt for more info.''',
    author='Jacob Kovac',
    author_email='kovac1066@gmail.com',
    ext_modules=velocity_extensions,
    cmdclass=cmdclass,
    packages=[
        'velocity_module',
        ],
    package_dir={'velocity_module': 'velocity_module'})
```

| Line | What it does |
|---|---|
| 70 | Python, please build this: |
| 71 | its name, |
| 72 | what it is, |
| 73 | where you can read more, |
| 74 | who made it, |
| 75 | and how to write to them. |
| 76 | These are the cards of what to build. |
| 77 | Extra commands: none. |
| 78 | These folders belong to it: |
| 79–80 | only one, |
| 81 | and this is where it is. |

## The code: `main_with_cython.py`

This is the game from [lesson 3](moving.md), without our Python helper. It gets the fast one instead, in line 14.

### Get the tools

Python doesn't know how to make games. So first, we fetch tools that other people made. `import` means "go and get it".

```python title="main_with_cython.py" linenums="1"
from kivy.app import App
from kivy.uix.widget import Widget
from kivy.clock import Clock
from kivy.core.window import Window
from random import randint, choice
import kivent_core
from kivent_core.gameworld import GameWorld
from kivent_core.systems.position_systems import PositionSystem2D
from kivent_core.systems.renderers import Renderer
from kivent_core.systems.gamesystem import GameSystem
from kivent_core.managers.resource_managers import texture_manager
from kivy.properties import StringProperty
from kivy.factory import Factory
from velocity_module.velocity import VelocitySystem2D
from os.path import dirname, join, abspath
```

| Line | What it does |
|---|---|
| 1 | `App` is an empty app. We build our game on top of it. |
| 2 | A `Widget` is an empty thing on the screen. Our game will be one. |
| 3 | `Clock` is an alarm clock. It can call us later. |
| 4 | `Window` is the window of the game. It knows how wide and how high it is. |
| 5 | Two tools for luck. `randint` picks a number, like throwing dice. `choice` picks one thing from a list. |
| 6 | Get **KivEnt**. This one line also tells Kivy about all of KivEnt's helpers. |
| 7 | `GameWorld` is the box that everything lives in. |
| 8 | The helper that knows **where** things are. |
| 9 | The helper that **draws** things. |
| 10 | `GameSystem` is an empty helper. You can build your own helper on top of it. |
| 11 | `texture_manager` looks after all the pictures. |
| 12 | `StringProperty` holds words. When the words change, the screen changes too. |
| 13 | The list of names, so the kv file can find our helper. |
| 14 | Get our fast helper. It's in the folder `velocity_module`. |
| 15 | Three tools to find files on your computer. |

### Get the pictures

One file can hold many little pictures, like a sheet of stickers. It is called an **atlas**.

```python title="main_with_cython.py" linenums="17"
texture_manager.load_atlas(join(dirname(dirname(abspath(__file__))), 'assets',
    'background_objects.atlas'))
```

| Line | What it does |
|---|---|
| 17 | Load a sheet of stickers. `__file__` is this file. From there we go two folders up, and into the folder `assets`. |
| 18 | The name of the sheet. It has pictures of stars and an asteroid. |

### The game begins

A **class** is a plan, like a drawing of a house. A **def** is one job in that plan. The lines that are moved to the right belong to it.

```python title="main_with_cython.py" linenums="20"
class TestGame(Widget):
    def on_kv_post(self, *args):
        self.gameworld.init_gameworld(
            ['renderer', 'position', 'velocity'],
            callback=self.init_game)
```

| Line | What it does |
|---|---|
| 20 | This is the plan of our game. `Widget` in the brackets means: "start with an empty thing on the screen, and add my own jobs". |
| 21 | Kivy calls this job by itself, when the kv file has been read. `self` means "this game". `*args` catches things that we don't need. |
| 22 | Wake up the helpers. In the next line, we tell which ones. |
| 23 | The names of the helpers. `velocity` is our own! |
| 24 | "When everybody is awake, do the job `init_game`." |

### When all is ready

This is our to-do list. The jobs are done from top to bottom.

```python title="main_with_cython.py" linenums="26"
    def init_game(self):
        self.setup_states()
        self.load_models()
        self.set_state()
        self.draw_some_stuff()
```

| Line | What it does |
|---|---|
| 26 | The job that starts when all the helpers are awake. |
| 27 | Tell the game what "playing" means. |
| 28 | Make the shapes. |
| 29 | Start playing! |
| 30 | Put things on the screen. |

### Make the shapes

A **model** is a shape with a picture on it.

```python title="main_with_cython.py" linenums="32"
    def load_models(self):
        model_manager = self.gameworld.model_manager
        model_manager.load_textured_rectangle('vertex_format_4f', 7., 7.,
            'star1', 'star1-4')
        model_manager.load_textured_rectangle('vertex_format_4f', 10., 10.,
            'star1', 'star1-4-2')
```

| Line | What it does |
|---|---|
| 32 | The job that makes the shapes. |
| 33 | The model manager looks after all the shapes. We give it a short name. |
| 34 | Make a rectangle, 7 wide and 7 high. `vertex_format_4f` means: every corner has 4 numbers. Two say where it is, and two say which part of the picture goes there. |
| 35 | Put the picture `star1` on it, and call the shape `star1-4`. |
| 36 | Make a rectangle, 10 wide and 10 high. `vertex_format_4f` means: every corner has 4 numbers. Two say where it is, and two say which part of the picture goes there. |
| 37 | Put the picture `star1` on it, and call the shape `star1-4-2`. |

### Put them on the screen

Remember the toy box? We make a box, put things in, and give it to the game.

```python title="main_with_cython.py" linenums="39"
    def draw_some_stuff(self):
        init_entity = self.gameworld.init_entity
        for x in range(10000):
            pos = (randint(0, int(Window.width)),
                   randint(0, int(Window.height)))
            model_key = choice(['star1-4', 'star1-4-2'])
            create_dict = {
                'position': pos,
                'velocity': (randint(-75, 75), randint(-75, 75)),
                'renderer': {'texture': 'star1',
                    'model_key': model_key},
            }
            ent = init_entity(create_dict, ['position', 'velocity',
                'renderer'])
```

| Line | What it does |
|---|---|
| 39 | The job that makes the things you see. |
| 40 | `init_entity` makes a new entity. We give it a short name, because we use it a lot. |
| 41 | Do the lines below 10000 times. That's five times as many stars! |
| 42 | Pick a place. How far to the right? Something between 0 and the width of the window. |
| 43 | And how far up? Something between 0 and the height of the window. |
| 44 | Pick a shape: the small star or the bigger one. |
| 45 | Open the box. Now we put the components in: |
| 46 | its place, |
| 47 | its speed. The fast helper wants only the two numbers, without names, |
| 48 | its picture, |
| 49–50 | and its shape. |
| 51 | Give the box to the game. The list says in which order the helpers look at it... |
| 52 | ...and this is the last one. |

### What does "playing" mean?

A game can be in different **states**: a menu, playing, game over. We only have one, and it's called `main`.

```python title="main_with_cython.py" linenums="55"
    def setup_states(self):
        self.gameworld.add_state(state_name='main',
            systems_added=['renderer'],
            systems_removed=[], systems_paused=[],
            systems_unpaused=['renderer', 'velocity'],
            screenmanager_screen='main')
```

| Line | What it does |
|---|---|
| 55 | A job that describes our states. |
| 56 | Make a new state, and call it `main`. |
| 57 | Which helpers may draw now? The one called `renderer`. |
| 58 | Which helpers must stop drawing? Which must take a nap? Nobody. |
| 59 | Which helpers must be awake now? These: `'renderer', 'velocity'`. |
| 60 | Which page do we show? The one called `main`. It is in the kv file. |

### Start playing

Now we switch the state on.

```python title="main_with_cython.py" linenums="62"
    def set_state(self):
        self.gameworld.state = 'main'
```

| Line | What it does |
|---|---|
| 62 | The job that starts the game. |
| 63 | "The game is now in the state `main`." From here on, you see something. |

### Show how fast it goes

The small text in the window says **FPS**. That is how many pictures you see each second. 60 is nice and smooth.

```python title="main_with_cython.py" linenums="66"
class DebugPanel(Widget):
    fps = StringProperty(None)

    def __init__(self, **kwargs):
        super(DebugPanel, self).__init__(**kwargs)
        Clock.schedule_once(self.update_fps)

    def update_fps(self,dt):
        self.fps = str(int(Clock.get_fps()))
        Clock.schedule_once(self.update_fps, .05)
```

| Line | What it does |
|---|---|
| 66 | The plan of a little text box. |
| 67 | A place for the words. It's empty at first. |
| 69 | This job is done when the box is made. |
| 70 | First let `Widget` do its own start. Never forget this line! |
| 71 | Alarm clock: "do `update_fps` as soon as you can". |
| 73 | The job that looks how fast we are. `dt` is how much time went by. We don't use it. |
| 74 | Ask the clock how fast we are. `int` cuts off everything after the dot, and `str` makes words out of the number. |
| 75 | Alarm clock: "do this again in 0.05 seconds". So it goes on and on. |

### The app

The app is the program that you start. It opens the window, and puts the game in it.

```python title="main_with_cython.py" linenums="78"
class CythonVelApp(App):
    def build(self):
        Window.clearcolor = (0, 0, 0, 1.)
```

| Line | What it does |
|---|---|
| 78 | The plan of our app. Kivy looks for the file `cythonvel.kv`. It's almost the same as `yourappname.kv`. |
| 79 | Kivy calls this job to build the app. |
| 80 | Paint the window black. The numbers are red, green, blue, and how solid it is. All go from 0 to 1. |

### Go!

These lines are in almost every Python program.

```python title="main_with_cython.py" linenums="83"
if __name__ == '__main__':
    CythonVelApp().run()
```

| Line | What it does |
|---|---|
| 83 | "Did somebody start this file?" Then do the next line. |
| 84 | Make the app and run it. The window opens! |

!!! success "Wow, you are fast!"
    KivEnt's own helpers are made in the same way.
