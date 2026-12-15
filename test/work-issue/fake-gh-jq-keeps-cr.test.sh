#!/usr/bin/env bash
# The fake gh gives the output of --jq as the real gh api --jq does: a CR in a string reaches the caller. A body with
# CRLF line ends keeps each CR, so a test of a script's CR handling runs that handling (#429).
source "$(dirname "$0")/../lib/factory.sh"
printf '%s\n' '{"pulls": {"9": {"number": 9, "body": "a\r\nb\r\n"}}}' > "$FAKE_GH_STATE"
got="$(gh api repos/o/r/pulls/9 --jq '.body'; echo x)"
[ "$got" = $'a\r\nb\r\n\nx' ] || fail "expected the body with each CR, got: $(od -c <<<"$got")"
exit 0
