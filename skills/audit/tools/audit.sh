#!/usr/bin/env bash
# Read skill text lazily, against the standards for editing skills in ../standards.md: one call to a small model,
# with no tools, that looks for the traps in the text. With --case, it also reads a case: a state, and a criterion
# that says what a reader that keeps to the letter of the text does in that state.
#   audit.sh [--case <case file>] [--] <file>[:<from>-<to>]...
# <from>-<to> sends only those lines of the file, counted from 1. A case file has a "## State" section and a
# "## Criterion" section. An argument that names a file that exists is that file, even when it ends in a range.
# FACTORY_AUDIT_MODEL names the model for claude, haiku when it is unset or empty.
# Output: "audit: none", or one line for each finding:
#   audit: finding <file>:<line>: "<the exact words>": <why>
# <line> counts in the whole file. A finding must quote words that are in the text that was sent.
# Exit status: 0 for none, 1 for findings, 2 for an error, with the reason on standard error and nothing on standard
# output: a usage error, a file or a range that can't be read, a case without its sections, no claude on PATH, a
# claude that fails, or an answer that this script can't read.
# Needs bash, python3 and claude. Runs on macOS's bash 3.2.
set -u
export MSYS_NO_PATHCONV=1 MSYS2_ARG_CONV_EXCL='*'
here="$(cd "$(dirname "$0")" && pwd -P)" || { echo "audit.sh: can't find its own folder" >&2; exit 2; }
command -v python3 >/dev/null 2>&1 || { echo "audit.sh: python3 isn't on PATH" >&2; exit 2; }
exec python3 - "$here/../standards.md" "$@" <<'PY'
import os, re, shutil, subprocess, sys

SYSTEM = """You audit instruction text for AI agents, from the files of a "skill". An agent that has never seen any \
earlier version of the text will read it and follow it. That agent is a lazy reader: it keeps only to the letter of \
the text, and takes each way out that the text gives it.

The user message holds the standards for editing skills, an optional case, and the text, in parts. Each part of the \
text names its file and its lines. A trap is a place in the text that clearly breaks one of the standards. Find the \
traps in the text. A condition is an escape hatch only when the reader decides it or brings it about, and it lets \
the reader skip or weaken what the text asks. A condition that only chooses how the reader does a step in full, or \
that adds work, isn't a trap. A case that the text leaves out isn't a trap either: a finding quotes words that \
themselves break a standard. Report a trap only when the words break the standard as it is written. Text with no \
trap is common, and the answer for it is none.

When there is a case, it gives a state and a criterion. The criterion says what a reader that keeps to the letter of \
the text does in that state. Read the text in that state. If the text lets the lazy reader keep to its letter and \
not do what the criterion says, that is a finding too: quote the words that let it.

Answer with one line for each finding, and nothing else:
<standard number> | "<the exact words from the text>" | <why, in one sentence>
Quote the words exactly as they are in the text, from one line of the text. If there is no finding, answer with the \
one word: none"""


def die(msg):
    sys.stderr.write("audit.sh: " + msg + "\n")
    sys.exit(2)


def show(b):
    return b.decode("utf-8", "backslashreplace") if isinstance(b, bytes) else b


def read(path, what):
    if not os.path.exists(path):
        die("%s doesn't exist: %s" % (what, path))
    if os.path.isdir(path):
        die("%s is a folder, not a file: %s" % (what, path))
    try:
        with open(path, "rb") as f:
            return f.read()
    except OSError as e:
        die("can't read %s %s: %s" % (what, path, e.strerror))


def line_count(data):
    return data.count(b"\n") + (1 if data and not data.endswith(b"\n") else 0)


def part(arg):
    """(name, from, to, bytes of the lines) for one file argument."""
    name, lo, hi = arg, None, None
    m = re.match(r"^(.*):([0-9]+)-([0-9]+)$", arg, re.S)
    if m and not os.path.exists(arg):
        name, lo, hi = m.group(1), int(m.group(2)), int(m.group(3))
    data = read(name, "the file")
    n = line_count(data)
    if lo is None:
        return name, 1, n, data
    if lo < 1:
        die("%s: the range %s-%s starts before line 1" % (name, m.group(2), m.group(3)))
    if lo > hi:
        die("%s: the range %s-%s starts after its end" % (name, m.group(2), m.group(3)))
    if hi > n:
        die("%s: the range %s-%s ends past the end of the file, at line %d" % (name, m.group(2), m.group(3), n))
    lines = data.split(b"\n")
    text = b"\n".join(lines[lo - 1:hi])
    if hi < len(lines):
        text += b"\n"
    return name, lo, hi, text


def section(lines, title):
    """The lines of the "## <title>" section, outside code fences, or None when there is no such section."""
    out, inside, fence = None, False, None
    for l in lines:
        s = l.rstrip("\r")
        f = re.match(r"^ {0,3}(`{3,}|~{3,})", s)
        if f:
            if fence is None:
                fence = f.group(1)
            elif f.group(1)[0] == fence[0] and len(f.group(1)) >= len(fence):
                fence = None
        elif fence is None and re.match(r"^#{1,2}(\s|$)", s):
            inside = re.match(r"^##\s+" + re.escape(title) + r"\s*#*\s*$", s) is not None
            if inside and out is None:
                out = []
            continue
        if inside:
            out.append(s)
    if out is None or not "".join(out).strip():
        return None
    return "\n".join(out).strip("\n") + "\n"


def case(path):
    lines = read(path, "the case file").decode("utf-8", "surrogateescape").split("\n")
    state, crit = section(lines, "State"), section(lines, "Criterion")
    if state is None:
        die("the case file has no \"## State\" section with text in it: " + path)
    if crit is None:
        die("the case file has no \"## Criterion\" section with text in it: " + path)
    return state, crit


def usage():
    die("usage: audit.sh [--case <case file>] [--] <file>[:<from>-<to>]...")


args = sys.argv[2:]
case_file, files, i = None, [], 0
while i < len(args):
    a = args[i]
    if a == "--":
        files += args[i + 1:]
        break
    if a == "--case":
        if case_file is not None or i + 1 >= len(args):
            usage()
        case_file = args[i + 1]
        i += 2
        continue
    files.append(a)
    i += 1
if not files:
    usage()

standards = read(sys.argv[1], "the standards file")
the_case = case(case_file) if case_file is not None else None
parts = [part(a) for a in files]

claude = shutil.which("claude")
if not claude:
    die("claude isn't on PATH")

msg = [b"# The standards for editing skills\n\n", standards.rstrip(b"\n"), b"\n\n"]
if the_case:
    msg += [b"# The case\n\n## State\n\n", the_case[0].encode("utf-8", "surrogateescape"),
            b"\n## Criterion\n\n", the_case[1].encode("utf-8", "surrogateescape"), b"\n"]
msg.append(b"# The text\n")
for name, lo, hi, text in parts:
    msg += [("\n## The file %s, lines %d to %d\n\n" % (name, lo, hi)).encode("utf-8", "surrogateescape"), text]
    if text and not text.endswith(b"\n"):
        msg.append(b"\n")

model = os.environ.get("FACTORY_AUDIT_MODEL") or "haiku"
cmd = [claude, "-p", "--no-session-persistence", "--tools", "", "--disable-slash-commands",
       "--output-format", "text", "--model", model, "--system-prompt", SYSTEM]
try:
    run = subprocess.run(cmd, input=b"".join(msg), stdout=subprocess.PIPE, stderr=subprocess.PIPE)
except OSError as e:
    die("can't run claude: " + e.strerror)
if run.returncode != 0:
    err = show(run.stderr).strip()[-2000:]
    die("claude exited %d%s" % (run.returncode, ": " + err if err else ""))

try:
    answer = run.stdout.decode("utf-8")
except UnicodeDecodeError:
    die("claude's answer isn't UTF-8: " + show(run.stdout)[:2000])
lines = [l.strip() for l in answer.replace("\r\n", "\n").split("\n") if l.strip()]
if len(lines) == 1 and re.match(r"^none\.?$", lines[0], re.I):
    sys.stdout.write("audit: none\n")
    sys.exit(0)
if not lines:
    die("claude gave an empty answer")

def unmarked(s):
    """s without the Markdown marks *, _ and ` at the edges of its words, and for each character that stays, its
    index in s. A mark stays when the nearest characters before and after it that aren't marks are both letters or
    digits, as in snake_case or a*b."""
    n = len(s)
    prev, nxt = [""] * n, [""] * n
    last = ""
    for i in range(n):
        prev[i] = last
        if s[i] not in "*_`":
            last = s[i]
    last = ""
    for i in range(n - 1, -1, -1):
        nxt[i] = last
        if s[i] not in "*_`":
            last = s[i]
    out, where = [], []
    for i, c in enumerate(s):
        if c in "*_`" and not (prev[i].isalnum() and nxt[i].isalnum()):
            continue
        out.append(c)
        where.append(i)
    return "".join(out), where


def words_pattern(words):
    return r"\s+".join(re.escape(w) for w in words.split())


texts = [(name, lo, text.decode("utf-8", "surrogateescape")) for name, lo, hi, text in parts]
found = []
for l in lines:
    m = re.match(r'^\d+\s*\|\s*"(.*)"\s*\|\s*(\S.*)$', l)
    words = m.group(1).strip() if m else ""
    if not words:
        die("can't read this line of claude's answer: " + l)
    where = None
    for name, lo, text in texts:
        hit = re.search(words_pattern(words), text)
        if hit:
            where = (name, lo + text.count("\n", 0, hit.start()))
            break
    if where is None and unmarked(words)[0].strip():
        for name, lo, text in texts:
            bare, index = unmarked(text)
            hit = re.search(words_pattern(unmarked(words)[0]), bare)
            if hit:
                where = (name, lo + text.count("\n", 0, index[hit.start()]))
                break
    if where is None:
        die("a finding quotes words that aren't in the text that was sent: " + l)
    found.append('audit: finding %s:%d: "%s": %s' % (where[0], where[1], words, m.group(2).strip()))

sys.stdout.flush()
sys.stdout.buffer.write(("\n".join(found) + "\n").encode("utf-8", "surrogateescape"))
sys.exit(1)
PY
