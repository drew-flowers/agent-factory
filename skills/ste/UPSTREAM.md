# Upstream

This skill is adapted from [danyuchn/asd-ste100-skill](https://github.com/danyuchn/asd-ste100-skill), version 0.4.1, commit `b390edb3521d5bc53f9cba0d4f2abfd7311464c7`.

| Here | Upstream | What changed |
|---|---|---|
| `tools/ste-lint.py` | `scripts/ste-lint.py` | Nothing. It is a byte-for-byte copy, so a newer upstream version can replace it. |
| `SKILL.md` | `SKILL.md` | Rewritten for this repo. The reader is the owner at a gate, or a builder with no context, where upstream's reader is another agent. Added: the factory's kinds of text and their modes, the list of what never changes, the long-session habits, and the cold read. Shortened: the notes on the standard's dictionary. |
| `references/rules.md` | `references/writing-rules.md` | Edited, with a section on how the rules fit the factory. |
| `references/examples.md` | `examples/before-after.md` | New examples on the factory's text. The hedge example and the table of single rules come from upstream. |

Upstream is under the MIT licence:

```
MIT License

Copyright (c) 2026 Dustin Yuchen Teng

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
```
