# shellcheck shell=bash
# For the tests of the jobs' if: of the lock and clean-up workflows (#181): a table of events, and whether GitHub
# starts the jobs for each. Source test/lib/factory.sh, then test/acceptance/181-lib.sh, first.
# The events are judged with job_if's own reading of the if:, from 181-lib.sh, in one python3 run for the table.

IF_ROWS=()

# if_row <true|false>: add a row: for the event in $FX/event.json, job_if gives <true|false> for each job.
if_row() {
  local ev="$FX/if-event-$((${#IF_ROWS[@]} / 2)).json"
  printf '%s\n' "$(< "$FX/event.json")" > "$ev" || fail "can't keep the event"
  IF_ROWS+=("$ev" "$1")
}

# run_if_rows <workflow>: judge each row added since the last run_if_rows against <workflow>, and fail at the first
# row whose jobs don't all give the row's answer.
run_if_rows() {
  local res i line got=() bad=()
  [ ${#IF_ROWS[@]} -gt 0 ] || fail "no rows to judge"
  awk "/<<'PY'/ { on = 1; next } /^PY\$/ { on = 0 } on" "$ROOT/test/acceptance/181-lib.sh" > "$FX/job-if.py"
  grep -q 'for name, job in' "$FX/job-if.py" || fail "can't find job_if's python in 181-lib.sh"
  wf_json "$1" > "$FX/job-if.json"
  res="$(python3 - "$FX/job-if.py" "$FX/job-if.json" "${IF_ROWS[@]}" <<'PY'
import contextlib, io, sys
prog, wf, rows = sys.argv[1], sys.argv[2], sys.argv[3:]
code = compile(open(prog).read(), prog, "exec")
for k in range(0, len(rows), 2):
    out = io.StringIO()
    sys.argv = ["job_if", wf, rows[k]]
    try:
        with contextlib.redirect_stdout(out):
            exec(code, {"__name__": "__main__"})
    except SystemExit as e:
        if e.code not in (None, 0):
            sys.exit("can't judge the if: of the jobs for %s: %s" % (rows[k], e.code))
    for line in out.getvalue().splitlines():
        print("%d %s" % (k // 2, line))
PY
)" || fail "can't judge the if: of the jobs of $1"
  while read -r i line; do [ -n "$i" ] || continue; got[i]+="$line"$'\n'; [ "${line##* }" = "${IF_ROWS[2 * i + 1]}" ] || bad[i]=1; done <<<"$res"
  for ((i = 0; i < ${#IF_ROWS[@]} / 2; i++)); do
    [ -n "${got[i]-}" ] || fail "$1 has no job"
    [ -z "${bad[i]-}" ] || fail "$1: expected each job to be ${IF_ROWS[2 * i + 1]} for $(cat "${IF_ROWS[2 * i]}"), got: ${got[i]%$'\n'}"
  done
  IF_ROWS=()
}
