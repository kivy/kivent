"""Check that the KivEnt wheels contain every compiled extension.

``--list`` prints the names of the extensions instead.
"""
import pathlib
import sys
import zipfile

MODULES = pathlib.Path(__file__).resolve().parents[2] / 'modules'
FOLDERS = ('core', 'cymunk', 'maps', 'particles', 'projectiles', 'skeleton',
           'lighting', 'paths', 'platformer')


def extensions(folder):
    source = MODULES / folder
    return sorted(
        '.'.join(p.relative_to(source).with_suffix('').parts)
        for p in source.glob(f'kivent_{folder}/**/*.pyx')
    )


def main(argument):
    if argument == '--list':
        for folder in FOLDERS:
            print('\n'.join(extensions(folder)))
        return 0
    failed = False
    for folder in FOLDERS:
        wheels = list(pathlib.Path(argument).glob(f'kivent_{folder}-*.whl'))
        if not wheels:
            print(f'kivent_{folder}: no wheel found')
            failed = True
        for wheel in wheels:
            built = {
                name.split('.', 1)[0].replace('/', '.')
                for name in zipfile.ZipFile(wheel).namelist()
                if name.endswith('.so')
            }
            expected = extensions(folder)
            missing = [name for name in expected if name not in built]
            print(f'{wheel.name}: {len(expected) - len(missing)}'
                  f'/{len(expected)} extensions')
            for name in missing:
                print(f'  missing {name}')
            failed = failed or bool(missing)
    return int(failed)


if __name__ == '__main__':
    sys.exit(main(sys.argv[1]))
