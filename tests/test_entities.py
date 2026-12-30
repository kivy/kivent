"""Making and removing entities, and the values of their components."""
from functools import partial

import pytest
from kivent_core.entity import NoComponentActiveError
from kivent_core.memory_handlers.utils import memrange
from kivent_core.systems.position_systems import PositionSystem2D


@pytest.fixture
def world(make_world):
    return make_world('position', 'rotate', 'scale', 'color')


def test_components_keep_their_values(world):
    entity = world.add(position=(3, 4), rotate=.5, scale=2,
                       color=(10, 20, 30, 255))
    assert entity.position.pos == (3, 4)
    assert entity.rotate.r == .5
    assert (entity.scale.sx, entity.scale.sy) == (2, 2)
    assert entity.color.rgba == (10, 20, 30, 255)


def test_components_can_change(world):
    entity = world.add(position=(3, 4), rotate=.5, scale=(2, 3),
                       color=(10, 20, 30, 255))
    entity.position.x = 7
    entity.rotate.r = 1.5
    entity.scale.sy = 5
    entity.color.a = 0
    assert entity.position.pos == (7, 4)
    assert entity.rotate.r == 1.5
    assert (entity.scale.sx, entity.scale.sy) == (2, 5)
    assert entity.color.rgba == (10, 20, 30, 0)


def test_entities_do_not_mix(world):
    entities = [world.add(position=(i, -i)) for i in range(150)]
    assert [e.position.pos for e in entities] == [
        (i, -i) for i in range(150)]
    assert len({e.entity_id for e in entities}) == 150


def test_component_that_it_does_not_have(world):
    entity = world.add(position=(3, 4))
    with pytest.raises(NoComponentActiveError):
        entity.rotate


def test_remove(world):
    entity, other = world.add(position=(1, 1)), world.add(position=(2, 2))
    world.gameworld.remove_entity(entity.entity_id)
    assert world.count == 1
    assert other.position.pos == (2, 2)


def test_remove_twice(world):
    """The second time must not free the place again.

    Two new entities would get the same place. Others have to stay, because
    KivEnt starts from the beginning when nothing is left.
    """
    ids = [world.add(position=(i, i)).entity_id for i in range(5)]
    world.gameworld.remove_entity(ids[2])
    world.gameworld.remove_entity(ids[2])
    new = [world.add(position=(i, -i)) for i in range(5)]
    assert world.count == 9
    assert len({e.entity_id for e in new}) == 5
    assert [e.position.pos for e in new] == [(i, -i) for i in range(5)]


def test_places_are_used_again(world):
    """There is room for 200, so this only works if removing frees them."""
    for i in range(1000):
        world.gameworld.remove_entity(world.add(
            position=(i, i), rotate=0, scale=1,
            color=(0, 0, 0, 0)).entity_id)
    assert world.count == 0


def test_remove_later(world):
    entity_id = world.add(position=(1, 1)).entity_id
    remove = partial(world.gameworld.timed_remove_entity, entity_id)
    remove(0)
    assert world.count == 1
    world.gameworld.update(1 / 60)
    assert world.count == 0


def test_clear_entities(world):
    for i in range(20):
        world.add(position=(i, i))
    world.gameworld.clear_entities()
    assert world.count == 0


def test_clear_one_zone(make_world):
    """Also the last one, if the zone is full"""
    world = make_world('position', 'cymunk_touch', 'cymunk_physics', 'rotate')
    count = 0
    with pytest.raises(MemoryError):
        while True:
            world.gameworld.init_entity(
                {'position': (count, 0)}, ['position'], zone='touch')
            count += 1
    other = world.add(position=(7, 7))
    world.gameworld.clear_entities(zones=['touch'])
    assert world.count == 1
    assert other.position.pos == (7, 7)


def test_memrange_skips_removed_entities(world):
    ids = [world.add(position=(i, i)).entity_id for i in range(150)]
    world.gameworld.remove_entities(ids[:140])
    assert [each.entity_id for each in memrange(
        world.gameworld.entities)] == ids[140:]
    assert [each.x for each in memrange(world['position'].components)] == (
        list(range(140, 150)))


def test_no_component_there(world):
    """Removed and never used places are None, like in a normal list"""
    ids = [world.add(position=(i, i)).entity_id for i in range(5)]
    places = world['position'].components
    assert places[5] is places[150] is None
    world.gameworld.remove_entity(ids[1])
    assert places[1] is None
    assert [each and each.x for each in places[0:6]] == [0, None, 2, 3, 4, None]
    # The next entity gets the hole
    assert world.add(position=(7, 7)).position.x == places[1].x == 7
    world.gameworld.remove_entities(ids)
    assert places[0:150] == [None] * 150
    with pytest.raises(IndexError):
        places[100000]


def test_no_component_there_with_many(world):
    places = world['position'].components
    ids = world.gameworld.init_entities(
        [{'position': (i, i)} for i in range(150)], ['position'])
    assert [each.x for each in places[0:150]] == list(range(150))
    world.gameworld.remove_entities(ids[::2])
    assert [each and each.x for each in places[0:150]] == [
        i if i % 2 else None for i in range(150)]
    with pytest.raises(TypeError):
        world.gameworld.init_entities(
            [{'position': (9, 9)}, {'position': 'wrong'}], ['position'])
    assert places[0:150].count(None) == 75


def test_no_component_there_in_other_zones(make_world):
    world = make_world('position', 'cymunk_touch', 'cymunk_physics', 'rotate')
    other = world.gameworld.init_entity(
        {'position': (3, 4)}, ['position'], zone='touch')
    places = world['position'].components
    there = [i for i, each in enumerate(places) if each is not None]
    assert len(there) == 1 and places[there[0]].pos == (3, 4)
    world.gameworld.remove_entity(other)
    assert places[there[0]] is None


def test_removed_entity_has_a_clear_error(world):
    entity_id = world.add(position=(1, 1)).entity_id
    world.gameworld.remove_entity(entity_id)
    with pytest.raises(NoComponentActiveError):
        world.gameworld.entities[entity_id].position


class Tagged(PositionSystem2D):
    """Uses its component while it is made and removed, like in the docs"""
    seen = []

    def init_component(self, component_index, entity_id, zone, args):
        self.seen = [self.components[component_index]]
        super().init_component(component_index, entity_id, zone, args)
        self.seen.append(self.components[component_index].entity_id)

    def remove_component(self, component_index):
        self.seen.append(self.components[component_index].x)
        super().remove_component(component_index)
        self.seen.append(self.components[component_index])

    def clear_component(self, component_index):
        self.seen.append(self.components[component_index].y)
        super().clear_component(component_index)


def test_own_system_uses_its_component(make_world):
    def before_start(gameworld):
        gameworld.add_widget(Tagged(
            system_id='tagged', gameworld=gameworld, zones=['general']))
        return ['tagged']

    world = make_world('position', before_start=before_start)
    entity_id = world.add(tagged=(5, 6)).entity_id
    tagged = world['tagged']
    world.gameworld.remove_entity(entity_id)
    assert tagged.seen[0] is not None
    assert tagged.seen[1:] == [entity_id, 5, 6, None]


def test_clear_entities_of_a_system(world):
    """The others stay, and removed ones are no problem"""
    turned = [world.add(position=(i, i), rotate=0) for i in range(5)]
    world.add(position=(9, 9))
    world.gameworld.remove_entity(turned[2].entity_id)
    world['rotate'].clear_entities()
    assert world.count == 1


def test_full_zone(make_world):
    """An error is fine, but what is there has to stay as it is."""
    world = make_world('position', general=10)
    entities = []
    with pytest.raises(MemoryError):
        for i in range(100000):
            entities.append(world.add(position=(i, i)))
    assert len(entities) >= 10
    assert [e.position.pos for e in entities] == [
        (i, i) for i in range(len(entities))]
    world.gameworld.remove_entity(entities[0].entity_id)
    assert world.add(position=(5, 6)).position.pos == (5, 6)


def test_many_at_once(world):
    """init_entities makes the same as init_entity, only faster."""
    parts = [{'position': (i, 2 * i), 'rotate': i, 'scale': i + 1,
              'color': (i, 0, 0, 255)} for i in range(100)]
    ids = world.gameworld.init_entities(parts, list(parts[0]))
    assert world.count == len(set(ids)) == 100
    for i, entity_id in enumerate(ids):
        entity = world.gameworld.entities[entity_id]
        assert entity.position.pos == (i, 2 * i)
        assert entity.rotate.r == i
        assert entity.scale.sx == i + 1
        assert entity.color.rgba == (i, 0, 0, 255)


def test_mistake_in_many_leaves_nothing(world):
    parts = [{'position': (i, i), 'rotate': 0} for i in range(10)]
    parts[7] = {'position': (7, 7), 'rotate': 'not a number'}
    with pytest.raises(TypeError):
        world.gameworld.init_entities(parts, ['position', 'rotate'])
    assert world.count == 0


def test_remove_many_at_once(world):
    ids = world.gameworld.init_entities(
        [{'position': (i, i)} for i in range(50)], ['position'])
    # Some are in the list twice, and one is already gone
    world.gameworld.remove_entity(ids[0])
    world.gameworld.remove_entities(ids[:30] + ids[:5])
    assert world.count == 20
    assert [world.gameworld.entities[i].position.x for i in ids[30:]] == (
        list(range(30, 50)))


def test_shared_component(world):
    """An entity can use the component of another one."""
    owner = world.add(position=(1, 2))
    copy = world.add(position=owner)
    owner.position.x = 9
    assert copy.position.pos == (9, 2)
    world.gameworld.remove_entity(copy.entity_id)
    assert owner.position.pos == (9, 2)


@pytest.mark.parametrize('many', [False, True])
def test_times_used(make_world, many):
    """An old entity and a new one with the same number can be told apart"""
    world = make_world('position', general=3)
    gameworld = world.gameworld
    seen = {}
    for _ in range(4):
        if many:
            ids = gameworld.init_entities(
                [{'position': (0, 0)}] * 2, ['position'])
        else:
            ids = [world.add(position=(0, 0)).entity_id for _ in range(2)]
        for entity_id in ids:
            entity = gameworld.entities[entity_id]
            assert entity.times_used == seen.get(entity_id, 0) + 1
            seen[entity_id] = entity.times_used
        gameworld.remove_entities(ids)
        # Removing doesn't change it
        assert gameworld.entities[ids[0]].times_used == seen[ids[0]]
