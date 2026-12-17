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
# Needs bash and python3, claude when there is text to send, and git for --base. Runs on macOS's bash 3.2, and in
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

WORDS = """

The user message may end with a part "# The words", which quotes words from the text. Then judge only those words: \
answer with one finding that quotes them when they are a trap, and with the one word none when they aren't."""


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


def unfenced(lines):
    """Each line of lines without its "\r" at the end, with True when it is outside a code fence and isn't a fence
    line itself. A fence opens at a line that starts with three or more "`" or "~", after at most three spaces. It
    closes at a line that has only a run of the same character, at least as long, after at most three spaces and
    before any spaces or tabs: a line with an info string after the run doesn't close it."""
    fence = None
    for l in lines:
        s = l.rstrip("\r")
        if fence is None:
            f = re.match(r"^ {0,3}(`{3,}|~{3,})", s)
            if f:
                fence = f.group(1)
                yield s, False
            else:
                yield s, True
        else:
            f = re.match(r"^ {0,3}(`{3,}|~{3,})[ \t]*$", s)
            if f and f.group(1)[0] == fence[0] and len(f.group(1)) >= len(fence):
                fence = None
            yield s, False


def section(lines, title):
    """The lines of the "## <title>" section of a case file, outside code fences, or None when there is no such
    section. A fence here closes at any fence line of the same character, at least as long: unlike unfenced, at a
    line with an info string too (#481)."""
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
    die("usage: audit.sh [--base <ref>] [--case <case file>] [--] <file>[:<from>-<to>]...")


def arguments():
    """Each argument of audit.sh, the standards file first, as a pair: (the form that python opens, the argument as
    the caller wrote it). python gets each pair as two arguments: the first, then "=" and the second."""
    return [(sys.argv[i], sys.argv[i + 1][1:]) for i in range(1, len(sys.argv) - 1, 2)]


def git(*args, **kw):
    """The standard output of git with args, as bytes, or None when git fails. cwd is the folder to run it in."""
    try:
        run = subprocess.run(["git"] + list(args), stdout=subprocess.PIPE, stderr=subprocess.PIPE,
                             cwd=kw.get("cwd"))
    except OSError as e:
        die("can't run git: " + e.strerror)
    return run.stdout if run.returncode == 0 else None


def commit(top, ref, shown):
    """The commit that ref names in the repo at top. A ref that git can't resolve to a commit is an error that names
    it as shown."""
    out = git("rev-parse", "--verify", "--quiet", "--end-of-options", ref + "^{commit}", cwd=top)
    if not out or not out.strip():
        die("git can't resolve this ref to a commit: " + shown)
    return out.decode("ascii").strip()


def blob(top, rev, rel):
    """The bytes of the file rel, a path from the root of the repo at top, at the commit rev, or None when rev has no
    such file. A file is a regular file in the tree of rev: a symlink, a folder or a submodule there isn't one, so
    the audit never reads a link's target path as the text of a skill."""
    entry = git("--literal-pathspecs", "ls-tree", "-z", "--full-tree", rev, "--", rel, cwd=top) or b""
    mode, path = entry.partition(b" ")[0], entry.partition(b"\t")[2]
    if mode not in (b"100644", b"100755") or path != rel.encode("utf-8", "surrogateescape") + b"\0":
        return None
    return git("cat-file", "blob", "%s:%s" % (rev, rel), cwd=top)


def file_lines(data):
    """The lines of data, as text, without their newlines."""
    lines = data.decode("utf-8", "surrogateescape").split("\n")
    return lines[:-1] if data.endswith(b"\n") or not data else lines


def sections(lines):
    """The sections of a file with these lines, as (first line, last line, heading line), counted from 1. A section
    starts at a line that starts with "## " outside a code fence, and ends before the next one or at the end of the
    file. The lines before the first such line are a section too, when there are any, with None as its heading line."""
    starts = [i + 1 for i, (s, outside) in enumerate(unfenced(lines)) if outside and s.startswith("## ")]
    out = []
    if not starts or starts[0] > 1:
        out.append((1, (starts[0] - 1) if starts else len(lines), None))
    for k, lo in enumerate(starts):
        out.append((lo, starts[k + 1] - 1 if k + 1 < len(starts) else len(lines), lines[lo - 1].rstrip("\r")))
    return [s for s in out if s[0] <= s[1]]


def changed_lines(top, base, head, rel, n):
    """The changed lines of the file rel, which has n lines at head: each line that git diff base...head adds or
    changes, and where the diff deletes lines and adds none in their place, the line before and the line after. It
    reads the lines of each hunk, not the range in the hunk's header, so a context line that a git setting or the
    environment puts in a hunk, such as diff.interHunkContext or GIT_DIFF_OPTS, isn't a changed line."""
    out = git("--literal-pathspecs", "diff", "--no-color", "--no-ext-diff", "--no-textconv", "--no-renames",
              "--no-relative", "--text", "--unified=0", "%s...%s" % (base, head), "--", rel, cwd=top)
    if out is None:
        die("git can't diff %s...HEAD for %s" % (base, rel))
    changed, at, deleted, added = set(), None, False, False
    # at is the number at head of the next line of the hunk. A run of "-" and "+" lines between two other lines is
    # one change: when it has no "+" line, the lines at head before and after it are changed lines.
    for l in out.split(b"\n") + [b"@@"]:
        if l.startswith(b"-") or l.startswith(b"+"):
            if at is None:
                continue
            if l.startswith(b"+"):
                changed.add(at)
                at, added = at + 1, True
            else:
                deleted = True
            continue
        if l.startswith(b"\\"):
            continue
        if deleted and not added:
            changed.update(x for x in (at - 1, at) if 1 <= x <= n)
        deleted = added = False
        h = re.match(rb"^@@ -[0-9]+(?:,[0-9]+)? \+([0-9]+)(?:,([0-9]+))? @@", l)
        if h:
            at = int(h.group(1)) + (1 if h.group(2) == b"0" else 0)
        elif at is not None:
            at += 1
    return changed


def text_of(lines, lo, hi):
    return ("\n".join(lines[lo - 1:hi]) + "\n").encode("utf-8", "surrogateescape")


def changed_parts(base_ref, files):
    """The parts that audit.sh --base sends for files, and the base parts for a case. A part is (name, from, to, bytes
    of the lines, its changed lines, the index of its base part in the base parts, or None when it has none). A base
    part has no changed lines and no base part. Each part from HEAD is a section with a changed line. Its base part is
    a section of the file at the base with the same heading line: the n-th section with a heading line at HEAD has the
    n-th at the base, or the last at the base when the base has fewer. A base part that more than one part shares is
    sent once."""
    out = git("rev-parse", "--show-toplevel")
    if not out or not out.strip():
        die("the current folder isn't in a git repo, which --base needs")
    top = os.fsdecode(out.rstrip(b"\r\n"))
    base = commit(top, base_ref, base_ref)
    head = commit(top, "HEAD", "HEAD")
    # A changed line comes from git diff <ref>...HEAD, which diffs from the merge base. A shallow clone, or a ref with
    # no history in common with HEAD, has none, and only the caller can fetch the history that holds it.
    if not git("merge-base", base, head, cwd=top):
        die("git finds no merge base between %s and HEAD: fetch more history, such as with git fetch --unshallow"
            % base_ref)
    parts, base_parts, sent = [], [], {}
    for opened, name in files:
        if re.match(r"^.*:[0-9]+-[0-9]+$", opened, re.S) and not os.path.exists(opened):
            die("--base takes no range :<from>-<to>: " + name)
        path = os.path.abspath(opened)
        try:
            rel = os.path.relpath(os.path.join(os.path.realpath(os.path.dirname(path)), os.path.basename(path)),
                                  os.path.realpath(top)).replace(os.sep, "/")
        except ValueError:
            rel = ".."
        data = None if rel == "." or rel == ".." or rel.startswith("../") else blob(top, head, rel)
        if data is None:
            die("this isn't a file at HEAD: " + name)
        lines = file_lines(data)
        was = blob(top, base, rel)
        changed = set(range(1, len(lines) + 1)) if was is None else changed_lines(top, base, head, rel, len(lines))
        was_lines = file_lines(was) if was is not None else []
        at_base, seen = {}, {}
        for lo, hi, key in sections(was_lines):
            at_base.setdefault(key, []).append((lo, hi))
        for lo, hi, key in sections(lines):
            nth, olds = seen.get(key, 0), at_base.get(key)
            seen[key] = nth + 1
            these = sorted(l for l in changed if lo <= l <= hi)
            if not these:
                continue
            at = None
            if olds:
                blo, bhi = olds[min(nth, len(olds) - 1)]
                if (name, blo, bhi) not in sent:
                    sent[(name, blo, bhi)] = len(base_parts)
                    base_parts.append((name, blo, bhi, text_of(was_lines, blo, bhi), [], None))
                at = sent[(name, blo, bhi)]
            parts.append((name, lo, hi, text_of(lines, lo, hi), these, at))
    return parts, base_parts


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
    parts, base_parts = [part(a) + ([], None) for a in files], []
else:
    parts, base_parts = changed_parts(base_ref, files)

if not parts:
    sys.stdout.write("audit: none\n")
    sys.exit(0)
claude = shutil.which("claude")
if not claude:
    die("claude isn't on PATH")


def message(parts):
    """The message to claude: the standards, the case if there is one, and parts."""
    msg = [b"# The standards for editing skills\n\n", standards.rstrip(b"\n"), b"\n\n"]
    if the_case:
        msg += [b"# The case\n\n## State\n\n", the_case[0].encode("utf-8", "surrogateescape"),
                b"\n## Criterion\n\n", the_case[1].encode("utf-8", "surrogateescape"), b"\n"]
    msg.append(b"# The text\n")
    for name, lo, hi, text, changed, based in parts:
        msg.append(("\n## The file %s, lines %d to %d\n\n" % (name, lo, hi)).encode("utf-8", "surrogateescape"))
        if changed:
            msg.append(("Changed lines: %s\n\n" % ", ".join(str(l) for l in changed)).encode("ascii"))
        msg.append(text)
        if text and not text.endswith(b"\n"):
            msg.append(b"\n")
    return b"".join(msg)


CHANGED = """

A part may name its changed lines, on the line under the part's own heading: the lines that a change adds or \
alters."""
model = os.environ.get("FACTORY_AUDIT_MODEL") or "haiku"
system = SYSTEM + (CHANGED if base_ref is not None else "")
cmd = [claude, "-p", "--no-session-persistence", "--tools", "", "--disable-slash-commands",
       "--output-format", "text", "--model", model, "--system-prompt"]


class Unreadable(Exception):
    """An answer that this script can't read, or a finding that quotes words that aren't in the text."""


def ask(message, words):
    """The model's answer to message, as text. With words, the system prompt says how to judge the words that the
    message quotes. A claude that can't run or fails is an error, not an answer."""
    try:
        run = subprocess.run(cmd + [system + (WORDS if words else "")], input=message, stdout=subprocess.PIPE,
                             stderr=subprocess.PIPE)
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


class Reading:
    """One reading of parts by the model: the findings in its answer to their message, each as (the index of its
    part, its file, its line, the words, why). With words, the message asks only whether those words are a trap."""

    def __init__(self, parts, words=None):
        self.texts = [(p[0], p[1], p[3].decode("utf-8", "surrogateescape")) for p in parts]
        self.bare_texts = [unmarked(text) for name, lo, text in self.texts]
        message_ = message(parts)
        if words is not None:
            message_ += ("\n# The words\n\n\"%s\"\n" % words).encode("utf-8", "surrogateescape")
        try:
            self.findings = self.read_answer(ask(message_, words is not None))
        except Unreadable as first:
            again = ("\n# Your last answer\n\nThis script couldn't read your last answer. %s\nAnswer again, in the "
                     "form that the system prompt gives.\n" % first).encode("utf-8", "surrogateescape")
            try:
                self.findings = self.read_answer(ask(message_ + again, words is not None))
            except Unreadable as second:
                die(str(second))

    def places(self, words):
        """(part, file, line) of each place in the text where words start: first the places of the words as they
        are, then the places of the words with the Markdown marks dropped from both."""
        out = []
        for k, (name, lo, text) in enumerate(self.texts):
            for hit in re.finditer(words_pattern(words), text):
                out.append((k, name, lo + text.count("\n", 0, hit.start())))
        bare_words = unmarked(words)[0]
        if bare_words.strip():
            for k, ((name, lo, text), (bare, index)) in enumerate(zip(self.texts, self.bare_texts)):
                for hit in re.finditer(words_pattern(bare_words), bare):
                    out.append((k, name, lo + text.count("\n", 0, index[hit.start()])))
        return out

    def finding(self, l):
        """The finding for one line of the answer: <standard> | [<line> |] "<words>" | <why>. The words end at the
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
            found = self.places(words)
            if found:
                k, name, n = next((p for p in found if p[2] == line), found[0])
                return k, name, n, words, why
        if readable:
            raise Unreadable("a finding quotes words that aren't in the text that was sent: " + l)
        raise Unreadable("can't read this line of claude's answer: " + l)

    def read_answer(self, answer):
        """The findings in an answer: none for "none", otherwise one for each line of the answer."""
        lines = [l.strip() for l in answer.replace("\r\n", "\n").split("\n") if l.strip()]
        if len(lines) == 1 and re.match(r"^none\.?$", lines[0], re.I):
            return []
        if not lines:
            raise Unreadable("claude gave an empty answer")
        return [self.finding(l) for l in lines]


def same_words(words):
    return " ".join(words.split())


def new_at_base(f):
    """True when the finding f, on an unchanged line of a part with a base part, isn't a trap at the base: the
    reading at the base doesn't quote its words, and neither does the answer to one more call that asks the model
    about those words in the base part. The reading at the base varies from run to run, so it can miss old words."""
    words = same_words(f[3])
    if words in at_base:
        return False
    return words not in set(same_words(g[3]) for g in Reading([base_parts[parts[f[0]][5]]], f[3]).findings)


findings = Reading(parts).findings
if base_ref is not None:
    # A finding on a changed line stands. With a case, so does a finding on an unchanged line when its section has
    # no base section, or when it isn't a trap at the base.
    at_base = set(same_words(f[3]) for f in Reading(base_parts).findings) if the_case and base_parts else set()
    findings = [f for f in findings if f[2] in parts[f[0]][4]
                or the_case is not None and (parts[f[0]][5] is None or new_at_base(f))]
out = ['audit: finding %s:%d: "%s": %s' % (name, n, words, why) for k, name, n, words, why in findings]

sys.stdout.flush()
sys.stdout.buffer.write(("\n".join(out or ["audit: none"]) + "\n").encode("utf-8", "surrogateescape"))
sys.exit(1 if out else 0)
PY
