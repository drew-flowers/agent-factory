#!/usr/bin/env bash
# #249: Given skills/shape/templates/principles.md, then it has the "How to use them" section of docs/principles.md,
# and each of its entries except those whose From: names this repo. Each entry has the lines When:, Rule:,
# Enforced by: and From:.
# A section is a line that starts with "## " and the lines after it, up to the next such line or the end of the
# file, without its blank lines at the end. An entry is a section other than "How to use them". "Has a section":
# the template has a section with the same bytes. An entry's From: names this repo when its line that starts with
# "From:" holds "this repo". The template has no entry that docs/principles.md doesn't give it: none whose From:
# names this repo, and none that docs/principles.md lacks. "Has the line X:": a line that starts with "X: ".
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/249-lib.sh"
[ -s "$DOC" ] || fail "no docs/principles.md, or it's empty"
[ -s "$TEMPLATE" ] || fail "no skills/shape/templates/principles.md, or it's empty"
python3 - "$DOC" "$TEMPLATE" > "$OUT" 2>&1 <<'PY' || fail "the template doesn't hold what docs/principles.md gives it"
import sys

HOW = b"How to use them"


def sections(path):
    with open(path, "rb") as f:
        lines = f.read().split(b"\n")
    found, name, body = [], None, []
    for line in lines + [b"## "]:
        if line.startswith(b"## "):
            if name is not None:
                while body and body[-1].strip(b"\r") == b"":
                    body.pop()
                found.append((name, b"\n".join(body)))
            name, body = line[3:].rstrip(b"\r"), [line]
        elif name is not None:
            body.append(line)
    return found


def field(body, key):
    return [l for l in body.split(b"\n") if l.startswith(key + b" ")]


doc, tpl = sections(sys.argv[1]), sections(sys.argv[2])
bad = []
names = [n for n, _ in tpl]
dupes = sorted({n for n in names if names.count(n) > 1})
if dupes:
    bad.append("the template has these sections more than once: %r" % dupes)
tpl = dict(tpl)
doc_how = [b for n, b in doc if n == HOW]
if len(doc_how) != 1:
    bad.append("docs/principles.md has %d sections 'How to use them', not 1" % len(doc_how))
elif tpl.get(HOW) != doc_how[0]:
    bad.append("the template's 'How to use them' isn't the same as docs/principles.md's")
want = set()
for name, body in doc:
    if name == HOW:
        continue
    froms = field(body, b"From:")
    if not froms:
        bad.append("docs/principles.md's entry %r has no From: line" % name)
        continue
    if any(b"this repo" in f for f in froms):
        continue
    want.add(name)
    if name not in tpl:
        bad.append("the template lacks the entry %r" % name)
    elif tpl[name] != body:
        bad.append("the template's entry %r isn't the same as docs/principles.md's" % name)
if not want:
    bad.append("docs/principles.md gives the template no entry")
for name in tpl:
    if name == HOW:
        continue
    if name not in want:
        bad.append("the template has the entry %r, which docs/principles.md doesn't give it" % name)
    for key in (b"When:", b"Rule:", b"Enforced by:", b"From:"):
        if not field(tpl[name], key):
            bad.append("the template's entry %r has no line %s" % (name, key.decode()))
for line in bad:
    print(line)
sys.exit(1 if bad else 0)
PY
exit 0
