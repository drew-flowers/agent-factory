#!/usr/bin/env bash
# usage.sh --since <time> [<role>=<agent id>]...: print the usage of the current Claude Code session and of its
# subagents, one line for each role and model:
#   <role> <model> input=<n> cache_write=<n> cache_read=<n> output=<n>
# A role with no usage to read prints "<role> usage: unknown" instead.
#   - coordination: the session's own requests from <time> on. <time> is an ISO 8601 time; with no zone, UTC.
#   - <role>: the whole transcript of each agent id that names the role. Several arguments can name one role.
# The transcripts are under ${CLAUDE_CONFIG_DIR:-$HOME/.claude}/projects/. The session is the newest transcript there
# that no other transcript holds as a subagent's: its agents are in <session>/subagents/agent-<agent id>.jsonl.
# A request that has usage on several lines of a transcript has one message id, and counts once, at its last line.
# cache_write adds the cache writes of every duration. A line that holds no request's usage is skipped: the format
# belongs to Claude Code, and can change with no notice.
#   exit 0  it printed the lines, also when a role is unknown
#   exit 1  bad arguments; it prints its usage
# Needs python3. Runs on macOS's bash 3.2.
set -u
usage() { echo "usage: usage.sh --since <time> [<role>=<agent id>]..." >&2; exit 1; }
[ $# -ge 2 ] && [ "$1" = --since ] || usage
exec python3 -I - "${CLAUDE_CONFIG_DIR:-${HOME:-}/.claude}/projects" "$@" <<'PY'
import glob, json, os, re, sys
from datetime import datetime, timezone

root, since_text, args = sys.argv[1], sys.argv[3], sys.argv[4:]

def fail():
    print("usage: usage.sh --since <time> [<role>=<agent id>]...", file=sys.stderr)
    sys.exit(1)

def parse_time(text):
    try:
        t = datetime.fromisoformat(re.sub(r"[zZ]$", "+00:00", text))
    except ValueError:
        return None
    return t if t.tzinfo else t.replace(tzinfo=timezone.utc)

since = parse_time(since_text)
if since is None:
    fail()
roles = {"coordination": []}
for a in args:
    m = re.fullmatch(r"([A-Za-z][A-Za-z0-9_-]*)=([A-Za-z0-9_-]+)", a)
    if not m or m.group(1) == "coordination":
        fail()
    roles.setdefault(m.group(1), []).append(m.group(2))

def newest_session():
    best = None
    for p in glob.glob(os.path.join(glob.escape(root), "*", "*.jsonl")):
        try:
            key = (os.stat(p).st_mtime, p)
        except OSError:
            continue
        best = max(best, key) if best else key
    return best[1] if best else None

def tokens(u):
    """The four counts of a usage object, or None when it holds no count that it should."""
    if not isinstance(u, dict):
        return None
    def n(v):
        return v if isinstance(v, int) and not isinstance(v, bool) and v >= 0 else None
    parts = {}
    for k, name in (("input_tokens", "input"), ("cache_read_input_tokens", "cache_read"), ("output_tokens", "output")):
        parts[name] = n(u.get(k, 0))
    cc = u.get("cache_creation")
    if isinstance(cc, dict) and cc and all(n(v) is not None for v in cc.values()):
        parts["cache_write"] = sum(cc.values())
    else:
        parts["cache_write"] = n(u.get("cache_creation_input_tokens", 0))
    if any(v is None for v in parts.values()):
        return None
    if not any(k in u for k in ("input_tokens", "output_tokens", "cache_read_input_tokens", "cache_creation_input_tokens")):
        return None
    return parts

def requests(paths, floor):
    """{message id: (model, counts)} over the files, each request at its last line, from time <floor> on."""
    found = {}
    for p in paths:
        try:
            f = open(p, "rb")
        except OSError:
            continue
        with f:
            for raw in f:
                try:
                    d = json.loads(raw.decode("utf-8", "replace"))
                    msg = d["message"]
                    mid, model, counts = msg["id"], msg["model"], tokens(msg["usage"])
                except (ValueError, KeyError, TypeError):
                    continue
                if not (isinstance(mid, str) and mid and isinstance(model, str) and re.fullmatch(r"[^\s\x00-\x1f\x7f]+", model)) or counts is None:
                    continue
                if floor is not None:
                    t = parse_time(d.get("timestamp")) if isinstance(d.get("timestamp"), str) else None
                    if t is None or t < floor:
                        found.pop(mid, None)
                        continue
                found[mid] = (model, counts)
    return found

session = newest_session()
paths = {"coordination": ([session] if session else [], since)}
for role, ids in roles.items():
    if role != "coordination":
        base = os.path.splitext(session)[0] if session else None
        paths[role] = ([os.path.join(base, "subagents", "agent-%s.jsonl" % i) for i in ids] if base else [], None)

for role in roles:
    totals = {}
    for model, c in requests(*paths[role]).values():
        t = totals.setdefault(model, dict.fromkeys(("input", "cache_write", "cache_read", "output"), 0))
        for k, v in c.items():
            t[k] += v
    if not totals:
        print("%s usage: unknown" % role)
    for model in sorted(totals):
        t = totals[model]
        print("%s %s input=%d cache_write=%d cache_read=%d output=%d" % (
            role, model, t["input"], t["cache_write"], t["cache_read"], t["output"]))
PY
