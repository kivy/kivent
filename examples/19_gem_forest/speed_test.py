"""How long does Python need? Slow ways and fast ways, with the real game."""
from time import perf_counter

from kivy.clock import Clock
from kivy.vector import Vector

from main import YourAppNameApp


def measure(job, times):
    """The time of one job, in millionths of a second. The best of five tries."""
    tries = []
    for _ in range(5):
        start = perf_counter()
        for _ in range(times):
            job()
        tries.append((perf_counter() - start) / times * 1000000)
    return min(tries)


def test(app):
    game = app.root
    hero, forest, ghost = game.hero, game.forest, game.forest.ghosts[0]
    entity = game.gameworld.entities[hero.entity_id]
    trees = [((x + .5) * 48, (y + .5) * 48) for x, y in forest.full]

    def ask_every_tree():
        for x, y in trees:
            if abs(hero.x - x) < 24 and abs(hero.y - y) < 24:
                return False
        return True

    def everybody_thinks():
        for each in forest.ghosts:
            each.think()

    def only_when_needed():
        for each in forest.ghosts:
            each.update(0)

    rows = (
        ('Where is she?',
         'entity.position.x', lambda: entity.position.x, 'hero.x', lambda: hero.x, 20000),
        (f'Is there a tree? ({len(trees)} squares)',
         'ask every tree', ask_every_tree, 'ask the set', lambda: forest.is_free(hero.x, hero.y), 500),
        ('Is the ghost close?',
         'Vector', lambda: (Vector(ghost.x, ghost.y) - Vector(hero.x, hero.y)).length() < 45,
         'numbers', lambda: ghost.is_near(hero, 45), 20000),
        (f'{len(forest.ghosts)} ghosts, one frame',
         'all of them think', everybody_thinks, 'wait and sleep', only_when_needed, 2000),
    )
    print(f"\n{'':34}{'slow way':>28}{'fast way':>26}")
    for question, slow, slow_job, fast, fast_job, times in rows:
        a, b = measure(slow_job, times), measure(fast_job, times)
        print(f'{question:34}{slow:>20} {a:7.2f}{fast:>18} {b:7.2f}   {a / b:4.0f} times faster')
    app.stop()


if __name__ == '__main__':
    app = YourAppNameApp()
    Clock.schedule_once(lambda dt: test(app), 4)  # when the game is ready
    app.run()
