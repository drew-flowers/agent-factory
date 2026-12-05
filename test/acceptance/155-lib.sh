# shellcheck shell=bash
# For the #155 tests. Source it after test/lib/factory.sh.
# "An escalation" is a comment on the issue whose body starts with "factory-escalation:". "A decision" is a comment
# whose body starts with "factory-decision:". "Write access" is the permission write, maintain or admin that GitHub
# gives for the author, as GET repos/<o>/<r>/collaborators/<login>/permission reports it. The issue is 5.
# The logins and their permissions: owner admin, maintainer maintain, writer write, triager triage, reader read.
# stranger has none: the fake GitHub reports "none" for a login it doesn't know.

# shellcheck disable=SC2034 # The tests that source this read DECISION.
DECISION="$ROOT/skills/work-issue/tools/decision.sh"

# dec_repo: a repo with open issue 5 and no comments on it.
dec_repo() {
  fx_repo main
  fx_state '.issues["5"] = {number: 5, title: "Issue 5", body: "", state: "open",
                            labels: [{name: "factory:needs-human"}], milestone: null}
            | .comments["5"] = []
            | .permissions += {owner: "admin", maintainer: "maintain", writer: "write", triager: "triage",
                               reader: "read"}'
}

# comment <login> <body>: a new comment on issue 5 by <login>, after every comment it has. The body is exactly
# <body>.
comment() {
  fx_state --arg u "$1" --arg b "$2" \
    '.comments["5"] += [{id: (1000 + (.comments["5"] | length)), body: $b, user: {login: $u}}]'
}

# run_decision: run decision.sh 5 in the clone. Sets STATUS. Standard output goes to $OUT.stdout, standard error
# to $OUT.stderr, and both to $OUT.
run_decision() {
  STATUS=0
  (cd "$WORK" && bash "$DECISION" 5) > "$OUT.stdout" 2> "$OUT.stderr" || STATUS=$?
  cat "$OUT.stdout" "$OUT.stderr" > "$OUT"
}

# expect_printed <body>: standard output is exactly <body>, with or without one newline after it.
expect_printed() {
  local want="$FX/want"
  printf '%s' "$1" > "$want"
  cmp -s "$want" "$OUT.stdout" && return 0
  printf '\n' >> "$want"
  cmp -s "$want" "$OUT.stdout" || fail "decision.sh didn't print exactly the decision's body: $1"
}

# expect_nothing: standard output is empty.
expect_nothing() { [ ! -s "$OUT.stdout" ] || fail "decision.sh printed something: $(cat "$OUT.stdout")"; }

# --- The skills' text ---
# section <file> <heading>: the lines of the "## <heading>" section of a Markdown file, up to the next "## ".
section() {
  tr -d '\r' < "$1" | awk -v h="## $2" '$0 == h {on = 1; next} on && /^## / {exit} on {print}'
}

# step <n>: the numbered item "<n>." of the text on standard input, at the left margin, with its continuation lines
# and nested lists, up to the next item at the left margin.
step() {
  awk -v n="$1" '/^[0-9]+\. / {if (on) exit; on = (index($0, n ". ") == 1)} on {print}'
}

# sentences: the text on standard input, one sentence a line, in lower case. Lines are joined, then split after
# ". " and before each list item.
sentences() {
  tr '\n' ' ' | tr '[:upper:]' '[:lower:]' | awk '{gsub(/\. /, ".\n"); gsub(/ +- /, "\n- "); print}'
}

# has_sentence <text> <regex>...: some sentence of <text> matches every extended regex, in lower case.
has_sentence() {
  local text="$1" s r ok; shift
  while IFS= read -r s; do
    ok=1
    for r in "$@"; do grep -qE -- "$r" <<<"$s" || { ok=""; break; }; done
    [ -z "$ok" ] || return 0
  done < <(sentences <<<"$text")
  return 1
}
