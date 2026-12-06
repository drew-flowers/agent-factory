# shellcheck shell=bash
# For the #175 tests: a trunk, main, with a SUPPRESSIONS setting, and a ready PR that adds a suppression.
# Source test/lib/factory.sh first.
# The suppression line of the criteria, built in two parts, so that no line of this file is one.
SUP_LINE="# shellcheck"; SUP_LINE="$SUP_LINE disable=SC2086"

# fx_suppressions [value]: on main, replace any SUPPRESSIONS line in .factory/config with SUPPRESSIONS=<value>,
# exactly as given. With no argument, remove the setting.
fx_suppressions() {
  fx_on main
  local f="$WORK/.factory/config"
  grep -v '^SUPPRESSIONS=' "$f" > "$f.tmp"; mv "$f.tmp" "$f"
  [ $# -eq 0 ] || printf 'SUPPRESSIONS=%s\n' "$1" >> "$f"
  # With no change, as when the config has no SUPPRESSIONS line to remove, there's nothing to commit.
  git -C "$WORK" diff --quiet || fx_commit main "Set SUPPRESSIONS on main"
}

# expect_suppression_reason <file>: <file> has exactly one line "- ..." that names a suppression: it contains
# "suppression" in any case, and it names the file a.sh and the suppression's text.
expect_suppression_reason() {
  local hits
  hits="$(grep -E '^- ' "$1" | grep -i 'suppression')"
  [ -n "$hits" ] || fail "no reason names a suppression"
  [ "$(printf '%s\n' "$hits" | wc -l | tr -d ' ')" = 1 ] || fail "more than one reason names a suppression: $hits"
  grep -qF "a.sh" <<<"$hits" || fail "the suppression reason doesn't name a.sh: $hits"
  grep -qF "shellcheck disable" <<<"$hits" || fail "the suppression reason doesn't name the suppression: $hits"
}

# expect_no_suppression: no line of the gate's output says anything about a suppression.
expect_no_suppression() {
  ! grep -qi 'suppression' "$OUT" || fail "the gate gave a reason about a suppression"
}
