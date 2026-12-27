# How audit.sh asks the model about parts of text, and reads its answer. asker() says how to ask, and Reading(asker,
# parts) is one reading: its findings. A claude that fails, or two answers in turn that it can't read, ends audit.sh
# with exit 2. audit.sh imports this module.
import collections, os, re, subprocess

from changed_text import die

Finding = collections.namedtuple("Finding", "part file line words why")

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

CHANGED = """

A part may name its changed lines, on the line under the part's own heading: the lines that a change adds or \
alters."""


Asker = collections.namedtuple("Asker", "standards case command system")


def asker(standards, the_case, claude, changed):
    """How to ask claude, the program at that path, about parts, with these standards and this case, or None. changed
    says that the parts name their changed lines."""
    name = os.environ.get("FACTORY_AUDIT_MODEL") or "haiku"
    command = [claude, "-p", "--no-session-persistence", "--tools", "", "--disable-slash-commands",
               "--output-format", "text", "--model", name, "--system-prompt"]
    return Asker(standards, the_case, command, SYSTEM + (CHANGED if changed else ""))


def show(b):
    return b.decode("utf-8", "backslashreplace") if isinstance(b, bytes) else b


def message(asker, parts):
    """The message to claude: the standards, the case if there is one, and parts."""
    standards, the_case = asker.standards, asker.case
    msg = [b"# The standards for editing skills\n\n", standards.rstrip(b"\n"), b"\n\n"]
    if the_case:
        msg += [b"# The case\n\n## State\n\n", the_case[0].encode("utf-8", "surrogateescape"),
                b"\n## Criterion\n\n", the_case[1].encode("utf-8", "surrogateescape"), b"\n"]
    msg.append(b"# The text\n")
    for p in parts:
        msg.append(("\n## The file %s, lines %d to %d\n\n" % (p.name, p.first, p.last))
                   .encode("utf-8", "surrogateescape"))
        if p.changed:
            msg.append(("Changed lines: %s\n\n" % ", ".join(str(l) for l in p.changed)).encode("ascii"))
        msg.append(p.text)
        if p.text and not p.text.endswith(b"\n"):
            msg.append(b"\n")
    return b"".join(msg)


class Unreadable(Exception):
    """An answer that this script can't read, or a finding that quotes words that aren't in the text."""


def ask(asker, message, words):
    """The model's answer to message, as text. With words, the system prompt says how to judge the words that the
    message quotes. A claude that can't run or fails is an error, not an answer."""
    try:
        run = subprocess.run(asker.command + [asker.system + (WORDS if words else "")], input=message,
                             stdout=subprocess.PIPE, stderr=subprocess.PIPE)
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
    """One reading of parts by the model: the findings in its answer to their message, each as a Finding, whose part
    is the index of its part in parts. With words, the message asks only whether those words are a trap."""

    def __init__(self, asker, parts, words=None):
        self.texts = [(p.name, p.first, p.text.decode("utf-8", "surrogateescape")) for p in parts]
        self.bare_texts = [unmarked(text) for name, lo, text in self.texts]
        message_ = message(asker, parts)
        if words is not None:
            message_ += ("\n# The words\n\n\"%s\"\n" % words).encode("utf-8", "surrogateescape")
        try:
            self.findings = self.read_answer(ask(asker, message_, words is not None))
        except Unreadable as first:
            again = ("\n# Your last answer\n\nThis script couldn't read your last answer. %s\nAnswer again, in the "
                     "form that the system prompt gives.\n" % first).encode("utf-8", "surrogateescape")
            try:
                self.findings = self.read_answer(ask(asker, message_ + again, words is not None))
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
                return Finding(k, name, n, words, why)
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
