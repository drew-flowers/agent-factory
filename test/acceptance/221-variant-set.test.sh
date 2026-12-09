#!/usr/bin/env bash
# #221: Given bench/variants/, then it has these variants:
#   v0: the baseline, with no change.
#   touches: a patch that removes "## Touches" from shape, and env: FACTORY_PARALLEL=3.
#   ste-list: a patch that removes ste's list of what machine-written English does.
#   bare: a second baseline, not a rule. Its env: line sets BENCH_PROMPT (221-bare.test.sh runs it).
# Each patch is applied here to a copy of this checkout's file.
source "$(dirname "$0")/../lib/factory.sh"

dir="$ROOT/bench/variants"
for v in v0 touches ste-list bare; do [ -f "$dir/$v.variant" ] || fail "there is no bench/variants/$v.variant"; done

# patch_of <variant>: the lines after the variant's first rule:, file:, reason: and env: lines.
patch_of() {
  awk 'p { print; next } /^(rule|file|reason|env):/ { next } { p = 1; print }' "$dir/$1.variant"
}
# env_of <variant>: the values of its env: lines, one a line, with surrounding white space removed.
env_of() {
  awk '/^(rule|file|reason|env):/ { if (sub(/^env:/, "")) { gsub(/^[ \t]+|[ \t]+$/, ""); print }; next } { exit }' \
    "$dir/$1.variant"
}
# applied <variant> <path>: print <path> as the variant's patch leaves it, in a copy of the checkout's file.
applied() {
  local c="$FX/copy-$1"
  rm -rf "$c"; mkdir -p "$c/$(dirname "$2")"
  cp "$ROOT/$2" "$c/$2"
  patch_of "$1" > "$FX/$1.patch"
  (cd "$c" && git apply --include="$2" "$FX/$1.patch") > "$OUT" 2>&1 || fail "$1: its patch doesn't apply to $2"
  cat "$c/$2"
}

# v0 changes nothing.
[ -z "$(patch_of v0 | tr -d ' \t\n')" ] || fail "v0 has a patch: $(patch_of v0)"
[ -z "$(env_of v0 | tr -d ' \t\n')" ] || fail "v0 sets values: $(env_of v0)"

# touches removes "## Touches" from shape, and sets FACTORY_PARALLEL=3.
shape=skills/shape/SKILL.md
grep -q '^## Touches' "$ROOT/$shape" || fail "$shape has no '## Touches' line to remove"
after="$(applied touches "$shape")"
! grep -q 'Touches' <<<"$after" || fail "touches leaves Touches in $shape: $(grep -n 'Touches' <<<"$after")"
grep -qxF 'FACTORY_PARALLEL=3' <<<"$(env_of touches)" || fail "touches doesn't set FACTORY_PARALLEL=3: $(env_of touches)"

# ste-list removes the list of what machine-written English does, and keeps the list of what a long session does.
ste=skills/ste/SKILL.md
after="$(applied ste-list "$ste")"
for item in 'What machine-written English does' 'Synonym rotation' 'Hedge stacks' 'Nominalisation' 'Quality claims' \
  'Run-ons' 'Soft phrasal verbs'; do
  grep -qF "$item" "$ROOT/$ste" || fail "$ste has no '$item' to remove"
  ! grep -qF "$item" <<<"$after" || fail "ste-list leaves '$item' in $ste"
done
for item in 'What a long session does' 'Coined labels' 'Overturned statements'; do
  grep -qF "$item" <<<"$after" || fail "ste-list removes '$item' from $ste"
done

# bare is a baseline that sets BENCH_PROMPT.
grep -qE '^BENCH_PROMPT=.' <<<"$(env_of bare)" || fail "bare doesn't set BENCH_PROMPT: $(env_of bare)"
exit 0
