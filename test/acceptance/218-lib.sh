# shellcheck shell=bash
# shellcheck disable=SC2034 # STATUS is read by the helpers below.
# For the #218 tests. Source test/lib/factory.sh first.
# The scripts run in the clone $WORK, as /shape and /bug run them. A run's standard output is $FX/stdout, its standard
# error $FX/stderr, and its status STATUS. The fake gh logs each call in $FAKE_GH_LOG.
TOOLS="$ROOT/skills/shape/tools"
QUEUE="$TOOLS/queue.sh"
ISSUE="$TOOLS/issue.sh"
MILESTONE="$TOOLS/milestone.sh"

# repo_218: a repo with the fake gh and no issue, no label and no milestone.
repo_218() {
  fx_repo main off
  fx_state '. + {"milestones": {}}'
}

# in_clone <stdin file> <command> [args...]: run the command in the clone with the file as its standard input.
in_clone() {
  local input="$1"; shift
  STATUS=0
  (cd "$WORK" && "$@") < "$input" > "$FX/stdout" 2> "$FX/stderr" || STATUS=$?
}

# body_of <text>: print the path of a file that holds exactly <text>, with no newline added.
body_of() {
  local f
  f="$(mktemp "$FX/body.XXXXXX")" || fail "mktemp"
  printf '%s' "$1" > "$f"
  echo "$f"
}

# calls: print how many calls the fake gh has had.
calls() { wc -l < "$FAKE_GH_LOG" | tr -d ' '; }

# no_calls: fail unless the fake gh has had no call, so the run created and changed nothing.
no_calls() { [ "$(calls)" = 0 ] || fail "it called GitHub: $(cat "$FAKE_GH_LOG")"; }

# expect <what> <got> <want>
expect() { [ "$2" = "$3" ] || fail "$1: got '$2', wanted '$3'"; }

# expect_status <n>
expect_status() { [ "$STATUS" = "$1" ] || fail "exit status $STATUS, wanted $1 ($(cat "$FX/stderr"))"; }

# n_issues: print how many issues the repo has.
n_issues() { jq '.issues | length' "$FAKE_GH_STATE"; }

# same_text <what> <file> <n> <jq filter>: fail unless the filter's raw result for issue n has the file's bytes.
same_text() {
  local what="$1" want="$2" n="$3" filter="$4"
  jq -j --arg n "$n" ".issues[\$n] | $filter" "$FAKE_GH_STATE" > "$FX/got" || fail "jq"
  cmp -s "$FX/got" "$want" || fail "$what: issue $n has '$(cat "$FX/got")', wanted '$(cat "$want")'"
}

# labels_of <n>: print the issue's label names, sorted, one a line.
labels_of() { jq -r --arg n "$1" '.issues[$n].labels[].name' "$FAKE_GH_STATE" | LC_ALL=C sort; }

# add_issue <n> <state> <title> <label>...: put an issue in the fake's state, with the body "body <n>".
add_issue() {
  local n="$1" state="$2" title="$3" labels
  shift 3
  labels="$(jq -n -c '$ARGS.positional | map({name: .})' --args "$@")"
  fx_state --arg n "$n" --arg s "$state" --arg t "$title" --argjson l "$labels" \
    '.issues[$n] = {number: ($n | tonumber), title: $t, body: ("body " + $n), state: $s, state_reason: null, labels: $l, milestone: null}'
}

# HOSTILE: how many texts hostile prints.
HOSTILE=14
# hostile <k>: print the k-th text that can reach a script as a title, a description or a body, with no newline added.
# Number 7 is only newlines: a body can be that, a title can't.
hostile() {
  case "$1" in
    1) printf '%s' 'plain' ;;
    2) printf '%s' 'He said "hi" and '"'"'bye'"'"'' ;;
    3) printf '%s' '-x --source run -F body=@/etc/passwd' ;;
    4) printf '%s' '--not-an-option' ;;
    5) printf 'two\nlines\n\nand a blank one' ;;
    6) printf 'ends with a newline\n' ;;
    7) printf '\n\n\n' ;;
    8) printf '  padded with spaces\t' ;;
    9) printf '%s' '$(touch /tmp/pwned) `touch /tmp/pwned` ${HOME} \n \\ %s %d' ;;
    10) printf '%s' '@/etc/passwd' ;;
    11) printf '%s' 'null true false 123 [] {} <b>&amp;</b>' ;;
    12) printf '%s' 'Ünïcödé 日本語 🙂 end' ;;
    13) printf 'tab\there\rcr\033esc' ;;
    14) head -c 5000 /dev/zero | tr '\0' 'x' ;;
  esac
}
