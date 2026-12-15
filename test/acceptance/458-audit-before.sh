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
# <line> counts in the whole file. A finding must quote words that are in the text that was sent. When the words
# are on more than one line, <line> is the line that the model names if the words start on it, otherwise the first.
# When this script can't read an answer, or a finding quotes words that aren't in the text, it asks the model once
# more, and reads the second answer in place of the first.
# Exit status: 0 for none, 1 for findings, 2 for an error, with the reason on standard error and nothing on standard
# output: a usage error, a file or a range that can't be read, a case without its sections, no claude on PATH, a
# claude that fails, or two answers in turn that this script can't read.
# Needs bash, python3 and claude. Runs on macOS's bash 3.2, and in Git Bash on Windows, where cygpath gives python3
# each absolute path in the Windows form. Each message names a file as the caller wrote it.
set -u
export MSYS_NO_PATHCONV=1 MSYS2_ARG_CONV_EXCL='*'
here="$(cd "$(dirname "$0")" && pwd -P)" || { echo "audit.sh: can't find its own folder" >&2; exit 2; }
command -v python3 >/dev/null 2>&1 || { echo "audit.sh: python3 isn't on PATH" >&2; exit 2; }
cygpath="$(command -v cygpath 2>/dev/null)" || cygpath=""

# native <arg>: set NATIVE to <arg> in the form that python3 opens. With cygpath on PATH, as in Git Bash on Windows,
# an absolute path becomes a Windows path. A range at the end of a path that doesn't exist, :<from>-<to>, stays as
# it is. Without cygpath, and for an argument that doesn't start with /, NATIVE is <arg>.
native() {
  NATIVE="$1"
  [ -n "$cygpath" ] || return 0
  case "$1" in /*) ;; *) return 0 ;; esac
  local path="$1" range="" re='^(.*)(:[0-9]+-[0-9]+)$'
  if [ ! -e "$path" ] && [[ "$path" =~ $re ]]; then
    path="${BASH_REMATCH[1]}"
    range="${BASH_REMATCH[2]}"
  fi
  NATIVE="$("$cygpath" -m "$path" && echo .)" || { echo "audit.sh: cygpath can't convert $path" >&2; exit 2; }
  NATIVE="${NATIVE%?.}$range"
}

n="$#"
for a in "$here/../standards.md" "$@"; do
  native "$a"
  set -- "$@" "$NATIVE" "=$a"
done
shift "$n"
exec python3 - "$@" <<'PY'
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
<standard number> | <line number> | "<the exact words from the text>" | <why, in one sentence>
The line number is the number of the line in its file that holds the words. Each part of the text names the number \
of its first line. Quote the words exactly as they are in the text, from one line of the text. If there is no \
finding, answer with the one word: none"""


def die(msg):
    sys.stderr.write("audit.sh: " + msg + "\n")
    sys.exit(2)


def show(b):
    return b.decode("utf-8", "backslashreplace") if isinstance(b, bytes) else b


def read(arg, what):
    """The bytes of the file that arg, a pair (the path to open, the path as the caller wrote it), names."""
    opened, shown = arg
    if not os.path.exists(opened):
        die("%s doesn't exist: %s" % (what, shown))
    if os.path.isdir(opened):
        die("%s is a folder, not a file: %s" % (what, shown))
    try:
        with open(opened, "rb") as f:
            return f.read()
    except OSError as e:
        die("can't read %s %s: %s" % (what, shown, e.strerror))


def line_count(data):
    return data.count(b"\n") + (1 if data and not data.endswith(b"\n") else 0)


def part(arg):
    """(name, from, to, bytes of the lines) for one file argument, a pair (the argument to open, the argument as the
    caller wrote it). The name is the file's path as the caller wrote it."""
    (opened, name), lo, hi = arg, None, None
    m = re.match(r"^(.*):([0-9]+)-([0-9]+)$", opened, re.S)
    if m and not os.path.exists(opened):
        opened, name = m.group(1), name[:len(name) - (len(opened) - m.end(1))]
        lo, hi = int(m.group(2)), int(m.group(3))
    data = read((opened, name), "the file")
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


def case(arg):
    """The State and Criterion sections of the case file that arg, a pair as read takes, names."""
    lines = read(arg, "the case file").decode("utf-8", "surrogateescape").split("\n")
    state, crit = section(lines, "State"), section(lines, "Criterion")
    if state is None:
        die("the case file has no \"## State\" section with text in it: " + arg[1])
    if crit is None:
        die("the case file has no \"## Criterion\" section with text in it: " + arg[1])
    return state, crit


def usage():
    die("usage: audit.sh [--case <case file>] [--] <file>[:<from>-<to>]...")


def arguments():
    """Each argument of audit.sh, the standards file first, as a pair: (the form that python opens, the argument as
    the caller wrote it). python gets each pair as two arguments: the first, then "=" and the second."""
    return [(sys.argv[i], sys.argv[i + 1][1:]) for i in range(1, len(sys.argv) - 1, 2)]


pairs = arguments()
args = pairs[1:]
case_file, files, i = None, [], 0
while i < len(args):
    a = args[i][1]
    if a == "--":
        files += args[i + 1:]
        break
    if a == "--case":
        if case_file is not None or i + 1 >= len(args):
            usage()
        case_file = args[i + 1]
        i += 2
        continue
    files.append(args[i])
    i += 1
if not files:
    usage()

standards = read(pairs[0], "the standards file")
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


class Unreadable(Exception):
    """An answer that this script can't read, or a finding that quotes words that aren't in the text."""


def ask(message):
    """The model's answer to message, as text. A claude that can't run or fails is an error, not an answer."""
    try:
        run = subprocess.run(cmd, input=message, stdout=subprocess.PIPE, stderr=subprocess.PIPE)
    except OSError as e:
        die("can't run claude: " + e.strerror)
    if run.returncode != 0:
        err = show(run.stderr).strip()[-2000:]
        die("claude exited %d%s" % (run.returncode, ": " + err if err else ""))
    try:
        return run.stdout.decode("utf-8")
    except UnicodeDecodeError:
        raise Unreadable("claude's answer isn't UTF-8: " + show(run.stdout)[:2000])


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
bare_texts = [unmarked(text) for name, lo, text in texts]


def places(words):
    """(file, line) of each place in the text where words start: first the places of the words as they are, then
    the places of the words with the Markdown marks dropped from both."""
    out = []
    for name, lo, text in texts:
        for hit in re.finditer(words_pattern(words), text):
            out.append((name, lo + text.count("\n", 0, hit.start())))
    bare_words = unmarked(words)[0]
    if bare_words.strip():
        for (name, lo, text), (bare, index) in zip(texts, bare_texts):
            for hit in re.finditer(words_pattern(bare_words), bare):
                out.append((name, lo + text.count("\n", 0, index[hit.start()])))
    return out


def finding(l):
    """The output line for one line of the answer: <standard> | [<line> |] "<words>" | <why>. The words end at the
    first `" |` after which the words are in the text, so a reason may hold `" |` too."""
    m = re.match(r'^\d+\s*\|\s*(?:(\d+)\s*\|\s*)?"(.*)$', l, re.S)
    if not m:
        raise Unreadable("can't read this line of claude's answer: " + l)
    line = int(m.group(1)) if m.group(1) is not None else None
    rest, readable = m.group(2), False
    for end in re.finditer(r'"\s*\|\s*(?=\S)', rest):
        words, why = rest[:end.start()].strip(), rest[end.end():].strip()
        if not words:
            continue
        readable = True
        found = places(words)
        if found:
            name, n = next((p for p in found if p[1] == line), found[0])
            return 'audit: finding %s:%d: "%s": %s' % (name, n, words, why)
    if readable:
        raise Unreadable("a finding quotes words that aren't in the text that was sent: " + l)
    raise Unreadable("can't read this line of claude's answer: " + l)


def read_answer(answer):
    """The output lines for an answer: "audit: none", or one finding line for each line of the answer."""
    lines = [l.strip() for l in answer.replace("\r\n", "\n").split("\n") if l.strip()]
    if len(lines) == 1 and re.match(r"^none\.?$", lines[0], re.I):
        return ["audit: none"]
    if not lines:
        raise Unreadable("claude gave an empty answer")
    return [finding(l) for l in lines]


message = b"".join(msg)
try:
    out = read_answer(ask(message))
except Unreadable as first:
    again = ("\n# Your last answer\n\nThis script couldn't read your last answer. %s\nAnswer again, in the form "
             "that the system prompt gives.\n" % first).encode("utf-8", "surrogateescape")
    try:
        out = read_answer(ask(message + again))
    except Unreadable as second:
        die(str(second))

sys.stdout.flush()
sys.stdout.buffer.write(("\n".join(out) + "\n").encode("utf-8", "surrogateescape"))
sys.exit(0 if out == ["audit: none"] else 1)
PY
