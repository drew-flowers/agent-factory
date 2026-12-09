#!/usr/bin/env bash
# #93: Given docs/README.md, then it has one line, with a link, for each file in docs/specs and docs/adrs. It has no
# line for a file that doesn't exist. It has the terms from SPEC.md.
# "Each file": each file in those folders whose name doesn't start with a dot, so .gitkeep needs no line. "A line,
# with a link": exactly one line contains the Markdown link target "(specs/<name>)" or "(adrs/<name>)".
# "No line for a file that doesn't exist": every link target in the index that starts with specs/ or adrs/ names a
# file that exists. "The terms": under "## Terms", a line names each of the terms SPEC.md defined: Owner,
# Criterion, Locked tests, Verifier, Check, Gate and Trunk.
source "$(dirname "$0")/../lib/factory.sh"
idx="$ROOT/docs/README.md"
[ -f "$idx" ] || fail "no docs/README.md"
n=0
for dir in specs adrs; do
  for f in "$ROOT/docs/$dir"/*; do
    [ -f "$f" ] || continue
    name="$(basename "$f")"
    case "$name" in .*) continue ;; esac
    n=$((n + 1))
    c="$(grep -cF "($dir/$name)" "$idx" || true)"
    [ "$c" = 1 ] || fail "docs/README.md has $c lines that link $dir/$name, not 1"
  done
done
[ "$n" -gt 0 ] || fail "docs/specs and docs/adrs have no files"
while IFS= read -r target; do
  [ -f "$ROOT/docs/$target" ] || fail "docs/README.md links $target, which doesn't exist"
done < <(grep -oE '\((specs|adrs)/[^)]+\)' "$idx" | tr -d '()')
terms="$(awk '/^## Terms$/{t=1; next} /^## /{t=0} t' "$idx")"
for term in Owner Criterion "Locked tests" Verifier Check Gate Trunk; do
  grep -qiF "$term" <<<"$terms" || fail "the Terms section doesn't name: $term"
done
exit 0
