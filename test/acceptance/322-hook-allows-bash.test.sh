#!/usr/bin/env bash
# #322: Given an issue branch whose tests are locked, when the Bash tool runs any command, then the hook allows the
# call: rm of a locked test, sed -i on a locked test, > <locked test>, git tag -d acceptance/<N>, and a PR body in a
# heredoc that names a lock.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/322-lib.sh"
fx322_locked
locked="test/acceptance/5.test.sh"
bash_call() { call322 Bash "$(jq -cn --arg c "$1" '{command: $c, description: "a command"}')"; }

# A sanity check: the same branch blocks the Write tool, so the checkout counts as locked.
expect322 2 "Write on the locked test" "$(call322 Write "$(write322 "$WORK/$locked")")"

heredoc="gh api repos/o/r/pulls -f title=t -f body=\"\$(cat <<'BODY'
Closes #5. The lock acceptance/5 holds $locked.
git tag -d acceptance/5
BODY
)\""
long="rm $locked $(printf 'x%.0s' $(seq 1 20000))"
for cmd in "rm $locked" "rm -f $WORK/$locked" "sed -i s/a/b/ $locked" "sed -i '' 's/a/b/' $locked" "> $locked" \
  "echo x > $locked" "git tag -d acceptance/5" "git push origin :refs/tags/acceptance/5" "$heredoc" \
  "cd test/acceptance && rm 5.test.sh" "$long" ""; do
  expect322 0 "Bash: ${cmd:0:200}" "$(bash_call "$cmd")"
done

# Control characters and bytes that aren't UTF-8 in the command.
expect322 0 "Bash with an escape and a NUL" "$(bash_call "$(printf 'rm %s\033[0m\t\001' "$locked")")"
expect322 0 "Bash with a JSON-escaped NUL" "{\"tool_name\":\"Bash\",\"tool_input\":{\"command\":\"rm $locked\\u0000\"},\"cwd\":\"$WORK\"}"
expect322 0 "Bash with bytes that aren't UTF-8" \
  "$(printf '{"tool_name":"Bash","tool_input":{"command":"rm %s \377\376"},"cwd":"%s"}' "$locked" "$WORK")"
exit 0
