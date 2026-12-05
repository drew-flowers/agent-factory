#!/usr/bin/env bash
# decision.sh <issue>: print the owner's decision on an escalated issue (ADR 0022).
# An escalation is a comment on the issue whose body starts with "factory-escalation:". A decision is a comment
# whose body starts with "factory-decision:", from an author with write access: the permission write, maintain or
# admin on the repo. The mark must be the comment's first bytes, so a quote of it, or text before it, doesn't count.
#   exit 0  it printed the body of the newest decision that is later than the issue's newest escalation
#   exit 1  the issue has no escalation, or no such decision; it prints nothing
#   exit 2  it couldn't read the issue's comments or an author's permission from GitHub
# Run it in the repo's clone.
set -u
N="${1:?usage: decision.sh <issue>}"
[[ "$N" =~ ^[0-9]+$ ]] || { echo "decision.sh: not an issue number: $N" >&2; exit 2; }
R="repos/{owner}/{repo}"
err="$(mktemp)" || exit 2
trap 'rm -f "$err"' EXIT
# One line per comment that holds a mark, oldest first, as GitHub lists them: "e" for an escalation, or
# "d <id> <login>" for a decision. A deleted account's comment has no user, so its login is empty.
marks="$(gh api --paginate "$R/issues/$N/comments?per_page=100" --jq '.[]
  | if (.body // "") | startswith("factory-escalation:") then "e"
    elif (.body // "") | startswith("factory-decision:") then "d \(.id) \(.user.login // "")"
    else empty end')" || { echo "decision.sh: can't read the comments on #$N" >&2; exit 2; }
# The decisions after the newest escalation, newest first.
after="$(awk '$1 == "e" {seen = 1; n = 0; next} seen && $1 == "d" {d[++n] = $2 " " $3}
  END {for (i = n; i >= 1; i--) print d[i]}' <<<"$marks")"
while read -r id login; do
  [ -n "$id" ] && [ -n "$login" ] || continue
  if ! perm="$(gh api "$R/collaborators/$login/permission" --jq .permission 2>"$err")"; then
    # GitHub answers 404 for a login that isn't a user it can give a permission to. That author has no access.
    grep -q 'HTTP 404' "$err" || { cat "$err" >&2; echo "decision.sh: can't read the permission of $login" >&2; exit 2; }
    perm=none
  fi
  case "$perm" in
    write | maintain | admin)
      # The x keeps the body's last line breaks, which $(...) would drop.
      body="$(gh api --paginate "$R/issues/$N/comments?per_page=100" --jq ".[] | select(.id == $id) | .body"; echo x)"
      body="${body%x}"
      [ -n "$body" ] || { echo "decision.sh: can't read comment $id on #$N" >&2; exit 2; }
      printf '%s' "$body"
      exit 0 ;;
  esac
done <<<"$after"
exit 1
