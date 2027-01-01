#!/usr/bin/env bash
# A rule of this repo: report each whole-line comment in a listed file that isn't one of the kinds that ADR 0025
# keeps: the block at the top of the file, the block directly above a shell function, a line that names an ADR,
# or a line that SUPPRESSIONS in .factory/config matches. A line inside a here-document isn't a comment. A YAML
# file has no functions. The list is files=( ) below, one path from the checkout's root a line. A file goes on it
# once it has no other comment. A listed file that isn't there gives no finding.
# Prints "<file>:<line>: comment: <the fix>" for each one. Exits 0 when it finds nothing, 1 when it finds
# something, and 2 when it can't read a listed file or SUPPRESSIONS.
# Runs on macOS's bash 3.2.
#   comments.sh <checkout>
set -u
cd "${1:?usage: comments.sh <checkout>}" || exit 2

files=(
  .claude/hooks/lock-acceptance.sh
  .factory/check.sh
  .factory/rules/bans.sh
  .factory/rules/comments.sh
  .factory/rules/shipped.sh
  .github/workflows/check.yml
  .github/workflows/factory-cleanup.yml
  .github/workflows/factory-lock.yml
  .github/workflows/plugin-version.yml
  skills/audit/tools/audit.sh
  skills/audit/tools/changed_text.py
  skills/audit/tools/reading.py
  skills/check-criteria/tools/build-branch.sh
  skills/lab/templates/gitignore
  skills/lab/tools/check-model.sh
  skills/lab/tools/fetch-tlc.sh
  skills/lab/tools/model-config.sh
  skills/lab/tools/model-form.awk
  skills/lab/tools/setup.sh
  skills/lab/tools/tlc-output.sh
  skills/run-milestone/tools/builder-model.sh
  skills/run-milestone/tools/causes-part.sh
  skills/run-milestone/tools/counts.sh
  skills/run-milestone/tools/escalations-part.sh
  skills/run-milestone/tools/escapes-part.sh
  skills/run-milestone/tools/file-counts.sh
  skills/run-milestone/tools/github-read.sh
  skills/run-milestone/tools/issue-facts.sh
  skills/run-milestone/tools/narrowed-part.sh
  skills/run-milestone/tools/pick-batch.sh
  skills/run-milestone/tools/principle-names.sh
  skills/run-milestone/tools/principles-part.sh
  skills/run-milestone/tools/usage-part.sh
  skills/run-milestone/tools/usage.sh
  skills/shape/tools/check-input.sh
  skills/shape/tools/github-write.sh
  skills/shape/tools/issue.sh
  skills/shape/tools/labels.sh
  skills/shape/tools/milestone.sh
  skills/shape/tools/queue-issue.sh
  skills/shape/tools/queue.sh
  skills/shape/templates/bans
  skills/shape/templates/check.sh
  skills/shape/templates/factory-cleanup.yml
  skills/shape/templates/factory-lock.yml
  skills/shape/templates/gitattributes
  skills/shape/templates/lock-acceptance.sh
  skills/shape/templates/rules/bans.sh
  skills/shape/templates/rules/comments.sh
  skills/shape/templates/rules/file-size.sh
  skills/shape/templates/source-files.sh
  skills/shape/templates/settings.json
  skills/shape/tools/setup.sh
  skills/verify-pr/tools/base-check.sh
  skills/verify-pr/tools/print-rubric.sh
  skills/work-issue/tools/acceptance-tests.sh
  skills/work-issue/tools/check-settings.sh
  skills/work-issue/tools/ci-runs.sh
  skills/work-issue/tools/ci-wait.sh
  skills/work-issue/tools/config.sh
  skills/work-issue/tools/decision.sh
  skills/work-issue/tools/first-lock.sh
  skills/work-issue/tools/gate-after-merge.sh
  skills/work-issue/tools/gate-files.sh
  skills/work-issue/tools/gate-issue.sh
  skills/work-issue/tools/gate-lock.sh
  skills/work-issue/tools/gate-owner.sh
  skills/work-issue/tools/gate-verdict.sh
  skills/work-issue/tools/issue-base.sh
  skills/work-issue/tools/issue-branch.sh
  skills/work-issue/tools/issue-locks.sh
  skills/work-issue/tools/issue-section.sh
  skills/work-issue/tools/land.sh
  skills/work-issue/tools/lock-check.sh
  skills/work-issue/tools/lock-request.sh
  skills/work-issue/tools/lock-tests.sh
  skills/work-issue/tools/merge-gate.sh
  skills/work-issue/tools/trunk.sh
  skills/work-issue/tools/verdict-line.sh
  skills/work-issue/tools/whole-number.sh
)

fix="make a rule a check, point a decision to its ADR, or move an interface to the top of the file or above its function"

sup=""
if [ -f .factory/config ]; then
  sup="$(unset SUPPRESSIONS; . ./.factory/config >/dev/null 2>&1; printf '%s' "${SUPPRESSIONS:-}")"
fi
if [ -n "$sup" ]; then
  printf '' | grep -E -e "$sup" >/dev/null 2>&1
  [ $? -ne 2 ] || { echo ".factory/config: grep -E can't read SUPPRESSIONS: $sup" >&2; exit 2; }
fi

# comments <kind>: the comment lines on stdin that no kind allows, as "<line number>\t<line>". <kind> is sh or
# yaml.
comments() {
  awk -v kind="$1" '
    function flush(   i) { for (i = 0; i < np; i++) print pend[i]; np = 0 }
    function heredocs(s,   off, p, t) {
      off = 0
      while (match(substr(s, off + 1), /<<-?[ \t]*[\\"'\'']?[A-Za-z_][A-Za-z0-9_]*/)) {
        p = off + RSTART
        t = substr(s, p + 2, RLENGTH - 2)
        off = p + RLENGTH - 1
        if (p > 1 && substr(s, p - 1, 1) == "<") continue
        strip[nt] = (substr(t, 1, 1) == "-")
        sub(/^-?[ \t]*[\\"'\'']?/, "", t)
        term[nt++] = t
      }
    }
    BEGIN { top = 1; nt = 0; ht = 0; np = 0 }
    {
      line = $0
      sub(/\r$/, "", line)
      if (ht < nt) {
        t = line
        if (kind == "yaml") sub(/^[ \t]+/, "", t)
        else if (strip[ht]) sub(/^\t+/, "", t)
        if (t == term[ht]) ht++
        next
      }
      if (top) { if (line ~ /^[ \t]*(#.*)?$/) next; top = 0 }
      if (line ~ /^[ \t]*#/) {
        if (line !~ /ADR[ \t-]*[0-9][0-9][0-9][0-9]/) pend[np++] = NR "\t" line
        next
      }
      if (line ~ /^[ \t]*$/) { flush(); next }
      if (kind == "sh" && line ~ /^[ \t]*(function[ \t]+[A-Za-z_][A-Za-z0-9_:.-]*([ \t]*\(\))?|[A-Za-z_][A-Za-z0-9_:.-]*[ \t]*\(\))[ \t]*([{(].*)?$/) np = 0
      else flush()
      heredocs(line)
    }
    END { flush() }'
}

found=0
for f in ${files[@]+"${files[@]}"}; do
  [ -e "$f" ] || continue
  [ -r "$f" ] || { echo "$f: can't read it" >&2; exit 2; }
  case "$f" in *.yml | *.yaml) kind="yaml" ;; *) kind="sh" ;; esac
  while IFS=$'\t' read -r num text; do
    if [ -n "$sup" ] && printf '%s\n' "$text" | grep -qE -e "$sup"; then continue; fi
    printf '%s:%s: comment: %s\n' "$f" "$num" "$fix"
    found=1
  done < <(comments "$kind" < "$f")
done
exit "$found"
