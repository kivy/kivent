"""Check a release before it is uploaded to PyPI.

Usage:
    python check_release.py version TAG
    python check_release.py files FOLDER

version: the TAG has to be the version of every package, such as 3.0.0 or
v3.0.0. Without a TAG, all packages still need the same version.

files: every file in the FOLDER needs that version, no file may be missing, and
the packages have to need exactly each other's version. They use each other's C
structures, so another version could crash. Nothing may be needed from a link,
because PyPI doesn't accept that.
"""
import pathlib
import re
import sys
import tarfile
import zipfile
from email.parser import Parser

ROOT = pathlib.Path(__file__).resolve().parents[2]
MODULES = ('core', 'cymunk', 'maps', 'particles', 'projectiles', 'skeleton',
           'lighting', 'paths', 'platformer')
PYTHONS = ('cp311', 'cp312', 'cp313', 'cp314')
# Part of the name of the wheels, and the versions of Python they are for.
WHEELS = {
    r'manylinux.*_x86_64': PYTHONS,
    r'manylinux.*_aarch64': PYTHONS,
    r'win_amd64': PYTHONS,
    r'macosx_.*_universal2': PYTHONS,
    r'android_.*_arm64_v8a': ('cp314',),
    r'android_.*_x86_64': ('cp314',),
}


# Where each package is. The last one has no code, and installs the others.
FOLDERS = {**{f'kivent-{module}': module for module in MODULES},
           'kivent': 'kivent'}


def versions():
    found = {}
    for package, folder in FOLDERS.items():
        path = ROOT / 'modules' / folder / 'setup.py'
        text = path.read_text(encoding='utf-8')
        found[package] = re.search(r"^    version='(.+)'", text, re.M)[1]
    return found


def metadata(path):
    if path.suffix == '.whl':
        with zipfile.ZipFile(path) as archive:
            name, = (n for n in archive.namelist()
                     if n.endswith('.dist-info/METADATA'))
            text = archive.read(name)
    else:
        with tarfile.open(path) as archive:
            name = path.name.removesuffix('.tar.gz') + '/PKG-INFO'
            text = archive.extractfile(name).read()
    return Parser().parsestr(text.decode())


def check_version(tag):
    problems = []
    found = versions()
    expected = tag.removeprefix('v') or found['kivent']
    for package, version in found.items():
        print(f'{package} {version}')
        if version != expected:
            problems.append(f'{package} is not {expected}')
    return problems


def check_files(folder):
    version = versions()['kivent']
    problems = []
    files = sorted(p for p in pathlib.Path(folder).iterdir())
    for path in files:
        print(path.name)
        data = metadata(path)
        if data['Version'] != version:
            problems.append(f'{path.name} has the version {data["Version"]}')
        for needed in data.get_all('Requires-Dist', []):
            if '@' in needed:
                problems.append(f'{path.name} needs a link: {needed}')
            if re.match(r'(kivent[-_]\w+|cymunk)\b', needed):
                exact = f'=={version}' if needed.startswith('kivent') else '=='
                if 'extra ==' not in needed and exact not in needed:
                    problems.append(
                        f'{path.name} needs no exact version: {needed}')
        if data['Name'] == 'kivent':
            needs = set(data.get_all('Requires-Dist', []))
            for module in MODULES:
                if f'kivent-{module}=={version}' not in needs:
                    problems.append(f'{path.name} lacks kivent-{module}')
            if set(data.get_all('Provides-Extra', [])) != {'kivy2', 'kivy3'}:
                problems.append(f'{path.name} has other extras')
    expected = [
        rf'kivent-{re.escape(version)}\.tar\.gz',
        rf'kivent-{re.escape(version)}-py3-none-any\.whl',
    ] + [
        rf'kivent_{package}-{re.escape(version)}{rest}'
        for package in MODULES
        for rest in [r'\.tar\.gz'] + [
            rf'-{python}-{python}-{platform}\.whl'
            for platform, pythons in WHEELS.items() for python in pythons]]
    for pattern in expected:
        found = [p for p in files if re.fullmatch(pattern, p.name)]
        if len(found) != 1:
            problems.append(f'{len(found)} files instead of 1: {pattern}')
    if len(files) != len(expected):
        problems.append(f'{len(files)} files instead of {len(expected)}')
    return problems


if __name__ == '__main__':
    check = {'version': check_version, 'files': check_files}[sys.argv[1]]
    sys.exit('\n'.join(check(sys.argv[2])) or None)
