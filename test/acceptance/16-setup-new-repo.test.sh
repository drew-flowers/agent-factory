#!/usr/bin/env bash
# shellcheck disable=SC2034 # expect_status, from the sourced library, reads STATUS.
# #16, #91, #94, #104, #172, #215, #228: Given a new repo, when setup.sh runs, then it installs the factory. setup.sh
# runs once, and each check below reads what that one run left.
# #16: the "## Factory" section that it adds to CLAUDE.md contains the word trunk, BASE_BRANCH and trunk.sh. The word
# trunk counts only outside trunk.sh. .factory/config has a line for BASE_BRANCH that is a comment: a shell that
# sources the file has no BASE_BRANCH set. The comment lines just above the BASE_BRANCH line contain the words
# "default branch", in any case and across a line break. The BASE_BRANCH line is the setting, commented out or not.
# #91: it creates docs/README.md, docs/roadmap.md, docs/specs/.gitkeep and docs/adrs/.gitkeep. docs/README.md has the
# headings "## Specs", "## ADRs" and "## Terms". docs/roadmap.md has the heading "## Roadmap". "Has the heading": a
# line that is exactly the heading.
# #94: it creates the label factory:needs-refinement, and not factory:draft.
# #104: the first line of the new CLAUDE.md is "## Factory".
# #172: the repo has an executable .factory/rules/bans.sh that is the same as skills/shape/templates/rules/bans.sh,
# and an empty .factory/bans. "Empty": no bytes.
# #215: the repo has a REVIEW.md that is the same as skills/shape/templates/REVIEW.md. "The repo has": at the root of
# the repo that setup.sh was given. "The same": byte for byte.
# #228: the repo has the label factory:no-lock, and .factory/config names EVALS_DIR. "Names": a line of the config
# has the word EVALS_DIR.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/215-lib.sh"
[ -s "$TEMPLATE" ] || fail "no skills/shape/templates/REVIEW.md, or it's empty"
fx_new_repo
[ ! -e "$WORK/CLAUDE.md" ] || fail "the repo has a CLAUDE.md before setup.sh runs"
fx_setup
expect_status 0

# #104 and #16: CLAUDE.md.
[ -f "$WORK/CLAUDE.md" ] || fail "setup.sh didn't write CLAUDE.md"
first="$(head -n 1 "$WORK/CLAUDE.md")"
[ "$first" = "## Factory" ] || fail "the first line of CLAUDE.md is '$first', not '## Factory'"
section="$(tr -d '\r' < "$WORK/CLAUDE.md" | awk '/^## Factory[[:space:]]*$/ { f = 1; print; next } f && /^## / { exit } f')"
[ -n "$section" ] || fail "CLAUDE.md has no ## Factory section"
sed 's/trunk\.sh//g' <<<"$section" | grep -qiw trunk || fail "the Factory section doesn't use the word trunk"
grep -qw BASE_BRANCH <<<"$section" || fail "the Factory section doesn't name BASE_BRANCH"
grep -qF trunk.sh <<<"$section" || fail "the Factory section doesn't name trunk.sh"

# #16 and #228: .factory/config.
cfg="$WORK/.factory/config"
[ -f "$cfg" ] || fail "setup.sh made no .factory/config"
grep -qE '^[[:space:]]*#[[:space:]]*BASE_BRANCH=' "$cfg" || fail "no comment line for BASE_BRANCH in .factory/config"
env -u BASE_BRANCH bash -c 'source "$1" >/dev/null 2>&1; [ -z "${BASE_BRANCH+set}" ]' _ "$cfg" \
  || fail "sourcing .factory/config sets BASE_BRANCH"
n="$(grep -nE '^[[:space:]]*#?[[:space:]]*BASE_BRANCH=' "$cfg" | head -1 | cut -d: -f1)"
[ -n "$n" ] || fail "no BASE_BRANCH line in .factory/config"
# The comment lines straight above it, up to the first line that isn't a comment.
above="$(head -n "$((n - 1))" "$cfg" | awk '{ l[NR] = $0 } END { for (i = NR; i > 0 && l[i] ~ /^[[:space:]]*#/; i--) ; for (i++; i <= NR; i++) print l[i] }')"
[ -n "$above" ] || fail "no comment lines just above the BASE_BRANCH line"
tr '\r\n' '  ' <<<"$above" | sed 's/#/ /g' | grep -qiE '(^|[^[:alnum:]_])default[[:space:]]+branch' \
  || fail "the comments just above BASE_BRANCH don't say default branch: $above"
grep -qw 'EVALS_DIR' "$cfg" || fail ".factory/config doesn't name EVALS_DIR"

# #91: the docs.
for f in docs/README.md docs/roadmap.md docs/specs/.gitkeep docs/adrs/.gitkeep; do
  [ -f "$WORK/$f" ] || fail "setup.sh didn't create $f"
done
for h in "## Specs" "## ADRs" "## Terms"; do
  grep -qxF "$h" "$WORK/docs/README.md" || fail "docs/README.md has no heading: $h"
done
grep -qxF "## Roadmap" "$WORK/docs/roadmap.md" || fail "docs/roadmap.md has no heading: ## Roadmap"

# #172: the bans rule and its list.
[ -f "$WORK/.factory/rules/bans.sh" ] || fail "setup.sh didn't add .factory/rules/bans.sh"
[ -x "$WORK/.factory/rules/bans.sh" ] || fail ".factory/rules/bans.sh isn't executable"
cmp -s "$WORK/.factory/rules/bans.sh" "$ROOT/skills/shape/templates/rules/bans.sh" \
  || fail ".factory/rules/bans.sh isn't the same as skills/shape/templates/rules/bans.sh"
[ -f "$WORK/.factory/bans" ] || fail "setup.sh didn't add .factory/bans"
[ ! -s "$WORK/.factory/bans" ] || fail ".factory/bans isn't empty"

# #215: REVIEW.md.
[ -f "$WORK/REVIEW.md" ] || fail "setup.sh didn't add REVIEW.md at the repo's root"
cmp -s "$WORK/REVIEW.md" "$TEMPLATE" || fail "REVIEW.md isn't the same as skills/shape/templates/REVIEW.md"

# #94 and #228: the labels.
state_is '.labels["factory:needs-refinement"].name == "factory:needs-refinement"'
state_is '.labels["factory:draft"] == null'
state_is '.labels["factory:no-lock"].name == "factory:no-lock"'
exit 0
