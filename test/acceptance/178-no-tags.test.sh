#!/usr/bin/env bash
# #178: Every git fetch in merge-gate.sh and trunk.sh takes --no-tags, so a clone with remote.origin.tagOpt=--tags
# doesn't also fetch every tag, which fails when the clone has a tag at another commit than origin's (#125).
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/178-lib.sh"
for f in "$GATE" "$TRUNK_SH"; do
  fetches="$(code "$f" | grep -E '(^[0-9]+:|[^[:alnum:]_./-])git[[:space:]]([^|;&]*[[:space:]])?fetch([[:space:]]|$)' || true)"
  [ -n "$fetches" ] || fail "$f has no git fetch"
  bad="$(printf '%s\n' "$fetches" | grep -vE '[[:space:]]--no-tags([[:space:]]|$)' || true)"
  [ -z "$bad" ] || fail "a git fetch in $f without --no-tags: $bad"
done
exit 0
