#!/usr/bin/env bash
# #178: Only the trunk's .factory/config sets DOCS_DIR, SPECS_DIR and ADRS_DIR for the gate, not the caller's shell.
# With no setting in the config and one of them set to elsewhere in the shell, a change to one of the docs under
# that folder is still flagged.
source "$(dirname "$0")/../lib/factory.sh"
for c in DOCS_DIR:docs/README.md DOCS_DIR:docs/roadmap.md SPECS_DIR:docs/specs/area.md ADRS_DIR:docs/adrs/0001-a.md; do
  ( source "$(dirname "$0")/../lib/factory.sh"
    var="${c%%:*}"; path="${c#*:}"
    fx_repo main on
    fx_on main
    grep -vE '^(DOCS_DIR|SPECS_DIR|ADRS_DIR)=' "$WORK/.factory/config" > "$FX/config"
    mv "$FX/config" "$WORK/.factory/config"
    git -C "$WORK" diff --quiet || fx_commit main "No docs settings"
    fx_pr 5 9
    fx_pr_change 5 9 "$path" "Some text."
    (cd "$WORK" && env "$var=elsewhere" bash "$GATE" 9 --dry-run) > "$OUT" 2>&1 || true
    grep -F "touches the docs:" "$OUT" | grep -qF "$path" || fail "the shell's $var changed what the gate flags"
  ) || { echo "in the case: $c" >&2; exit 1; }
done
exit 0
