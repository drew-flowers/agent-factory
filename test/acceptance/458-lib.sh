# shellcheck shell=bash
# For the #458 tests: audit.sh --base <ref>, in a git repo in the checkout $CO, with a fake claude first on PATH
# that answers each call in turn. Source test/lib/factory.sh and test/acceptance/277-lib.sh first.
#
# Call n of the fake claude saves its standard input in $B/stdin-<n>, its arguments in $B/args-<n>, each followed
# by a NUL, counts itself in $B/calls, and prints $B/answer-<n>. It prints nothing when there is no answer-<n>. It
# exits with the status in $B/exit, 0 when that file isn't there.
B="$FX/m458"
mkdir -p "$B/bin"
cat > "$B/bin/claude" <<'FAKE'
#!/usr/bin/env bash
d="$(cd "$(dirname "$0")/.." && pwd)"
n=$(( $(cat "$d/calls" 2>/dev/null || echo 0) + 1 ))
echo "$n" > "$d/calls"
: > "$d/args-$n"
for a in "$@"; do printf '%s\0' "$a" >> "$d/args-$n"; done
cat > "$d/stdin-$n"
[ ! -f "$d/answer-$n" ] || cat "$d/answer-$n"
st=0
[ ! -f "$d/exit" ] || st="$(cat "$d/exit")"
exit "$st"
FAKE
chmod +x "$B/bin/claude"
export PATH="$B/bin:$PATH"

# answers <answer>...: the fake claude's answers, the first for call 1, and so on, each with a newline. Start the
# count of calls again.
answers() {
  rm -f "$B"/answer-* "$B"/stdin-* "$B"/args-* "$B/calls"
  local i=0 a
  for a in "$@"; do
    i=$((i + 1))
    printf '%s\n' "$a" > "$B/answer-$i"
  done
}

# calls: the number of calls to the fake claude since the last answers.
calls() { cat "$B/calls" 2>/dev/null || echo 0; }

# expect_calls <n>: the fake claude had <n> calls.
expect_calls() { [ "$(calls)" = "$1" ] || fail "expected $1 calls to claude, got $(calls)"; }

# cg <args>...: git in the checkout.
cg() { git -C "$CO" "$@" >/dev/null 2>&1 || fail "git $*"; }

# repo_init: make the checkout a git repo with no commit.
repo_init() { cg init -q; }

# commit <message>: commit every file of the checkout.
commit() {
  cg add -A
  cg commit -q --allow-empty -m "$1"
}

# describe <n> <rev>: print what call <n> of the fake claude received in "# The text", one line for each file, in
# the order that the file first comes: "<file> sent <lines> named <lines>". <lines> are the line numbers, ranges
# of whole numbers as <from>-<to> joined by commas, or - for none. "sent" holds the lines of each part. "named" holds
# the lines that a part names on its line "Changed lines: <n>, <n>...", the line after the part's own heading. Fail
# when the text of a part isn't the lines of <file> at <rev>, from the part's first line to its last. <file> is a path
# from the folder $IN, the checkout when IN is unset.
describe() {
  python3 - "$B/stdin-$1" "${IN:-$CO}" "$2" <<'PY' || fail "call $1: the text that claude received isn't the file at $2"
import re, subprocess, sys
msg = open(sys.argv[1], "rb").read()
co, rev = sys.argv[2], sys.argv[3]
text = msg[msg.index(b"\n# The text\n"):]
heads = list(re.finditer(rb"\n## The file (.+?), lines (\d+) to (\d+)\n\n", text))
files, order = {}, []
def ranges(nums):
    out, nums = [], sorted(nums)
    for n in nums:
        if out and out[-1][1] == n - 1:
            out[-1][1] = n
        else:
            out.append([n, n])
    return ",".join(str(a) if a == b else "%d-%d" % (a, b) for a, b in out) or "-"
for i, h in enumerate(heads):
    name, lo, hi = h.group(1), int(h.group(2)), int(h.group(3))
    body = text[h.end():heads[i + 1].start() if i + 1 < len(heads) else len(text)]
    named = set()
    m = re.match(rb"Changed lines: ([0-9, to]+)\n\n", body)
    if m:
        body = body[m.end():]
        for item in m.group(1).split(b", "):
            a, _, b = item.partition(b" to ")
            named.update(range(int(a), int(b or a) + 1))
    whole = subprocess.run(["git", "-C", co, "show", rev.encode() + b":./" + name], stdout=subprocess.PIPE,
                           check=True).stdout
    lines = whole.split(b"\n")
    want = b"\n".join(lines[lo - 1:hi]) + b"\n"
    if body != want:
        sys.stderr.write("part %s %d-%d: got %r, want %r\n" % (name.decode("utf-8", "replace"), lo, hi, body, want))
        sys.exit(1)
    if name not in files:
        files[name] = [set(), set()]
        order.append(name)
    files[name][0].update(range(lo, hi + 1))
    files[name][1].update(named)
for name in order:
    sys.stdout.buffer.write(b"%s sent %s named %s\n" % (name, ranges(files[name][0]).encode(),
                                                        ranges(files[name][1]).encode()))
PY
}

# expect_message <n> <rev> <line>...: describe <n> <rev> prints exactly these lines.
expect_message() {
  local n="$1" rev="$2"
  shift 2
  describe "$n" "$rev" > "$FX/described" || exit 1
  printf '%s\n' "$@" > "$FX/want.described"
  cmp -s "$FX/want.described" "$FX/described" \
    || fail "call $n: expected $(cat "$FX/want.described"), got $(cat "$FX/described")"
}

# call_got <n> <text>: call <n> of the fake claude received the bytes of <text> in its standard input.
call_got() {
  printf '%s' "$2" > "$FX/need"
  python3 - "$FX/need" "$B/stdin-$1" <<'PY' || fail "call $1 didn't receive: $2"
import sys
sys.exit(0 if open(sys.argv[1], "rb").read() in open(sys.argv[2], "rb").read() else 1)
PY
}

# audit_in <folder> <args>...: audit_run from <folder> in place of the checkout.
audit_in() {
  local CO="$1"
  shift
  audit_run "$@"
}

# no_claude_path: print a PATH like this one, without claude: each folder that holds one becomes a folder of links
# to the rest.
no_claude_path() {
  local nopath="" i=0 d f dirs
  IFS=: read -r -a dirs <<< "$PATH"
  for d in "${dirs[@]}"; do
    [ -n "$d" ] || continue
    if [ -e "$d/claude" ]; then
      i=$((i + 1))
      mkdir -p "$FX/nopath-$i"
      for f in "$d"/*; do [ "${f##*/}" = claude ] || ln -sf "$f" "$FX/nopath-$i/${f##*/}"; done
      d="$FX/nopath-$i"
    fi
    nopath="${nopath:+$nopath:}$d"
  done
  printf '%s' "$nopath"
}
