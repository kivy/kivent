# The lessons

The lessons in `docs` show the code of the examples, and say what **every line** does. A small script
writes them, so the code and the line numbers are always right.

| Here | What it is |
|---|---|
| `pages/` | The pages. Change the text here, and not in `docs`. |
| `explanations/` | What each line of code does. Lines that many examples have are in `shared.txt`, and the others in a file for their lesson. |
| `write.py` | Puts both together, and writes the pages in `docs`. It needs nothing but Python. |

After every change, run this in the main folder, and commit the pages in `docs` too:

```bash
python scripts/lessons/write.py
```

## You changed an example

Run `write.py`. If a new line has no explanation, it tells you which one:

```
examples/2_basic_app/main.py, line 36 has no explanation: pos = (0, 0)
```

Add a line to the file in `explanations`. First the code, then ` => `, then the words:

```
pos = (0, 0) => Put it in the corner at the bottom left.
```

It also tells you about explanations that no line of code needs any more. You can delete those.

## How to write explanations

| You write | What it does |
|---|---|
| `code => words` | Explains every line with this code. Spaces at the start don't matter. |
| `# code => Title` | Starts a new part of the page with this line. |
| `# code => Title \| More words` | The same, with some words below the title. |
| `[Name] code => words` | Only inside of `Name`: a class, a function, or a widget in a kv file. |
| `[L12] code => words` | Only in line 12. |
| `code => ^` | Belongs to the line above. Use it when a command goes over many lines. |
| `~pattern => words` | For many similar lines. The pattern is a regular expression, and `\1` puts its first group in the words. |
| `% note` | A note for us. It is not on the page. |

The file of the lesson is looked at first, and then `shared.txt`.

## How to write pages

They are normal Markdown, with these markers:

| Marker | What you get |
|---|---|
| `{{ explain FILE TOPIC }}` | The whole file, with all explanations. `TOPIC` is a file in `explanations`, without `.txt`. You can name more than one, or none if `shared.txt` is enough. |
| `{{ changes FILE }}` | Only what is new in this step of the haunted forest |
| `{{ where FILE CODE }}` | For example: line 33 of `main.py` |

Please keep the words simple. The lessons are for people who have never made a game before.

## Check it

```bash
python scripts/lessons/write.py --check           # are the pages up to date?
python .github/scripts/check_lessons.py           # is every line of every example explained?
```
