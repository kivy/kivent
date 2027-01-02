---
title: How KivEnt works
description: Entities, components, systems and the GameWorld in one picture, and a guide for each part.
---

# How KivEnt works

The [tutorial](../tutorial/index.md) shows you how to **make** things. These pages explain how
things **work**, so you can make what is not in any tutorial.

Read the first three in this order. Pick the others when you need them.

| Page | The question it answers |
|---|---|
| **[init_entity](init_entity.md)** | What is this big dictionary, and who reads it? |
| **[Game systems](game_systems.md)** | Which systems are there, and how do they work together? |
| **[Make your own system](own_system.md)** | How do I add something that KivEnt doesn't have? |
| [Drawing](drawing.md) | Which renderer do I need? Why did *all* my pictures change size? |
| [Camera](camera.md) | How do I follow the hero, zoom and scroll? |
| [States and screens](states.md) | How do I make a menu, a pause and a game over? |
| [Pictures, animations and sounds](managers.md) | How do I load things? |
| [Bumping with Cymunk](cymunk.md) | Where does the physics come from? |
| [Smoke and fire](particles.md) | How do I make particles? |
| [Trails](trails.md) | How do I get a soft band behind my ship or my sword? |
| [Maps](maps.md) | How do I show a map from Tiled? |
| [Saving a game](saving.md) | How does the player go on tomorrow? |
| [Weapons and bullets](projectiles.md) | What is in the projectiles module? |
| [Characters made of bones](skeleton.md) | How does my hero walk and wave without a hundred pictures? |
| [Characters from Rigby2D](rigs.md) | How do I open a character that I made with the mouse? |
| [Night and lights](lighting.md) | How do I make it dark, and give my hero a lantern? |
| [Shadows](shadows.md) | How do walls stop the light, and how does my hero get a shadow? |
| [Finding the way](paths.md) | How do ghosts find their way around walls? |
| [Running and jumping](platformer.md) | How does my hero jump over a hole, and walk up a hill? |
| [Memory and zones](memory.md) | Which numbers do I write in `size_of_gameworld` and `zones`? |
| [Fast Python](fast_python.md) | My game is slow. What now? |

## The whole idea in one picture

<figure class="drawing" markdown="0">
<svg viewBox="0 0 760 330" role="img" aria-label="An entity is a row of numbers. Each number points to a component in a system.">
<g class="t"><text x="10" y="24" class="b">Systems keep the data</text><text x="10" y="214" class="b">Entities only keep numbers</text></g>
<g class="sys"><rect x="10" y="40" width="230" height="110" rx="8"/><rect x="265" y="40" width="230" height="110" rx="8"/><rect x="520" y="40" width="230" height="110" rx="8"/></g>
<g class="t"><text x="24" y="64" class="b">position</text><text x="279" y="64" class="b">rotate</text><text x="534" y="64" class="b">rotate_renderer</text></g>
<g class="cell"><rect x="24" y="78" width="62" height="56"/><rect x="94" y="78" width="62" height="56" class="hot"/><rect x="164" y="78" width="62" height="56"/><rect x="279" y="78" width="62" height="56" class="hot"/><rect x="349" y="78" width="62" height="56"/><rect x="419" y="78" width="62" height="56"/><rect x="534" y="78" width="62" height="56"/><rect x="604" y="78" width="62" height="56"/><rect x="674" y="78" width="62" height="56" class="hot"/></g>
<g class="t m"><text x="55" y="98">0</text><text x="125" y="98">1</text><text x="195" y="98">2</text><text x="310" y="98">0</text><text x="380" y="98">1</text><text x="450" y="98">2</text><text x="565" y="98">0</text><text x="635" y="98">1</text><text x="705" y="98">2</text></g>
<g class="t m s"><text x="125" y="120">300, 200</text><text x="310" y="120">1.5</text><text x="705" y="120">asteroid</text></g>
<g class="line"><path d="M285 236 C285 190 125 200 125 138"/><path d="M395 236 C395 190 310 200 310 138"/><path d="M505 236 C505 190 705 200 705 138"/></g>
<g class="cell"><rect x="120" y="236" width="110" height="56"/><rect x="230" y="236" width="110" height="56" class="hot"/><rect x="340" y="236" width="110" height="56" class="hot"/><rect x="450" y="236" width="110" height="56" class="hot"/></g>
<g class="t m"><text x="175" y="258" class="s">entity</text><text x="285" y="258" class="s">position</text><text x="395" y="258" class="s">rotate</text><text x="505" y="258" class="s">rotate_renderer</text><text x="175" y="281" class="b">7</text><text x="285" y="281" class="b">1</text><text x="395" y="281" class="b">0</text><text x="505" y="281" class="b">2</text></g>
<g class="t"><text x="120" y="318" class="s">Entity 7: "My position is number 1 there, my rotation is number 0, my picture is number 2."</text></g>
</svg>
</figure>

- A **component** is a bit of data: one position, or one angle, or one picture.
- A **system** keeps all components of one kind, and works with them.
- An **entity** has no data at all. It's a number, and a list that says which components belong
  to it.
- The **GameWorld** owns everything. It makes entities, and tells the systems to work.

Why so complicated? Because all positions are next to each other in memory. The computer can
run through thousands of them very quickly. That's why KivEnt can move more things than
normal widgets can.
