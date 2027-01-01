# shellcheck shell=bash
# The reasons that send a PR to the owner, and the flags of the milestone review. merge-gate.sh sources it. Runs on
# macOS's bash 3.2.
# Its first command names the variables that it shares with merge-gate.sh, which shellcheck can't follow.

: "${base-}" "${head-}" "${kind-}" "${labels-}" "${n-}" "${rules-}" "${trunk-}"

# owner_reason_<kind>: the reason that an issue of the kind sends its PR to the owner, when the kind gives one.
owner_reason_locked() { :; }
owner_reason_prose() { add_owner_reason "issue #$n has no locked tests"; }
owner_reason_refactor() { add_owner_reason "issue #$n is a refactor with no lock of its own"; }

# suppressions <file>: each line that the PR adds to <file> and that matches SUPPRESSIONS, as
# "<file>:<line number>: <text>; ". SUPPRESSIONS matches in the caller's locale. A CR at the end of a line doesn't
# count, and a line that isn't valid UTF-8 is still text.
suppressions() {
  local added
  added="$(mktemp)" || return
  git --literal-pathspecs diff --no-renames --no-color -U0 "origin/$base...$head" -- "$1" \
    | LC_ALL=C awk '/^@@ / { split($3, a, ","); n = substr(a[1], 2) + 0; h = 1; next }
           h && /^\+/ { sub(/\r$/, ""); print n "\t" substr($0, 2); n++ }' > "$added"
  LC_ALL=C cut -f2- "$added" | grep -anE -- "$SUPPRESSIONS" | LC_ALL=C cut -d: -f1 \
    | LC_ALL=C awk -F'\t' -v f="$1" 'NR == FNR { hit[$1] = 1; next }
                            hit[FNR] { printf "%s:%s: %s; ", f, $1, substr($0, length($1) + 2) }' - "$added"
  rm -f "$added"
}

# one_flag <text>: <text> as one flag, with each ";" as ",", so that the factory-flags: comment, which joins the flags
# with "; ", gives back one flag for it. Bytes that aren't valid UTF-8 pass as they are.
one_flag() { local LC_ALL=C; printf '%s' "${1//;/,}"; }

# owner_rules: ask for each rule that sends a PR to the owner, or into a milestone branch flags it. Reads $labels.
# A risk:high issue: a reason for each line of its "## Risk" section, or one that says it names no reason. It gets no
# reason that it isn't risk:low.
# A file renamed away counts under its old name.
# The docs: the specs, the ADRs, the index and the roadmap.
# Suppressions: lines that the PR adds, not removes, that match SUPPRESSIONS, a regex for a line that silences a
# tool. An empty SUPPRESSIONS turns the rule off.
# Markdown outside DOCS_DIR and EVALS_DIR: .md files that the PR adds, so a file it moves counts under its new path.
# A changed file doesn't count, and nor does one that already has a reason as a protected path or one of the docs.
# The kind of the issue: owner_reason_<kind> gives its reason. Reads $kind.
# A regex setting that grep -E can't read: PROTECTED or SUPPRESSIONS, when it isn't empty.
# Unrequested rules: a reason for each one in $rules, which is one flag.
owner_rules() {
  local hit="" docs="" sups="" mds="" f s rc body reasons line
  for s in "PROTECTED=${PROTECTED:-}" "SUPPRESSIONS=${SUPPRESSIONS:-}"; do
    [ -n "${s#*=}" ] || continue
    rc=0; grep -qE -- "${s#*=}" < /dev/null 2> /dev/null || rc=$?
    [ "$rc" != 2 ] || add_owner_reason "${s%%=*} in .factory/config isn't a regex that grep -E can read: ${s#*=}"
  done
  if [ -n "$n" ]; then
    [ "$base" != "$trunk" ] || [ "$AUTO_MERGE" = on ] || add_owner_reason "AUTO_MERGE is off"
    if grep -qx 'risk:high' <<<"$labels"; then
      body="$(issue_section Risk)" || exit 1
      reasons=0
      while IFS= read -r line; do
        add_owner_reason "issue #$n is risk:high: $line"; reasons=1
      done < <(risk_lines <<<"$body")
      [ "$reasons" = 1 ] || add_owner_reason "issue #$n is risk:high and names no reason"
    else
      grep -qx 'risk:low' <<<"$labels" || add_owner_reason "issue #$n isn't risk:low"
    fi
    "owner_reason_$kind"
  fi
  docs_dir_defaults
  while IFS= read -r -d '' f; do
    ! grep -qE -- "$PROTECTED" <<<"$f" || hit="$hit$f "
    case "$f" in
      "${SPECS_DIR%/}"/* | "${ADRS_DIR%/}"/* | "${DOCS_DIR%/}/README.md" | "${DOCS_DIR%/}/roadmap.md") docs="$docs$f " ;;
    esac
    [ -z "${SUPPRESSIONS:-}" ] || sups="$sups$(suppressions "$f")"
  done < <(git diff --no-renames --name-only -z "origin/$base...$head")
  [ -z "$hit" ] || add_owner_reason "touches protected paths: $hit"
  [ -z "$docs" ] || add_owner_reason "touches the docs: $docs"
  [ -z "$sups" ] || add_owner_reason "adds suppressions, lines that match SUPPRESSIONS: ${sups%; }"
  while IFS= read -r -d '' f; do
    ! grep -qE -- "$PROTECTED" <<<"$f" || continue
    case "$f" in
      "${DOCS_DIR%/}"/* | "${SPECS_DIR%/}"/* | "${ADRS_DIR%/}"/* | "${EVALS_DIR%/}"/*) ;;
      *.md) mds="$mds$f " ;;
    esac
  done < <(git diff --no-renames --diff-filter=A --name-only -z "origin/$base...$head")
  [ -z "$mds" ] \
    || add_owner_reason "adds Markdown files outside DOCS_DIR ($DOCS_DIR) and EVALS_DIR ($EVALS_DIR): ${mds% }"
  for line in ${rules[@]+"${rules[@]}"}; do add_owner_reason "unrequested rule: $(one_flag "$line")"; done
}

# milestone_flags: set flags to the flags for the milestone review, and empty $human. Into a milestone branch, they
# are the rules in $human, then each line of the PR body that starts with "factory-choice:", in the order of the
# body. Each such line loses a CR at its end, and is one flag. Into the trunk there are none: a factory-choice: line sends
# nothing to the owner. Nor are there any for a PR that only the owner merges, as $owner_only says: its reasons stay
# in $human. Bytes that aren't valid UTF-8 pass as they are.
milestone_flags() {
  local body line
  flags=()
  [ "$base" != "$trunk" ] && [ -z "$owner_only" ] || return 0
  if [ ${#human[@]} -gt 0 ]; then flags=("${human[@]}"); fi
  human=()
  body="$(pr_field '.body // ""')" || { echo "can't read the body of PR $PR" >&2; exit 1; }
  while IFS= read -r line; do
    flags+=("$(one_flag "$line")")
  done < <(LC_ALL=C awk '{ sub(/\r$/, "") } /^factory-choice:/' <<<"$body")
}
