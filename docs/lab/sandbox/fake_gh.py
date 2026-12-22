#!/usr/bin/env python3
"""A `gh api` that serves one frozen issue and PR from E1_FIXTURE, and keeps what is posted in E1_POSTED.
Each call goes to E1_GH_LOG. A path that it doesn't know gives a 404, as GitHub does."""
import json, os, re, subprocess, sys

def main():
    fx = json.load(open(os.environ["E1_FIXTURE"]))
    a = sys.argv[1:]
    with open(os.environ["E1_GH_LOG"], "a") as f:
        f.write(json.dumps(a)[:2000] + "\n")
    if not a or a[0] != "api":
        sys.exit("gh: only `gh api` works here")
    path = jq = accept = None
    method, fields, a = None, {}, a[1:]
    while a:
        x = a.pop(0)
        if x.startswith("--") and "=" in x:
            x, v = x.split("=", 1); a.insert(0, v)
        if x in ("--jq", "-q"): jq = a.pop(0)
        elif x in ("-X", "--method"): method = a.pop(0)
        elif x in ("-H", "--header"):
            h = a.pop(0)
            if h.lower().startswith("accept:"): accept = h
        elif x in ("-f", "-F", "--field", "--raw-field"):
            k, _, v = a.pop(0).partition("=")
            if x in ("-F", "--field") and v.startswith("@"):
                v = sys.stdin.read() if v == "@-" else open(v[1:]).read()
            fields[k] = v
        elif x == "--input":
            p = a.pop(0); fields = json.loads(sys.stdin.read() if p == "-" else open(p).read())
        elif x in ("--paginate", "--slurp", "-i", "--include", "--silent"): pass
        elif path is None: path = x
    method = method or ("POST" if fields else "GET")
    p = re.sub(r"^/?repos/[^/]+/[^/]+/?", "", path or "").split("?")[0]
    posted = []
    if os.path.exists(os.environ["E1_POSTED"]):
        posted = [json.loads(l) for l in open(os.environ["E1_POSTED"])]
    n, i = str(fx["pr"]["number"]), str(fx["issue"]["number"])
    if method == "POST" and re.fullmatch(r"issues/\d+/comments", p):
        c = {"id": 9000 + len(posted), "body": fields.get("body", ""), "on": p.split("/")[1],
             "created_at": "2026-12-22T00:00:00Z", "html_url": "https://github.invalid/comment"}
        with open(os.environ["E1_POSTED"], "a") as f: f.write(json.dumps(c) + "\n")
        out = c
    elif method != "GET": out = {}
    elif p == f"pulls/{n}":
        if accept and "diff" in accept:
            sys.stdout.write(fx["diff"]); return
        out = fx["pr"]
    elif p == f"pulls/{n}/files": out = fx["files"]
    elif p == f"pulls/{n}/commits": out = fx["commits"]
    elif p in (f"pulls/{n}/comments", f"pulls/{n}/reviews"): out = []
    elif p == f"issues/{i}": out = fx["issue"]
    elif p == f"issues/{n}": out = dict(fx["pr"], labels=[])
    elif p == f"issues/{i}/comments": out = fx["issue_comments"] + [c for c in posted if c["on"] == i]
    elif p == f"issues/{n}/comments": out = [c for c in posted if c["on"] == n]
    elif p in (f"issues/{i}/labels", f"issues/{n}/labels"): out = fx["issue"]["labels"] if p.split("/")[1] == i else []
    elif p == "issues": out = [fx["issue"]]
    elif p == "pulls": out = [fx["pr"]]
    elif p.startswith("milestones/"): out = fx["issue"]["milestone"] or {}
    elif p == "": out = {"default_branch": "master", "full_name": "owner/repo"}
    else:
        sys.stderr.write("gh: Not Found (HTTP 404)\n"); sys.exit(1)
    s = json.dumps(out)
    if jq is None: print(s); return
    sys.exit(subprocess.run(["jq", "-r", jq], input=s, text=True).returncode)

main()
