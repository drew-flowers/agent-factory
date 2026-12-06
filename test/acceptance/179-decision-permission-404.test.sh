#!/usr/bin/env bash
# shellcheck disable=SC2034 # expect_status, from the sourced library, reads STATUS.
# #179: GitHub answers 404 when asked for the permission of a login that isn't a user it can give one to. Given a
# decision from such an author, when `decision.sh <N>` runs, then that author has no write access: the decision
# doesn't count, and it isn't an error. Any other failure to read a permission is: it exits 2.
# A gh in front of the fake gh answers "gh: Not Found (HTTP 404)" for the login ghost's permission, and
# "gh: Server Error (HTTP 500)" for the login broken's. The cases: a decision from ghost after the owner's, which
# then counts; ghost's decision alone, exit 1 and nothing printed; broken's decision alone, exit 2.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/155-lib.sh"
mkdir -p "$FX/179/bin"
cat > "$FX/179/bin/gh" <<GH
#!/usr/bin/env bash
case " \$* " in
  *collaborators/ghost/permission*) echo "gh: Not Found (HTTP 404)" >&2; exit 1 ;;
  *collaborators/broken/permission*) echo "gh: Server Error (HTTP 500)" >&2; exit 1 ;;
esac
exec "$ROOT/test/lib/bin/gh" "\$@"
GH
chmod +x "$FX/179/bin/gh"
export PATH="$FX/179/bin:$PATH"
dec_repo

comment writer 'factory-escalation: which name?'
comment owner 'factory-decision: use the old name.'
comment ghost 'factory-decision: use the new name.'
run_decision
expect_status 0
expect_printed 'factory-decision: use the old name.'

fx_state '.comments["5"] = []'
comment writer 'factory-escalation: which name?'
comment ghost 'factory-decision: use the new name.'
run_decision
expect_status 1
expect_nothing

fx_state '.comments["5"] = []'
comment writer 'factory-escalation: which name?'
comment broken 'factory-decision: use the new name.'
run_decision
expect_status 2
expect_nothing
exit 0
