#!/usr/bin/env python3
"""For the #324 tests: a gh in front of the fake gh (test/lib/bin/gh). See 324-lib.sh.

GET repos/<o>/<r>/actions/runs is answered from $FX324/runs.json, a JSON array of workflow runs, each
{"id", "name", "head_sha", "head_branch", "event", "status", "conclusion"}, as GitHub answers: newest first, filtered
by the query parameters branch, head_sha, event and status, a page at a time ({"total_count", "workflow_runs"}),
with per_page (30 unless given, 100 at most) and page. The parameters come from the path's query or from -f/-F
fields. --paginate gives every page from the asked one on, and --jq applies to each page, as gh does.
Every other call goes to the fake gh.
"""
import json
import os
import re
import subprocess
import sys
import urllib.parse

here = os.path.dirname(os.path.abspath(__file__))
argv = sys.argv[1:]


def to_fake():
    os.execv("/usr/bin/env", ["env", "bash", os.path.join(here, "..", "lib", "bin", "gh")] + argv)


if not argv or argv[0] != "api":
    to_fake()
method, path, fields, jq, paginate = None, None, {}, None, False
i = 1
while i < len(argv):
    a = argv[i]
    nxt = argv[i + 1] if i + 1 < len(argv) else ""
    if a in ("-X", "--method"):
        method = nxt.upper(); i += 2; continue
    if a.startswith("--method="):
        method = a.split("=", 1)[1].upper(); i += 1; continue
    if a in ("-f", "--raw-field", "-F", "--field"):
        k, _, v = nxt.partition("="); fields[k] = v; i += 2; continue
    if a in ("-q", "--jq"):
        jq = nxt; i += 2; continue
    if a.startswith("--jq="):
        jq = a.split("=", 1)[1]; i += 1; continue
    if a == "--paginate":
        paginate = True; i += 1; continue
    if a in ("-H", "--header", "-p", "--preview", "--hostname", "--cache"):
        i += 2; continue
    if a.startswith("-"):
        i += 1; continue
    if path is None:
        path = a
    i += 1
if path is None:
    to_fake()
if method is None:
    method = "POST" if fields else "GET"
split = urllib.parse.urlsplit(path.lstrip("/"))
if method != "GET" or not re.fullmatch(r"repos/[^/]+/[^/]+/actions/runs", split.path):
    to_fake()
query = {k: v[-1] for k, v in urllib.parse.parse_qs(split.query).items()}
query.update(fields)
try:
    with open(os.path.join(os.environ["FX324"], "runs.json")) as f:
        runs = json.load(f)
except FileNotFoundError:
    runs = []
runs = sorted(runs, key=lambda r: -r["id"])
for k in ("branch", "head_sha", "event", "status"):
    if k in query:
        field = "head_branch" if k == "branch" else k
        runs = [r for r in runs if str(r.get(field)) == query[k]]
per = min(int(query.get("per_page", "30")), 100)
page_no = int(query.get("page", "1"))
while True:
    body = {"total_count": len(runs), "workflow_runs": runs[(page_no - 1) * per:page_no * per]}
    if jq:
        r = subprocess.run(["jq", "-r", jq], input=json.dumps(body), capture_output=True, text=True)
        if r.returncode:
            print(f"jq: {r.stderr.strip()}", file=sys.stderr)
            sys.exit(1)
        sys.stdout.write(r.stdout)
    else:
        print(json.dumps(body))
    if not (paginate and body["workflow_runs"]):
        break
    page_no += 1
