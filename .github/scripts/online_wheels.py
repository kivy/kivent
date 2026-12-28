"""Download the wheels that are in the online package index.

Usage: python online_wheels.py INDEX_ADDRESS OUTPUT_FOLDER

GitHub deletes the wheels of old builds after 90 days, and stops the nightly
builds after 60 days without a change in the repository. Then the only copies
are online, and publishing the site without them would delete them. Nothing is
downloaded if there is no index yet. Any other problem is an error, so that the
site isn't published without its wheels.
"""
import hashlib
import pathlib
import re
import sys
import time
import urllib.error
import urllib.request
from urllib.parse import urljoin


def read(address):
    for wait in (5, 15, None):
        try:
            with urllib.request.urlopen(address, timeout=60) as answer:
                return answer.read()
        except (urllib.error.URLError, TimeoutError) as error:
            missing = getattr(error, 'code', None) == 404
            if missing or wait is None:
                raise
            time.sleep(wait)


def main(index, output):
    index = index.rstrip('/') + '/'
    try:
        packages = read(index).decode()
    except urllib.error.HTTPError as error:
        if error.code != 404:
            raise
        print('There is no package index yet')
        return
    count = 0
    for package in re.findall(r'<a href="([a-z0-9-]+/)"', packages):
        page = read(urljoin(index, package)).decode()
        for name, checksum in re.findall(
                r'<a href="([\w.-]+\.whl)#sha256=([0-9a-f]{64})"', page):
            wheel = read(urljoin(index, package + name))
            if hashlib.sha256(wheel).hexdigest() != checksum:
                raise SystemExit(f'{name} is damaged')
            folder = pathlib.Path(output)
            folder.mkdir(parents=True, exist_ok=True)
            (folder / name).write_bytes(wheel)
            count += 1
    if not count:
        raise SystemExit('The online index has no wheels')
    print(f'Kept {count} wheels that are online')


if __name__ == '__main__':
    main(*sys.argv[1:])
