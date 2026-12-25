"""Import every compiled KivEnt extension to check that it loads."""
import importlib
import importlib.machinery
import pathlib
import sys
import traceback

# Names come from the .pyx files, so an extension that silently wasn't
# built is reported as a failure too.
ROOT = pathlib.Path(__file__).resolve().parents[2] / 'modules'
PACKAGES = {
    'kivent_core': 'core',
    'kivent_cymunk': 'cymunk',
    'kivent_maps': 'maps',
    'kivent_particles': 'particles',
    'kivent_projectiles': 'projectiles',
}
SUFFIXES = tuple(importlib.machinery.EXTENSION_SUFFIXES)


def main():
    failed = 0
    for package, folder in PACKAGES.items():
        source = ROOT / folder / package
        names = sorted(
            '.'.join((package, *p.relative_to(source).with_suffix('').parts))
            for p in source.rglob('*.pyx')
        )
        loaded = 0
        # The extensions import each other in a circle. The package's
        # __init__ loads them in an order that works, so it has to go first.
        for name in [package, *names]:
            try:
                module = importlib.import_module(name)
                if name == package:
                    continue
                if not module.__file__.endswith(SUFFIXES):
                    raise ImportError(f'{module.__file__} is not compiled')
                loaded += 1
            except Exception:
                failed += 1
                print(f'FAILED {name}', file=sys.stderr)
                traceback.print_exc()
        print(f'{package}: {loaded}/{len(names)} extensions loaded')
    return 1 if failed else 0


if __name__ == '__main__':
    sys.exit(main())
