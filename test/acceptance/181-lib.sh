# shellcheck shell=bash
# For the #181 tests. Source it after test/lib/factory.sh.
# Each workflow that setup.sh installs has two copies: the template in skills/shape/templates/, and this repo's
# own in .github/workflows/. A test runs each copy. A test of check.yml reads this repo's copy, which is the only
# one.

# shellcheck disable=SC2034 # The tests that source this read these.
LOCK_COPIES=("$LOCK_WORKFLOW" "$ROOT/.github/workflows/factory-lock.yml")
# shellcheck disable=SC2034
CLEANUP_COPIES=("$CLEANUP_WORKFLOW" "$ROOT/.github/workflows/factory-cleanup.yml")
# shellcheck disable=SC2034
CHECK_WORKFLOW="$ROOT/.github/workflows/check.yml"

# wf_json <workflow>: print the workflow as JSON, read with yamlsub.py.
wf_json() { python3 "$ROOT/test/lib/yamlsub.py" "$1" || fail "can't read $1"; }

# job_if <workflow> <event.json>: for each job of the workflow, print "<job> true" or "<job> false": whether
# GitHub starts it for that event, by its if:. A job with no if: starts. The if: is a GitHub Actions expression,
# with or without ${{ }}, of property paths under github.event, string, boolean and null literals, !, &&, ||, ==,
# !=, parentheses, and the functions startsWith, endsWith and contains, as GitHub defines them: comparisons and
# these functions ignore case, and a missing property is null.
job_if() {
  wf_json "$1" > "$FX/job-if.json"
  python3 - "$FX/job-if.json" "$2" <<'PY' || fail "can't judge the if: of the jobs of $1"
import json, re, sys
wf = json.load(open(sys.argv[1]))
event = json.load(open(sys.argv[2]))
TOK = re.compile(r"\s*(?:(\|\||&&|==|!=|!|\(|\)|,)|'((?:[^']|'')*)'|([A-Za-z_][A-Za-z0-9_.-]*))")

def tokens(s):
    out, i = [], 0
    s = s.strip()
    while i < len(s):
        m = TOK.match(s, i)
        if not m or m.end() == i:
            raise SystemExit("can't read the expression at: " + s[i:])
        if m.group(1):
            out.append(("op", m.group(1)))
        elif m.group(2) is not None:
            out.append(("str", m.group(2).replace("''", "'")))
        else:
            out.append(("name", m.group(3)))
        i = m.end()
        while i < len(s) and s[i].isspace():
            i += 1
    return out

def truthy(v):
    return not (v is None or v is False or v == 0 or v == "")

def text(v):
    if v is None:
        return ""
    if v is True:
        return "true"
    if v is False:
        return "false"
    return v if isinstance(v, str) else json.dumps(v)

def lookup(path):
    parts = path.split(".")
    if parts[0] != "github" or len(parts) < 2 or parts[1] != "event":
        raise SystemExit("only github.event paths: " + path)
    v = event
    for p in parts[2:]:
        v = v.get(p) if isinstance(v, dict) else None
    return v

class P:
    def __init__(self, toks):
        self.t, self.i = toks, 0
    def peek(self):
        return self.t[self.i] if self.i < len(self.t) else (None, None)
    def take(self, want=None):
        k, v = self.peek()
        if want is not None and v != want:
            raise SystemExit("expected %s, got %s" % (want, v))
        self.i += 1
        return k, v
    def orx(self):
        v = self.andx()
        while self.peek() == ("op", "||"):
            self.take(); r = self.andx(); v = v if truthy(v) else r
        return v
    def andx(self):
        v = self.eq()
        while self.peek() == ("op", "&&"):
            self.take(); r = self.eq(); v = r if truthy(v) else v
        return v
    def eq(self):
        v = self.unary()
        while self.peek() in (("op", "=="), ("op", "!=")):
            op = self.take()[1]; r = self.unary()
            same = (text(v).lower() == text(r).lower()) if (isinstance(v, str) and isinstance(r, str)) else v == r
            v = same if op == "==" else not same
        return v
    def unary(self):
        if self.peek() == ("op", "!"):
            self.take(); return not truthy(self.unary())
        return self.atom()
    def atom(self):
        k, v = self.take()
        if (k, v) == ("op", "("):
            r = self.orx(); self.take(")"); return r
        if k == "str":
            return v
        if k == "name":
            if v in ("true", "false"):
                return v == "true"
            if v == "null":
                return None
            if self.peek() == ("op", "("):
                self.take(); args = [self.orx()]
                while self.peek() == ("op", ","):
                    self.take(); args.append(self.orx())
                self.take(")")
                a, b = (text(x).lower() for x in args)
                if v == "startsWith":
                    return a.startswith(b)
                if v == "endsWith":
                    return a.endswith(b)
                if v == "contains":
                    return b in a
                raise SystemExit("unknown function " + v)
            return lookup(v)
        raise SystemExit("unexpected " + str(v))

for name, job in (wf.get("jobs") or {}).items():
    cond = job.get("if") if isinstance(job, dict) else None
    if cond is None:
        print(name, "true"); continue
    cond = cond.strip()
    m = re.fullmatch(r"\$\{\{(.*)\}\}", cond, re.S)
    p = P(tokens(m.group(1) if m else cond))
    r = p.orx()
    if p.i != len(p.t):
        raise SystemExit("can't read all of: " + cond)
    print(name, "true" if truthy(r) else "false")
PY
}

# expect_jobs <workflow> <true|false>: job_if, for the event in $FX/event.json, gives <true|false> for each job.
expect_jobs() {
  local res
  res="$(job_if "$1" "$FX/event.json")" || exit 1
  [ -n "$res" ] || fail "$1 has no job"
  if grep -vqE " $2\$" <<<"$res"; then fail "$1: expected each job to be $2 for $(cat "$FX/event.json"), got: $res"; fi
}
