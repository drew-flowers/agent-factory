# What audit.sh sends with --base: the sections of each file that hold a changed line, and their base sections.
# changed_parts(base_ref, files) gives them, from git, for files as pairs (the path to open, the path as the caller
# wrote it). die(msg) prints msg as audit.sh's error on standard error, and exits 2. audit.sh imports this module.
import collections, os, re, subprocess, sys

Part = collections.namedtuple("Part", "name first last text changed base")


def die(msg):
    sys.stderr.write("audit.sh: " + msg + "\n")
    sys.exit(2)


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


def unfenced(lines, info_closes=False):
    """Each line of lines without its "\r" at the end, with True when it is outside a code fence and isn't a fence
    line itself. A fence opens at a line that starts with three or more "`" or "~", after at most three spaces. It
    closes at a line that has a run of the same character, at least as long, after at most three spaces. With
    info_closes, any text may follow the run, such as an info string. Without it, only spaces or tabs may."""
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
            f = re.match(r"^ {0,3}(`{3,}|~{3,})" + ("" if info_closes else r"[ \t]*$"), s)
            if f and f.group(1)[0] == fence[0] and len(f.group(1)) >= len(fence):
                fence = None
            yield s, False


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
    environment puts in a hunk, such as diff.interHunkContext or GIT_DIFF_OPTS, isn't a changed line. A run of "-"
    and "+" lines between two other lines is one change: when it has no "+" line, the lines at head before and after
    it are changed lines."""
    out = git("--literal-pathspecs", "diff", "--no-color", "--no-ext-diff", "--no-textconv", "--no-renames",
              "--no-relative", "--text", "--unified=0", "%s...%s" % (base, head), "--", rel, cwd=top)
    if out is None:
        die("git can't diff %s...HEAD for %s" % (base, rel))
    changed, at, deleted, added = set(), None, False, False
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
    """The parts that audit.sh --base sends for files, and the base parts for a case. Each part from HEAD is a section
    with a changed line. Its base part is a section of the file at the base with the same heading line: the n-th
    section with a heading line at HEAD has the n-th at the base, or the last at the base when the base has fewer. A
    base part that more than one part shares is sent once. It diffs from the merge base, as git diff <ref>...HEAD
    does. A shallow clone, or a ref with no history in common with HEAD, has none, and only the caller can fetch the
    history that holds it."""
    out = git("rev-parse", "--show-toplevel")
    if not out or not out.strip():
        die("the current folder isn't in a git repo, which --base needs")
    top = os.fsdecode(out.rstrip(b"\r\n"))
    base = commit(top, base_ref, base_ref)
    head = commit(top, "HEAD", "HEAD")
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
                    base_parts.append(Part(name, blo, bhi, text_of(was_lines, blo, bhi), [], None))
                at = sent[(name, blo, bhi)]
            parts.append(Part(name, lo, hi, text_of(lines, lo, hi), these, at))
    return parts, base_parts
