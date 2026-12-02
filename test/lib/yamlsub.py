#!/usr/bin/env python3
"""Print a YAML file as JSON, for the subset of YAML that GitHub workflow files use. No PyYAML needed.

Usage: yamlsub.py <file>

Reads block mappings and block sequences by indent, flow sequences such as [a, "b c"], {} for an empty
mapping, single- and double-quoted scalars, plain scalars, the block scalars | and > (with - or +), and
comments. Every key and plain scalar stays a string, so "on" stays "on", and "true" stays "true".
Anything else, such as an anchor, an alias, a tag, a flow mapping with content or a document marker,
makes it exit 2 with a message, so a test fails instead of reading the file wrongly.
"""
import json
import re
import sys


class Unsupported(Exception):
    pass


def strip_comment(line):
    """Remove a comment: a # at the start, or after a space, outside quotes."""
    out, q = [], None
    for i, c in enumerate(line):
        if q:
            out.append(c)
            if c == q:
                q = None
        elif c in "'\"":
            q = c
            out.append(c)
        elif c == "#" and (i == 0 or line[i - 1] in " \t"):
            break
        else:
            out.append(c)
    return "".join(out).rstrip()


def scalar(text, where):
    t = text.strip()
    if t == "":
        return None
    if t[0] in "&*!" or t.startswith("---") or t.startswith("..."):
        raise Unsupported(f"{where}: anchors, aliases, tags and document markers aren't supported: {t}")
    if t == "{}":
        return {}
    if t[0] == "{":
        raise Unsupported(f"{where}: a flow mapping isn't supported: {t}")
    if t[0] == "[":
        if not t.endswith("]"):
            raise Unsupported(f"{where}: a flow sequence must end on its line: {t}")
        inner = t[1:-1].strip()
        if inner == "":
            return []
        if "[" in inner or "{" in inner:
            raise Unsupported(f"{where}: a nested flow collection isn't supported: {t}")
        return [scalar(p, where) for p in split_commas(inner, where)]
    if t[0] == '"':
        if not t.endswith('"') or len(t) < 2:
            raise Unsupported(f"{where}: unclosed double quote: {t}")
        return json.loads(t)
    if t[0] == "'":
        if not t.endswith("'") or len(t) < 2:
            raise Unsupported(f"{where}: unclosed single quote: {t}")
        return t[1:-1].replace("''", "'")
    return t


def split_commas(s, where):
    parts, cur, q = [], [], None
    for c in s:
        if q:
            cur.append(c)
            if c == q:
                q = None
        elif c in "'\"":
            q = c
            cur.append(c)
        elif c == ",":
            parts.append("".join(cur))
            cur = []
        else:
            cur.append(c)
    if q:
        raise Unsupported(f"{where}: unclosed quote in a flow sequence")
    parts.append("".join(cur))
    return parts


KEY = re.compile(r"""^("(?:[^"\\]|\\.)*"|'(?:[^']|'')*'|[^\s"'#][^:]*?)\s*:(?:\s+(.*)|$)""")


class Parser:
    def __init__(self, text):
        self.raw = text.replace("\r\n", "\n").split("\n")
        self.lines = []  # (line number, indent, content)
        for n, line in enumerate(self.raw, 1):
            if "\t" in line[: len(line) - len(line.lstrip())]:
                raise Unsupported(f"line {n}: a tab in the indent")
            c = strip_comment(line)
            if c.strip():
                self.lines.append((n, len(c) - len(c.lstrip(" ")), c.strip()))
        self.i = 0

    def peek(self):
        return self.lines[self.i] if self.i < len(self.lines) else None

    def block(self, indent):
        first = self.peek()
        if first is None or first[1] < indent:
            return None
        if first[2] == "-" or first[2].startswith("- "):
            return self.seq(first[1])
        return self.mapping(first[1])

    def mapping(self, indent):
        out = {}
        while (ln := self.peek()) and ln[1] == indent and not (ln[2] == "-" or ln[2].startswith("- ")):
            n, _, c = ln
            m = KEY.match(c)
            if not m:
                raise Unsupported(f"line {n}: expected 'key: value': {c}")
            key = scalar(m.group(1), f"line {n}")
            if key in out:
                raise Unsupported(f"line {n}: duplicate key {key}")
            self.i += 1
            out[key] = self.value(m.group(2), indent, n)
        nxt = self.peek()
        if nxt and nxt[1] > indent:
            raise Unsupported(f"line {nxt[0]}: unexpected indent")
        return out

    def seq(self, indent):
        out = []
        while (ln := self.peek()) and ln[1] == indent and (ln[2] == "-" or ln[2].startswith("- ")):
            n, _, c = ln
            rest = c[1:].lstrip(" ")
            if rest == "":
                self.i += 1
                out.append(self.block(indent + 1))
                continue
            if not rest.startswith("[") and KEY.match(rest):
                # "- key: value" starts a mapping indented to where the key starts.
                inner = indent + (len(c) - len(rest))
                self.lines[self.i] = (n, inner, rest)
                out.append(self.mapping(inner))
                continue
            self.i += 1
            out.append(self.value(rest, indent, n, in_seq=True))
        return out

    def value(self, text, indent, n, in_seq=False):
        if text is None or text.strip() == "":
            child = self.peek()
            if child and child[1] > indent:
                return self.block(child[1])
            if child and not in_seq and child[1] == indent and (child[2] == "-" or child[2].startswith("- ")):
                return self.seq(indent)  # a sequence may sit at its key's indent
            return None
        t = text.strip()
        if t[0] in "|>":
            if not re.fullmatch(r"[|>][-+]?", t):
                raise Unsupported(f"line {n}: block scalar header not supported: {t}")
            return self.block_scalar(t, indent, n)
        return scalar(t, f"line {n}")

    def block_scalar(self, header, indent, n):
        # Take raw lines after line n while they are blank or indented more than the key.
        body, k = [], n  # k: index in self.raw of the next raw line (n is 1-based, so raw[n] is the next)
        while k < len(self.raw):
            line = self.raw[k]
            if line.strip() and len(line) - len(line.lstrip(" ")) <= indent:
                break
            body.append(line)
            k += 1
        while self.i < len(self.lines) and self.lines[self.i][0] <= k:
            self.i += 1
        while body and not body[-1].strip():
            body.pop()
        ind = min((len(l) - len(l.lstrip(" ")) for l in body if l.strip()), default=0)
        lines = [l[ind:] for l in body]
        if header[0] == "|":
            text = "\n".join(lines)
        else:
            text = " ".join(l.strip() for l in lines if l.strip())
        return text if header.endswith("-") else text + "\n"


def main():
    if len(sys.argv) != 2:
        print("usage: yamlsub.py <file>", file=sys.stderr)
        sys.exit(2)
    try:
        with open(sys.argv[1], encoding="utf-8") as f:
            p = Parser(f.read())
        doc = p.block(0)
        if p.peek():
            raise Unsupported(f"line {p.peek()[0]}: text after the document")
    except (Unsupported, json.JSONDecodeError) as e:
        print(f"yamlsub: {sys.argv[1]}: {e}", file=sys.stderr)
        sys.exit(2)
    json.dump(doc, sys.stdout)
    print()


main()
