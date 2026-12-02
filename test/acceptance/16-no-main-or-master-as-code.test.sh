#!/usr/bin/env bash
# #16: No line in the checked files names the branch main or master as code. A line that contains the word
# develop is an exception. The checked files: every SKILL.md, every file in a templates/ folder, every shell
# script in a tools/ folder, and README.md. In a Markdown file, code is inside backticks or a fenced block;
# in any other file, it's the whole line, comments included.
source "$(dirname "$0")/../lib/factory.sh"
cd "$ROOT" || fail "cd $ROOT"
is_checked() {
  case "$1" in
    README.md|SKILL.md|*/SKILL.md|templates/*|*/templates/*|tools/*.sh|*/tools/*.sh) return 0 ;;
  esac
  # A shell script in a tools/ folder needn't end in .sh.
  case "$1" in tools/*|*/tools/*) head -1 "$1" | grep -qE '^#!.*\b(ba|z|da|k)?sh\b' ;; *) return 1 ;; esac
}
files=()
while IFS= read -r f; do
  [ -f "$f" ] && is_checked "$f" && files+=("$f")
done < <(git ls-files -co --exclude-standard)
# Make sure the list isn't empty by mistake.
for must in README.md skills/work-issue/SKILL.md skills/shape/templates/config skills/shape/templates/CLAUDE-factory.md \
            skills/work-issue/tools/merge-gate.sh skills/shape/tools/setup.sh; do
  printf '%s\n' "${files[@]}" | grep -qxF "$must" || fail "the checked files don't include $must"
done

found=()
for f in "${files[@]}"; do
  case "$f" in
    *.md) hits="$(md_code "$f" | awk -F'\t' '{ n = $1; sub(/^[^\t]*\t/, ""); print n "\t" $0 }')" ;;
    *) hits="$(awk '{ print NR "\t" $0 }' "$f")" ;;
  esac
  last=""
  while IFS=$'\t' read -r n code; do
    [ -n "$n" ] && [ "$n" != "$last" ] || continue
    grep -qwE 'main|master' <<<"$code" || continue
    sed -n "${n}p" "$f" | grep -qw develop && continue
    found+=("$f:$n: $(sed -n "${n}p" "$f")"); last="$n"
  done <<<"$hits"
done
[ ${#found[@]} -eq 0 ] || fail "lines name main or master as code:
$(printf '%s\n' "${found[@]}")"
