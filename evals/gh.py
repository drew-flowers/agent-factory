#!/usr/bin/env python3
"""The fake gh for the evals: test/lib/gh.py, which lib.sh copies beside this file as gh_base.py, and the calls that
the skills make and gh_base.py doesn't answer:

  GET repos/<o>/<r>                  {"full_name", "default_branch": "master"}
  GET repos/<o>/<r>/milestones       state["milestones"], filtered by ?state= (open, closed or all)
  POST repos/<o>/<r>/milestones      makes one: {"number", "title", "description", "state": "open"}
  GET  repos/<o>/<r>/pulls/<n>       as GitHub does, a PR's head is the commit of its branch in FAKE_GH_ORIGIN now: the
                                     answer and refs/pull/<n>/head there move to it when the branch moved
  POST repos/<o>/<r>/pulls           makes a PR from the fields base, head, title and body. Its head.sha is the
                                     commit of refs/heads/<head> in FAKE_GH_ORIGIN; a head that isn't there is 422.

The environment is gh_base.py's: FAKE_GH_STATE, FAKE_GH_LOG and FAKE_GH_ORIGIN.
"""
import os
import re
import subprocess
import urllib.parse

HERE = os.path.dirname(os.path.abspath(__file__))
BASE = os.path.join(HERE, "gh_base.py")
with open(BASE) as f:
    SOURCE = f.read()
SOURCE = SOURCE[:SOURCE.rindex("\nmain()")]
G = {"__name__": "gh_base", "__file__": BASE}
exec(compile(SOURCE, BASE, "exec"), G)
base_handle = G["handle"]
HTTPError = G["HTTPError"]


def handle(s, method, path, fields, page_no):
    parsed = urllib.parse.urlsplit(path.lstrip("/"))
    query = urllib.parse.parse_qs(parsed.query)
    p = parsed.path
    if re.fullmatch(r"repos/[^/]+/[^/]+", p) and method == "GET":
        return {"full_name": "o/r", "default_branch": "master"}, False
    m = re.fullmatch(r"repos/[^/]+/[^/]+/(.*)", p)
    rest = m.group(1) if m else ""
    if rest == "milestones" and method == "GET":
        state = str(fields.get("state", query.get("state", ["open"])[0]))
        found = [x for x in s.setdefault("milestones", []) if state == "all" or x.get("state", "open") == state]
        return found, True
    if rest == "milestones" and method == "POST":
        ms = s.setdefault("milestones", [])
        new = {"number": 1 + max([x["number"] for x in ms] or [0]), "title": fields.get("title", ""),
               "description": fields.get("description", ""), "state": "open"}
        ms.append(new)
        return new, False
    if rest == "pulls" and method == "POST":
        head = str(fields.get("head", "")).split(":")[-1]
        origin = os.environ.get("FAKE_GH_ORIGIN", "")
        r = subprocess.run(["git", "-C", origin, "rev-parse", "--verify", "-q", f"refs/heads/{head}^{{commit}}"],
                           capture_output=True, text=True)
        if not head or r.returncode:
            raise HTTPError(422, f"Validation Failed: no branch {head!r} on GitHub's copy")
        n = 1 + max([int(k) for k in list(s["issues"]) + list(s["pulls"])] or [0])
        pr = {"number": n, "state": "open", "draft": False, "merged": False,
              "title": fields.get("title", ""), "body": fields.get("body", ""),
              "head": {"ref": head, "sha": r.stdout.strip()}, "base": {"ref": fields.get("base", "")}}
        s["pulls"][str(n)] = pr
        return pr, False
    m = re.fullmatch(r"repos/[^/]+/[^/]+/pulls/(\d+)", p)
    pr = s["pulls"].get(m.group(1)) if m and method == "GET" else None
    if pr and not pr.get("merged"):
        origin = os.environ.get("FAKE_GH_ORIGIN", "")
        r = subprocess.run(["git", "-C", origin, "rev-parse", "--verify", "-q", f"refs/heads/{pr['head']['ref']}^{{commit}}"],
                           capture_output=True, text=True)
        if not r.returncode and r.stdout.strip() != pr["head"]["sha"]:
            pr["head"]["sha"] = r.stdout.strip()
            subprocess.run(["git", "-C", origin, "update-ref", f"refs/pull/{m.group(1)}/head", pr["head"]["sha"]],
                           check=True)
            G["save"](s)
    return base_handle(s, method, path, fields, page_no)


G["handle"] = handle
G["main"]()
