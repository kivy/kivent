---
title: "The haunted forest, step 5: the sword"
description: Add a sword, points, lives, sounds and spooky music.
---

<!-- Written by scripts/lessons/write.py. Change scripts/lessons/pages/tutorial/forest/sword.md instead. -->

# 5. The sword

**Now it is a real game.**

![The heroine hits monsters with her sword, and the score goes up](../../images/tutorial/forest_5.gif){ .game }

## Play it

1. Type this:

    ```bash
    cd examples/18_haunted_forest
    python main.py
    ```

2. Tap the **left** side to jump, and the **right** side to swing the sword.

## The idea

Now we put everything together: a sword, points, lives, sounds, spooky music, and an end.

## The code: `main.py`

Here is every part that is new, or that has a change in it. We always show the whole part, so you can see where the new lines go. Open the file in your editor, and read along. The numbers next to the code are the same as the numbers there.

[Is this your first code? Read this first.](../reading_code.md)

### Get the tools

Python doesn't know how to make games. So first, we fetch tools that other people made. `import` means "go and get it".

```python title="main.py" linenums="1"
"""The haunted forest: jump, swing your sword, and don't get caught!"""
from os.path import abspath, dirname, join
from random import choice

import kivent_core
from kivent_core.managers.resource_managers import texture_manager
from kivent_core.systems.gamesystem import GameSystem
from kivy.app import App
from kivy.clock import Clock
from kivy.core.window import Window
from kivy.factory import Factory
from kivy.lang import Builder
from kivy.properties import NumericProperty, StringProperty
from kivy.uix.widget import Widget
```

| Line | What it does |
|---|---|
| 1 | Three quotes make a note for people. Python skips it. |
| 2 | Three tools to find files on your computer. |
| 3 | `choice` picks one thing from a list. It picks the next monster. |
| 5 | Get **KivEnt**. This one line also tells Kivy about all of KivEnt's helpers. |
| 6 | `texture_manager` looks after all the pictures. |
| 7 | `GameSystem` is an empty helper. You can build your own helper on top of it. |
| 8 | `App` is an empty app. We build our game on top of it. |
| 9 | `Clock` is an alarm clock. It can call us later. |
| 10 | `Window` is the window of the game. It can hear your keyboard. |
| 11 | `Factory` is a list of names. We put our own helper on it, so the kv file can find it. |
| 12 | `Builder` reads the kv words, which describe how things look. |
| 13 | One holds a number, the other holds words. When they change, the screen changes too. |
| 14 | A `Widget` is an empty thing on the screen. Our game will be one. |

### A new helper: watch out!

This helper looks how close every monster is.

```python title="main.py" linenums="59"
class Monster(GameSystem):
    """Checks if a monster touches the heroine or her sword."""

    def update(self, dt):
        game = self.gameworld.parent
        heroine = self.gameworld.entities[game.heroine]
        for monster in self.components:
            if monster is None:
                continue
            place = self.gameworld.entities[monster.entity_id].position
            ahead = place.x - heroine.position.x
            above = abs(place.y - heroine.position.y)
            if (game.swinging and monster.kind != 'skull'
                    and 0 < ahead < 190 and above < 90):
                game.hit(monster.entity_id)
            elif abs(ahead) < 60 and above < 75:
                game.ouch(monster.entity_id)
```

| Line | What it does |
|---|---|
| 59 | The plan of our helper. |
| 60 | A note for people: what does this helper do? |
| 62 | This job is done again and again, many times each second. `dt` is the time since the last time. It's very small, like 0.02 seconds. |
| 63 | The game world is in the game. So its `parent` is the game. |
| 64 | Find the box of the heroine. |
| 65 | Look at all the monsters, one by one. |
| 66 | Is this place empty? |
| 67 | Then go on with the next one. |
| 68 | Find its box, and take its place out. |
| 69 | How far is it in front of her? |
| 70 | How much higher or lower is it? `abs` takes the minus away: -20 is also 20 far. |
| 71 | Is she swinging her sword? And is it *not* the skull? (`!=` means "is not".) |
| 72 | And is it in front of her, and close enough? |
| 73 | Then she hits it! |
| 74 | If not: does the monster touch her? |
| 75 | Ouch! |

### The words on the screen

```python title="main.py" linenums="139"
    Label:
        text: f'Score {root.score}     Lives {root.lives}'
        font_size: '24sp'
        size: self.texture_size
        pos: 20, root.height - self.height - 10
    Label:
        text: root.message
        font_size: '32sp'
        halign: 'center'
        size: root.size
''')
```

| Line | What it does |
|---|---|
| 139 | A `Label` shows words. |
| 140 | The words. `{root.score}` is changed into your points, and `{root.lives}` into your lives. When they change, the words change by themselves. |
| 141 | How big are the letters? `sp` means they also look good on a phone. |
| 142 | The box is as big as the words. |
| 143 | Put it at the top, on the left. |
| 144 | A `Label` shows words. |
| 145 | The words. They are empty until the game is over. |
| 146 | Big letters! |
| 147 | Put the words in the middle, from left to right. |
| 148 | As big as the thing it is in. |
| 149 | The end of the long text. |

### The game begins

Now we are back in Python. A **class** is a plan, like a drawing of a house. A **def** is one job in that plan.

```python title="main.py" linenums="152"
class Game(Widget):
    score = NumericProperty(0)
    lives = NumericProperty(3)
    message = StringProperty('')
    swinging = False

    def on_kv_post(self, base_widget):
        self.gameworld = self.ids.gameworld
        self.gameworld.init_gameworld([
            'position', 'mover', 'heroine', 'monster', 'animation', 'camera',
            'scenery', 'renderer'], callback=self.start)
```

| Line | What it does |
|---|---|
| 152 | The plan of our game. `Widget` in the brackets means: "start with an empty thing on the screen, and add my own jobs". |
| 153 | Your points. You start with 0. |
| 154 | Your lives. You start with 3. |
| 155 | The words in the middle of the screen. Empty at first. |
| 156 | Is she swinging her sword? No, not yet. |
| 158 | Kivy calls this job by itself, when the kv words have been read. `self` means "this game". |
| 159 | Find the thing called `gameworld` in the kv words, and remember it. |
| 160 | Wake up the helpers: |
| 161 | their names... |
| 162 | ...and the last ones. When everybody is awake, do the job `start`. |

### When all is ready

This is our to-do list. The jobs are done from top to bottom.

```python title="main.py" linenums="164"
    def start(self):
        self.load_pictures()
        self.load_sounds()
        self.gameworld.add_state(
            state_name='main', screenmanager_screen='main',
            systems_added=['scenery', 'renderer'],
            systems_unpaused=['mover', 'heroine', 'monster', 'animation'])
        self.gameworld.add_state(
            state_name='game over', screenmanager_screen='main',
            systems_paused=['mover', 'heroine', 'monster', 'animation'])
        self.gameworld.state = 'main'
        self.make_forest()
        self.make_heroine()
        Window.bind(on_key_down=self.on_key)
        Clock.schedule_interval(self.make_monster, 1.6)
```

| Line | What it does |
|---|---|
| 164 | The job that starts when all the helpers are awake. |
| 165 | Get the pictures. |
| 166 | Get the sounds and the music. |
| 167 | A game can be in different **states**: playing, or game over. Make a new state: |
| 168 | its name is `main`, and it shows the page `main`. |
| 169 | Which helpers may draw now? The one for the scenery, and the one for everything that is alive. |
| 170 | Which helpers must wake up? These four. They take a nap when the game is over. |
| 171 | A game can be in different **states**: playing, or game over. Make a new state: |
| 172 | This one is called `game over`. It shows the same page. |
| 173 | Which helpers must take a nap? The same four. So everything stands still. |
| 174 | "The game is now in the state `main`." The helpers are awake. |
| 175 | Make the forest. |
| 176 | Make the heroine. |
| 177 | "Window, when somebody presses a key, do the job `on_key`." |
| 178 | Alarm clock: "do `make_monster` every 1.6 seconds". |

### Get the pictures

One file holds many little pictures, like a sheet of stickers. It is called an **atlas**.

```python title="main.py" linenums="180"
    def load_pictures(self):
        pictures = texture_manager.load_atlas(join(ASSETS, 'scenery.atlas'))
        pictures |= texture_manager.load_atlas(join(ASSETS, 'actors.atlas'))
        for name, key in pictures.items():
            width, height = texture_manager.get_size(key)
            self.gameworld.model_manager.load_textured_rectangle(
                'vertex_format_4f', width, height, name, name)
        for name, count in (
                ('run', 7), ('jump', 4), ('hound', 5), ('ghost', 4),
                ('skull', 8), ('poof', 8), ('attack', 5)):
            self.gameworld.animation_manager.load_animation(name, count, [
                {'texture': f'{name}{n}', 'model': f'{name}{n}', 'duration': 80}
                for n in range(1, count + 1)])
```

| Line | What it does |
|---|---|
| 180 | The job that loads the pictures. |
| 181 | Load the sheet with the forest. We get a list with the names of all the pictures. |
| 182 | Load the sheet with the heroine and the monsters. `|=` puts its names in the same list. |
| 183 | Do the lines below for every picture. `name` is its name, and `key` is its number. |
| 184 | How wide and how high is it? |
| 185 | Make a rectangle for it to stand on: |
| 186 | just as big, with this picture, and with the same name. |
| 187 | Now the animations. We say the name, and how many pictures it has: |
| 188 | running, jumping, the hound and the ghost, |
| 189 | the skull, the little cloud when a monster is gone, and the sword. |
| 190 | Make an animation, with this name and this many pictures: |
| 191 | the pictures are called `run1`, `run2`, `run3`... You see each one for 80 thousandths of a second. |
| 192 | `n` counts along: 1, 2, 3, up to the last picture. |

### Get the sounds and the music

```python title="main.py" linenums="194"
    def load_sounds(self):
        sounds = self.gameworld.sound_manager
        for name in ('jump', 'hit', 'ouch'):
            sounds.load_sound(name, join(ASSETS, f'{name}.wav'))
        sounds.load_music('forest', join(ASSETS, 'forest.wav'))
        self.music = sounds.music_dict['forest']['track']
        self.music.loop = True  # again and again
        self.music.volume = .5
        self.music.play()
```

| Line | What it does |
|---|---|
| 194 | The job that loads them. |
| 195 | The sound manager looks after all the sounds. We give it a short name. |
| 196 | Do the next line for three sounds. |
| 197 | Load the sound. Its file is called `jump.wav`, `hit.wav` or `ouch.wav`. |
| 198 | Load the spooky music. |
| 199 | Get the music back, and remember it. We need it when the game is over. |
| 200 | When it's over, it starts from the beginning. |
| 201 | Not too loud! `0` is quiet, and `1` is loud. |
| 202 | Play the music. |

### Play a sound

```python title="main.py" linenums="204"
    def play(self, name):
        self.gameworld.sound_manager.play(name)
```

| Line | What it does |
|---|---|
| 204 | A short job, because we play sounds in many places. |
| 205 | Play the sound with this name. |

### When you tap

```python title="main.py" linenums="232"
    def on_touch_down(self, touch):
        if self.lives == 0:
            self.play_again()
        elif touch.x < self.width / 2:
            self.jump()
        else:
            self.swing()
```

| Line | What it does |
|---|---|
| 232 | Kivy calls this job when you tap. `touch` knows where your finger is. |
| 233 | Is the game over? |
| 234 | Then start again. |
| 235 | If not: is your finger on the left half? |
| 236 | Jump! |
| 237 | If not, it's on the right half. |
| 238 | Swing the sword! |

### When you press a key

```python title="main.py" linenums="240"
    def on_key(self, window, key, scancode, text, modifiers):
        if text == ' ':
            self.jump()
        elif text == 'x':
            self.swing()
```

| Line | What it does |
|---|---|
| 240 | The window calls this job. We only need `text`: the letter on the key. |
| 241 | Is it the space bar? |
| 242 | Jump! |
| 243 | Is it the letter X? |
| 244 | Swing the sword! |

### Jump!

```python title="main.py" linenums="246"
    def jump(self):
        entity = self.gameworld.entities[self.heroine]
        if entity.position.y == 126 and self.lives:  # only from the ground
            entity.heroine.up = 950
            entity.animation.animation = 'jump'
            self.play('jump')
```

| Line | What it does |
|---|---|
| 246 | The job that makes her jump. |
| 247 | Find her box. |
| 248 | Is she on the ground, and does she have any lives left? |
| 249 | Then give her a big push up. Our helper `Heroine` does the rest. |
| 250 | Show the pictures of jumping. |
| 251 | Play the sound. |

### Make a monster

The alarm clock does this job every 1.6 seconds.

```python title="main.py" linenums="253"
    def make_monster(self, dt):
        if self.lives == 0:
            return
        name = choice(list(MONSTERS))
        height, speed = MONSTERS[name]
        x = 480 * self.width / self.height + 100  # just outside the window
        self.make_actor(
            name, x, height, monster={'kind': name},
            mover={'speed': speed, 'end': -100, 'jump_back': 0})
```

| Line | What it does |
|---|---|
| 253 | The job that makes a monster. |
| 254 | Is the game over? |
| 255 | Then stop here. No new monsters! |
| 256 | Pick a monster. Nobody knows which one! |
| 257 | Look in our list: how high up, and how fast? |
| 258 | Where is the right side of the window? 100 more, so you don't see it coming. |
| 259 | Make it: |
| 260 | with its name and its place. For our helper `Monster`, we write down which one it is. |
| 261 | And for `Mover`: how fast, and that it does *not* come back when it's gone. |

### Swing the sword!

```python title="main.py" linenums="270"
    def swing(self):
        if not self.swinging and self.lives:
            self.swinging = True
            entity = self.gameworld.entities[self.heroine]
            entity.animation.animation = 'attack'
            Clock.schedule_once(self.stop_swinging, .4)
```

| Line | What it does |
|---|---|
| 270 | The job for the sword. |
| 271 | Is she *not* swinging yet, and does she have any lives left? |
| 272 | Remember that she is swinging now. The helper `Monster` looks at this! |
| 273 | Find her box. |
| 274 | Show the pictures of the sword. |
| 275 | Alarm clock: "in 0.4 seconds, do `stop_swinging`". |

### Put the sword away

```python title="main.py" linenums="277"
    def stop_swinging(self, dt):
        self.swinging = False
        self.gameworld.entities[self.heroine].animation.animation = 'run'
```

| Line | What it does |
|---|---|
| 277 | The job that the alarm clock does. |
| 278 | She isn't swinging any more. |
| 279 | Show the pictures of running again. |

### A hit!

```python title="main.py" linenums="281"
    def hit(self, monster):
        self.score += 1
        self.play('hit')
        self.poof(monster)
```

| Line | What it does |
|---|---|
| 281 | The job for when the sword hits a monster. |
| 282 | One more point! |
| 283 | Play the sound. |
| 284 | And the monster is gone. |

### Ouch!

```python title="main.py" linenums="286"
    def ouch(self, monster):
        self.lives -= 1
        self.play('ouch')
        self.poof(monster)
        if self.lives == 0:
            self.message = 'The forest got you!\nTap to play again'
            self.gameworld.state = 'game over'
            self.music.stop()
```

| Line | What it does |
|---|---|
| 286 | The job for when a monster touches her. |
| 287 | One life less. |
| 288 | Play the sound. |
| 289 | And the monster is gone. |
| 290 | Was that the last one? |
| 291 | Show these words. `\n` means "go on in the next line". |
| 292 | Now the game is in the state `game over`. The four helpers take a nap. |
| 293 | Stop the music. |

### Play again

```python title="main.py" linenums="295"
    def play_again(self):
        self.score, self.lives, self.message = 0, 3, ''
        self.gameworld.state = 'main'
        self.music.play()
```

| Line | What it does |
|---|---|
| 295 | The job that starts a new game. |
| 296 | No points, three lives, and no words. Three things in one line! |
| 297 | "The game is now in the state `main`." The helpers are awake. |
| 298 | Play the music. |

## What stays the same

You know these parts already. Did you forget one? Go back and look.

| Lines | Part | You saw it in |
|---|---|---|
| 16 | Where are the pictures? | [step 1](trees.md) |
| 18–23 | The list of monsters | [step 4](monsters.md) |
| 26–39 | A new helper: move! | [step 4](monsters.md) |
| 42–56 | A new helper: jump! | [step 3](heroine.md) |
| 78–80 | Tell Kivy about our helper | [step 4](monsters.md) |
| 82–84 | Describe the game | [step 1](trees.md) |
| 86 | What is in the game? | [step 1](trees.md) |
| 87–91 | The game world | [step 1](trees.md) |
| 92–94 | Helper: where is it? | [step 1](trees.md) |
| 95–99 | Our own helper: move! | [step 2](move.md) |
| 100–104 | Our own helper: jump! | [step 4](monsters.md) |
| 105–109 | Our own helper: watch out! | [step 4](monsters.md) |
| 110–112 | Helper: play the animation | [step 3](heroine.md) |
| 113–120 | Helper: the camera | [step 3](heroine.md) |
| 121–132 | Helper: draw it! | [step 3](heroine.md) |
| 133–138 | The page | [step 1](trees.md) |
| 207–219 | Make the forest | [step 2](move.md) |
| 221–227 | Make somebody | [step 3](heroine.md) |
| 229–230 | Make the heroine | [step 3](heroine.md) |
| 263–268 | Poof! | [step 4](monsters.md) |
| 301–303 | The app | [step 1](trees.md) |
| 306–307 | Go! | [step 1](trees.md) |

## Now play with it!

Change one thing, save the file, run the game again, and look.

**Make your own music.** [This page shows how.](sounds.md)

**A very fast skull.** In line 22 of `main.py`, change `'skull': (126, 350)` to `'skull': (126, 700)`. Jump!

**Your own ideas.** What about a bird? A boss? Two swords? You know how to do it now.

!!! success "You made a whole game!"
    You made a forest, a heroine, monsters and a sword. Show it to a friend! :tada:
