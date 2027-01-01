#!/usr/bin/env bash
# The gate's unrequested rules (#719), past its acceptance tests: which lines of a verdict comment are rules, the
# text of each, and a milestone PR that holds a comment with other rules.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/../acceptance/719-lib.sh"
ur_repo
ur_milestone_pr
fx_state '.comments["20"] = [{id: 7, body: "factory-unrequested-rules: PR #9\n- an earlier rule"}]'

# A CRLF comment, as GitHub's web page writes one. The indented line, the quoted line, the empty lines and "none" with
# white space are no rules.
text=$'  factory-unrequested-rule: indented\n> factory-unrequested-rule: quoted\nfactory-unrequested-rule:\n'
text+=$'factory-unrequested-rule: \t \nfactory-unrequested-rule:  none \n'
text+=$'factory-unrequested-rule:\t  a.md:1: "$HOME `id` %s \\ * [x]": one;;two \t\nfactory-unrequested-rule: b.md:2: "é": x'
ur_verdict "${text//$'\n'/$'\r\n'}"
fx_gate 9
ur_expect_merged
ur_expect_flags 'unrequested rule: a.md:1: "$HOME `id` %s \ * [x]": one,,two' 'unrequested rule: b.md:2: "é": x'
posted="$(jq -r '.comments["20"][1:][].body' "$FAKE_GH_STATE")"
[ "$posted" = $'factory-unrequested-rules: PR #9\n- a.md:1: "$HOME `id` %s \\ * [x]": one;;two\n- b.md:2: "é": x' ] \
  || fail "wrong comment on PR 20: $posted"
exit 0
