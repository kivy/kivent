"""Write the lessons: put the code of the examples, and what every line does, in the pages.

    python scripts/lessons/write.py           # write the pages in docs/
    python scripts/lessons/write.py --check   # only look if they are up to date

It needs nothing but Python. See README.md in this folder.
"""
import ast
import difflib
import re
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
PAGES = HERE / 'pages'
MARKER = re.compile(r'\{\{ (explain|changes|where) (.+?) \}\}')
# Lines that need no explanation of their own, because they only close something
CLOSING = re.compile(r"[)\]}]+[,:]?|'''\)?|\"\"\"")
UNUSED = "only|doesn't need|delete|don't use|switched off"
# The steps of the haunted forest: which page explains which file
FOREST = {
    'examples/18_haunted_forest/step_1.py': 'trees.md',
    'examples/18_haunted_forest/step_2.py': 'move.md',
    'examples/18_haunted_forest/step_3.py': 'heroine.md',
    'examples/18_haunted_forest/step_4.py': 'monsters.md',
    'examples/18_haunted_forest/main.py': 'sword.md',
}


class Problem(Exception):
    """Something that you have to repair in the explanations or the pages."""


def normal(line):
    """The line with single spaces, so the indentation does not matter."""
    return ' '.join(line.replace('\ufeff', '').split())


def read_lines(path):
    text = (ROOT / path).read_text(encoding='utf-8')
    return [line.rstrip() for line in text.expandtabs(4).split('\n')]


class Explanations:
    """The files in the folder explanations: {topic: {line of code: words}}."""

    def __init__(self):
        self.topics, self.used = {}, set()
        for path in sorted((HERE / 'explanations').glob('*.txt')):
            topic = self.topics[path.stem] = {}
            for number, line in enumerate(path.read_text(encoding='utf-8').splitlines(), 1):
                if not line.strip() or line.startswith('%'):
                    continue
                code, arrow, words = line.partition(' => ')
                if not arrow:
                    raise Problem(f'{path.name}, line {number}: there is no " => "')
                topic[code if code.startswith('~') else normal(code)] = words.strip()

    def look_up(self, topics, keys):
        """The words for the first key that is there. Topics that come first win."""
        for topic in (*topics, 'shared'):
            if topic not in self.topics:
                raise Problem(f'there is no file explanations/{topic}.txt')
            words = self.topics[topic]
            for key in keys:
                if key in words:
                    self.used.add((topic, key))
                    return words[key]
            # A key that begins with ~ is a pattern
            heading = keys[-1].startswith('# ')
            for key in words:
                if key.startswith('~') and key.startswith('~# ') == heading:
                    match = re.fullmatch(key[1:], keys[-1])
                    if match:
                        self.used.add((topic, key))
                        return match.expand(words[key])
        return None

    def not_used(self):
        return [f'explanations/{topic}.txt: no line of code needs this: {key}'
                for topic, words in self.topics.items() for key in words if (topic, key) not in self.used]


def blocks_around(lines):
    """For each line, the names of the blocks it is in, the nearest first."""
    result, stack = [], []
    for line in lines:
        text = normal(line)
        if not text:
            result.append([])
            continue
        indent = len(line) - len(line.lstrip())
        while stack and stack[-1][0] >= indent:
            stack.pop()
        result.append([name for _, name in reversed(stack)])
        match = re.match(r'(?:def|class|cdef class) (\w+)', text) or re.match(r'<?([A-Z]\w+)[\w@]*>?:$', text)
        if match:
            stack.append((indent, match[1]))
    return result


def unused_imports(path):
    """{line: (names that are not used, all names)}, for the older examples."""
    if not re.search(r'examples/(\d|1[0-7])_[^/]+/main\.py$', path):
        return {}
    tree = ast.parse((ROOT / path).read_text(encoding='utf-8'))
    kv = ''.join(p.read_text(encoding='utf-8') for p in (ROOT / path).parent.glob('*.kv'))
    used = {node.id for node in ast.walk(tree) if isinstance(node, ast.Name)}
    result = {}
    for node in tree.body:
        if isinstance(node, ast.ImportFrom):
            names = [alias.name for alias in node.names]
            unused = [name for name in names if name not in used and not re.search(rf'\b{name}:', kv)]
            if unused:
                result[node.lineno] = unused, names
    return result


class Writer:

    def __init__(self):
        self.explanations = Explanations()

    def parts(self, path, topics):
        """Cut a file into parts: [{first, last, title, intro, rows: [[first, last, words]]}]"""
        lines = read_lines(path)
        around, unused = blocks_around(lines), unused_imports(path)
        parts, missing = [], []
        for number, line in enumerate(lines, 1):
            text = normal(line)
            if not text:
                continue
            keys = [f'[{name}] {text}' for name in around[number - 1]] + [text]
            title = self.explanations.look_up(topics, [f'# {key}' for key in keys])
            if title and not (parts and title.partition(' | ')[0] == parts[-1]['title']):
                name, _, intro = title.partition(' | ')
                parts.append({'first': number, 'title': name, 'intro': intro, 'rows': []})
            if not parts:
                raise Problem(f'{path}: the first line has no title: {text}')
            words = self.explanations.look_up(topics, [f'[L{number}] {text}', *keys])
            if words is None and text.startswith('#') and not text.startswith('#:'):
                words = 'A note for people. Python skips it.'
            if words is None and CLOSING.fullmatch(text):
                words = '^'
            if words is None:
                missing.append(f'{path}, line {number} has no explanation: {text}')
                continue
            if number in unused and not re.search(UNUSED, words):
                names = [f'`{name}`' for name in unused[number][1] if name not in unused[number][0]]
                words += f' This example only uses {" and ".join(names)}.' if names else " This example doesn't use it."
            part, rows = parts[-1], parts[-1]['rows']
            if rows and words in ('^', rows[-1][2]):
                rows[-1][1] = number
            else:
                rows.append([number, number, '' if words == '^' else words])
            part['last'] = number
        if missing:
            raise Problem('\n'.join(missing))
        return parts

    def show(self, path, parts):
        """The parts as Markdown: a heading, the code, and a table with every line."""
        lines = read_lines(path)
        language = {'.kv': 'yaml', '.pyx': 'cython', '.pxd': 'cython'}.get(Path(path).suffix, 'python')
        out = []
        for part in parts:
            out += [f'### {part["title"]}', '']
            if part['intro']:
                out += [part['intro'], '']
            out += [f'```{language} title="{Path(path).name}" linenums="{part["first"]}"',
                    *lines[part['first'] - 1:part['last']], '```', '', '| Line | What it does |', '|---|---|']
            out += [f'| {span(first, last)} | {words} |' for first, last, words in part['rows']] + ['']
        return '\n'.join(out).rstrip('\n')

    def explain(self, path, *topics):
        return self.show(path, self.parts(path, topics))

    def changed_parts(self, path):
        """The titles of the parts of a forest step that are new, or have a new line in them."""
        steps = list(FOREST)
        parts = self.parts(path, ['forest'])
        if path == steps[0]:
            return parts
        before, now = ([normal(line) for line in read_lines(p)] for p in (steps[steps.index(path) - 1], path))
        compare = difflib.SequenceMatcher(None, before, now, autojunk=False)
        new = {n + 1 for what, _, _, start, end in compare.get_opcodes() if what != 'equal'
               for n in range(start, end) if now[n]}
        return [part for part in parts if any(part['first'] <= n <= part['last'] for n in new)]

    def changes(self, path):
        """Only what is new in a forest step, and a table that says where the rest was explained."""
        steps = list(FOREST)
        changed = self.changed_parts(path)
        seen = {part['title']: number for number, step in enumerate(steps[:steps.index(path)], 1)
                for part in self.changed_parts(step)}
        out = [self.show(path, changed), '', '## What stays the same', '',
               'You know these parts already. Did you forget one? Go back and look.', '',
               '| Lines | Part | You saw it in |', '|---|---|---|']
        for part in self.parts(path, ['forest']):
            if part not in changed:
                step = seen[part['title']]
                out.append(f'| {span(part["first"], part["last"])} | {part["title"]} '
                           f'| [step {step}]({FOREST[steps[step - 1]]}) |')
        return '\n'.join(out)

    def where(self, path, code):
        """Which line has this code? "line 3 of `main.py`" """
        numbers = [str(n) for n, line in enumerate(read_lines(path), 1) if code in line]
        if not numbers:
            raise Problem(f'{path} has no line with: {code}')
        lines = f'lines {", ".join(numbers[:-1])} and {numbers[-1]}' if len(numbers) > 1 else f'line {numbers[0]}'
        return f'{lines} of `{Path(path).name}`'

    def fill(self, match):
        kind, rest = match.groups()
        if kind == 'where':
            return self.where(*rest.split(' ', 1))
        return getattr(self, kind)(*rest.split())

    def write(self):
        """{path below docs: text}"""
        pages = {}
        for path in sorted(PAGES.rglob('*.md')):
            name = path.relative_to(PAGES).as_posix()
            try:
                text = MARKER.sub(self.fill, path.read_text(encoding='utf-8'))
            except Problem as problem:
                raise Problem(f'pages/{name}:\n{problem}') from None
            head, line, rest = text.partition('\n---\n')
            note = f'\n<!-- Written by scripts/lessons/write.py. Change scripts/lessons/pages/{name} instead. -->\n'
            pages[name] = head + line + note + rest
        return pages


def span(first, last):
    return str(first) if first == last else f'{first}–{last}'


def main():
    check = '--check' in sys.argv[1:]
    writer = Writer()
    try:
        pages = writer.write()
    except Problem as problem:
        sys.exit(str(problem))
    problems = writer.explanations.not_used()
    for name, text in pages.items():
        path = ROOT / 'docs' / name
        if check and (not path.exists() or path.read_text(encoding='utf-8') != text):
            problems.append(f'docs/{name} is not up to date: run python scripts/lessons/write.py')
        elif not check:
            path.write_text(text, encoding='utf-8')
    print('\n'.join([*problems, f'{len(pages)} pages, {len(problems)} problems']))
    return bool(problems)


if __name__ == '__main__':
    sys.exit(main())
