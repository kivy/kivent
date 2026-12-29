---
title: Weapons and bullets
description: What the systems for weapons, bullets and health do.
---

# Weapons and bullets

`kivent_projectiles` has systems for weapons, bullets and health.

!!! warning "This is an experiment"
    The people who made KivEnt call this module experimental. It shows how all the other modules can
    work together. There is no example for it, and it may change. For a small game, your
    [own system](own_system.md) is easier.

## Who does what?

| System | Name | Its job |
|---|---|---|
| `CombatStatsSystem` | `combat_stats` | Remembers health. At 0, the entity is removed. |
| `ProjectileSystem` | `projectiles` | Makes bullets, and hurts what they hit. |
| `ProjectileWeaponSystem` | `projectile_weapons` | Shoots, waits and reloads. |
| `WeaponAISystem` | `weapon_ai` | Shoots by itself when the target is in front. |

## Health alone

You can use this one without all the others:

```python
{'position': (300, 200), 'combat_stats': {'health': 100., 'armor': 5.}}
```

```python
stats = self.gameworld.system_manager['combat_stats']
stats.damage_entity(monster, 30., 0.)    # it loses 30, but the armor takes 5
```

When its health is 0, the entity is removed. Do you want to know when that happens? Put a function in
the message: `'destruction_callback': self.on_dead`. It gets the number of the entity.

## How a shot works

1. You set `entity.projectile_weapons.firing = True`.
2. `ProjectileWeaponSystem` looks: is there a bullet left? Is the last shot long enough ago?
3. `ProjectileSystem` makes an entity for the bullet, with a body, a picture, health and a
   [lifespan](../reference/data.md#LifespanSystem).
4. The bullet gets a kick, and flies.
5. It hits something. [Cymunk](cymunk.md#do-something-on-a-bump) tells `ProjectileSystem`, and that
   takes health from both.

A bullet has as much health as damage. If two bullets of different ships hit each other, each one
loses the damage of the other one. So the strong bullet flies on, and the weak one is gone.

For bullets and weapons you first make a **template**: the plan of one kind. These jobs do it:

- [`register_projectile_template`](../reference/projectiles.md#ProjectileSystem.register_projectile_template)
  makes a kind of bullet, and gives you its number.
- [`register_weapon_template`](../reference/projectiles.md#ProjectileWeaponSystem.register_weapon_template)
  makes a kind of weapon. Its `ammo_type` is the number of the bullet. Its `barrel_offsets` say where the
  bullets come out: a list of pairs `(sideways, forward)`, one for each barrel.
- [`add_origin_collision_type`](../reference/projectiles.md#ProjectileSystem.add_origin_collision_type)
  says which things can be hurt.

A bullet needs all of these systems in your game: `position`, `rotate`, `cymunk_physics`,
`rotate_renderer`, `emitters`, `projectiles`, `combat_stats` and `lifespan`.

If you use sounds, you must also give both systems a `player_system`. That's a system of your own, with
a job `get_distance_from_player_scalar(position, max_distance)`. It says how loud a sound is, from 0
to 1.

All details: [Projectiles](../reference/projectiles.md).
