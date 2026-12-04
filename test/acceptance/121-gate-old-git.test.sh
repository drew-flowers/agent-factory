#!/usr/bin/env bash
# #121: Given a git that fails for "git patch-id --verbatim", as a git older than 2.39 does, and a new head that
# is the old head after a rebase, when the gate runs, then it exits 1 with "- no verdict for <new head>: run
# verify-pr". Its output says that a verdict carries over only with git 2.39 or later.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/121-lib.sh"
old_head
moved_base
new_head

# The old git: the real one, but for patch-id --verbatim it prints its usage and exits 129, as git 2.38 does.
FX_REAL_GIT="$(command -v git)"; export FX_REAL_GIT
mkdir "$FX/old-git"
printf '%s\n' '#!/usr/bin/env bash' \
  'case " $* " in *" patch-id "*"--verbatim "*) echo "usage: git patch-id [--stable | --unstable]" >&2; exit 129 ;; esac' \
  'exec "$FX_REAL_GIT" "$@"' > "$FX/old-git/git"
chmod +x "$FX/old-git/git"
PATH="$FX/old-git:$PATH"
git patch-id --verbatim < /dev/null > /dev/null 2>&1 && fail "setup: the old git has patch-id --verbatim"

expect_no_verdict
grep -qiE 'verdict carries over only with git 2\.39 or later' "$OUT" \
  || fail "the output doesn't say that a verdict carries over only with git 2.39 or later"
fx_gate 9 --dry-run
expect_one_refusal "- no verdict for $NEW_HEAD: run verify-pr"
exit 0
