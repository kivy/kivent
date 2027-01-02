"""What all tests share: a small game world, and time that we move ourselves.

KivEnt needs a window, so these tests need a screen. See README.md.
"""
import os
import pathlib

os.environ.setdefault('KIVY_NO_ARGS', '1')
os.environ.setdefault('KIVY_NO_FILELOG', '1')

import pytest
from kivy.clock import Clock
from kivy.core.window import Window
from kivy.graphics.texture import Texture
from kivy.lang import Builder

import kivent_core
import kivent_cymunk
import kivent_platformer
import kivent_lighting
import kivent_maps.map_system
import kivent_particles
import kivent_paths
import kivent_projectiles
import kivent_skeleton
from kivent_core.managers.resource_managers import texture_manager
from kivent_core.memory_handlers.utils import memrange

FRAME = 1 / 60
ASSETS = pathlib.Path(__file__).parents[1] / 'examples' / 'assets'
PARTICLE_SHADER = str(
    ASSETS.parent / '10_particles_demo' / 'assets' / 'glsl'
    / 'positionrotatecolorscale.glsl')
SHADER = str(ASSETS / 'glsl' / 'positionshader.glsl')
ROTATE_SHADER = str(ASSETS / 'glsl' / 'positionrotateshader.glsl')
SYSTEMS = {
    'position': 'PositionSystem2D',
    'rotate': 'RotateSystem2D',
    'scale': 'ScaleSystem2D',
    'sound': 'SoundSystem',
    'color': 'ColorSystem',
    'animation': 'AnimationSystem',
    'cymunk_physics': 'CymunkPhysics',
    'cymunk_touch': 'CymunkTouchSystem',
    'steering': 'SteeringSystem',
    'steering_ai': 'SteeringAISystem',
    'lifespan': 'LifespanSystem',
    'trail': 'TrailSystem',
    'particles': 'ParticleSystem',
    'particle_renderer': 'ParticleRenderer',
    'rotate_renderer': 'RotateRenderer',
    'saves': 'SaveSystem',
    'emitters': 'EmitterSystem',
    'combat_stats': 'CombatStatsSystem',
    'projectiles': 'ProjectileSystem',
    'projectile_weapons': 'ProjectileWeaponSystem',
    'weapon_ai': 'WeaponAISystem',
    'tile_map': 'MapSystem',
    'skeleton': 'SkeletonSystem',
    'renderer': 'Renderer',
    'path': 'PathSystem',
    'hero': 'HeroSystem',
    'blocker': 'BlockerSystem',
    'shadow': 'ShadowSystem',
    'lit': 'LitSystem',
    'light': 'LightSystem',
    'camera': 'GameView',
    'background': 'BackgroundSystem',
}
# What some systems need to know, such as another system
SETTINGS = {
    'particles': ["particle_zone: 'general'"],
    'particle_renderer': [f'shader_source: {PARTICLE_SHADER!r}'],
    'renderer': [f'shader_source: {SHADER!r}'],
    'rotate_renderer': [f'shader_source: {ROTATE_SHADER!r}'],
    'emitters': ['particle_system: particles.__self__'],
    'projectiles': [
        "projectile_zone: 'general'",
        'physics_system: cymunk_physics.__self__',
        'emitter_system: emitters.__self__',
        'combat_stats_system: combat_stats.__self__'],
    'projectile_weapons': ['projectile_system: projectiles.__self__'],
    'weapon_ai': ['physics_system: cymunk_physics.__self__'],
}


class World:
    """A GameWorld with a few shortcuts for the tests."""

    def __init__(self, *names, general=200, before_start=None):
        assert Window is not None, 'KivEnt needs a window, see README.md'
        rules = ['GameWorld:',
                 f"    zones: {{'general': {general}, 'touch': 10}}",
                 '    size_of_gameworld: 200 * 1024',
                 '    system_count: 20']
        for name in names:
            zone = 'touch' if name == 'cymunk_touch' else 'general'
            zones = ['general', 'touch'] if name == 'position' else [zone]
            rules += [f'    {SYSTEMS[name]}:',
                      f'        id: {name}',
                      f"        system_id: '{name}'",
                      '        gameworld: root',
                      f'        zones: {zones}']
            rules += [f'        {line}' for line in SETTINGS.get(name, [])]
        self.gameworld = Builder.load_string('\n'.join(rules))
        names = [*names, *(before_start(self.gameworld) if before_start
                           else [])]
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

    def having(self, name):
        """All entities that have a component in this system"""
        return [self.gameworld.entities[each.entity_id]
                for each in memrange(self[name].components)]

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


@pytest.fixture(scope='session')
def picture(tmp_path_factory):
    """The name of a small white picture, for everything that is drawn"""
    texture = Texture.create(size=(8, 8))
    texture.blit_buffer(bytes([255] * 8 * 8 * 4), colorfmt='rgba')
    path = tmp_path_factory.mktemp('pictures') / 'white.png'
    texture.save(str(path))
    texture_manager.load_image(str(path))
    return 'white'


@pytest.fixture
def make_world():
    """Call it with the names of the systems that the test needs."""
    return World
