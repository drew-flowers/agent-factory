#!/usr/bin/env python3
"""A fake gh (run through bin/gh) that answers only REST calls through `gh api`, from a JSON state file.

Any other gh command, and `gh api graphql`, exits 1, as Claude Code cloud sessions do.

Environment:
  FAKE_GH_STATE   the state file (JSON): {"pulls": {}, "issues": {}, "comments": {}, "labels": {}}
  FAKE_GH_LOG     each call is appended here as one JSON line: {"method", "path", "fields"}
  FAKE_GH_ORIGIN  the bare repo that plays GitHub's copy; deleting a branch deletes it there
  FAKE_GH_LOGIN   the login that posts comments, "builder" if unset
  FAKE_GH_FAIL    a regex: a call whose "<METHOD> <path>" it matches fails, as when GitHub can't be reached
  FAKE_GH_ACTIONS a workflow file to run as GitHub Actions does for issue_comment: when a comment on an issue
                  (not a PR) starts "factory-lock:", run the workflow's step that reads GITHUB_EVENT_PATH, in a
                  fresh clone of FAKE_GH_ORIGIN, before the POST returns. Unset or empty: no workflow runs.
                  Its output goes to FAKE_GH_ACTIONS_LOG if set.

State:
  pulls["7"]    {"number", "state": "open", "draft", "body", "merged",
                 "head": {"ref", "sha"}, "base": {"ref"}}
  issues["3"]   {"number", "title", "body", "state", "state_reason", "labels": [{"name"}],
                 "milestone": {"number", "title"} | null}
                GET issues filters by ?state= (open, closed or all), ?labels=a,b and ?milestone= (a number, * or
                none); POST issues makes one. Neither adds a label to the repo's labels.
                GET pulls lists the pulls, newest first, filtered by ?state= (open, closed or all), ?head=owner:ref
                and ?base=. A merged PR also has "merged_at", as GitHub lists it.
                "files": [{"filename", "status", "additions", "deletions", "changes"}] is what
                GET pulls/<n>/files lists, paged. Missing: none.

-F name=@- reads the value from standard input, as gh does.
  comments["7"] [{"id", "body"}]   issue and PR comments share GitHub's number space
  labels["x"]   {"name", "color", "description"}   the repo's labels
  check_runs["<sha>"]  [{"name", "status", "conclusion"}]   check runs on a commit. GET commits/<sha>/check-runs
                answers {"total_count", "check_runs": [...]}, paged as GitHub pages it.
  milestones["3"]  {"number", "title", "description", "state": "open" | "closed"}   POST milestones makes one,
                PATCH milestones/<n> changes its state, title or description.
  workflows     [{"id", "name", "path", "state"}]   the repo's GitHub Actions workflows; state is "active" or
                disabled_manually, disabled_inactivity or disabled_fork. GET actions/workflows answers
                {"total_count", "workflows": [...]}, paged. Missing: none, as in a repo with no CI.
  workflow_runs [{"id", "name", "head_sha", "head_branch", "event", "status", "conclusion"}]   the repo's GitHub
                Actions workflow runs. GET actions/runs answers {"total_count", "workflow_runs": [...]}, newest (the
                highest id) first, filtered by ?branch=, ?head_sha=, ?event= and ?status=, and paged. Missing: none.
  permissions["login"]  "admin" | "maintain" | "write" | "triage" | "read" | "none"   a user's permission on
                the repo, as GET collaborators/<login>/permission reports it; a missing login is "none"
"""
import json
import os
import re
import subprocess
import sys
import urllib.parse

STATE = os.environ.get("FAKE_GH_STATE", "")
LOG = os.environ.get("FAKE_GH_LOG", "")
ORIGIN = os.environ.get("FAKE_GH_ORIGIN", "")


def die(msg, code=1):
    print(msg, file=sys.stderr)
    sys.exit(code)


def load():
    with open(STATE) as f:
        s = json.load(f)
    for k in ("pulls", "issues", "comments", "labels"):
        s.setdefault(k, {})
    return s


def save(s):
    # Write a new file and rename it, so a script polling the state never reads half a file.
    tmp = f"{STATE}.{os.getpid()}.tmp"
    with open(tmp, "w") as f:
        json.dump(s, f, indent=1)
    os.replace(tmp, STATE)


def run_actions(s, n, comment):
    """Run FAKE_GH_ACTIONS's lock step for a new comment on issue n, as GitHub Actions does. Reload the state
    afterwards into s, because the step calls gh too."""
    wf = os.environ.get("FAKE_GH_ACTIONS", "")
    if not wf or os.environ.get("FAKE_GH_IN_ACTIONS") or n in s["pulls"]:
        return
    if not comment["body"].startswith("factory-lock:"):
        return
    here = os.path.dirname(os.path.abspath(__file__))
    doc = json.loads(subprocess.run([sys.executable, os.path.join(here, "yamlsub.py"), wf],
                                    capture_output=True, text=True, check=True).stdout)
    steps = [st.get("run") for job in (doc.get("jobs") or {}).values() if isinstance(job, dict)
             for st in (job.get("steps") or []) if isinstance(st, dict)
             and isinstance(st.get("run"), str) and "GITHUB_EVENT_PATH" in st["run"]]
    if len(steps) != 1:
        die(f"fake gh: {wf} needs exactly one step whose run reads GITHUB_EVENT_PATH")
    save(s)
    import tempfile
    with tempfile.TemporaryDirectory() as d:
        event = os.path.join(d, "event.json")
        with open(event, "w") as f:
            json.dump({"action": "created",
                       "issue": {"number": int(n), "state": "open", "title": f"Issue {n}"},
                       "comment": comment, "repository": {"full_name": "o/r"}}, f)
        runner = os.path.join(d, "runner")
        subprocess.run(["git", "clone", "-q", ORIGIN, runner], capture_output=True, check=True)
        env = dict(os.environ, GITHUB_EVENT_PATH=event, GITHUB_REPOSITORY="o/r", GH_TOKEN="fake",
                   FAKE_GH_IN_ACTIONS="1", FAKE_GH_LOGIN="github-actions[bot]")
        log = os.environ.get("FAKE_GH_ACTIONS_LOG") or os.devnull
        with open(log, "a") as out:
            subprocess.run(["bash", "-c", steps[0]], cwd=runner, env=env, stdout=out, stderr=out)
    s.clear()
    s.update(load())


def typed(v):
    """Value conversion for -F, as gh does it."""
    if v in ("true", "false"):
        return v == "true"
    if v == "null":
        return None
    if re.fullmatch(r"-?\d+", v):
        return int(v)
    if v == "@-":
        return sys.stdin.read()
    if v.startswith("@"):
        with open(v[1:]) as f:
            return f.read()
    return v


def parse(argv):
    method, fields, jq, paginate, silent, path, body = None, {}, None, False, False, None, None
    i = 0
    while i < len(argv):
        a = argv[i]
        nxt = argv[i + 1] if i + 1 < len(argv) else None
        if a in ("-X", "--method"):
            method = nxt.upper(); i += 2; continue
        if a.startswith("--method="):
            method = a.split("=", 1)[1].upper(); i += 1; continue
        if a in ("-f", "--raw-field", "-F", "--field"):
            k, _, v = nxt.partition("=")
            v = v if a in ("-f", "--raw-field") else typed(v)
            if k.endswith("[]"):
                fields.setdefault(k[:-2], []).append(v)
            else:
                fields[k] = v
            i += 2; continue
        if a in ("-q", "--jq"):
            jq = nxt; i += 2; continue
        if a.startswith("--jq="):
            jq = a.split("=", 1)[1]; i += 1; continue
        if a == "--paginate":
            paginate = True; i += 1; continue
        if a == "--silent":
            silent = True; i += 1; continue
        if a in ("-H", "--header", "-p", "--preview", "--hostname", "--cache"):
            i += 2; continue
        if a == "--input":
            src = sys.stdin.read() if nxt == "-" else open(nxt).read()
            body = json.loads(src) if src.strip() else {}
            i += 2; continue
        if a.startswith("-"):
            die(f"fake gh: unsupported flag {a}")
        if path is None:
            path = a; i += 1; continue
        die(f"fake gh: unexpected argument {a}")
    if path is None:
        die("fake gh: gh api needs a path")
    if body is not None:
        fields.update(body)
    if method is None:
        method = "POST" if fields else "GET"
    return method, path, fields, jq, paginate, silent


class HTTPError(Exception):
    def __init__(self, code, msg):
        super().__init__(msg)
        self.code = code


def page(items, query, page_no):
    per = min(int(query.get("per_page", ["30"])[0]), 100)
    start = (page_no - 1) * per
    return items[start:start + per]


def label_names(issue):
    return [l["name"] for l in issue.get("labels", [])]


def in_milestone(issue, ms):
    """Whether GET issues?milestone=<ms> lists the issue: ms is a number, * (any milestone), none, or empty (any)."""
    m = issue.get("milestone")
    if ms == "":
        return True
    if ms == "*":
        return bool(m)
    if ms == "none":
        return not m
    return bool(m) and str(m.get("number")) == ms


def set_labels(issue, names):
    seen = []
    for n in names:
        if n not in seen:
            seen.append(n)
    issue["labels"] = [{"name": n} for n in seen]


def handle(s, method, path, fields, page_no):
    """Return the response for one request. Lists are paged."""
    path = path.lstrip("/")
    parsed = urllib.parse.urlsplit(path)
    query = urllib.parse.parse_qs(parsed.query)
    for k, v in fields.items():
        if method == "GET":
            query[k] = [str(v)]
    p = parsed.path
    if p == "graphql":
        raise HTTPError(403, "GitHub GraphQL is not available")
    m = re.fullmatch(r"repos/[^/]+/[^/]+/(.*)", p)
    if not m:
        raise HTTPError(404, f"Not Found: {p}")
    rest = m.group(1)

    if (mm := re.fullmatch(r"pulls/(\d+)", rest)) and method == "GET":
        pr = s["pulls"].get(mm.group(1)) or _404(rest)
        return pr, False
    if (mm := re.fullmatch(r"pulls/(\d+)/files", rest)) and method == "GET":
        pr = s["pulls"].get(mm.group(1)) or _404(rest)
        return pr.get("files", []), True
    if (mm := re.fullmatch(r"pulls/(\d+)/merge", rest)) and method == "PUT":
        pr = s["pulls"].get(mm.group(1)) or _404(rest)
        if pr.get("state") != "open":
            raise HTTPError(405, "Pull Request is not mergeable")
        if "sha" in fields and fields["sha"] != pr["head"]["sha"]:
            raise HTTPError(409, "Head branch was modified. Review and try the merge again.")
        pr["merged"] = True
        pr["merged_at"] = "2026-01-01T00:00:00Z"
        pr["state"] = "closed"
        pr["merge_method"] = fields.get("merge_method", "merge")
        pr["merge_sha_requested"] = fields.get("sha")
        return {"merged": True, "sha": "0" * 40, "message": "Pull Request successfully merged"}, False
    if rest == "pulls" and method == "GET":
        state = query.get("state", ["open"])[0]
        head = query.get("head", [""])[0].split(":")[-1]
        base = query.get("base", [""])[0]
        found = [p for p in s["pulls"].values()
                 if (state == "all" or p.get("state", "open") == state)
                 and (not head or p["head"]["ref"] == head) and (not base or p["base"]["ref"] == base)]
        return sorted(found, key=lambda p: -p["number"]), True
    if rest == "issues":
        if method == "GET":
            state = query.get("state", ["open"])[0]
            want = [w for w in query.get("labels", [""])[0].split(",") if w]
            ms = query.get("milestone", [""])[0]
            found = [i for i in s["issues"].values()
                     if (state == "all" or i.get("state", "open") == state)
                     and all(w in label_names(i) for w in want)
                     and in_milestone(i, ms)]
            return sorted(found, key=lambda i: -i["number"]), True
        if method == "POST":
            n = 1 + max([int(k) for k in list(s["issues"]) + list(s["pulls"])] or [0])
            issue = {"number": n, "title": fields.get("title", ""), "body": fields.get("body", ""),
                     "state": "open", "state_reason": None, "labels": [],
                     "milestone": {"number": fields["milestone"]} if fields.get("milestone") else None}
            set_labels(issue, fields.get("labels", []))
            s["issues"][str(n)] = issue
            return issue, False
    if (mm := re.fullmatch(r"issues/(\d+)", rest)):
        issue = s["issues"].get(mm.group(1)) or _404(rest)
        if method == "GET":
            return issue, False
        if method == "PATCH":
            for k in ("state", "state_reason", "title", "body"):
                if k in fields:
                    issue[k] = fields[k]
            if "milestone" in fields:
                if not isinstance(fields["milestone"], int):
                    die("gh: Validation Failed: milestone must be a number (HTTP 422)")
                issue["milestone"] = {"number": fields["milestone"]}
            if "labels" in fields:
                set_labels(issue, fields["labels"])
            return issue, False
    if (mm := re.fullmatch(r"issues/(\d+)/labels", rest)):
        issue = s["issues"].get(mm.group(1)) or _404(rest)
        if method == "GET":
            return issue.get("labels", []), True
        if method in ("POST", "PUT"):
            names = fields.get("labels", [])
            set_labels(issue, (label_names(issue) if method == "POST" else []) + list(names))
            return issue["labels"], False
    if (mm := re.fullmatch(r"issues/(\d+)/labels/(.+)", rest)) and method == "DELETE":
        issue = s["issues"].get(mm.group(1)) or _404(rest)
        name = urllib.parse.unquote(mm.group(2))
        if name not in label_names(issue):
            raise HTTPError(404, "Label does not exist")
        set_labels(issue, [n for n in label_names(issue) if n != name])
        return issue["labels"], False
    if (mm := re.fullmatch(r"issues/(\d+)/comments", rest)):
        n = mm.group(1)
        if n not in s["issues"] and n not in s["pulls"]:
            _404(rest)
        lst = s["comments"].setdefault(n, [])
        if method == "GET":
            return lst, True
        if method == "POST":
            c = {"id": 1000 + sum(len(v) for v in s["comments"].values()), "body": fields.get("body", ""),
                 "user": {"login": os.environ.get("FAKE_GH_LOGIN") or "builder"}}
            lst.append(c)
            run_actions(s, n, c)
            return c, False
    if rest == "milestones" and method == "POST":
        ms = s.setdefault("milestones", {})
        n = 1 + max([int(k) for k in ms] or [0])
        ms[str(n)] = {"number": n, "title": fields.get("title", ""), "description": fields.get("description", ""),
                      "state": "open"}
        return ms[str(n)], False
    if (mm := re.fullmatch(r"milestones/(\d+)", rest)) and method == "PATCH":
        m = s.get("milestones", {}).get(mm.group(1)) or _404(rest)
        for k in ("state", "title", "description"):
            if k in fields:
                m[k] = fields[k]
        return m, False
    if rest == "labels":
        if method == "GET":
            return list(s["labels"].values()), True
        if method == "POST":
            name = fields.get("name")
            if name in s["labels"]:
                raise HTTPError(422, "Validation Failed: already_exists")
            s["labels"][name] = {"name": name, "color": fields.get("color"), "description": fields.get("description")}
            return s["labels"][name], False
    if (mm := re.fullmatch(r"labels/(.+)", rest)) and method == "PATCH":
        label = s["labels"].get(urllib.parse.unquote(mm.group(1))) or _404(rest)
        for k in ("color", "description"):
            if k in fields:
                label[k] = fields[k]
        return label, False
    if (mm := re.fullmatch(r"commits/([^/]+)/check-runs", rest)) and method == "GET":
        return s.get("check_runs", {}).get(mm.group(1), []), "check_runs"
    if rest == "actions/workflows" and method == "GET":
        return s.get("workflows", []), "workflows"
    if rest == "actions/runs" and method == "GET":
        runs = sorted(s.get("workflow_runs", []), key=lambda r: -r.get("id", 0))
        for k, field in (("branch", "head_branch"), ("head_sha", "head_sha"), ("event", "event"), ("status", "status")):
            if k in query:
                runs = [r for r in runs if str(r.get(field)) == query[k][0]]
        return runs, "workflow_runs"
    if (mm := re.fullmatch(r"collaborators/([^/]+)/permission", rest)) and method == "GET":
        login = urllib.parse.unquote(mm.group(1))
        return {"permission": s.get("permissions", {}).get(login, "none"), "user": {"login": login}}, False
    if (mm := re.fullmatch(r"git/refs/heads/(.+)", rest)) and method == "DELETE":
        ref = "refs/heads/" + urllib.parse.unquote(mm.group(1))
        if ORIGIN:
            r = subprocess.run(["git", "-C", ORIGIN, "update-ref", "-d", ref], capture_output=True)
            if r.returncode:
                raise HTTPError(422, "Reference does not exist")
        return None, False
    raise HTTPError(404, f"fake gh doesn't know {method} {p}")


def _404(what):
    raise HTTPError(404, f"Not Found: {what}")


# run_jq: jq's output, as the real gh api --jq gives it. The bytes are decoded with no newline translation, so a CR
# in a string, such as at the end of each line of a body that GitHub's web page wrote, reaches the caller.
# The real gh compiles a regex with Go's regexp, which has no lookahead or lookbehind, and jq has both, so a program
# that holds one is refused here.
def run_jq(expr, doc):
    around = re.search(r"\(\?<?[=!]", expr)
    if around:
        die(f"jq: invalid or unsupported Perl syntax: `{around.group()}`")
    r = subprocess.run(["jq", "-r", expr], input=json.dumps(doc).encode(), capture_output=True)
    if r.returncode:
        die(f"jq: {r.stderr.decode(errors='replace').strip()}")
    return r.stdout.decode()


def main():
    argv = sys.argv[1:]
    if not argv or argv[0] != "api":
        die(f"fake gh: only REST calls through gh api are allowed, not: gh {' '.join(argv)}")
    if not STATE:
        die("fake gh: FAKE_GH_STATE isn't set")
    method, path, fields, jq, paginate, silent = parse(argv[1:])
    if LOG:
        with open(LOG, "a") as f:
            f.write(json.dumps({"method": method, "path": path, "fields": fields}) + "\n")
    if os.environ.get("FAKE_GH_FAIL") and re.search(os.environ["FAKE_GH_FAIL"], f"{method} {path}"):
        die("gh: fake gh fails this call (HTTP 500)")
    s = load()
    out = []
    page_no = int((urllib.parse.parse_qs(urllib.parse.urlsplit(path).query).get("page") or ["1"])[0])
    try:
        while True:
            resp, is_list = handle(s, method, path, fields, page_no)
            if is_list in ("check_runs", "workflows", "workflow_runs"):
                q = urllib.parse.parse_qs(urllib.parse.urlsplit(path).query)
                if method == "GET":
                    q.update({k: [str(v)] for k, v in fields.items()})
                runs = page(resp, q, page_no)
                out.append({"total_count": len(resp), is_list: runs})
                if not (paginate and runs):
                    break
                page_no += 1
                continue
            if is_list:
                q = urllib.parse.parse_qs(urllib.parse.urlsplit(path).query)
                for k, v in fields.items():
                    if method == "GET":
                        q[k] = [str(v)]
                resp = page(resp, q, page_no)
            out.append(resp)
            if not (paginate and is_list and resp):
                break
            page_no += 1
    except HTTPError as e:
        die(f"gh: {e} (HTTP {e.code})")
    if method != "GET":
        save(s)
    if silent:
        return
    for resp in out:
        if resp is None:
            continue
        sys.stdout.write(run_jq(jq, resp) if jq else json.dumps(resp) + "\n")


main()
