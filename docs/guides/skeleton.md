---
title: Characters made of bones
description: Let a hero walk, wave and jump smoothly, with one small picture for every part of the body.
---

# Characters made of bones

You can draw a walk picture by picture. But a hero who walks, waves and jumps soon needs a hundred
pictures. With **bones** you draw every part of the body only once: a head, an arm, a leg. A **move**
says how the bones turn, and KivEnt works out everything in between.

![A robot walks, waves, puts on a party hat and jumps](../images/tutorial/robot.gif){ .game }

You can play with this robot in [Hello, robot!](../tutorial/robot.md). This page explains its files.

## What you need

```bash
python -m pip install kivent-skeleton
```

Until KivEnt 3 is on PyPI, add the address of the [test builds](../install.md).
The packages for the Mac sometimes come later. Until then, [build it yourself](../install.md#build-it-yourself).

| Thing | What it is |
|---|---|
| An atlas | One picture with all the parts of the body |
| A skeleton file | Where the bones are, and which picture is on which bone |
| Moves | A file for every move, such as `walk.json`, or all of them in the skeleton file |

## The systems

```yaml
GameWorld:
    zones: {'general': 100}
    PositionSystem2D:
        system_id: 'position'
        gameworld: gameworld
        zones: ['general']
    SkeletonSystem:
        id: skeletons
        system_id: 'skeleton'
        gameworld: gameworld
        zones: ['general']
    Renderer:
        system_id: 'renderer'
        gameworld: gameworld
        zones: ['general']
        shader_source: '../assets/glsl/positionshader.glsl'
```

`PositionSystem2D` knows where the character stands: the point on the ground between its feet.
`SkeletonSystem` moves the bones. `Renderer` draws the pictures. It comes **after** the bones, or
the picture is always a bit late.

## The skeleton file

Every bone hangs on another one, its **parent**. When the arm turns, the hand comes along. This is a
tiny skeleton with three bones:

```json
{
 "bones": [
  {"name": "body", "x": 0, "y": 101},
  {"name": "arm", "parent": "body", "x": -24, "y": 80},
  {"name": "hand", "parent": "arm", "x": 0, "y": -42, "follow": 5, "calm": 0.6}
 ],
 "parts": [
  {"bone": "body", "image": "robot_body", "x": 0, "y": 48, "width": 90, "height": 100},
  {"bone": "arm", "image": "robot_arm", "x": 0, "y": -20, "width": 26, "height": 60},
  {"bone": "hand", "image": "robot_hand", "x": 0, "y": -24, "width": 36, "height": 66}
 ]
}
```

**A bone** is a point that can turn, like your shoulder.

| Word | What it says |
|---|---|
| `name` | How you call it. |
| `parent` | The bone it hangs on. The parent has to come first in the list. The first bone has none. |
| `x`, `y` | Where it is, seen from its parent. For the first bone: seen from the ground between the feet. |
| `angle` | How it is turned when nothing happens, in degrees. You can leave it out. |
| `follow` | Makes it **loose**, so it swings a bit behind the others. 3 is very loose, and 9 is stiff. |
| `calm` | How soon a loose bone stops to swing. 0 swings for a long time, and 1 doesn't swing back at all. |

**A part** is a picture on a bone. The first part is drawn first, so the last one is in front.

| Word | What it says |
|---|---|
| `bone` | The bone it is on. |
| `image` | The name of the picture. All of them have to be in one atlas. |
| `x`, `y` | Where the middle of the picture is, seen from the bone. |
| `width`, `height` | How big it is. |
| `name` | How you call it in `show`. If you leave it out, it has the name of its bone. |
| `hidden` | `true` hides it until you show it. |

One skeleton can have up to 32 bones, 48 parts and 24 touch areas.

## A move file

A move is a few **key poses** with times. This one lets the hand go up and down once:

```json
{
 "poses": [
  {"time": 0},
  {"time": 0.4, "y": -6, "angles": {"arm": 120, "hand": 20}},
  {"time": 0.8}
 ]
}
```

- After 0 seconds, no bone is turned.
- After 0.4 seconds, the body is 6 lower, the arm is turned by 120 degrees, and the hand by 20 more.
  Degrees go against the clock.
- After 0.8 seconds, everything is back.

A move can also have these words:

| Word | What it says |
|---|---|
| `loop` | `true` starts it again at the end, for a walk. |
| `length` | Only for a loop: after how many seconds it starts again. |
| `travel` | How fast the character moves forward, in pixels per second. |
| `start` | Where a loop begins when it follows another move, in seconds. |

### All moves in the skeleton file

You don't need a file for every move. You can also write the moves into the skeleton file, under
`moves`, each with its name:

```json
{
 "bones": [{"name": "body"}, {"name": "arm", "parent": "body", "y": 80}],
 "parts": [{"bone": "arm", "image": "robot_arm", "width": 26, "height": 60}],
 "moves": {
  "stand": {"poses": [{"time": 0}]},
  "wave": {
   "poses": [
    {"time": 0},
    {"time": 0.4, "angles": {"arm": 120}},
    {"time": 0.8}
   ]
  }
 }
}
```

- `stand` has only one pose, so the robot stands still.
- `wave` lifts the arm and takes it down again.

`load_skeleton` reads them together with the bones, so you don't need `load_move` for them. Both ways
work together: a move that you load later is added, or replaces the one with the same name.

| | Good for |
|---|---|
| A file for every move | Making a game: you change one move without touching the others |
| All in the skeleton file | Sharing a character: one file has everything but the pictures |

!!! tip "Do you want to use the mouse?"
    You can also make the bones and the moves in a program, and
    [open its file in KivEnt](rigs.md).

## Make a character

```python
skeletons = self.ids.skeletons
robot = skeletons.load_skeleton('robot', 'robot.json')
robot.load_move('moves/stand.json')
robot.load_move('moves/walk.json')
entity_id = skeletons.add_character('robot', (300, 100), 'stand')
```

- `self.ids.skeletons` is the system from the kv file.
- `load_skeleton` reads the bones, and gives them a name. Load the atlas before.
- `load_move` reads a move. Its name is the name of the file.
- `add_character` makes a robot at the place `(300, 100)`, and lets it stand. You get the number of
  the entity.

## Let it do something

```python
skeletons.play(entity_id, 'walk')
skeletons.play(entity_id, 'wave', then='stand')
```

You can call `play` at any moment. The robot goes over to the new move smoothly, from every pose.
`then` says what it does after a move that is no loop. `rate=-1` plays a move backwards.

What it is doing now is in its component:

```python
body = self.gameworld.entities[entity_id].skeleton
body.facing = -1
body.scale = 2
x, y = body.point_on('hand')
```

- `body` is the component of this robot.
- `facing` is 1 when it looks to the right, and -1 for the left.
- `scale` makes it larger or smaller.
- `point_on` tells where a bone is, seen from the position of the robot. Use it for a star in its
  hand.

## Hats and other things

```python
skeletons.show(entity_id, 'hat')
skeletons.show(entity_id, 'hat', False)
```

The first line shows all parts with the name `hat`, and the second one hides them.

### Pictures that change during a move

A move can do this by itself. So a fist opens, or a sword appears, at the right moment. Write `show`
into a pose:

```json
{
 "poses": [
  {"time": 0},
  {"time": 0.2, "show": {"hand": false, "open_hand": true}},
  {"time": 0.6}
 ]
}
```

- After 0 seconds, everything looks as usual.
- After 0.2 seconds, the part `hand` is hidden, and the part `open_hand` can be seen.
- After 0.6 seconds, the usual hand is back. `show` counts **from its pose to the next one**, so write
  it into every pose that needs it.

For this, the skeleton file needs both hands. They are two parts on the same bone, and the second one
is hidden at the start:

```json
{"bone": "hand", "image": "robot_hand", "width": 30, "height": 30},
{"name": "open_hand", "bone": "hand", "image": "robot_open_hand",
 "width": 30, "height": 30, "hidden": true}
```

All other parts stay as they are, for example a hat that you have shown with `skeletons.show`. When
another move begins, the pictures of the last move are gone too.

## Do they touch?

Add **touch areas** to the skeleton file. Each one is a thick line along a bone:

```json
"areas": [
 {"name": "hand", "bone": "hand", "start": 0, "end": 0, "y": -36, "radius": 16},
 {"name": "head", "bone": "head", "start": -12, "end": 20, "y": 32, "radius": 32}
]
```

`start` and `end` are the `x` of both ends, `y` is how high the line is, and `radius` is how thick it
is on each side. Then you can ask:

```python
found = skeletons.touch(robot, ['hand'], friend, ['head'])
```

You get `None`, or the names of both areas and the place. Ask after every step with `update_callback`
of the system, so nothing is too fast to be seen.

## Physics

`hold` puts a character in a pose that comes from somewhere else, for example from
[Cymunk](cymunk.md):

```python
skeletons.hold(entity_id, 0, -20, {'head': 30, 'arm': 70})
```

The first bone is at `(0, -20)`, seen from its normal place. The head is turned by 30 degrees, and the
arm by 70. It stays like this until you call `play` again.

## Very many characters

Every character has its own corners in memory: 64 bytes for each part, and 12 more for the order in
which they are drawn. There is room for about 75 KB of corners. For more, tell the `GameWorld`. First
the room for the corners, then the room for the order, in bytes:

```yaml
GameWorld:
    model_format_allocations: {'vertex_format_4f': (500 * 1024, 100 * 1024)}
```

Do you use other models too? Then name their formats here as well, because this list replaces the
normal one.

Everything about these classes: [Skeletons](../reference/skeleton.md).
