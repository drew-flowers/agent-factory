# shellcheck shell=bash
# For the #666 tests: bugs with escape lines, and the list of verifier escapes in counts.sh's "## Counts" section.
# Source test/lib/factory.sh and 183-lib.sh first.

# e_issue <issue> <milestone|null> <open|closed> <body> [label...]: an issue with this body, these labels and its URL.
e_issue() {
  local n="$1" m="$2" st="$3" body="$4"
  shift 4
  m_issue "$n" "$m"
  fx_state --arg n "$n" --arg st "$st" --arg b "$body" --arg u "$(e_url "$n")" \
    --argjson l "$(jq -n -c '$ARGS.positional | map({name: .})' --args "$@")" \
    '.issues[$n] += {state: $st, body: $b, html_url: $u, labels: $l}'
}

e_url() { echo "https://github.com/o/r/issues/$1"; }

# e_line <PR> <pass|human> <yes|no> <broken issue>: an escape line.
e_line() { echo "factory-escape: #$1 $SHA verdict=$2 noted=$3 breaks=#$4"; }

# counts_section: the lines of the output's "## Counts" section, without CRs.
counts_section() {
  awk '{ sub(/\r$/, "") } /^## / { ins = ($0 ~ /^## Counts[ \t]*$/); next } ins' "$OUT"
}

# escapes_block: the line "Verifier escapes: ..." and the list items below it, without blank lines.
escapes_block() {
  counts_section | awk '!at && /^Verifier escapes:/ { at = 1; print; next } !at { next }
    /^[ \t]*$/ { next } /^- / { print; next } { exit }'
}

# expect_escapes <line>...: the block is exactly these lines.
expect_escapes() {
  local want got
  want="$(printf '%s\n' "$@")"
  got="$(escapes_block)"
  [ "$got" = "$want" ] || fail "the escapes are:
$got
expected:
$want"
}
