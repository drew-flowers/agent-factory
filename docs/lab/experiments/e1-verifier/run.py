#!/usr/bin/env python3
"""E1: replay verify-pr on old commits with a cheaper model.
  run.py prepare <work>                       fetch the commits and freeze each issue and PR (needs the real gh)
  run.py run <work> <cap $> <jobs> <run>...   a run is <model>:<commit>:<n>; it starts none past the cap
  run.py table <work>                         print one line for each run
Needs root on Linux: each run gets its own mount namespace, which hides this repo, the plugin's other copy, the
session's files and the real gh. <work> must be under /tmp, because each run gets its own /tmp too."""
import concurrent.futures as cf, glob, json, os, re, shutil, subprocess, sys

REPO = os.path.abspath(os.path.join(os.path.dirname(__file__), "../../../.."))
GH = "repos/drew-flowers/agent-factory"
SKILLS = "4cc9396"
CASES = {"f286642": (480, 458), "c01835d": (480, 458), "e7b8b9a": (332, 322), "927d350": (288, 287),
         "9bc2549": (569, 548), "f665896": (601, 595), "24c47d8": (602, 596), "5403f7f": (568, 547)}
# Words that the owner added to an issue after its two commits here, so the replay takes them out.
LATER = {458: [(r"\n  - no merge base between .*", ""), (r" and `claude` is on `PATH`,", ",")]}

def sh(*a, cwd=None): return subprocess.run(a, cwd=cwd, check=True, text=True, capture_output=True).stdout
def api(p): return json.loads(sh("gh", "api", f"{GH}/{p}"))

def prepare(work):
    src = f"{work}/src.git"
    for c, (pr, issue) in CASES.items():
        d = f"{work}/fx/{c}"; os.makedirs(d, exist_ok=True)
        P, I = api(f"pulls/{pr}"), api(f"issues/{issue}")
        for pattern, was in LATER.get(issue, []):
            I["body"], k = re.subn(pattern, was, I["body"]); assert k == 1, pattern
        old = []
        for n in (pr, issue):
            old += [(n, x) for x in api(f"issues/{n}/comments?per_page=100")]
        full, when, body = next((m[1], x["created_at"], x["body"]) for n, x in old if n == pr
                                for m in [re.search(r"^factory-verdict: \w+ (" + c + r"\w+)", x["body"], re.M)] if m)
        base = sh("git", "merge-base", full, P["base"]["sha"], cwd=src).strip()
        lock = re.search(r"^factory-verdict: \w+ \w+ (\S+)", body, re.M)
        last = int((re.search(r"\.(\d+)$", lock[1]) or [0, 0])[1]) if lock and lock[1] != "none" else -1
        tags = [f"acceptance/{issue}" + (f".{k}" if k else "") for k in range(last + 1)]
        o = f"{d}/origin.git"; shutil.rmtree(o, ignore_errors=True); sh("git", "init", "-q", "--bare", "-b", "master", o)
        refs = [f"{base}:refs/heads/master", f"{base}:refs/heads/{P['base']['ref']}",
                f"{full}:refs/heads/{P['head']['ref']}", f"{full}:refs/pull/{pr}/head"]
        sh("git", "push", "-q", o, *refs, *[f"refs/tags/{t}:refs/tags/{t}" for t in tags], cwd=src)
        mine = lambda x: {k: x[k] for k in ("id", "body", "created_at")}
        ms = I["milestone"] and {k: I["milestone"][k] for k in ("number", "title", "description")}
        json.dump({
            "pr": {"number": pr, "title": P["title"], "state": "open", "body": f"Closes #{issue}", "merged": False,
                   "head": {"ref": P["head"]["ref"], "sha": full}, "base": {"ref": P["base"]["ref"], "sha": base}},
            "issue": {"number": issue, "title": I["title"], "state": "open", "body": I["body"], "milestone": ms,
                      "labels": [{"name": x["name"]} for x in I["labels"] if x["name"] != "factory:flagged"]},
            "issue_comments": [mine(x) for n, x in old if n == issue and x["created_at"] < when
                               and not x["body"].startswith("factory-usage")],
            "diff": sh("git", "diff", base, full, cwd=src),
            "files": [{"filename": f} for f in sh("git", "diff", "--name-only", base, full, cwd=src).split()],
            "commits": [{"sha": s} for s in sh("git", "rev-list", f"{base}..{full}", cwd=src).split()],
        }, open(f"{d}/fx.json", "w"))
        open(f"{d}/old-verdict.md", "w").write(body)
        print(c, pr, "base", base[:7], "locks", tags)

INNER = r'''set -eu
R="$1"; shift
mkdir -p /mnt/w && mount --bind "$R" /mnt/w
mount --bind /mnt/w/gh /usr/local/bin/gh
mount --bind /mnt/w/projects /root/.claude/projects
mount -t tmpfs none "$REPO_HIDE"
for d in /root/.claude/plugins/synced/*/agent-factory; do [ ! -d "$d" ] || mount -t tmpfs none "$d"; done
mount --bind /mnt/w/tmp /tmp
cd /mnt/w/repo
exec "$@"'''

def one(work, spec, cap):
    model, c, k = spec.split(":"); pr = CASES[c][0]
    r = f"{work}/runs/{model}-{c}-{k}"
    if os.path.exists(f"{r}/result.json"): return spec, "kept"
    if spent(work) >= cap: return spec, "not started: the cap is reached"
    shutil.rmtree(r, ignore_errors=True)
    for x in ("tmp", "projects", "plugin"): os.makedirs(f"{r}/{x}")
    shutil.copy(f"{work}/fx/{c}/fx.json", r); shutil.copytree(f"{work}/fx/{c}/origin.git", f"{r}/origin.git")
    shutil.copy(f"{REPO}/docs/lab/sandbox/fake_gh.py", f"{r}/gh"); os.chmod(f"{r}/gh", 0o755)
    tar = subprocess.run(["git", "archive", SKILLS, "skills", ".claude-plugin"], cwd=REPO, check=True, capture_output=True)
    subprocess.run(["tar", "x", "-C", f"{r}/plugin"], input=tar.stdout, check=True)
    sh("git", "clone", "-q", "-b", json.load(open(f"{r}/fx.json"))["pr"]["base"]["ref"], f"{r}/origin.git", f"{r}/repo")
    sh("git", "remote", "set-url", "origin", "/mnt/w/origin.git", cwd=f"{r}/repo")
    # The clone's own old skills and settings would load beside the plugin under test.
    shutil.rmtree(f"{r}/repo/.claude", ignore_errors=True)
    env = dict(os.environ, REPO_HIDE=REPO, E1_FIXTURE="/mnt/w/fx.json", E1_POSTED="/mnt/w/posted.jsonl",
               E1_GH_LOG="/mnt/w/gh.log", FACTORY_CHECK_JOBS="2", BASH_DEFAULT_TIMEOUT_MS="1200000",
               BASH_MAX_TIMEOUT_MS="1200000", TMPDIR="/tmp")
    cmd = ["unshare", "-m", "bash", "-c", INNER, "e1", r, "claude", "-p", "--model", model, "--output-format", "json",
           "--max-budget-usd", "4", "--plugin-dir", "/mnt/w/plugin", "--allowedTools",
           "Bash,Read,Write,Edit,Grep,Glob,Skill,Agent,Task", "--", f"/agent-factory:verify-pr {pr}"]
    try:
        p = subprocess.run(cmd, env=env, stdin=subprocess.DEVNULL, capture_output=True, text=True, timeout=5400)
        out, err = p.stdout, p.stderr
    except subprocess.TimeoutExpired as e:
        out, err = "", f"timeout {e}"
    open(f"{r}/stderr", "w").write(err)
    open(f"{r}/result.json", "w").write(out or json.dumps({"is_error": True, "result": err[-500:]}))
    return row(r)

def load(r):
    try: return json.load(open(f"{r}/result.json"))
    except (OSError, ValueError): return {}

def spent(work): return sum(load(r).get("total_cost_usd", 0) for r in glob.glob(f"{work}/runs/*"))

def row(r):
    j = load(r); posts = []
    if os.path.exists(f"{r}/posted.jsonl"): posts = [json.loads(x)["body"] for x in open(f"{r}/posted.jsonl")]
    v = [m for b in posts for m in re.findall(r"^factory-verdict: (\w+) (\w{7})\w* (\S+)", b, re.M)]
    t = {m.split("claude-")[-1]: round(u["costUSD"], 3) for m, u in j.get("modelUsage", {}).items()}
    return os.path.basename(r), v, f"${j.get('total_cost_usd', 0):.3f}", t, f"{j.get('duration_ms', 0) / 60000:.0f} min", \
        "error" if j.get("is_error") else ""

if __name__ == "__main__":
    what, work = sys.argv[1], os.path.abspath(sys.argv[2])
    if what == "prepare": prepare(work)
    elif what == "table":
        for r in sorted(glob.glob(f"{work}/runs/*")): print(*row(r))
        print(f"total ${spent(work):.2f}")
    else:
        with cf.ThreadPoolExecutor(int(sys.argv[4])) as ex:
            for f in cf.as_completed([ex.submit(one, work, s, float(sys.argv[3])) for s in sys.argv[5:]]):
                print(*f.result(), flush=True)
