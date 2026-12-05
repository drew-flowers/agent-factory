#!/usr/bin/env bash
# #131: A file has two stanzas of the same lines, and H1 adds a line in the first stanza. When H2 adds the same
# line in the second stanza instead, then the gate doesn't carry the verdict over. It refuses because H2 has no
# verdict.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/131-lib.sh"
fx_repo main on
stanzas 3 > "$WORK/users.conf"
# After "home = /srv": line 3 in the first stanza, line 8 in the second.
h1 users.conf 3 'admin = yes'
instead_of_h1
add_line users.conf 8 'admin = yes'
h2
same_short_patch
expect_no_carry
exit 0
