---
title: How to read code
description: Never read Python before? Learn the few signs you need for the KivEnt lessons.
---

# How to read code

**Code looks scary. But it's only a list of things to do.**

The computer reads it from top to bottom, one line at a time. Here are the words that you see again and again.

## The words

| You see | It means |
|---|---|
| `import kivy` | Go and get a tool that somebody else made. |
| `lives = 3` | Put `3` in a box, and write `lives` on the box. |
| `self` | "Me". In a game, `self.lives` means: the lives of *this* game. |
| `# hello` | A note for people. The computer skips it. |
| `'hello'` | Words. They always have quotes around them. |
| `[1, 2, 3]` | A list of things. |
| `{'color': 'red'}` | A list with names. Ask for `'color'`, and you get `'red'`. |
| `None` | Nothing. |
| `lives += 1` | One more. |
| `lives -= 1` | One less. |

## Jobs

A **def** is a job with a name. The lines below it that are moved to the right belong to the job.

```python
def jump(self):
    self.play('jump')
```

Writing a job does nothing yet. You have to ask for it:

```python
self.jump()
```

## Plans

A **class** is a plan, like a drawing of a house. You can build many houses from one drawing.

```python
class Game(Widget):
```

This is a plan for a `Game`. It starts with everything that a `Widget` can already do.

## Questions

**If** asks a question. Only when the answer is "yes", the computer does the lines that are moved to the right.

```python
if lives == 0:
    game_over()
else:
    play()
```

`==` asks "is it the same?". One `=` puts something in a box, and two `==` ask a question.

## Again and again

**For** does the same thing many times.

```python
for n in range(4):
    make_a_star()
```

This makes 4 stars. `n` counts along: 0, 1, 2, 3. Yes, computers start at 0!

## The space on the left is important

Python looks at how far a line is moved to the right. That's how it knows what belongs together. So when you type code, copy the
spaces on the left too.

## Two kinds of files

| File | What is in it? |
|---|---|
| `main.py` | **Python**: what the game *does* |
| `yourappname.kv` | **kv**: how the game *looks* |

A kv file is a list of things, and what they are like:

```yaml
Label:
    text: 'Hello!'
    font_size: 24
```

"Make a label. Its words are *Hello!*, and its letters are 24 big."

!!! success "That's all you need!"
    You don't have to remember it. Come back here when you see a word that you don't know. Now go and make
    [your first game](first_game.md).
