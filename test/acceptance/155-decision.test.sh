#!/usr/bin/env bash
# shellcheck disable=SC2034 # expect_status, from the sourced library, reads STATUS.
# #155, #179: Given the comments on an issue, when `decision.sh <N>` runs, then it prints the decision that counts,
# or exits 1 when none does:
# - #155: an escalation, then a later decision from an author with write access: it prints the decision's body and
#   exits 0. "Write access": each of write, maintain and admin. "The decision's body": all of it, byte for byte, with
#   the mark, its line breaks, white space, quotes, backslashes, $ and non-ASCII text, and a line that starts with
#   "factory-escalation:" inside it. The issue has more comments than one page of 100 holds, before the escalation
#   and between it and the decision.
# - #155: two decisions after the newest escalation: it prints the newer decision. Both decisions are from authors
#   with write access. The variants: the same author or two; an older escalation, with a decision of its own,
#   before the newest one; a plain comment after the newer decision; the two decisions on different pages of 100
#   comments. "Prints the newer decision": its body exactly, and it exits 0.
# - #155: the only decision is older than the newest escalation: it prints nothing and exits 1. The decision is from
#   the owner, with write access. The variants: the decision comes before the issue's only escalation; it answers
#   an older escalation, and a new escalation follows it; the new escalation is on a later page of 100 comments
#   than the decision.
# - #155: no escalation: it exits 1. The variants: no comments; plain comments; a decision from the owner, with
#   write access, and no escalation before it; and comments that hold the escalation mark but don't start with it
#   (white space, a quote, another case, text before it, the mark further down), each followed by a decision from
#   the owner.
# - #155: an escalation and a later decision from an author with the permission `read` or `none`: it exits 1. The
#   authors: reader (read), stranger (none: the fake GitHub doesn't know the login), triager (triage, which isn't
#   write access either), and a deleted account, whose comment has no user.
# - #179: a decision whose body ends with line breaks: it prints the body with all of them. The bodies end with one
#   LF, three LFs, a tab between two LFs and one more, and a line of spaces after an LF. "Prints the body": exactly,
#   or with one newline after it, as the #155 cases read it.
# - #179: GitHub answers 404 when asked for the permission of a login that isn't a user it can give one to. Given a
#   decision from such an author, that author has no write access: the decision doesn't count, and it isn't an
#   error. Any other failure to read a permission is: it exits 2. A gh in front of the fake gh answers
#   "gh: Not Found (HTTP 404)" for the login ghost's permission, and "gh: Server Error (HTTP 500)" for the login
#   broken's. The cases: a decision from ghost after the owner's, which then counts; ghost's decision alone, exit 1
#   and nothing printed; broken's decision alone, exit 2.
# decision.sh reads only the fake GitHub, so the fixture is the fake GitHub's state, with no repo: open issue 5, and
# the logins of 155-lib.sh.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/155-lib.sh"
mkdir -p "$WORK" || fail "mkdir $WORK"
: > "$FAKE_GH_LOG"
CASE=()

# say <login> <body>: the case's next comment on issue 5 is by <login>, and its body is exactly <body>. Its id is
# 1000 and the number of comments before it, as 155-lib.sh's comment gives.
say() { CASE+=("$1" "$2"); }

# filler <n> <first id> <word> <login>: the case's next comments are <n> plain comments by <login>, "<word> 0" and
# on, with ids from <first id> on.
filler() { CASE+=("*filler" "$*"); }

# deleted <body>: the case's next comment is from a deleted account: it has no user. Its id is 1999.
deleted() { CASE+=("*deleted" "$1"); }

# no_comments: the case has no comments yet.
no_comments() { CASE=(); }

# decide: the fake GitHub has open issue 5 with the case's comments, and the logins of 155-lib.sh. Then run
# decision.sh as run_decision does.
decide() {
  jq -n --args '$ARGS.positional as $a
    | reduce range(0; $a | length; 2) as $i ([];
        if $a[$i] == "*filler" then
          ($a[$i + 1] | split(" ")) as [$n, $id, $w, $u]
          | . + [range($n | tonumber) | {id: (($id | tonumber) + .), body: "\($w) \(.)", user: {login: $u}}]
        elif $a[$i] == "*deleted" then . + [{id: 1999, body: $a[$i + 1], user: null}]
        else . + [{id: (1000 + length), body: $a[$i + 1], user: {login: $a[$i]}}] end)
    | {pulls: {}, labels: {}, comments: {"5": .},
       issues: {"5": {number: 5, title: "Issue 5", body: "", state: "open", labels: [{name: "factory:needs-human"}],
                      milestone: null}},
       permissions: {builder: "write", owner: "admin", maintainer: "maintain", writer: "write", triager: "triage",
                     reader: "read"}}' ${CASE[@]+"${CASE[@]}"} > "$FAKE_GH_STATE" || fail "can't write the comments"
  run_decision
}

body=$'factory-decision: build it with a flag.\n\n  Keep `--old` working; don\'t "break" it.\n\tA tab, a \\ and $HOME stay.\nfactory-escalation: this line is quoted, not an escalation.\nCaf\xc3\xa9 \xe2\x9c\x93   '
# The author, the comments before the escalation, and the comments between it and the decision.
while read -r who before between; do
  no_comments
  say writer "The builder starts."
  filler "$before" 2000 note writer
  say writer $'factory-escalation: the criteria contradict each other.\nWhich one wins?'
  filler "$between" 5000 later reader
  say "$who" "$body"
  decide
  [ "$STATUS" = 0 ] \
    || fail "with the author $who, $before comments before the escalation and $between after it: exit $STATUS"
  expect_printed "$body"
done <<'VARIANTS'
owner 0 0
maintainer 0 0
writer 0 0
owner 150 0
writer 0 150
maintainer 120 230
VARIANTS

older='factory-decision: use the old name.'
newer=$'factory-decision: no, use the new name.\nSorry for the noise.'
# The older decision's author, the newer's, an older escalation (yes or no), and the comments between the decisions.
while read -r first second earlier between; do
  no_comments
  if [ "$earlier" = yes ]; then
    say writer 'factory-escalation: the first question.'
    say owner 'factory-decision: the answer to the first question.'
  fi
  say writer 'factory-escalation: which name?'
  say "$first" "$older"
  filler "$between" 5000 note writer
  say "$second" "$newer"
  say writer 'Starting again.'
  decide
  [ "$STATUS" = 0 ] || fail "with the authors $first and $second, an older escalation: $earlier," \
    "$between comments between: exit $STATUS"
  expect_printed "$newer"
done <<'VARIANTS'
owner owner no 0
owner writer no 0
writer maintainer yes 0
owner owner yes 150
VARIANTS

# An escalation before the decision (yes or no), and the comments between the decision and the newest escalation.
while read -r earlier after; do
  no_comments
  [ "$earlier" = no ] || say writer 'factory-escalation: the first question.'
  say owner 'factory-decision: the answer.'
  filler "$after" 5000 note writer
  say writer 'factory-escalation: the answer did not decide it. Which one?'
  decide
  [ "$STATUS" = 1 ] \
    || fail "with an escalation before the decision: $earlier, $after comments after it: exit $STATUS"
  expect_nothing
done <<'VARIANTS'
no 0
yes 0
yes 150
VARIANTS

# check <what>: decision.sh exits 1.
check() {
  decide
  [ "$STATUS" = 1 ] || fail "decision.sh exited $STATUS, not 1, for an issue with $1"
}
no_comments
check "no comments"
say writer 'The builder starts.'
say reader 'A question from a reader.'
check "plain comments"
say owner 'factory-decision: use the new name.'
check "a decision and no escalation"
for b in ' factory-escalation: stuck.' '> factory-escalation: stuck.' 'Factory-escalation: stuck.' \
  'I am stuck. factory-escalation: stuck.' $'Stuck.\nfactory-escalation: stuck.' 'factory-escalation stuck.'; do
  no_comments
  say writer "$b"
  say owner 'factory-decision: use the new name.'
  check "the comment $(printf '%q' "$b") and then a decision"
done

for who in reader stranger triager deleted; do
  no_comments
  say writer 'factory-escalation: which name?'
  if [ "$who" = deleted ]; then
    deleted 'factory-decision: use the new name.'
  else
    say "$who" 'factory-decision: use the new name.'
  fi
  decide
  [ "$STATUS" = 1 ] || fail "decision.sh exited $STATUS, not 1, for a decision by $who"
done

for b in $'factory-decision: keep it.\n' $'factory-decision: keep it.\n\n\n' \
  $'factory-decision: keep it.\n\t\n\n' $'factory-decision: keep it.\n  '; do
  no_comments
  say writer 'factory-escalation: which name?'
  say owner "$b"
  decide
  [ "$STATUS" = 0 ] || fail "with the body $(printf '%q' "$b"): exit $STATUS"
  expect_printed "$b"
done

mkdir -p "$FX/179/bin"
cat > "$FX/179/bin/gh" <<GH
#!/usr/bin/env bash
case " \$* " in
  *collaborators/ghost/permission*) echo "gh: Not Found (HTTP 404)" >&2; exit 1 ;;
  *collaborators/broken/permission*) echo "gh: Server Error (HTTP 500)" >&2; exit 1 ;;
esac
exec "$ROOT/test/lib/bin/gh" "\$@"
GH
chmod +x "$FX/179/bin/gh"
export PATH="$FX/179/bin:$PATH"

no_comments
say writer 'factory-escalation: which name?'
say owner 'factory-decision: use the old name.'
say ghost 'factory-decision: use the new name.'
decide
expect_status 0
expect_printed 'factory-decision: use the old name.'

no_comments
say writer 'factory-escalation: which name?'
say ghost 'factory-decision: use the new name.'
decide
expect_status 1
expect_nothing

no_comments
say writer 'factory-escalation: which name?'
say broken 'factory-decision: use the new name.'
decide
expect_status 2
expect_nothing
exit 0
