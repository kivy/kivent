---
title: Characters from Rigby2D
description: Make a character with bones in Rigby2D, and open it in KivEnt with one line.
---

# Characters from Rigby2D

You don't have to write the bones and the moves of a character by hand. You can make them with the
mouse in a **rig editor**, and open its file in KivEnt:

```python
robot = skeletons.load_rig('robot', 'robot.json')
```

This one line loads the bones, the pictures and all the moves.

KivEnt looks into the file to find out which program it is from. Now it knows one program:
[Rigby2D](https://github.com/jaisurya-dev-art/rigby2d). It is free. For a file from another program,
you get an error that says so.

## Export it

In Rigby2D, choose **File > Export > JSON + atlas**. Set these options for the atlas:

| Option | Set it to |
|---|---|
| Max width | So big that all pictures fit into **one** image |
| Rotation | Off |
| Strip empty columns and rows | Off |
| Premultiplied alpha | Off |

You get three files. Keep them together in one folder:

| File | What is in it |
|---|---|
| `robot.json` | The bones and the moves |
| `robot.atlas` | Where each picture is in the image |
| `robot.png` | The image with all pictures |

## Use it

The systems in the kv file are the same as for [every character made of bones](skeleton.md#the-systems).

```python
skeletons = self.ids.skeletons
robot = skeletons.load_rig('robot', 'robot.json')
print(list(robot.moves))
entity_id = skeletons.add_character('robot', (300, 100), 'stand')
skeletons.play(entity_id, 'walk')
```

- `self.ids.skeletons` is the system from the kv file.
- `load_rig` loads everything, and gives the character the name `robot`. You don't have to load the
  image before.
- `print` shows the names of the moves. They have the same names as the animations in Rigby2D.
- `add_character` makes a robot at the place `(300, 100)`, and lets it stand.
- `play` lets it walk.

From here on, everything works as with other characters: `play`, `show`, `hold` and `point_on`. With
`load_move` and `add_move`, you can give it more moves.

A move that ends as it begins is a **loop**: it starts again by itself.

## Clothes

In Rigby2D, clothes are called **skins**:

```python
print(robot.skins)
skeletons.wear(entity_id, 'winter')
skeletons.wear(entity_id)
```

- The first line shows the names of all skins.
- The second line puts the clothes `winter` on this robot. Other robots keep theirs.
- The last line puts its normal clothes on again.

## Pictures that change

A picture can change in the middle of a move. For example, a hand opens, or a sword appears. You
don't have to do anything for it.

## What does not work

KivEnt turns bones, and only the first one can also move to another place. So these things are left
out:

- pictures that bend (**meshes**)
- bones that get longer, shorter or slanted
- colors that change during a move
- helpers other than **IK**, for example physics

KivEnt writes in the log what is missing, and you can ask for it:

```python
print(robot.notes)
```

An empty list means that everything can be shown.

A character can have up to 32 bones and 48 pictures. A picture that is turned on its bone needs one
more bone. Rigby2D has no [touch areas](skeleton.md#do-they-touch) for KivEnt, so `touch` doesn't
work with these characters.
