"""Make a package index for pip from folders with wheels.

Usage: python make_index.py OUTPUT_FOLDER WHEEL_FOLDER...

OUTPUT_FOLDER gets a folder for each package, with its wheels and a page that
lists them: https://packaging.python.org/specifications/simple-repository-api/
If two folders have the same wheel, the one from the first folder is used.
"""
import hashlib
import html
import pathlib
import re
import shutil
import sys
import zipfile
from email.parser import Parser

PAGE = '''<!DOCTYPE html>
<html>
<head>
<meta charset="utf-8">
<meta name="pypi:repository-version" content="1.0">
<title>{title}</title>
</head>
<body>
<h1>{title}</h1>
<p>Test builds of the newest code. They are not releases.</p>
{links}
</body>
</html>
'''


def requires_python(wheel):
    with zipfile.ZipFile(wheel) as archive:
        name, = (n for n in archive.namelist()
                 if n.endswith('.dist-info/METADATA'))
        metadata = Parser().parsestr(archive.read(name).decode())
    return metadata['Requires-Python'] or ''


def main(output, *folders):
    output = pathlib.Path(output)
    wheels = {}
    for folder in folders:
        for wheel in sorted(pathlib.Path(folder).rglob('*.whl')):
            wheels.setdefault(wheel.name, wheel)
    if not wheels:
        raise SystemExit('No wheels found')
    packages = {}
    for name, wheel in sorted(wheels.items()):
        package = re.sub(r'[-_.]+', '-', name.split('-')[0]).lower()
        folder = output / package
        folder.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(wheel, folder / name)
        checksum = hashlib.sha256(wheel.read_bytes()).hexdigest()
        python = html.escape(requires_python(wheel))
        packages.setdefault(package, []).append(
            f'<a href="{name}#sha256={checksum}" '
            f'data-requires-python="{python}">{name}</a><br>')
    for package, links in packages.items():
        (output / package / 'index.html').write_text(
            PAGE.format(title=package, links='\n'.join(links)))
        print(f'{package}: {len(links)} wheels')
    links = [f'<a href="{name}/">{name}</a><br>' for name in packages]
    (output / 'index.html').write_text(
        PAGE.format(title='Packages', links='\n'.join(links)))


if __name__ == '__main__':
    main(*sys.argv[1:])
