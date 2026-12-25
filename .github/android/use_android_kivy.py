"""Make the installed Kivy describe Android to anything compiled against it.

Build requirements are installed for the build machine, so Kivy's config.h
and config.pxi select desktop OpenGL. Replace Kivy's headers and Cython
declarations with those from its Android wheel.
"""
import importlib.util
import os
import pathlib
import sys
import zipfile

SUFFIXES = ('.h', '.pxd', '.pxi')


def main(folder):
    # This overwrites files in the current environment, so only allow it in
    # the temporary one that cibuildwheel creates.
    if 'CIBUILDWHEEL_BUILD_IDENTIFIER' not in os.environ:
        sys.exit('This script only runs inside cibuildwheel')
    spec = importlib.util.find_spec('kivy')
    if spec is None:
        print('Kivy is not a build requirement of this package')
        return
    site_packages = pathlib.Path(spec.origin).parents[1]
    wheel, = pathlib.Path(folder).glob('[Kk]ivy-*.whl')
    with zipfile.ZipFile(wheel) as archive:
        names = [name for name in archive.namelist()
                 if name.startswith('kivy/') and name.endswith(SUFFIXES)]
        archive.extractall(site_packages, names)
    config = (site_packages / 'kivy/include/config.h').read_text()
    if '__USE_ANDROID 1' not in config:
        sys.exit(f'{wheel.name} is not configured for Android')
    print(f'Copied {len(names)} files from {wheel.name}')


if __name__ == '__main__':
    main(sys.argv[1])
