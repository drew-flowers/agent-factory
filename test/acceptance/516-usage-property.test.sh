#!/usr/bin/env bash
# #516 property, seed 15: for each fixture of up to 50 requests with random token counts and repeated message ids,
# each printed number equals the sum over the distinct message ids of its role and model.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/516-lib.sh"
python3 -I - "$FX" <<'PY' || fail "the generator failed"
import json, os, random, sys
fx = sys.argv[1]
rng = random.Random(15)
models = ["opus-x", "sonnet-x", "haiku-x"]
for case in range(40):
    root = os.path.join(fx, "p%d" % case)
    agents = os.path.join(root, "claude/projects/-w/22222222-2222-4222-8222-222222222222/subagents")
    os.makedirs(agents)
    session = os.path.join(root, "claude/projects/-w/22222222-2222-4222-8222-222222222222.jsonl")
    roles = {"coordination": session, "builder": os.path.join(agents, "agent-aa1.jsonl"),
             "lander": os.path.join(agents, "agent-bb2.jsonl")}
    expect = {}
    lines = {r: [] for r in roles}
    for r in roles:
        n = rng.randint(0, 50)
        ids = ["%s_%d" % (r, i) for i in range(max(1, rng.randint(1, n or 1)))]
        fixed = {}
        for _ in range(n):
            mid = rng.choice(ids)
            if mid not in fixed:
                fixed[mid] = (rng.choice(models), rng.randint(0, 10**6), rng.randint(0, 10**6),
                              rng.randint(0, 10**6), rng.randint(0, 10**6), rng.randint(0, 10**6))
            m, i, w5, w1, cr, o = fixed[mid]
            lines[r].append(json.dumps({"type": "assistant", "timestamp": "2026-12-17T10:00:00.000Z",
                "message": {"model": m, "id": mid, "usage": {"input_tokens": i,
                "cache_creation_input_tokens": w5 + w1, "cache_read_input_tokens": cr, "output_tokens": o,
                "cache_creation": {"ephemeral_5m_input_tokens": w5, "ephemeral_1h_input_tokens": w1}}}}))
        for mid, (m, i, w5, w1, cr, o) in fixed.items():
            t = expect.setdefault((r, m), [0, 0, 0, 0])
            t[0] += i; t[1] += w5 + w1; t[2] += cr; t[3] += o
    for r, p in roles.items():
        with open(p, "w") as f:
            f.write("\n".join(lines[r]) + ("\n" if lines[r] else ""))
    with open(os.path.join(root, "expect"), "w") as f:
        for (r, m), t in sorted(expect.items()):
            f.write("%s %s input=%d cache_write=%d cache_read=%d output=%d\n" % (r, m, *t))
        for r in roles:
            if not any(k[0] == r for k in expect):
                f.write("%s usage: unknown\n" % r)
PY
for d in "$FX"/p*; do
  CLAUDE_CONFIG_DIR="$d/claude" bash "$USAGE" --since 2026-12-17T00:00:00Z builder=aa1 lander=bb2 > "$OUT" 2> "$OUT.err"
  STATUS=$?
  u_expect_status 0
  [ "$(sort "$OUT")" = "$(sort "$d/expect")" ] || fail "fixture $d: expected
$(sort "$d/expect")
got
$(sort "$OUT")"
done
exit 0
