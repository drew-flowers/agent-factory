#!/usr/bin/env bash
# A rule of this repo: report each line of a file under skills/ that names something only this repo has. The plugin
# ships skills/, and an agent reads those files in another project's repo, where this repo's ADRs and docs aren't.
# A line names an ADR by its number, such as "ADR 0030" or "adrs/0030-sized.md", or a file of this repo's docs/,
# such as "docs/specs/evals.md" or "../../docs/specs/evals.md". Between "ADR" and its number, a writer may put
# spaces, hyphens, "#", ":", "_", "/", "No." or "number", or in UTF-8 a no-break or other Unicode space, an en or
# em dash, a minus sign or a numero sign. So "ADR #0030" and "ADR: 0030" name an ADR too. A word that only
# contains "adr", such as "quadrant 2" or "cadre 4", doesn't. docs/README.md and docs/roadmap.md stay, because
# setup.sh installs them in the other project. A folder, such as docs/specs, and a pattern, such as
# docs/specs/<area>.md, name no file. The rule walks skills/ from the checkout's root, and follows no link to a
# folder, so this repo's link .claude/skills is outside it.
# Prints "<file>:<line>: shipped: <the fix>" for each line, once. Exits 0 when it finds nothing, 1 when it finds
# something, and 2 when it can't read a file or a folder under skills/.
# Runs on macOS's bash 3.2.
#   shipped.sh <checkout>
set -u
cd "${1:?usage: shipped.sh <checkout>}" || exit 2
export LC_ALL=C
[ -e skills ] || exit 0

fix="give the reason in the file's own words, or remove the reference: another project has no ADR or docs file of this repo"
sep='[ '$'\t''_:#/-]|[Nn][Oo]\.?|[Nn][Uu][Mm][Bb][Ee][Rr]'
sep="$sep|"$'\xc2\xa0|\xe2\x80[\x80-\x95\xaf]|\xe2\x88\x92|\xe2\x84\x96'
adr='(^|[^A-Za-z0-9_])[Aa][Dd][Rr][Ss]?('"$sep"')*[0-9]+|[Aa][Dd][Rr][Ss]/[0-9]+'
doc='(^|[^A-Za-z0-9_-])docs/([A-Za-z0-9_.-]+/)*[A-Za-z0-9_.-]+\.[A-Za-z0-9]+'

# names <line>: whether <line> names an ADR by its number, or a file of docs/ that setup.sh doesn't install.
names() {
  local rest="$1" m p
  [[ $rest =~ $adr ]] && return 0
  while [[ $rest =~ $doc ]]; do
    m="${BASH_REMATCH[0]}"
    p="docs/${m#*docs/}"
    case "$p" in docs/README.md | docs/roadmap.md) ;; *) return 0 ;; esac
    rest="${rest#*"$m"}"
  done
  return 1
}

list="$(mktemp)" || exit 2
hits="$(mktemp)" || { rm -f "$list"; exit 2; }
trap 'rm -f "$list" "$hits"' EXIT
find skills \( -type f -o -type l \) -print0 > "$list" || { echo "skills: can't read every folder under it" >&2; exit 2; }

found=0
while IFS= read -r -d '' f; do
  if [ -L "$f" ] && [ -d "$f" ]; then continue; fi
  if [ ! -f "$f" ] || [ ! -r "$f" ]; then echo "$f: can't read it" >&2; exit 2; fi
  rc=0; grep -naE -e "$adr" -e "$doc" -- "$f" > "$hits" || rc=$?
  [ "$rc" -le 1 ] || { echo "$f: can't read it" >&2; exit 2; }
  while IFS= read -r line; do
    if names "${line#*:}"; then
      printf '%s:%s: shipped: %s\n' "$f" "${line%%:*}" "$fix"
      found=1
    fi
  done < <(tr -d '\000' < "$hits")
done < <(sort -z < "$list")
exit "$found"
