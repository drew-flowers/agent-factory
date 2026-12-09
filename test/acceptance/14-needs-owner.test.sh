#!/usr/bin/env bash
# #14: Given a REST-only gh, when the gate needs the owner, then it adds the factory:needs-human label to the
# issue and posts its comment on the PR.
source "$(dirname "$0")/../lib/factory.sh"
fx_repo main off
fx_pr 3 7
fx_gate 7
expect_status 2
state_is '.issues["3"].labels | map(.name) | index("factory:needs-human")'
state_is '.comments["7"] | map(select(.body | startswith("factory-verdict:") | not)) | length == 1'
state_is '.comments["7"][-1].body | contains("AUTO_MERGE is off")'
state_is '.pulls["7"].merged == false'
