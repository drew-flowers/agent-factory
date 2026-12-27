# shellcheck shell=bash
# How a script reads from GitHub. counts.sh and its parts, pick-batch.sh, builder-model.sh,
# ../../work-issue/tools/decision.sh and ../../shape/tools/github-write.sh source this file. It sets SELF, the name of
# the script that sources it, for that script's messages. Runs on macOS's bash 3.2.
SELF="$(basename "$0")"

# get <path> <jq>: every page of GET <path>, through <jq>. On failure, it names the call, and returns 2.
get() {
  gh api --paginate "$1" --jq "$2" || { echo "$SELF: GitHub call failed: GET $1" >&2; return 2; }
}

# section_def: print the jq function section($name), for the front of a jq program. It reads an issue's body, or
# null, and gives the lines of its "## <name>" sections, as an array. <name> is a regex, and its case doesn't count. A
# section ends at the next heading of level 1 or 2. A fence opens a code block, and no line of a code block is in a
# section. A fence of the same character, at least as long, with only white space after it, closes the block. A run of
# backticks with a backtick later in its line is no fence. The program runs in --jq, whose regexps are Go's, with no
# lookahead or lookbehind.
section_def() {
  printf '%s' 'def section($name): reduce ((. // "") | split("\n")[] | sub("\r$"; "")) as $l ({in: false, fence: null, out: []};
    ([$l | capture("^ {0,3}(?:(?<b>`{3,})[^`]*$|(?<t>~{3,}))") | .b // .t] | first) as $f
    | if .fence != null then .fence as $open
        | (if ($l | test("^ {0,3}" + $open + $open[0:1] + "*[ \t]*$")) then .fence = null else . end)
      elif $f != null then .fence = $f
      elif ($l | test("^ {0,3}#{1,2}([ \t]|$)")) then .in = ($l | test("^ {0,3}##[ \t]+" + $name + "[ \t#]*$"; "i"))
      elif .in then .out += [$l]
      else . end)
  | .out; '
}

# pull_heads: print "<number> <head branch>" for each PR, open or closed. On a failed call, it returns 2.
pull_heads() { get "repos/{owner}/{repo}/pulls?state=all&per_page=100" '.[] | "\(.number) \(.head.ref)"'; }

# on_issue_branch <issue>: from lines "<value> <head branch>" on standard input, such as those of pull_heads, print
# the value of each PR of the issue's branch: a PR from a branch issue-<issue>-<slug>.
on_issue_branch() { awk -v b="issue-$1-" 'index($2, b) == 1 {print $1}'; }

# fail_verdict_def: print the jq function is_fail_verdict, for the front of a jq program. It reads one line of a
# comment, without its CR, and says whether it is the line of a fail verdict.
fail_verdict_def() { printf '%s' 'def is_fail_verdict: test("^factory-verdict: fail( |$)"); '; }

# comment_kind_def: print the jq functions is_escalation and is_decision, for the front of a jq program. Each reads a
# comment's body, or null, and says whether the comment is one. The mark must be its first bytes.
comment_kind_def() {
  printf '%s' 'def is_escalation: (. // "") | startswith("factory-escalation:");
    def is_decision: (. // "") | startswith("factory-decision:"); '
}
