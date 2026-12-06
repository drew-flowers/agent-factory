#!/usr/bin/env bash
# #178: merge-gate.sh and trunk.sh run on macOS, with its bash 3.2 and BSD tools:
# - no process substitution read by source or ., which reads nothing on bash 3.2: eval "$(...)" instead.
# - no command that macOS or bash 3.2 lacks: the reverse of cat, or the builtins that read lines into an array.
# - no sed whose script holds \r or \n outside $'...': BSD sed reads \r as r.
# - each tr or grep that reads a patch or the check's results runs with LC_ALL=C: BSD tr and grep stop at bytes
#   that aren't valid in the locale's encoding.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/178-lib.sh"
for f in "$GATE" "$TRUNK_SH"; do
  c="$(code "$f")"
  bad="$(grep -E '(^[0-9]+:|[^[:alnum:]_])(source|\.)[[:space:]]+<\(' <<<"$c" || true)"
  [ -z "$bad" ] || fail "$f sources a process substitution: $bad"
  bad="$(grep -E '(^[0-9]+:|[^[:alnum:]_.-])(t[a]c|m[a]pfile|r[e]adarray)([[:space:]]|$|[;|)])' <<<"$c" || true)"
  [ -z "$bad" ] || fail "$f uses a command that macOS or bash 3.2 lacks: $bad"
  bad="$(grep -E '(^[0-9]+:|[^[:alnum:]_.-])sed([[:space:]]+-[[:alnum:]]+)*[[:space:]]+["'"'"'][^"'"'"']*\\[rn]' <<<"$c" || true)"
  [ -z "$bad" ] || fail "$f runs sed with \\r or \\n outside \$'...': $bad"
  bad="$(grep -E '(^[0-9]+:|[^[:alnum:]_.-])(tr|grep)[[:space:]]' <<<"$c" \
    | grep -E "'\\\\000'|\"\\\$results\"|\\\$rdir/clean" | grep -vE 'LC_ALL=C[[:space:]]+(tr|grep)[[:space:]]' || true)"
  [ -z "$bad" ] || fail "$f runs tr or grep on a patch or the results without LC_ALL=C: $bad"
done
exit 0
