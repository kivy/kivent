"""Check that every page has its own title and description, for search engines and link previews.

MkDocs calls this while it builds the site. The words are in the first lines of each page:

    ---
    title: Bump!
    description: Make things that bump into each other.
    ---
"""
from mkdocs.exceptions import PluginError

seen = {}


def on_pre_build(config):
    seen.clear()


def on_page_markdown(markdown, page, config, files):
    for name in ('title', 'description'):
        if name == 'title' and page.is_homepage:
            continue  # it uses the name and the description of the site
        words = page.meta.get(name)
        if not words:
            raise PluginError(f'{page.file.src_uri} has no {name} in its first lines')
        other = seen.setdefault((name, words), page.file.src_uri)
        if other != page.file.src_uri:
            raise PluginError(f'{page.file.src_uri} has the same {name} as {other}')
