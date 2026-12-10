# shellcheck shell=bash
# For the #218 and #219 tests: helpers that make the same checks as those of 218-lib.sh, with fewer programs
# started. Source test/lib/factory.sh and 218-lib.sh first: this file replaces body_of, no_calls and same_text.

# body_of <text>: print the path of a file that holds exactly <text>, with no newline added. The file is the same
# for each call, so the caller uses it before the next call. A body that a test keeps for later goes in its own file.
body_of() {
  printf '%s' "$1" > "$FX/body"
  echo "$FX/body"
}

# no_calls: fail unless the fake gh has had no call, so the run created and changed nothing. The fake gh logs a
# line for each call, so an empty log is no call.
no_calls() { [ ! -s "$FAKE_GH_LOG" ] || fail "it called GitHub: $(cat "$FAKE_GH_LOG")"; }

# read_file <var> <file>: set <var> to the bytes of <file>, trailing newlines included.
read_file() { IFS= read -r -d '' "$1" < "$2" || true; }

# same_text <what> <file> <n> <jq filter>: fail unless the filter's raw result for issue n has the file's bytes.
same_text() {
  local what="$1" want got
  read_file want "$2"
  got="$(jq -j --arg n "$3" ".issues[\$n] | $4" "$FAKE_GH_STATE" && printf x)" || fail "jq"
  got="${got%x}"
  [ "$got" = "$want" ] || fail "$what: issue $3 has '$got', wanted '$want'"
}

# labels_csv <n>: print the issue's label names, sorted, each followed by a comma, on one line: what
# "labels_of <n> | tr '\n' ," prints.
labels_csv() { jq -j --arg n "$1" '[.issues[$n].labels[].name] | sort | map(. + ",") | join("")' "$FAKE_GH_STATE"; }
