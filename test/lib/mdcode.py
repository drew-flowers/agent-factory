#!/usr/bin/env python3
"""Print the code in a Markdown file: each line inside a fenced block, and each inline code span elsewhere.

  mdcode.py <file>

Each output line is the source line number, a tab, then the code. A fence is a line that starts, after at
most three spaces, with three or more backticks or tildes; it ends at a line of the same character, at least
as long, indented at most three spaces more than the opening fence. Inside a list item, an opening fence may be
indented by up to eight spaces, so a fence that a list item indents counts too. Outside a list, a line indented
by four or more is an indented code block's text, not a fence. An inline code span is a run of backticks, its text, and a run of the same length, on one line.
A span that runs across lines isn't found.
"""
import re
import sys

FENCE = re.compile(r"^( {0,8})(`{3,}|~{3,})")
LIST = re.compile(r"^( *)([-*+]|\d{1,9}[.)])( +)\S")
SPAN = re.compile(r"(?<!`)(`+)(?!`)(.+?)(?<!`)\1(?!`)")


def code_parts(text):
    """Yield (line number, code) for each fenced line and each inline span."""
    fence = None  # (characters, indent) of the open fence
    items = []  # content columns of the list items the current line may be inside, innermost last
    for n, line in enumerate(text.splitlines(), 1):
        m = FENCE.match(line)
        if fence is None:
            if line.strip():
                indent = len(line) - len(line.lstrip(" "))
                item = LIST.match(line)
                cut = len(item.group(1)) if item else indent
                while items and items[-1] > cut:
                    items.pop()
                if item:
                    items.append(len(item.group(1)) + len(item.group(2)) + len(item.group(3)))
            if m and (len(m.group(1)) <= 3 or items):
                fence = (m.group(2), len(m.group(1)))
                continue
            for s in SPAN.finditer(line):
                yield n, s.group(2)
        else:
            chars, indent = fence
            if (m and m.group(2)[0] == chars[0] and len(m.group(2)) >= len(chars)
                    and len(m.group(1)) <= indent + 3 and not line.strip(" `~")):
                fence = None
                continue
            yield n, line


def main():
    with open(sys.argv[1], encoding="utf-8", errors="replace") as f:
        text = f.read()
    for n, code in code_parts(text):
        print(f"{n}\t{code}")


if __name__ == "__main__":
    main()
