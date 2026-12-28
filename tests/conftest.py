"""What all tests share: a small game world, and time that we move ourselves.

KivEnt needs a window, so these tests need a screen. See README.md.
"""
import os

os.environ.setdefault('KIVY_NO_ARGS', '1')
os.environ.setdefault('KIVY_NO_FILELOG', '1')

import pytest
from kivy.clock import Clock
from kivy.core.window import Window
from kivy.lang import Builder

import kivent_core
import kivent_cymunk

FRAME = 1 / 60
SYSTEMS = {
    'position': 'PositionSystem2D',
    'rotate': 'RotateSystem2D',
    'scale': 'ScaleSystem2D',
    'color': 'ColorSystem',
    'cymunk_physics': 'CymunkPhysics',
    'cymunk_touch': 'CymunkTouchSystem',
    'steering': 'SteeringSystem',
    'steering_ai': 'SteeringAISystem',
}


class World:
    """A GameWorld with a few shortcuts for the tests."""

    def __init__(self, *names, general=200):
        assert Window is not None, 'KivEnt needs a window, see README.md'
        rules = ['GameWorld:',
                 f"    zones: {{'general': {general}, 'touch': 10}}"]
        for name in names:
            zone = 'touch' if name == 'cymunk_touch' else 'general'
            zones = ['general', 'touch'] if name == 'position' else [zone]
            rules += [f'    {SYSTEMS[name]}:',
                      f"        system_id: '{name}'",
                      '        gameworld: root',
                      f'        zones: {zones}']
        self.gameworld = Builder.load_string('\n'.join(rules))
        # GameWorld takes in its systems in the next frame
        Clock.tick()
        started = []
        self.gameworld.init_gameworld(
            list(names), callback=lambda: started.append(True))
        assert started
        # Only the tests move the time forward
        Clock.unschedule(self.gameworld.update)

    def __getitem__(self, name):
        """The system with this name"""
        return self.gameworld.system_manager[name]

    def add(self, **components):
        """Make an entity. The order of the components is the order here."""
        entity_id = self.gameworld.init_entity(components, list(components))
        return self.gameworld.entities[entity_id]

    def add_ball(self, x, y, mass=10, radius=10, velocity=(0, 0), angle=0,
                 spin=0, collision_type=1, **more):
        """Make a ball with physics"""
        return self.add(
            position=(x, y), rotate=angle,
            cymunk_physics=physics(
                (x, y), mass, velocity, angle, spin, 'circle',
                {'inner_radius': 0, 'outer_radius': radius, 'mass': mass or 1,
                 'offset': (0, 0)}, collision_type), **more)

    def run(self, seconds):
        for _ in range(round(seconds / FRAME)):
            self.gameworld.update(FRAME)

    @property
    def count(self):
        """How many entities there are"""
        return self.gameworld.entity_manager.get_active_entity_count()


def physics(position, mass, velocity, angle, spin, shape, info,
            collision_type=1):
    return {
        'main_shape': shape, 'position': position, 'mass': mass,
        'velocity': velocity, 'angle': angle, 'angular_velocity': spin,
        'col_shapes': [{
            'shape_type': shape, 'shape_info': info, 'elasticity': 0,
            'friction': 1, 'collision_type': collision_type}],
    }


@pytest.fixture
def make_world():
    """Call it with the names of the systems that the test needs."""
    return World
