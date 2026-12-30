"""Health, weapons, bullets, and weapons that shoot by themselves."""
import math
from types import SimpleNamespace

import pytest
from kivent_core.managers import sound_manager
from kivent_projectiles.weapons import TooManyWeapons

try:
    from kivy.core.audio_output import Sound
except ImportError:     # Kivy 2
    from kivy.core.audio import Sound

SINGLESHOT, MISSLE, MULTISHOT = 1, 2, 3
TARGET = 50


@pytest.fixture
def health(make_world):
    """A world that only has health"""
    return make_world('position', 'combat_stats')


def test_health_and_armor(health):
    entity = health.add(position=(0, 0),
                        combat_stats={'health': 100, 'armor': 5})
    health['combat_stats'].damage_entity(entity.entity_id, 30, 0)
    assert entity.combat_stats.health == 75
    # 3 of the armor don't help
    health['combat_stats'].damage_entity(entity.entity_id, 30, 3)
    assert entity.combat_stats.health == 47
    assert entity.combat_stats.max_health == 100


def test_strong_armor_does_not_heal(health):
    entity = health.add(position=(0, 0),
                        combat_stats={'health': 100, 'armor': 50})
    health['combat_stats'].damage_entity(entity.entity_id, 30, 0)
    assert entity.combat_stats.health == 100


def test_no_health_left(health):
    hits, gone = [], []
    entity = health.add(position=(0, 0), combat_stats={
        'health': 50, 'on_hit_callback': hits.append,
        'destruction_callback': gone.append})
    entity_id = entity.entity_id
    health['combat_stats'].damage_entity(entity_id, 20, 0)
    health.run(.1)
    assert (hits, gone, health.count) == ([entity_id], [], 1)
    health['combat_stats'].damage_entity(entity_id, 30, 0)
    health.run(.1)
    assert (hits, gone, health.count) == ([entity_id] * 2, [entity_id], 0)


@pytest.fixture
def world(make_world, picture):
    world = make_world(
        'position', 'rotate', 'scale', 'color', 'cymunk_physics',
        'rotate_renderer', 'particles', 'particle_renderer', 'emitters',
        'combat_stats', 'projectiles', 'projectile_weapons', 'weapon_ai',
        'lifespan')
    model = world.gameworld.model_manager.load_textured_rectangle(
        'vertex_format_4f', 8, 8, picture, 'bullet', do_copy=True)
    world.bullets = {}
    for kind in (SINGLESHOT, MISSLE, MULTISHOT):
        world.bullets[kind] = world['projectiles'].register_projectile_template(
            f'bullet{kind}', 10, 2, kind, picture, model, 4, 4, 1, 1000, 360,
            lifespan=2)
    world['projectiles'].add_origin_collision_type(TARGET)
    return world


@pytest.fixture
def arm(world):
    """Make an entity with a weapon"""
    def arm(kind=SINGLESHOT, angle=0, ai=None, x=0, **changes):
        world['projectile_weapons'].register_weapon_template(
            'gun', 'Big gun', **{
                'projectile_type': kind, 'ammo_type': world.bullets[kind],
                'barrel_count': 1, 'barrel_offsets': [(0, 20)],
                'rate_of_fire': .1, 'reload_time': 1, 'clip_size': 10,
                'projectile_width': 0, 'accel': 300, **changes})
        more = {'weapon_ai': ai} if ai else {}
        return world.add_ball(
            x, 0, angle=angle, collision_type=TARGET,
            combat_stats={'health': 100},
            projectile_weapons={'weapons': ['gun']}, **more)
    return arm


def find_bullets(world):
    """All bullets, the newest one last"""
    return sorted(world.having('projectiles'),
                  key=lambda each: -each.lifespan.current_time)


def fire(world, entity):
    entity.projectile_weapons.firing = True
    world.gameworld.update(1 / 60)


@pytest.mark.parametrize('angle, direction', [
    (0, (1, 0)), (math.pi / 2, (0, 1)), (math.pi, (-1, 0))])
def test_shot(world, arm, angle, direction):
    """It starts in front, and flies where the entity looks"""
    ship = arm(angle=angle)
    fire(world, ship)
    bullet, = find_bullets(world)
    x, y = direction
    assert bullet.position.pos == pytest.approx((20 * x, 20 * y), abs=5.1)
    assert bullet.projectiles.origin_entity == ship.entity_id
    assert (bullet.projectiles.damage, bullet.projectiles.armor_pierce) == (
        10, 2)
    velocity = bullet.cymunk_physics.body.velocity
    assert (velocity.x, velocity.y) == pytest.approx(
        (300 * x, 300 * y), abs=.1)
    # One order is one shot
    world.run(1)
    assert len(find_bullets(world)) == 1
    assert ship.combat_stats.health == 100


def test_bullet_disappears(world, arm):
    fire(world, arm())
    world.run(1.8)
    assert world.count == 2
    world.run(.4)
    assert world.count == 1


def test_barrels(world, arm):
    """One pair (sideways, forward) for each"""
    fire(world, arm(barrel_count=2, barrel_offsets=[(-15, 20), (15, 25)],
                    accel=0))
    assert sorted(each.position.y for each in find_bullets(world)) == (
        pytest.approx([-15, 15], abs=.01))
    assert sorted(each.position.x for each in find_bullets(world)) == (
        pytest.approx([20, 25], abs=.01))


def test_hit(world, arm):
    """The bullet is gone, and the armor helps a bit"""
    ship = arm()
    target = world.add_ball(100, 0, collision_type=TARGET, combat_stats={
        'health': 100, 'armor': 5})
    behind = world.add_ball(150, 0, collision_type=TARGET, combat_stats={})
    fire(world, ship)
    world.run(1)
    assert find_bullets(world) == []
    assert target.combat_stats.health == 100 - (10 + 2 - 5)
    assert behind.combat_stats.health == 100
    assert ship.combat_stats.health == 100


def test_bullet_does_not_hurt_its_own_ship(world, arm):
    """Also if it starts inside of it"""
    ship = arm(barrel_offsets=[(0, 0)])
    fire(world, ship)
    world.run(.5)
    assert ship.combat_stats.health == 100
    assert len(find_bullets(world)) == 1


@pytest.mark.parametrize('swap', [False, True])
@pytest.mark.parametrize('kinds', [
    (SINGLESHOT, SINGLESHOT), (SINGLESHOT, MISSLE), (MISSLE, MULTISHOT)])
@pytest.mark.parametrize('damage, left', [
    ((30, 10), (18, None)), ((10, 30), (None, 18)), ((10, 10), (None, None))])
def test_two_bullets_meet(world, arm, damage, left, kinds, swap):
    """Each one loses the damage of the other one, and 2 for armor_pierce. A
    bullet has as much health as damage. It doesn't matter who is first."""
    # Not too fast, or they jump past each other between two frames
    ships = [arm(kinds[0], accel=100),
             arm(kinds[1], accel=100, x=200, angle=math.pi)]
    bullets = [None, None]
    for i in (1, 0) if swap else (0, 1):
        fire(world, ships[i])
        bullets[i] = find_bullets(world)[-1]
        bullets[i].projectiles.damage = damage[i]
        bullets[i].combat_stats.health = damage[i]
    numbers = [each.entity_id for each in bullets]
    # A missile starts slowly
    world.run(1.4)
    health = {each.entity_id: each.combat_stats.health
              for each in find_bullets(world)}
    assert tuple(health.get(number) for number in numbers) == left
    assert [ship.combat_stats.health for ship in ships] == [100, 100]


def test_bullets_of_the_same_ship_meet(world, arm):
    ship = arm(barrel_count=2, barrel_offsets=[(0, 20), (1, 22)])
    meetings = []
    on_meet = world['projectiles'].on_collision_begin_projectiles
    kind = world['projectiles'].collision_type_index[SINGLESHOT]
    world['cymunk_physics'].add_collision_handler(
        kind, kind,
        begin_func=lambda *args: meetings.append(1) or on_meet(*args))
    fire(world, ship)
    world.run(.3)
    assert meetings
    assert [each.combat_stats.health for each in find_bullets(world)] == [
        10, 10]


def test_custom_collision_type(world, arm):
    hits = []

    def hit(space, arbiter):
        hits.append(arbiter.shapes[1].body.data)
        return True

    world['projectiles'].add_custom_collision_type(TARGET + 1, hit)
    wall = world.add_ball(100, 0, collision_type=TARGET + 1)
    fire(world, arm())
    world.run(.5)
    assert hits == [wall.entity_id]


def hold_fire(world, entity, seconds):
    """Keep the trigger pulled, and count the shots"""
    shots = 0
    left = entity.projectile_weapons.equipped_weapon.in_clip
    for _ in range(round(seconds * 60)):
        fire(world, entity)
        now = entity.projectile_weapons.equipped_weapon.in_clip
        shots += now < left
        left = now
    return shots


def test_rate_of_fire(world, arm):
    ship = arm(rate_of_fire=.25, clip_size=100)
    assert hold_fire(world, ship, 2) == pytest.approx(8, abs=1)


def test_reload(world, arm):
    ship = arm(clip_size=3, ammo_count=4, reload_time=1)
    weapons, gun = ship.projectile_weapons, (
        ship.projectile_weapons.equipped_weapon)
    assert (gun.in_clip, gun.ammo_count) == (3, 4)
    assert hold_fire(world, ship, .5) == 3
    assert (gun.in_clip, weapons.reloading) == (0, True)
    world.run(1.1)
    assert (gun.in_clip, gun.ammo_count, weapons.reloading) == (3, 1, False)
    # Only one is left for the last time
    assert hold_fire(world, ship, 5) == 4
    assert (gun.in_clip, gun.ammo_count) == (0, 0)
    assert hold_fire(world, ship, 3) == 0


def test_clip_that_does_not_fit_the_barrels(world, arm):
    """3 barrels and 4 bullets: it has to stop, and reload"""
    ship = arm(clip_size=4, ammo_count=0, barrel_count=3,
               barrel_offsets=[(-10, 20), (0, 20), (10, 20)])
    assert hold_fire(world, ship, 3) == 2
    assert ship.projectile_weapons.equipped_weapon.in_clip == 0


def test_multishot(world, arm):
    ship = arm(MULTISHOT, shot_count=3, time_between_shots=.1)
    fire(world, ship)
    assert len(find_bullets(world)) == 1
    world.run(.12)
    assert len(find_bullets(world)) == 2
    world.run(.5)
    assert len(find_bullets(world)) == 3
    assert not ship.projectile_weapons.firing
    x = [round(each.position.x) for each in find_bullets(world)]
    assert x[0] - x[1] == pytest.approx(30, abs=6)


def test_missile_gets_faster(world, arm):
    fire(world, arm(MISSLE, accel=100))
    missile, = find_bullets(world)
    world.run(.5)
    first = missile.cymunk_physics.body.velocity.x
    world.run(.5)
    assert first == pytest.approx(50, abs=3)
    assert missile.cymunk_physics.body.velocity.x == pytest.approx(
        2 * first, abs=3)


def test_several_weapons(world, arm):
    ship = arm()
    system = world['projectile_weapons']
    system.register_weapon_template(
        'cannon', 'Old cannon', projectile_type=SINGLESHOT, clip_size=2,
        barrel_count=1, barrel_offsets=[(0, 30)])
    system.set_weapon_at_position(ship.entity_id, 'cannon', 1)
    assert system.get_current_weapon_name(ship.entity_id) == 'Big gun'
    ship.projectile_weapons.current_weapon = 1
    assert system.get_current_weapon_name(ship.entity_id) == 'Old cannon'
    kinds = [each.projectile_type for each in ship.projectile_weapons.weapons]
    assert kinds[:2] == [SINGLESHOT] * 2 and not any(kinds[2:])


def test_two_ships_have_their_own_ammunition(world, arm):
    first, second = arm(), arm(x=500)
    hold_fire(world, first, .5)
    assert first.projectile_weapons.equipped_weapon.in_clip < 10
    assert second.projectile_weapons.equipped_weapon.in_clip == 10


def test_too_many_weapons(world, arm):
    ship = arm()
    places = len(ship.projectile_weapons.weapons)
    with pytest.raises(TooManyWeapons):
        world.add_ball(0, 200, projectile_weapons={
            'weapons': ['gun'] * (places + 1)})


@pytest.mark.parametrize('x, y, seen', [
    (200, 0, True), (200, 33, True), (200, 150, False), (-200, 0, False),
    (600, 0, False)])
def test_weapon_ai(world, arm, x, y, seen):
    """It shoots at what is in front, and not too far away"""
    target = world.add_ball(x, y, collision_type=TARGET, combat_stats={})
    arm(ai={'target_id': target.entity_id, 'line_of_sight': 400})
    world.run(.1)
    assert bool(find_bullets(world)) is seen


def take_id(world, entity_id, **components):
    """Make entities until one gets this entity_id, which was used before"""
    others = []
    while True:
        entity = world.add(**components)
        if entity.entity_id == entity_id:
            break
        others.append(entity.entity_id)
    for each in others:
        world.gameworld.remove_entity(each)
    return entity


def test_weapon_ai_forgets_a_removed_target(world, arm):
    target = world.add_ball(200, 0, collision_type=TARGET, combat_stats={})
    ship = arm(ai={'target_id': target.entity_id}, rate_of_fire=.01)
    world.run(.1)
    assert find_bullets(world)
    world.gameworld.remove_entity(target.entity_id)
    world.gameworld.update(1 / 60)
    assert ship.weapon_ai.target_id == 2 ** 32 - 1


def test_weapon_ai_does_not_aim_at_its_own_bullet(world, arm):
    """The next bullet gets the entity_id of the dead target"""
    target = world.add_ball(200, 0, collision_type=TARGET, combat_stats={})
    target_id = target.entity_id
    ship = arm(ai={'target_id': target_id}, rate_of_fire=.01)
    ship.projectile_weapons.firing = False
    world.gameworld.remove_entity(target_id)
    # Fire again and again in the same frame, until a bullet has this number
    weapons = world['projectile_weapons']
    for _ in range(100):
        ship.projectile_weapons.firing = True
        weapons.update(1 / 60)
        if target_id in [each.entity_id for each in find_bullets(world)]:
            break
    else:
        pytest.fail('No bullet got the entity_id')
    ship.projectile_weapons.firing = False
    before = len(find_bullets(world))
    world.run(.3)
    assert ship.weapon_ai.target_id == 2 ** 32 - 1
    assert len(find_bullets(world)) <= before


@pytest.mark.parametrize('set_later', [False, True])
def test_weapon_ai_leaves_a_stranger_alone(world, arm, set_later):
    """Somebody else has the entity_id of the target, before the weapon
    looked again"""
    target = world.add_ball(200, 0, collision_type=TARGET, combat_stats={})
    target_id = target.entity_id
    ship = arm(ai={'target_id': None if set_later else target_id})
    if set_later:
        ship.weapon_ai.target_id = target_id
    world.gameworld.remove_entity(target_id)
    take_id(world, target_id)
    world.gameworld.remove_entity(target_id)
    stranger = world.add_ball(200, 0, collision_type=TARGET, combat_stats={})
    assert stranger.entity_id == target_id
    world.run(.5)
    assert find_bullets(world) == []
    # Unless the game says so
    ship.weapon_ai.target_id = target_id
    world.run(.1)
    assert find_bullets(world)


def test_weapon_ai_gets_a_new_target(world, arm):
    first = world.add_ball(200, 0, collision_type=TARGET, combat_stats={})
    second = world.add_ball(0, 200, collision_type=TARGET, combat_stats={})
    ship = arm(ai={'target_id': first.entity_id}, angle=math.pi / 2)
    world.run(.2)
    assert find_bullets(world) == []
    ship.weapon_ai.target_id = second.entity_id
    world.run(.2)
    assert find_bullets(world)


def test_shooter_is_removed_before_the_bullet_hits(world, arm):
    ship = arm()
    target = world.add_ball(200, 0, collision_type=TARGET, combat_stats={})
    fire(world, ship)
    world.gameworld.remove_entity(ship.entity_id)
    world.run(1)
    assert target.combat_stats.health == 88


class Ears:
    """Says how loud a sound is, from where the player is"""

    def __init__(self):
        self.places = []

    def get_distance_from_player_scalar(self, position, max_distance):
        self.places.append((round(position[0]), round(position[1])))
        return .5


def test_sounds(world, arm, monkeypatch):
    """A shot, a hit, and both sounds of reloading"""
    played = []

    class Silent(Sound):
        def play(self):
            played.append((self.source, self.volume))

    monkeypatch.setattr(sound_manager, 'SoundLoader', SimpleNamespace(
        load=lambda path: Silent(source=path)))
    sounds = world.gameworld.sound_manager
    sounds.sound_volume = 1
    numbers = {name: sounds.load_sound(name, name, track_count=1)
               for name in ('other', 'fire', 'hit', 'begin', 'end')}
    ears = Ears()
    world['projectiles'].player_system = ears
    world['projectile_weapons'].player_system = ears
    ship = arm(clip_size=1, ammo_count=1, reload_time=.5,
               fire_sound=numbers['fire'], reload_begin_sound=numbers['begin'],
               reload_end_sound=numbers['end'])
    world.add_ball(100, 0, collision_type=TARGET, combat_stats={})

    fire(world, ship)
    bullet, = find_bullets(world)
    bullet.projectiles.hit_sound = numbers['hit']
    assert played == [('fire', .5)]
    world.run(.5)
    assert played[1:] == [('hit', .5)]
    fire(world, ship)
    assert played[2:] == [('begin', .5)]
    world.run(.6)
    assert played[3:] == [('end', .5)]
    # The hit is where the bullet was, and the others are at the ship
    assert ears.places[0] == ears.places[2] == ears.places[3] == (0, 0)
    assert 80 < ears.places[1][0] < 100
