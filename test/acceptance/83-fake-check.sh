# shellcheck shell=bash
# For the #83 tests: fake_check <mode> sets main's .factory/check.sh to a check that appends a line to
# $FX/check-ran each time it runs: its working directory, then $1 as a physical path, then FACTORY_RESULTS, split
# by "|". Modes:
#   tests     write "pass <path>" or "fail <path>" for each *.test.sh under test/, by running it. If a file named
#             LINT_FAIL is at the checkout root, also write "fail shellcheck", as a failed lint step does.
#   none      write no results file
#   empty     write an empty results file
# Run it before fx_issue_branch, so the issue branch has the check.
fake_check() {
  local body
  # read -d '', not $(cat <<...), which macOS's bash 3.2 can misparse. It reads to the end and returns 1.
  IFS= read -r -d '' body <<'CHECK' || true
r="${FACTORY_RESULTS:-}"
echo "$PWD|$(cd "$1" && pwd -P)|$r" >> "@RAN@"
cd "$1" || exit 1
mode="@MODE@"
[ "$mode" != none ] || exit 0
[ -z "$r" ] || : > "$r"
[ "$mode" != empty ] || exit 0
[ -z "$r" ] || [ ! -f LINT_FAIL ] || echo "fail shellcheck" >> "$r"
st=0
while IFS= read -r t; do
  if bash "$t" > /dev/null 2>&1; then x=pass; else x=fail; st=1; fi
  [ -z "$r" ] || echo "$x $t" >> "$r"
done < <(find test -type f -name '*.test.sh' 2>/dev/null | sort)
exit "$st"
CHECK
  body="${body//@RAN@/$FX/check-ran}"; body="${body//@MODE@/$1}"
  fx_check_script main "$body"
}

# check_runs_count: how many times the fake check ran.
check_runs_count() { if [ -f "$FX/check-ran" ]; then wc -l < "$FX/check-ran" | tr -d ' '; else echo 0; fi; }

# comment_posts: how many comments the run posted on any issue, from the fake GitHub's log.
comment_posts() {
  jq -s '[.[] | select(.method == "POST" and (.path | test("/comments$")))] | length' "$FAKE_GH_LOG" 2>/dev/null \
    || echo 0
}
