#!/usr/bin/env bash
# issue.sh <command>: the GitHub calls of /shape and /bug on the issues that builders take. Run it in the repo's clone.
#   new [--milestone <M>] --risk <low|high> [--type bug] [--no-lock] [--light] [--refactor] [--] "<title>"
#                         create an issue with the body from standard input, in milestone M if given, with the labels
#                         factory:ready and risk:<level>. --type bug adds type:bug, and makes that label if the repo
#                         lacks it. --no-lock adds factory:no-lock, for an issue that changes only prose. --light adds
#                         factory:light and factory:no-lock, for an issue that changes only the words of a skill, and
#                         makes the label factory:light if the repo lacks it. --refactor adds factory:refactor, for an
#                         issue that changes structure and no behaviour, and makes that label if the repo lacks it.
#                         It can't go with --no-lock, --light or --type. It prints the issue's number. After "--",
#                         every argument is the title, even one that is the name of an option.
#   edit <N> --risk <low|high>
#                         replace the body of issue N with standard input, as it is, and give the issue the label
#                         factory:ready and the risk label, and no other risk: label. Its other labels stay.
#   move <N> <M>          put issue N in milestone M. Its title, body, labels and state stay.
#   unready <N>           take the label factory:ready off issue N, so no builder takes it
#   replace <N> <M>       comment "Replaced by #M" on issue N, then close it
# A title and a body reach GitHub as they are. Bytes that aren't valid UTF-8, and a NUL byte, are refused.
#   exit 0  done
#   exit 1  bad arguments; nothing was changed
#   exit 2  a call to GitHub failed; it names the call
# Runs on macOS's bash 3.2.
set -u
usage() {
  cat >&2 <<'EOF'
usage: issue.sh new [--milestone <number>] --risk <low|high> [--type bug] [--no-lock] [--light] [--refactor] [--] <title>   (the body on standard input)
       issue.sh edit <issue number> --risk <low|high>   (the body on standard input)
       issue.sh move <issue number> <milestone number>
       issue.sh unready <issue number>
       issue.sh replace <issue number> <new issue number>
EOF
  exit 1
}
source "$(dirname "${BASH_SOURCE[0]}")/check-input.sh"
source "$(dirname "${BASH_SOURCE[0]}")/github-write.sh"
start_checks

# check_risk <risk>: refuse unless it is low or high.
check_risk() { case "$1" in low | high) ;; *) refuse "--risk must be low or high" ;; esac; }

# label_names <N>: print the labels of issue N, one a line.
label_names() { get "$R/issues/$1/labels?per_page=100" '.[].name'; }

[ $# -ge 1 ] || usage
cmd="$1"; shift
case "$cmd" in
  new)
    milestone=""; has_milestone=""; risk=""; type=""; has_type=""; no_lock=""; light=""; refactor=""; args=()
    while [ $# -gt 0 ]; do
      case "$1" in
        --milestone) [ $# -ge 2 ] || usage; milestone="$2"; has_milestone=1; shift 2 ;;
        --risk) [ $# -ge 2 ] || usage; risk="$2"; shift 2 ;;
        --type) [ $# -ge 2 ] || usage; type="$2"; has_type=1; shift 2 ;;
        --no-lock) no_lock=1; shift ;;
        --light) light=1; no_lock=1; shift ;;
        --refactor) refactor=1; shift ;;
        --) shift; break ;;
        *) args+=("$1"); shift ;;
      esac
    done
    args+=("$@")
    [ "${#args[@]}" = 1 ] || usage
    check_risk "$risk"
    if [ -n "$has_milestone" ]; then check_number "$milestone" "--milestone"; fi
    if [ -n "$has_type" ] && [ "$type" != bug ]; then refuse "--type must be bug"; fi
    if [ -n "$refactor" ] && [ -n "$no_lock$has_type" ]; then
      refuse "--refactor can't go with --no-lock, --light or --type bug"
    fi
    check_title "${args[0]}"
    read_body
    fields=(-f "labels[]=factory:ready" -f "labels[]=risk:$risk")
    if [ -n "$has_milestone" ]; then fields+=(-F "milestone=$milestone"); fi
    if [ -n "$no_lock" ]; then fields+=(-f "labels[]=factory:no-lock"); fi
    if [ -n "$light" ]; then
      ensure_label factory:light
      fields+=(-f "labels[]=factory:light")
    fi
    if [ -n "$refactor" ]; then
      ensure_label factory:refactor
      fields+=(-f "labels[]=factory:refactor")
    fi
    if [ "$type" = bug ]; then
      ensure_label type:bug
      fields+=(-f "labels[]=type:bug")
    fi
    call POST "$R/issues" -f title="${args[0]}" -F body=@- "${fields[@]}" --jq .number < "$TMP/body" || exit 2
    ;;
  edit)
    [ $# = 3 ] && [ "$2" = --risk ] || usage
    check_number "$1" "the issue number"
    check_risk "$3"
    n="$1"; risk="$3"
    read_body
    fields=(-f "labels[]=factory:ready" -f "labels[]=risk:$risk")
    names="$(label_names "$n")" || exit 2
    while IFS= read -r name; do
      case "$name" in "" | factory:ready | risk:*) ;; *) fields+=(-f "labels[]=$name") ;; esac
    done <<< "$names"
    call PATCH "$R/issues/$n" -F body=@- "${fields[@]}" --silent < "$TMP/body" || exit 2
    ;;
  move)
    [ $# = 2 ] || usage
    check_number "$1" "the issue number"
    check_number "$2" "the milestone number"
    call PATCH "$R/issues/$1" -F milestone="$2" --silent || exit 2
    ;;
  unready)
    [ $# = 1 ] || usage
    check_number "$1" "the issue number"
    names="$(label_names "$1")" || exit 2
    if printf '%s\n' "$names" | grep -qxF -- factory:ready; then
      call DELETE "$R/issues/$1/labels/factory:ready" --silent || exit 2
    fi
    ;;
  replace)
    [ $# = 2 ] || usage
    check_number "$1" "the issue number"
    check_number "$2" "the new issue number"
    call POST "$R/issues/$1/comments" -f body="Replaced by #$2" --silent || exit 2
    call PATCH "$R/issues/$1" -f state=closed --silent || exit 2
    ;;
  *) usage ;;
esac
