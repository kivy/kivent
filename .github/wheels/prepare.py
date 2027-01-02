"""Prepare the packages for a nightly build, or for a release.

Usage: python prepare.py CYMUNK_FOLDER [--release]

- The time of the last commit is added to every version, such as
  3.0.0.dev202612271830. So pip knows which build is newer.
- The modules need exactly the versions they were built with. They use each
  other's C structures, so another version could crash.
- The link to Cymunk on GitHub becomes a normal version, because PyPI doesn't
  allow links, and pip can't use them to build for another platform.

With --release, the versions stay as they are.
"""
import os
import pathlib
import re
import subprocess
import sys

ROOT = pathlib.Path(__file__).resolve().parents[2]
# These bring what is needed to compile with OpenGL on Windows.
WINDOWS = ''.join(
    f'    "kivy_deps.{name}; sys_platform == \'win32\'",\n'
    for name in ('glew_dev', 'sdl2_dev'))


def last_commit(folder):
    return subprocess.run(
        ['git', 'log', '-1', '--format=%cd', '--date=format-local:%Y%m%d%H%M'],
        cwd=folder, env={**os.environ, 'TZ': 'UTC'},
        capture_output=True, text=True, check=True).stdout.strip()


def edit(path, change):
    with open(path, encoding='utf-8', newline='') as file:
        text = file.read()
    with open(path, 'w', encoding='utf-8', newline='') as file:
        file.write(change(text))


def main(cymunk, *options):
    release = '--release' in options
    folders = {'cymunk': pathlib.Path(cymunk)}
    for name in ('core', 'cymunk', 'maps', 'particles', 'projectiles',
                 'skeleton', 'lighting', 'paths', 'platformer'):
        folders[f'kivent-{name}'] = ROOT / 'modules' / name
    # It has no code, and installs all the others.
    folders['kivent'] = ROOT / 'modules' / 'kivent'
    # Cymunk is part of the build, so a new Cymunk makes it a new version too.
    times = {'cymunk': last_commit(cymunk)}
    newest = max(times['cymunk'], last_commit(ROOT))

    versions = {}
    for name, folder in folders.items():
        def set_version(text):
            if release:
                versions[name] = re.search(r"version='(.+?)'", text)[1]
                return text
            pattern = r"(version='[\d.]+?)(?:\.dev\d+)?'"
            text, count = re.subn(
                pattern, rf"\1.dev{times.get(name, newest)}'", text)
            if count != 1:
                raise SystemExit(f'{folder}/setup.py has no version')
            versions[name] = re.search(r"version='(.+?)'", text)[1]
            return text
        edit(folder / 'setup.py', set_version)
        print(f'{name} {versions[name]}')

    def set_requirements(text):
        text = re.sub(r'"cymunk @ git\+[^"]*"', '"cymunk"', text)
        text = text.replace('"kivent_cymunk"', '"kivent-cymunk"')
        for name, version in versions.items():
            text = text.replace(f'"{name}"', f'"{name}=={version}"')
        # The name of the package itself must stay as it is.
        text = re.sub(r'^(name = "[\w-]+)==[^"]*"', r'\1"', text, flags=re.M)
        if release:
            # These folders are only there in the repository.
            # The part ends at the empty line, also with Windows line endings.
            text = re.sub(r'^\[tool\.uv\.sources\](\r?\n[^\r\n]+)+\r?\n', '',
                          text, flags=re.M)
        if 'name = "kivent"' in text:  # Nothing to compile
            return text
        return re.sub(r'^requires = \[\r?\n', lambda m: m[0] + WINDOWS, text,
                      count=1, flags=re.M)
    for name, folder in folders.items():
        if name != 'cymunk':
            edit(folder / 'pyproject.toml', set_requirements)


if __name__ == '__main__':
    main(*sys.argv[1:])
