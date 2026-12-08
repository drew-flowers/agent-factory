#!/usr/bin/env bash
# #277: With no FACTORY_AUDIT_MODEL, audit.sh asks claude for Haiku. With FACTORY_AUDIT_MODEL=<model>, it asks
# for <model>, whole, even with a space or a leading dash in it.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/277-lib.sh"
fx_text skill.md 'Run the check.'
fx_answer none
audit_run skill.md
expect_status 0
m="$(claude_arg_after --model)" || fail "claude had no --model argument"
[ "$m" = haiku ] || fail "expected --model haiku, got --model '$m'"
for want in claude-opus-5-5 'my model' -m sonnet; do
  FACTORY_AUDIT_MODEL="$want" audit_run skill.md
  expect_status 0
  m="$(claude_arg_after --model)" || fail "FACTORY_AUDIT_MODEL='$want': claude had no --model argument"
  [ "$m" = "$want" ] || fail "FACTORY_AUDIT_MODEL='$want': got --model '$m'"
done
exit 0
