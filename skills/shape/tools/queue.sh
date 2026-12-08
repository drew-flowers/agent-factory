#!/usr/bin/env bash
# queue.sh <command>: the GitHub calls of /shape and /bug on the queue, the open issues labelled
# factory:needs-refinement that wait for /shape. Run it in the repo's clone.
#   new --source <source> [--] "<title>"   create a queue issue: the label, no milestone, and the body from standard
#                                          input, then a last line "factory-source: <source>". It makes the label if
#                                          the repo lacks it, and prints the issue's number. The source is one of:
#                                            run      an agent saw the problem while it built or checked an issue
#                                            probe    an agent tried a way round on purpose
#                                            reading  an agent saw it in the code or the docs
#                                            owner    the owner asked for it, such as the design of a request to /shape
#   list                                   print a line for each open queue issue: its number, its title and its
#                                          source, separated by tabs. The source is the value of the body's last
#                                          "factory-source:" line, or unknown if it has none or an unknown value.
#                                          White space in a title becomes a space, so a title stays on its line.
#   update <N>                             replace the body of open queue issue N with standard input, as it is
#   close <N>                              close open queue issue N as completed
# A title and a body reach GitHub as they are. Bytes that aren't valid UTF-8, and a NUL byte, are refused. After
# "--", every argument is the title, even one that is the name of an option.
#   exit 0  done
#   exit 1  bad arguments, or the issue isn't an open queue issue; nothing was changed
#   exit 2  a call to GitHub failed; it names the call
# Runs on macOS's bash 3.2.
set -u
usage() {
  cat >&2 <<'EOF'
usage: queue.sh new --source <run|probe|reading|owner> [--] <title>   (the body on standard input)
       queue.sh list
       queue.sh update <issue number>   (the body on standard input)
       queue.sh close <issue number>
EOF
  exit 1
}
source "$(dirname "${BASH_SOURCE[0]}")/gh-lib.sh"
LABEL=factory:needs-refinement

# require_queue <N>: refuse unless issue N is open and has the queue's label, and isn't a PR.
require_queue() {
  local ok
  ok="$(get "$R/issues/$1" 'if (.pull_request | not) and .state != "closed" and any(.labels[]?; .name == "'"$LABEL"'")
    then "yes" else "no" end')" || exit 2
  [ "$ok" = yes ] || { echo "$SELF: #$1 isn't an open queue issue" >&2; exit 1; }
}

[ $# -ge 1 ] || usage
cmd="$1"; shift
case "$cmd" in
  new)
    src=""; args=()
    while [ $# -gt 0 ]; do
      case "$1" in
        --source) [ $# -ge 2 ] || usage; src="$2"; shift 2 ;;
        --) shift; break ;;
        *) args+=("$1"); shift ;;
      esac
    done
    args+=("$@")
    [ "${#args[@]}" = 1 ] || usage
    case "$src" in run | probe | reading | owner) ;; *) refuse "--source must be run, probe, reading or owner" ;; esac
    title "${args[0]}"
    stdin_body
    if [ -s "$TMP/body" ] && [ "$(tail -c 1 "$TMP/body" | od -An -tx1 | tr -d ' ')" != 0a ]; then echo >> "$TMP/body"; fi
    echo "factory-source: $src" >> "$TMP/body"
    ensure_label "$LABEL" 5319E7 "Waiting for /shape: not for builders"
    call POST "$R/issues" -f title="${args[0]}" -F body=@- -f "labels[]=$LABEL" --jq .number < "$TMP/body" || exit 2
    ;;
  list)
    [ $# = 0 ] || usage
    get "$R/issues?state=open&labels=$LABEL&per_page=100" '.[]
      | select((.pull_request | not) and any(.labels[]?; .name == "'"$LABEL"'"))
      | ((.body // "") | split("\n") | map(sub("\r$"; "")) | map(select(startswith("factory-source: "))) | last // ""
         | sub("^factory-source: "; "")) as $s
      | "\(.number)\t\(.title | gsub("[[:cntrl:]]"; " "))\t\(if $s | test("^(run|probe|reading|owner)$") then $s else "unknown" end)"' \
      || exit 2
    ;;
  update | close)
    [ $# = 1 ] || usage
    whole "$1" || refuse "the issue number must be a whole number above 0"
    n="$1"
    if [ "$cmd" = update ]; then stdin_body; fi
    require_queue "$n"
    if [ "$cmd" = update ]; then
      call PATCH "$R/issues/$n" -F body=@- --silent < "$TMP/body" || exit 2
    else
      call PATCH "$R/issues/$n" -f state=closed -f state_reason=completed --silent || exit 2
    fi
    ;;
  *) usage ;;
esac
