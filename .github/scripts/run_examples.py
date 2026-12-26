"""Run the examples, use them for a few seconds, and check the result.

Usage: python run_examples.py OUTPUT_FOLDER [NAME ...]

Each example runs in its own process on a copy of the examples folder. Its
buttons are tapped and its screen is touched. It fails if it crashes, logs an
error, stops drawing frames, or if its game world has no entities or draws
nothing. The code in docs/code is tested in the same way. OUTPUT_FOLDER gets a
screenshot and a log for each example.
"""
import concurrent.futures
import json
import os
import pathlib
import re
import shutil
import subprocess
import sys
import tempfile

ROOT = pathlib.Path(__file__).resolve().parents[2]
EXAMPLES = ROOT / 'examples'
# The lessons say to run these in the examples folder.
LESSONS = ROOT / 'docs' / 'code'
SECONDS = 6
TIMEOUT = 90
WORKERS = 2
MIN_FRAMES = 20
MIN_PIXELS = 50
# These two have nothing in their game world, or no game world at all.
EMPTY = ('0_empty_kivy_app', '1_empty_kivent_app')
EXTRA_SCRIPTS = {
    '3_creating_a_gamesystem': ['main_with_cython.py'],
    '18_haunted_forest': [f'step_{n}.py' for n in range(1, 5)],
}

PROBLEM = re.compile(
    r'Traceback \(most recent|Exception ignored|\[(ERROR|CRITICAL) *\]')
# Logged while the game world waits for the kv file to be applied.
EXPECTED = re.compile(r'not attached retrying in 1 sec')
COLOR = re.compile(r'\x1b\[[0-9;]*m')


def run_one(folder, script, output):
    """Run one example in this process and write what happened to a file."""
    import collections
    import runpy

    os.chdir(folder)
    sys.path.insert(0, str(folder))
    sys.argv = [script]

    import kivy
    from kivy.app import App
    from kivy.base import EventLoop
    from kivy.clock import Clock
    from kivy.config import Config
    Config.set('graphics', 'width', '800')
    Config.set('graphics', 'height', '600')
    from kivy.core.window import Window
    from kivy.graphics.opengl import GL_RGBA, GL_UNSIGNED_BYTE, glReadPixels
    from kivy.input.motionevent import MotionEvent
    from kivy.uix.behaviors import ButtonBehavior

    result = {'frames': 0, 'tapped': [], 'entities': None, 'pixels': 0}

    class Touch(MotionEvent):
        def __init__(self, *args, **kwargs):
            super().__init__(*args, **kwargs)
            self.is_touch = True
            self.type_id = 'touch'
            self.profile = ['pos']

        def depack(self, args):
            self.sx, self.sy = args
            super().depack(args)

    def drag(points):
        touch = Touch('examples', len(result['tapped']), points[0])
        EventLoop.post_dispatch_input('begin', touch)
        for point in points[1:]:
            touch.move(point)
            EventLoop.post_dispatch_input('update', touch)
        EventLoop.post_dispatch_input('end', touch)

    def use(dt):
        # Read the positions now: they aren't final when the app starts.
        buttons = [w for w in App.get_running_app().root.walk()
                   if isinstance(w, ButtonBehavior) and w.text != 'Clear']
        steps = []
        for button in buttons:
            x, y = button.to_window(*button.center)
            steps.append((button.text, [(x / Window.width, y / Window.height)]))
            # Then touch the game, which example 12 uses to draw a shape.
            steps.append(('drag', [(.5, .5), (.55, .55), (.6, .5)]))
            steps.append(('drag', [(.6, .7), (.65, .75)]))
        steps = steps or [('drag', [(.5, .5), (.6, .55)])]

        def step(dt):
            name, points = steps.pop(0)
            drag(points)
            result['tapped'].append(name)
            return bool(steps)
        Clock.schedule_interval(step, SECONDS * .5 / len(steps))

    def draw():
        Window.clear()
        Window.render_context.draw()
        width, height = (int(v) for v in Window.size)
        return width, height, glReadPixels(
            0, 0, width, height, GL_RGBA, GL_UNSIGNED_BYTE)

    def look(dt):
        """Count what the game draws, and keep the fullest screenshot."""
        width, height, data = draw()
        gameworld = getattr(App.get_running_app().root, 'gameworld', None)
        pixels = 0
        if gameworld is not None:
            result['entities'] = max(
                result['entities'] or 0,
                gameworld.entity_manager.get_active_entity_count())
            # Hide the interface so only the game is counted.
            screens = gameworld.gamescreenmanager
            screens.opacity = 0
            _, _, game = draw()
            screens.opacity = 1
            # The most common color is the background.
            colors = collections.Counter(
                game[i:i + 3] for i in range(0, len(game), 4))
            pixels = colors.total() - colors.most_common(1)[0][1]
        if pixels >= result['pixels']:
            result['pixels'] = pixels
            if kivy.__version__.startswith('2.'):
                # Kivy 2 saves RGB, and Kivy 3 saves RGBA.
                rgb = bytearray(width * height * 3)
                for channel in range(3):
                    rgb[channel::3] = data[channel::4]
                data = bytes(rgb)
            Window._win.save_bytes_in_png(
                f'{output}.png', data, width, height)

    def finish(dt):
        look(dt)
        App.get_running_app().stop()

    def count_frame(dt):
        result['frames'] += 1

    def begin(dt):
        Clock.schedule_interval(count_frame, 0)
        Clock.schedule_once(use, SECONDS * .25)
        # Several times, because objects can soon leave the screen.
        for part in (.35, .5, .75):
            Clock.schedule_once(look, SECONDS * part)
        Clock.schedule_once(finish, SECONDS)

    Clock.schedule_once(begin, 0)
    runpy.run_path(script, run_name='__main__')
    pathlib.Path(f'{output}.json').write_text(json.dumps(result))


def check(name, script, examples, output):
    """Run one example in a new process and return (label, details, errors)."""
    if name == LESSONS.name:
        folder, label = examples, script[:-3]
    else:
        folder = examples / name
        label = name if script == 'main.py' else f'{name}_{script[:-3]}'
    base = output / label
    environment = dict(
        os.environ, KIVY_NO_ARGS='1', KIVY_NO_FILELOG='1',
        KIVY_HOME=str(examples.parent / 'kivy' / label),
        PYTHONFAULTHANDLER='1', PYTHONUNBUFFERED='1')
    pathlib.Path(environment['KIVY_HOME']).mkdir(parents=True)
    errors = []
    with open(f'{base}.log', 'w') as log:
        try:
            code = subprocess.run(
                [sys.executable, __file__, '--run', folder, script, base],
                stdout=log, stderr=subprocess.STDOUT, timeout=TIMEOUT,
                env=environment).returncode
            if code:
                errors.append(f'exited with code {code}')
        except subprocess.TimeoutExpired:
            errors.append(f'still running after {TIMEOUT} seconds')
    log = COLOR.sub('', pathlib.Path(f'{base}.log').read_text(errors='replace'))
    errors += [line.strip()[:200] for line in log.splitlines()
               if PROBLEM.search(line) and not EXPECTED.search(line)][:5]
    result = {}
    try:
        result = json.loads(pathlib.Path(f'{base}.json').read_text())
    except FileNotFoundError:
        errors.append('did not finish')
    else:
        os.remove(f'{base}.json')
        if result['frames'] < MIN_FRAMES:
            errors.append(f'only {result["frames"]} frames')
        if name not in EMPTY:
            if not result['entities']:
                errors.append('no entities')
            if result['pixels'] < MIN_PIXELS:
                errors.append(f'only {result["pixels"]} pixels drawn')
    details = ', '.join(
        f'{key} {result[key]}' for key in ('frames', 'entities', 'pixels')
        if result.get(key) is not None)
    return label, details, errors


def main(output, names):
    output = pathlib.Path(output).resolve()
    output.mkdir(parents=True, exist_ok=True)
    failed = 0
    with tempfile.TemporaryDirectory() as temporary:
        examples = pathlib.Path(temporary) / 'examples'
        shutil.copytree(EXAMPLES, examples)
        runs = []
        for folder in sorted(examples.glob('[0-9]*'),
                             key=lambda p: int(p.name.split('_')[0])):
            if names and folder.name not in names:
                continue
            if (folder / 'setup.py').exists():
                subprocess.run([sys.executable, 'setup.py', '-q', 'build_ext',
                                '--inplace'], cwd=folder, check=True)
            scripts = ['main.py'] + EXTRA_SCRIPTS.get(folder.name, [])
            runs += [(folder.name, script) for script in scripts]
        for script in sorted(LESSONS.glob('*.py')):
            if not names or script.stem in names:
                shutil.copy(script, examples)
                runs.append((LESSONS.name, script.name))
        with concurrent.futures.ThreadPoolExecutor(WORKERS) as pool:
            for label, details, errors in pool.map(
                    lambda run: check(*run, examples, output), runs):
                print(f'{"FAILED" if errors else "passed"}  {label}: {details}',
                      flush=True)
                for error in errors:
                    print(f'        {error}')
                failed += bool(errors)
    print(f'{len(runs) - failed}/{len(runs)} examples passed')
    return 1 if failed or not runs else 0


if __name__ == '__main__':
    if sys.argv[1] == '--run':
        run_one(pathlib.Path(sys.argv[2]), sys.argv[3], sys.argv[4])
    else:
        sys.exit(main(sys.argv[1], sys.argv[2:]))
