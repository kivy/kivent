"""Emitters and particles: how many, where, and what they look like."""
import math

import pytest
from kivent_particles.emitter import TooManyEmitters

# No luck at all, so every particle does the same
EFFECT = {'number_of_particles': 10, 'life_span': 1, 'speed': 0,
          'start_scale': 1, 'end_scale': 1}


@pytest.fixture
def world(make_world):
    return make_world('position', 'rotate', 'scale', 'color', 'particles',
                      'particle_renderer', 'emitters')


@pytest.fixture
def start(world, picture):
    """Make an entity with this effect"""
    def start(position=(0, 0), rotate=0, name='effect', **changes):
        world['emitters'].load_effect_from_data(
            {'texture': picture, **EFFECT, **changes}, name)
        return world.add(position=position, rotate=rotate, emitters=[name])
    return start


def particles(world, entity, index=0):
    """The particles of an emitter, the oldest one first"""
    emitter = entity.emitters.emitters[index]
    found = [each for each in world.having('particles')
             if each.particles.emitter is emitter]
    return sorted(found, key=lambda each: -each.particles.current_time)


def first_after(world, entity, seconds):
    """Wait for a particle, stop the emitter, and let the particle live"""
    while not particles(world, entity):
        world.run(1 / 60)
    entity.emitters.emitters[0].paused = True
    particle = particles(world, entity)[0]
    world.run(seconds - particle.particles.current_time)
    return particle


def test_how_many(world, start):
    """number_of_particles is how many are alive at the same time"""
    entity = start(number_of_particles=20)
    world.run(.5)
    assert len(particles(world, entity)) == pytest.approx(10, abs=1)
    world.run(3)
    assert len(particles(world, entity)) == pytest.approx(20, abs=1)
    assert world.count == len(particles(world, entity)) + 1


def test_they_disappear(world, start):
    entity = start()
    world.run(1)
    entity.emitters.emitters[0].paused = True
    world.run(1.1)
    assert particles(world, entity) == []
    assert world.count == 1


@pytest.mark.parametrize('rotate, offset, direction', [
    (0, 0, (1, 0)), (0, 90, (0, 1)), (math.pi / 2, 0, (0, 1)),
    (math.pi / 2, 90, (-1, 0))])
def test_direction(world, start, rotate, offset, direction):
    """The angle of the entity and that of the effect are added"""
    entity = start((100, 50), rotate, speed=60, emit_angle_offset=offset)
    particle = first_after(world, entity, .5)
    assert particle.position.pos == pytest.approx(
        (100 + 30 * direction[0], 50 + 30 * direction[1]), abs=1.1)


def test_gravity(world, start):
    entity = start(gravity=(0, -100))
    particle = first_after(world, entity, .5)
    assert particle.position.y == pytest.approx(-12.5, abs=1)
    assert particle.particles.velocity == pytest.approx([0, -50], abs=2)


def test_radial_and_tangential_acceleration(world, start):
    """Away from the start, and to the left around it"""
    entity = start(speed=10, radial_acceleration=100)
    particle = first_after(world, entity, .5)
    assert particle.position.pos == pytest.approx((17.5, 0), abs=1.5)
    entity = start(speed=10, tangential_acceleration=20)
    particle = first_after(world, entity, .5)
    assert particle.position.y > 1


def test_changes_from_start_to_end(world, start):
    entity = start(start_scale=1, end_scale=3, start_rotation=0,
                   end_rotation=90, start_color=(200, 0, 0, 255),
                   end_color=(0, 100, 0, 55))
    particle = first_after(world, entity, .5)
    assert particle.scale.sx == pytest.approx(2, abs=.05)
    assert particle.scale.sy == pytest.approx(2, abs=.05)
    assert particle.rotate.r == pytest.approx(math.pi / 4, abs=.05)
    assert particle.color.rgba == pytest.approx((100, 50, 0, 155), abs=5)


def test_circling(world, start):
    """The other type: from the biggest to the smallest radius"""
    entity = start((100, 100), emitter_type=1, max_radius=50, min_radius=10,
                   rotate_per_second=90)
    particle = first_after(world, entity, .5)
    x, y = particle.position.x - 100, particle.position.y - 100
    assert math.hypot(x, y) == pytest.approx(30, abs=1)
    # It starts on the other side
    assert math.degrees(math.atan2(y, x)) == pytest.approx(-135, abs=3)


def test_luck(world, start):
    entity = start(number_of_particles=100, speed=50, speed_variance=20,
                   emit_angle_variance=30, pos_variance=(5, 0))
    world.run(1)
    speeds = [math.hypot(*each.particles.velocity)
              for each in particles(world, entity)]
    angles = [math.degrees(math.atan2(*each.particles.velocity[::-1]))
              for each in particles(world, entity)]
    assert 30 <= min(speeds) < 40 and 60 < max(speeds) <= 70.01
    assert -30.01 <= min(angles) < -10 and 10 < max(angles) <= 30.01


def test_emitter_moves_with_its_entity(world, start):
    entity = start((0, 0), pos_offset=(10, 0))
    world.run(.5)
    entity.position.x = 300
    entity.rotate.r = math.pi / 2
    world.run(.5)
    assert entity.emitters.emitters[0].pos == pytest.approx(
        (300, 10), abs=1e-4)
    # The old ones stay where they are
    places = {round(each.position.x) for each in particles(world, entity)}
    assert places == {10, 300}


def test_add_and_remove_an_effect(world, start):
    entity = start()
    world.run(.5)
    index = world['emitters'].add_effect(entity.entity_id, 'effect')
    assert index == 1
    world.run(.5)
    assert particles(world, entity, 1)
    left = len(particles(world, entity))
    world['emitters'].remove_effect(entity.entity_id, 1)
    assert entity.emitters.emitters[1] is None
    assert world.count == left + 1


def test_too_many_effects(world, start):
    entity = start()
    for _ in range(7):
        world['emitters'].add_effect(entity.entity_id, 'effect')
    with pytest.raises(TooManyEmitters):
        world['emitters'].add_effect(entity.entity_id, 'effect')


def test_remove_the_entity(world, start):
    """Its particles go too, and nobody else's"""
    entity, other = start((0, 0)), start((100, 0))
    world.run(.5)
    world.gameworld.remove_entity(entity.entity_id)
    assert world.count == len(particles(world, other)) + 1
    world.run(2)
    assert len(particles(world, other)) == pytest.approx(10, abs=1)


def test_clear_entities(world, start):
    start(), start()
    world.run(.5)
    world.gameworld.clear_entities()
    assert world.count == 0
    world.run(.5)
    assert world.count == 0


def test_save_and_load(world, start, tmp_path):
    entity = start(speed=70, gravity=(1, 2), emit_angle_offset=30,
                   start_color=(1, 2, 3, 4), life_span=2)
    system, path = world['emitters'], str(tmp_path / 'fire.kep')
    emitter = entity.emitters.emitters[0]
    system.pickle_effect(emitter, path)
    assert system.load_effect(path) == 'fire'
    assert set(system.loaded_effects) == {'effect', 'fire'}
    before = system.flatten_effect_to_dict(emitter)
    after = system.flatten_effect_to_dict(system.create_effect('fire'))
    del before['effect_name'], after['effect_name']
    assert after == before


@pytest.mark.parametrize('name, value', [
    ('current_time', .25), ('total_time', 3), ('start_x', 4), ('start_y', 5),
    ('start_pos', [6, 7]), ('velocity_x', 8), ('velocity_y', 9),
    ('velocity', [10, 11]), ('radial_acceleration', 12),
    ('tangential_acceleration', 13), ('emit_radius', 14),
    ('emit_radius_delta', 15), ('rotation_delta', 16), ('scale_delta', 17),
    ('color_delta', [18, 19, 20, 21])])
def test_values_of_a_particle_can_change(world, start, name, value):
    particle = first_after(world, start(), .1)
    setattr(particle.particles, name, value)
    assert getattr(particle.particles, name) == value
