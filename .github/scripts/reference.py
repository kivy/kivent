"""Write the API reference from the source code, while MkDocs builds the site.

Every module, class, property and method of KivEnt is found by reading the .py,
.pyx and .pxd files. The words come from the docstrings and comments there, and
the first lines of each page from reference_pages.txt next to this file. The
build fails if something has no words.

    python .github/scripts/reference.py     # only list what has no words
"""
import inspect
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
MODULES = ROOT / 'modules'
WORDS = Path(__file__).with_name('reference_pages.txt')

# page: (title, first sentence, source files)
PAGES = {
    'gameworld': ('GameWorld', 'The box that everything lives in.', ['core/kivent_core/gameworld.pyx']),
    'entity': ('Entity', 'One thing in your game.', ['core/kivent_core/entity.pyx']),
    'gamesystem': ('GameSystem', 'The base of every system, and of your own.', [
        'core/kivent_core/systems/gamesystem.pyx', 'core/kivent_core/systems/staticmemgamesystem.pyx']),
    'data': ('Position, rotation, scale, color, lifespan', 'Small systems that remember one thing.', [
        'core/kivent_core/systems/position_systems.pyx', 'core/kivent_core/systems/rotate_systems.pyx',
        'core/kivent_core/systems/scale_systems.pyx', 'core/kivent_core/systems/color_systems.pyx',
        'core/kivent_core/systems/lifespan.pyx']),
    'renderers': ('Renderers', 'The systems that draw.', ['core/kivent_core/systems/renderers.pyx']),
    'trails': ('Trails', 'A soft band behind something fast.', ['core/kivent_core/systems/trail_system.pyx']),
    'camera': ('Camera and map', 'What you see of the world.', [
        'core/kivent_core/systems/gameview.pyx', 'core/kivent_core/systems/gamemap.pyx']),
    'animation': ('Animation', 'Pictures that change.', [
        'core/kivent_core/systems/animation_sys.pyx', 'core/kivent_core/managers/animation_manager.pyx',
        'core/kivent_core/rendering/animation.pyx']),
    'pictures': ('Pictures and models', 'Load pictures, and make shapes for them.', [
        'core/kivent_core/managers/resource_managers.pyx', 'core/kivent_core/rendering/model.pyx',
        'core/kivent_core/rendering/svg_loader.pyx']),
    'sound': ('Sound', 'Sounds and music.', [
        'core/kivent_core/managers/sound_manager.pyx', 'core/kivent_core/systems/sound_system.pyx']),
    'screens': ('Screens', 'Menus, and the base widget.', [
        'core/kivent_core/uix/gamescreens.pyx', 'core/kivent_core/uix/cwidget.pyx']),
    'saving': ('Saving', 'Save the game, and go on later.', ['core/kivent_core/systems/save_system.py']),
    'managers': ('Managers', 'They look after systems and entities for the GameWorld.', [
        'core/kivent_core/managers/game_manager.pyx', 'core/kivent_core/managers/system_manager.pyx',
        'core/kivent_core/managers/entity_manager.pyx']),
    'cymunk': ('Physics (kivent_cymunk)', 'Things that bump, and things you can grab.', [
        'cymunk/kivent_cymunk/physics.pyx', 'cymunk/kivent_cymunk/interaction.pyx']),
    'particles': ('Particles (kivent_particles)', 'Smoke, fire and magic.', [
        'particles/kivent_particles/emitter.pyx', 'particles/kivent_particles/particle.pyx',
        'particles/kivent_particles/particle_renderers.pyx',
        'particles/kivent_particles/particle_formats.pyx']),
    'maps': ('Maps (kivent_maps)', 'Maps from the Tiled editor.', [
        'maps/kivent_maps/map_system.pyx', 'maps/kivent_maps/map_manager.pyx',
        'maps/kivent_maps/map_data.pyx', 'maps/kivent_maps/map_utils.py',
        'maps/kivent_maps/terrain.py']),
    'projectiles': ('Projectiles (kivent_projectiles)', 'Weapons, bullets and health.', [
        'projectiles/kivent_projectiles/combatstats.pyx', 'projectiles/kivent_projectiles/projectiles.pyx',
        'projectiles/kivent_projectiles/weapons.pyx', 'projectiles/kivent_projectiles/weapon_ai.pyx']),
    'skeleton': ('Skeletons (kivent_skeleton)', 'Characters made of bones.', [
        'skeleton/kivent_skeleton/skeleton.pyx']),
    'lighting': ('Lights (kivent_lighting)', 'Night, torches and other lights.', [
        'lighting/kivent_lighting/lighting.pyx']),
    'paths': ('Finding the way (kivent_paths)', 'Many who walk around walls.', [
        'paths/kivent_paths/paths.pyx']),
    'platformer': ('Running and jumping (kivent_platformer)', 'A hero for your level.', [
        'platformer/kivent_platformer/platformer.pyx']),
    'drawing': ('Inside the drawing', 'How vertices get to the graphics card. For Cython.', [
        'core/kivent_core/rendering/vertex_formats.pyx', 'core/kivent_core/rendering/vertex_format.pyx',
        'core/kivent_core/rendering/batching.pyx', 'core/kivent_core/rendering/frame_objects.pyx',
        'core/kivent_core/rendering/fixedvbo.pyx', 'core/kivent_core/rendering/cmesh.pyx',
        'core/kivent_core/rendering/gl_debug.pyx']),
    'memory': ('Inside the memory', 'How components are stored. For Cython.', [
        'core/kivent_core/memory_handlers/membuffer.pyx', 'core/kivent_core/memory_handlers/block.pyx',
        'core/kivent_core/memory_handlers/pool.pyx', 'core/kivent_core/memory_handlers/zone.pyx',
        'core/kivent_core/memory_handlers/indexing.pyx', 'core/kivent_core/memory_handlers/zonedblock.pyx',
        'core/kivent_core/memory_handlers/utils.pyx']),
}
KINDS = {
    'NumericProperty': 'number', 'BoundedNumericProperty': 'number', 'BooleanProperty': 'True or False',
    'StringProperty': 'text', 'ListProperty': 'list', 'DictProperty': 'dictionary',
    'ObjectProperty': 'object', 'AliasProperty': 'worked out from other properties',
    'ReferenceListProperty': 'list of other properties', 'VariableListProperty': 'list',
    'OptionProperty': 'one of a few words', 'BoundedNumeric': 'number',
}

CLASS = re.compile(r'^(?:cdef )?class (\w+)(?:\(([^)]*)\))?\s*:')
DEF = re.compile(r'^(def|cpdef|cdef)\s+(?:(?!class|struct|enum|extern)[\w*<> \[\].]*?[\s*])?(\w+)\s*\((.*)\)\s*([^:]*):\s*(?:#.*)?$')
PROPERTY = re.compile(r'^(\w+)\s*=\s*(\w*Property)\((.*)\)\s*$')


def read_docstring(lines, i):
    """The docstring that starts at line i, and the line after it"""
    while i < len(lines) and not lines[i].strip():
        i += 1
    match = i < len(lines) and re.match(r'\s*[ru]?("""|\'\'\')', lines[i])
    if not match:
        return '', i
    quotes, text = match[1], [lines[i].split(match[1], 1)[1]]
    while quotes not in text[-1]:
        i += 1
        if i >= len(lines):
            return '', i
        text.append(lines[i])
    text[-1] = text[-1].split(quotes)[0]
    return inspect.cleandoc('\n'.join(text)), i + 1


def full_line(lines, i):
    """A line, with the lines that belong to it because a bracket is still open"""
    def code(line):
        """The line without a comment. A # in quotes is not a comment."""
        return re.match(r"""(?:'[^']*'|"[^"]*"|[^#'"]|['"])*""", line)[0]

    def depth(text):
        text = re.sub(r"'[^']*'|\"[^\"]*\"", '', text)
        return sum(text.count(c) for c in '([{') - sum(text.count(c) for c in ')]}')

    text = code(lines[i])
    while depth(text) > 0 and i + 1 < len(lines):
        i += 1
        text += ' ' + code(lines[i]).strip()
    return re.sub(r'\s+', ' ', text.strip()), i


def scan(path):
    """All classes and functions of a file"""
    lines = path.read_text(encoding='utf-8').replace('\r', '').expandtabs(4).split('\n')
    classes, functions, current, marks, comments, i = [], [], None, [], [], 0
    while i < len(lines):
        line, text = lines[i], lines[i].strip()
        if text.startswith('#: '):
            comments.append(text[3:])
        if not text or text.startswith('#'):
            i += 1
            continue
        # A long text can also have a name, such as a shader
        if re.match(r'(\w+ = )?[ru]?("""|\'\'\')', text):
            lines[i] = re.sub(r'^\s*\w+ = ', '', line)
            _, i = read_docstring(lines, i)
            continue
        depth = len(line) - len(line.lstrip())
        text, last = full_line(lines, i)
        if depth == 0:
            current = None
            if match := CLASS.match(text):
                doc, after = read_docstring(lines, last + 1)
                current = {'name': match[1], 'bases': [b.strip() for b in (match[2] or '').split(',') if b.strip()],
                           'doc': doc, 'properties': [], 'attributes': {},
                           'c_attributes': {}, 'methods': []}
                classes.append(current)
                i, marks = max(after, last + 1) if doc else last + 1, []
                continue
        if depth == (4 if current else 0):
            if text.startswith('@'):
                marks.append(text)
                i = last + 1
                continue
            if match := DEF.match(text):
                doc, after = read_docstring(lines, last + 1)
                kind, name, args = match[1], match[2], match[3]
                method = {'kind': kind, 'name': name, 'args': args, 'doc': doc}
                if current is None:
                    functions.append(method)
                elif '@property' in marks:
                    current['attributes'][name] = {'doc': doc, 'write': False}
                elif any(mark.endswith('.setter') for mark in marks):
                    current['attributes'].setdefault(name, {'doc': doc})['write'] = True
                else:
                    current['methods'].append(method)
                i, marks = after if doc else last + 1, []
                continue
            if current and (match := re.match(r'^property (\w+):', text)):
                current['attributes'][match[1]] = {'doc': read_docstring(lines, last + 1)[0], 'write': True}
            elif current and (match := re.match(r'^cdef (?:public |readonly )?[\w.*\[\] ]*?\*?(\w+)$', text)) and comments:
                current['c_attributes'][match[1]] = ' '.join(comments)
            elif current and (match := PROPERTY.match(text)):
                doc, _ = read_docstring(lines, last + 1)
                current['properties'].append(
                    {'name': match[1], 'kind': match[2], 'default': match[3].strip(), 'doc': doc})
        elif current and depth == 8 and (match := re.match(r'^self\.(\w+) = ', text)):
            doc, _ = read_docstring(lines, last + 1)
            if doc:
                current['attributes'][match[1]] = {'doc': doc, 'write': True}
        marks, comments, i = [], [], last + 1
    return classes, functions


def scan_with_header(path):
    """The overview of a file, its classes and its functions. A .pxd file adds C attributes."""
    lines = path.read_text(encoding='utf-8').replace('\r', '').split('\n')
    start = next(i for i, line in enumerate(lines) if line.strip() and not line.startswith('#'))
    classes, functions = scan(path)
    if path.with_suffix('.pxd').exists():
        more = {c['name']: c['c_attributes'] for c in scan(path.with_suffix('.pxd'))[0]}
        for c in classes:
            c['c_attributes'].update(more.get(c['name'], {}))
    return read_docstring(lines, start)[0], classes, functions


def markdown(doc):
    """Turn a docstring into Markdown"""
    doc = re.sub(r':\w+:`~?(?:[\w.]*\.)?(\w+)`', r'`\1`', doc)
    doc = re.sub(r'`([^`<]+?)\s*<([^>]+)>`_', lambda m: f'[{" ".join(m[1].split())}]({m[2]})', doc)
    out, lines, i, in_list = [], doc.split('\n'), 0, False

    def clean(text):
        text = re.sub(r'\*\*([\w.()]+)\*\*', r'`\1`', text.replace('``', '`'))
        pieces = re.split(r'(`[^`]*`|\]\([^)]*\))', text)
        return ''.join(p if n % 2 else p.replace('<', '&lt;').replace('*', r'\*').replace('|', r'\|')
                       for n, p in enumerate(pieces))

    while i < len(lines):
        text = lines[i].strip()
        depth = len(lines[i]) - len(lines[i].lstrip())
        if match := re.match(r'\.\. code-block::\s*(\w+)', text):
            block, i = [], i + 1
            while i < len(lines) and (not lines[i].strip() or len(lines[i]) - len(lines[i].lstrip()) > depth):
                block.append(lines[i])
                i += 1
            out += ['', f'```{match[1]}', *inspect.cleandoc('\n'.join(block)).split('\n'), '```', '']
            in_list = False
            continue
        if match := re.match(r'^\**((?:Optional )?(?:Args|Kwargs|Returns?|Parameters))\**:?\**:?\s*$', text):
            out += ['', {'Args': '**You give it:**', 'Parameters': '**You give it:**', 'Kwargs': '**You can also give it:**',
                         'Optional Args': '**You can also give it:**'}.get(match[1], '**You get back:**'), '']
            in_list = True
        elif not text:
            out.append('')
        elif in_list and depth and (match := re.match(r'^\**([\w ]+?)\**\s*(\([^)]*\))?\s*:\s+(.*)$', text)):
            out += ['', f'- `{match[1]}`{" " + clean(match[2]) if match[2] else ""}: {clean(match[3])}']
        else:
            if in_list and not depth:
                in_list = False
                out.append('')
            out.append(clean(text) if not (in_list and out and out[-1].startswith(('- ', '  '))) else '  ' + clean(text))
        i += 1
    return re.sub(r'\n{3,}', '\n\n', '\n'.join(out)).strip()


def signature(name, args):
    """The way you call it, without the types of Cython"""
    parts, depth, part = [], 0, ''
    for c in args + ',':
        depth += (c in '([{') - (c in ')]}')
        if c == ',' and not depth:
            parts.append(part.strip())
            part = ''
        else:
            part += c
    shown = []
    for part in filter(None, parts):
        left, _, default = part.partition('=')
        word = re.findall(r'\**\w+', left.strip())[-1].strip() if '**' in left else re.findall(r'\*?\w+', left)[-1]
        if '**' not in left and not left.strip().startswith('*'):
            word = word.lstrip('*')
        shown.append(word + (f'={default.strip()}' if default else ''))
    return f'{name}({", ".join(p for p in shown if p != "self")})'


def load_words():
    """{page: its first lines}"""
    lines = WORDS.read_text(encoding='utf-8').split('\n')
    return dict(line.split(' => ', 1) for line in lines if ' => ' in line)


def collect():
    """{page: [(import path, overview, classes, functions)]}"""
    return {page: [(source[:source.rindex('.')].split('/', 1)[1].replace('/', '.'), *scan_with_header(MODULES / source))
                   for source in sources]
            for page, (_, _, sources) in PAGES.items()}


def front(title, description):
    """The first lines of a page, for search engines and link previews"""
    return ['---', f'title: "{title} reference"', f'description: "{description}"', '---', '']


class Writer:

    def __init__(self):
        self.words, self.missing, self.pages = load_words(), [], collect()
        self.home = {c['name']: page for page, files in self.pages.items() for _, _, classes, _ in files for c in classes}

    def explain(self, name, doc):
        if not doc.strip():
            self.missing.append(name)
        return markdown(doc)

    def link(self, name):
        return f'[{name}]({self.home[name]}.md#{name})' if name in self.home else f'`{name}`'

    def member(self, owner, name, title, label, words):
        return [f'#### `{title}` {{#{owner}.{name}}}', '', f'<small>{label}</small>' if label else '', '', words, '']

    def write_class(self, module, c):
        name, out, members = c['name'], [], []
        out += [f'### {name} {{#{name}}}', '', '```python', f'from {module} import {name}', '```', '']
        bases = [b for b in c['bases'] if b not in ('object', 'Exception')]
        if bases:
            out += [f'Built on {" and ".join(self.link(b) for b in bases)}, so it can do everything that '
                    f'{"they" if len(bases) > 1 else "it"} can do.', '']
        out += [self.explain(name, c['doc']), '']
        for p in c['properties']:
            default = re.sub(r',\s*allownone=True', '', p['default'])
            start = f', starts as `{default}`' if default and default != 'None' else ''
            members += self.member(name, p['name'], p['name'], KINDS.get(p['kind'], 'object') + start,
                                   self.explain(f'{name}.{p["name"]}', p['doc']))
        public = [m for m in c['methods'] if m['kind'] != 'cdef' and not m['name'].startswith('_')]
        for key, a in c['attributes'].items():
            if not key.startswith('_'):
                kind, colon, words = a['doc'].partition(': ')
                if not colon or '.' in kind or len(kind) > 60:
                    kind, words = '', a['doc']
                label = f'{kind}{", " if kind else ""}{"you can read and change it" if a["write"] else "read only"}'
                members += self.member(name, key, key, label, self.explain(f'{name}.{key}', words))
        if members:
            out += [f'**Variables of {name}**', '', *members]
        if public:
            out += [f'**Methods of {name}**', '']
            for m in public:
                out += self.member(name, m['name'], signature(m['name'], m['args']), '', self.explain(f'{name}.{m["name"]}', m['doc']))
        private = [m for m in c['methods'] if m['kind'] == 'cdef' and not m['name'].startswith('_')]
        if c['c_attributes'] or private:
            out += [f'??? info "{name}: only from Cython"', '']
            out += [f'    - `{key}`: {markdown(words)}' for key, words in c['c_attributes'].items()]
            for m in private:
                words = re.split(r'\n\s*(?:Args|Return|Kwargs):', self.explain(f'{name}.{m["name"]}', m['doc']) and m['doc'])[0]
                out += [f'    - `{signature(m["name"], m["args"])}`: {" ".join(markdown(words).split())}']
            out += ['']
        return out

    def write_page(self, page):
        title, first, _ = PAGES[page]
        out = [*front(title, first), f'# {title}', '', first, '', self.words.get(page, ''), '']
        for module, overview, classes, functions in self.pages[page]:
            functions = [f for f in functions if not f['name'].startswith(('_', 'test_', 'get_test'))]
            overview = overview.split('What is inside:')[0]
            out += [f'## {module}', '', self.explain(module, overview), '']
            for c in classes:
                out += self.write_class(module, c)
            for f in functions:
                label = 'only from Cython' if f['kind'] == 'cdef' else ''
                out += [f'### `{signature(f["name"], f["args"])}` {{#{f["name"]}}}', '', f'<small>{label}</small>' if label else '', '',
                        self.explain(f['name'], f['doc']), '']
        return '\n'.join(out)

    def write_index(self):
        out = [self.words['index'], '', '| Page | Classes |', '|---|---|']
        for page, (title, _, _) in PAGES.items():
            names = [c['name'] for _, _, classes, _ in self.pages[page] for c in classes if 'Exception' not in c['bases']]
            out.append(f'| [{title}]({page}.md) | {", ".join(self.link(n) for n in names)} |')
        head = front('All classes', 'Every class, variable and method of KivEnt, with an explanation.')
        return '\n'.join(head) + '\n# Reference\n\n' + '\n'.join(out) + '\n'

    def write(self):
        pages = {page: self.write_page(page) for page in PAGES} | {'index': self.write_index()}
        empty = [page for page in PAGES if not any(
            classes or functions for _, _, classes, functions in self.pages[page])]
        return pages, [f'has no words: {name}' for name in self.missing] + [
            f'nothing was found for the page: {page}' for page in empty]


def on_files(files, config):
    """MkDocs calls this before it builds the site"""
    from mkdocs.exceptions import PluginError
    from mkdocs.structure.files import File
    pages, problems = Writer().write()
    if problems:
        raise PluginError('The reference is not complete:\n' + '\n'.join(problems))
    for page, text in pages.items():
        files.append(File.generated(config, f'reference/{page}.md', content=text))
    return files


if __name__ == '__main__':
    _, problems = Writer().write()
    print('\n'.join(problems))
    print(f'{len(problems)} problems')
    sys.exit(bool(problems))
