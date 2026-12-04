#!/usr/bin/env python3
"""Print the code in a Markdown file: each line inside a fenced block, and each inline code span elsewhere.

  mdcode.py <file>

Each output line is the source line number, a tab, then the code. A fence is a line that starts, after at
most eight spaces, with three or more backticks or tildes; it ends at a line of the same character, at least
as long. Up to eight, not CommonMark's three, so a fence that a list item indents counts too. An inline code span is a run of backticks, its text, and a run of the same length, on one line.
A span that runs across lines isn't found.
"""
import re
import sys

FENCE = re.compile(r"^ {0,8}(`{3,}|~{3,})")
SPAN = re.compile(r"(?<!`)(`+)(?!`)(.+?)(?<!`)\1(?!`)")


def code_parts(text):
    """Yield (line number, code) for each fenced line and each inline span."""
    fence = None
    for n, line in enumerate(text.splitlines(), 1):
        m = FENCE.match(line)
        if fence is None:
            if m:
                fence = m.group(1)
                continue
            for s in SPAN.finditer(line):
                yield n, s.group(2)
        else:
            if m and m.group(1)[0] == fence[0] and len(m.group(1)) >= len(fence) and not line.strip(" `~"):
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
