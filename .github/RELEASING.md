# How to release KivEnt

A release is built, tested and uploaded to [PyPI](https://pypi.org/) by
[release.yml](workflows/release.yml). Nothing is uploaded until an admin publishes a release on GitHub
**and** approves the upload.

There are eight packages, and they always have the same version: `kivent-core`, `kivent-cymunk`,
`kivent-maps`, `kivent-particles`, `kivent-projectiles`, `kivent-skeleton`, `kivent-lighting`, `kivent-paths`,
`kivent-platformer`, and
`kivent`. The last one has no code. It installs the other seven.

**Release Cymunk first**, because KivEnt needs it. See
[its steps](https://github.com/kivy/cymunk/blob/master/.github/RELEASING.md).

## Only one time

You need to be an admin of `kivy/kivent`, and you need an account on PyPI.

1. On GitHub, open **Settings → Environments** and make these eight. In each one, turn on
   **Required reviewers** and add the people who may release.

    - `pypi-kivent-core`
    - `pypi-kivent-cymunk`
    - `pypi-kivent-maps`
    - `pypi-kivent-particles`
    - `pypi-kivent-projectiles`
    - `pypi-kivent-skeleton`
    - `pypi-kivent-lighting`
    - `pypi-kivent-paths`
    - `pypi-kivent-platformer`
    - `pypi-kivent`

2. On PyPI, open [Publishing](https://pypi.org/manage/account/publishing/), go to
   **Add a new pending publisher → GitHub**, and add the packages:

    | PyPI Project Name | Environment name |
    |---|---|
    | `kivent-core` | `pypi-kivent-core` |
    | `kivent-cymunk` | `pypi-kivent-cymunk` |
    | `kivent-maps` | `pypi-kivent-maps` |
    | `kivent-particles` | `pypi-kivent-particles` |
    | `kivent-projectiles` | `pypi-kivent-projectiles` |
    | `kivent-skeleton` | `pypi-kivent-skeleton` |
    | `kivent-lighting` | `pypi-kivent-lighting` |
    | `kivent-paths` | `pypi-kivent-paths` |
    | `kivent-platformer` | `pypi-kivent-platformer` |
    | `kivent` | `pypi-kivent` |

    The other fields are the same for all: owner `kivy`, repository `kivent`, workflow `release.yml`.

    One account can have only three pending publishers at a time. So either three admins share them,
    or you add the first three now and the others during the first release, see below.

There is no password or token to store. PyPI knows this workflow and trusts it. After the first upload, a
project belongs to the account that added its publisher. Add the other maintainers there.

## For every release

1. Check that `version` is right in the `setup.py` of all eight folders in [modules](../modules). They have to be the
   same.
2. Rehearse it: **Actions → Release → Run workflow**. This builds and tests everything, but uploads
   nothing.
3. Open **Releases → Draft a new release**. Make a new tag that is the same as the version, such as
   `3.0.0`, write what is new, and click **Publish release**.
4. When everything is built, GitHub asks for your approval. Open the run under **Actions**, click
   **Review deployments**, choose all eight, and approve them.
5. Try it: `python -m pip install kivent`
6. Raise `version` in all eight `setup.py` files, for example to `3.0.1`. Otherwise the test builds of the next
   nights look older than the release.

**In the first release, with only three pending publishers:** three uploads work, and the others fail. Now add the
next three on PyPI and click **Re-run failed jobs**. Do the same for the last two. `kivent` can be installed when all of them are there.

After the first release, `README.md` and `docs/install.md` can say that KivEnt is on PyPI.

If an upload stops halfway, click **Re-run failed jobs**. A version can be uploaded only one time. If something is
wrong with it, fix it and release the next version.

## Good to know

- The packages need exactly each other's version, and the version of Cymunk they were built with. They use each
  other's C structures, so a different one could crash. So a new Cymunk needs a new KivEnt too.
- The link to Cymunk on GitHub in `pyproject.toml` is replaced by that version while building, because PyPI
  doesn't accept links. [prepare.py](wheels/prepare.py) does that.
- The wheels for Python 3.15 and iOS aren't uploaded for now. They are in the test builds.
- GitHub stops the nightly builds when nothing happens in the repository for 60 days. To start them again, open
  **Actions → Wheels** and click **Enable workflow**.
