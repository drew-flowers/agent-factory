#!/usr/bin/env bash
# Read skill text lazily, against the standards for editing skills in ../standards.md: one call to a small model,
# with no tools, that looks for the traps in the text. With --case, it also reads a case: a state, and a criterion
# that says what a reader that keeps to the letter of the text does in that state.
#   audit.sh [--base <ref>] [--case <case file>] [--] <file>[:<from>-<to>]...
# <from>-<to> sends only those lines of the file, counted from 1. A case file has a "## State" section and a
# "## Criterion" section. An argument that names a file that exists is that file, even when it ends in a range.
# --base <ref> audits the change from <ref> to HEAD, in a git repo, and takes no range. It reads each file at HEAD.
# A changed line is a line that git diff <ref>...HEAD adds or changes, and where the diff deletes lines and adds
# none in their place, the line before and the line after. Each line of a file that isn't at <ref> is a changed
# line. A section starts at a line that starts with "## " outside a code fence, and ends before the next one or at
# the end of the file. The lines before the first such line are a section too. audit.sh sends each section that
# holds a changed line, whole, and names its changed lines. With no changed line, it prints "audit: none", and
# neither runs claude nor needs it on PATH. It prints a finding on a changed line. With --case, it also reads the
# base sections with the case, in a second call: the sections of the file at <ref> with the same heading lines, and
# the lines before the first heading. The n-th section with a heading line has the n-th at <ref>, or the last at
# <ref> when <ref> has fewer. It then also prints a finding on an unchanged line when its section has no base
# section. When its section has a base section, and no finding of the reading at <ref> quotes the same words, it
# asks the model whether those words are a trap at <ref>, in one more call for each such finding, with the case and
# the base section. It prints the finding when no finding of that answer quotes the same words.
# FACTORY_AUDIT_MODEL names the model for claude, haiku when it is unset or empty.
# Output: "audit: none", or one line for each finding:
#   audit: finding <file>:<line>: "<the exact words>": <why>
# <line> counts in the whole file, at HEAD with --base. A finding must quote words that are in the text that was
# sent. When the words are on more than one line, <line> is the line that the model names if the words start on it,
# otherwise the first. When this script can't read an answer, or a finding quotes words that aren't in the text, it
# asks the model once more, and reads the second answer in place of the first.
# Exit status: 0 for none, 1 for findings, 2 for an error, with the reason on standard error and nothing on standard
# output: a usage error, a file or a range that can't be read, a case without its sections, no claude on PATH when
# there is text to send, a claude that fails in any call, or two answers in turn to one call that this script can't
# read. With --base, also a range, a ref that git can't resolve to a commit, a path that isn't a file at HEAD, a
# current folder that isn't in a git repo, or no merge base between <ref> and HEAD, such as in a shallow clone.
# Two modules beside it do the rest: changed_text.py finds what --base sends, and reading.py asks the model and reads
# its answer. Needs bash and python3, claude when there is text to send, and git for --base. Runs on macOS's bash 3.2, and in
# Git Bash on Windows, where cygpath gives python3 each absolute path in the Windows form. Each message names a file
# as the caller wrote it.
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
native "$here"
exec python3 - "$NATIVE" "$@" <<'PY'
import os, re, shutil, sys

sys.path.insert(0, sys.argv.pop(1))
sys.dont_write_bytecode = True
from changed_text import Part, changed_parts, die, unfenced
from reading import Reading, asker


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
    """The Part for one file argument, a pair (the argument to open, the argument as the caller wrote it), with no
    changed lines and no base part. Its name is the file's path as the caller wrote it."""
    (opened, name), lo, hi = arg, None, None
    m = re.match(r"^(.*):([0-9]+)-([0-9]+)$", opened, re.S)
    if m and not os.path.exists(opened):
        opened, name = m.group(1), name[:len(name) - (len(opened) - m.end(1))]
        lo, hi = int(m.group(2)), int(m.group(3))
    data = read((opened, name), "the file")
    n = line_count(data)
    if lo is None:
        return Part(name, 1, n, data, [], None)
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
    return Part(name, lo, hi, text, [], None)


def section(lines, title):
    """The lines of the "## <title>" section of a case file, or None when there is no such section, or it holds no
    text. A heading inside a code fence neither starts nor ends a section. A fence here closes at a line with an info
    string too."""
    out, inside = None, False
    for s, outside in unfenced(lines, info_closes=True):
        if outside and re.match(r"^#{1,2}(\s|$)", s):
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
    die("usage: audit.sh [--base <ref>] [--case <case file>] [--] <file>[:<from>-<to>]...")


def arguments():
    """Each argument of audit.sh, the standards file first, as a pair: (the form that python opens, the argument as
    the caller wrote it). python gets each pair as two arguments: the first, then "=" and the second."""
    return [(sys.argv[i], sys.argv[i + 1][1:]) for i in range(1, len(sys.argv) - 1, 2)]


pairs = arguments()
args = pairs[1:]
case_file, base_ref, files, i = None, None, [], 0
while i < len(args):
    a = args[i][1]
    if a == "--":
        files += args[i + 1:]
        break
    if a in ("--case", "--base"):
        if (case_file if a == "--case" else base_ref) is not None or i + 1 >= len(args):
            usage()
        if a == "--case":
            case_file = args[i + 1]
        else:
            base_ref = args[i + 1][1]
        i += 2
        continue
    files.append(args[i])
    i += 1
if not files:
    usage()

standards = read(pairs[0], "the standards file")
the_case = case(case_file) if case_file is not None else None
if base_ref is None:
    parts, base_parts = [part(a) for a in files], []
else:
    parts, base_parts = changed_parts(base_ref, files)

if not parts:
    sys.stdout.write("audit: none\n")
    sys.exit(0)
claude = shutil.which("claude")
if not claude:
    die("claude isn't on PATH")
asked = asker(standards, the_case, claude, base_ref is not None)


def same_words(words):
    return " ".join(words.split())


def new_at_base(f):
    """True when the finding f, on an unchanged line of a part with a base part, isn't a trap at the base: the
    reading at the base doesn't quote its words, and neither does the answer to one more call that asks the model
    about those words in the base part. The reading at the base varies from run to run, so it can miss old words."""
    words = same_words(f.words)
    if words in at_base:
        return False
    old = Reading(asked, [base_parts[parts[f.part].base]], f.words).findings
    return words not in set(same_words(g.words) for g in old)


findings = Reading(asked, parts).findings
if base_ref is not None:
    at_base = set(same_words(f.words) for f in Reading(asked, base_parts).findings) if the_case and base_parts else set()
    findings = [f for f in findings if f.line in parts[f.part].changed
                or the_case is not None and (parts[f.part].base is None or new_at_base(f))]
out = ['audit: finding %s:%d: "%s": %s' % (f.file, f.line, f.words, f.why) for f in findings]

sys.stdout.flush()
sys.stdout.buffer.write(("\n".join(out or ["audit: none"]) + "\n").encode("utf-8", "surrogateescape"))
sys.exit(1 if out else 0)
PY
