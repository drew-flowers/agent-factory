#!/usr/bin/env bash
# #221: Given bench/variants/, then each variant is a file <name>.variant. Its first lines are rule:, file:, reason:
# and env: lines. A patch follows them, which may be empty. reason: names an ADR, or says "no recorded reason".
# Here: rule:, file: and reason: come once each and env: at least once, before any other line. The patch is what
# follows: nothing, or a patch that git apply reads and that applies to this checkout.
source "$(dirname "$0")/../lib/factory.sh"

dir="$ROOT/bench/variants"
[ -d "$dir" ] || fail "there is no bench/variants/"
n=0
for f in "$dir"/* "$dir"/.[!.]*; do
  [ -e "$f" ] || [ -L "$f" ] || continue
  name="${f##*/}"
  [[ "$name" =~ ^[A-Za-z0-9][A-Za-z0-9_-]*\.variant$ ]] || fail "bench/variants/$name isn't named <name>.variant"
  { [ -f "$f" ] && [ ! -L "$f" ]; } || fail "bench/variants/$name isn't a file"
  n=$((n + 1))
  head_lines=0; rule=0; file=0; reason=0; env=0
  while IFS= read -r line; do
    case "$line" in
      rule:*) rule=$((rule + 1)) ;;
      file:*) file=$((file + 1)) ;;
      reason:*) reason=$((reason + 1))
        r="${line#reason:}"
        grep -qE 'ADR[ -]?[0-9]{4}|adrs/[0-9]{4}-' <<<"$r" || grep -qiF 'no recorded reason' <<<"$r" \
          || fail "$name: reason: names no ADR and doesn't say \"no recorded reason\": $line" ;;
      env:*) env=$((env + 1)) ;;
      *) break ;;
    esac
    head_lines=$((head_lines + 1))
  done < "$f"
  [ "$rule" = 1 ] && [ "$file" = 1 ] && [ "$reason" = 1 ] && [ "$env" -ge 1 ] \
    || fail "$name: its first lines must be one rule:, one file:, one reason: and env: lines; got rule $rule, file $file, reason $reason, env $env"
  patch="$(tail -n +$((head_lines + 1)) "$f")"
  if [ -n "$patch" ]; then
    grep -qE '^diff --git |^--- ' <<<"$patch" || fail "$name: what follows the env: lines isn't a patch: $patch"
    git -C "$ROOT" apply --check - <<<"$patch" 2>"$OUT" || fail "$name: its patch doesn't apply to this checkout"
  fi
done
[ "$n" -ge 1 ] || fail "bench/variants/ has no variants"
exit 0
