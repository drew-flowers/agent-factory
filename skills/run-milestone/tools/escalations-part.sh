#!/usr/bin/env bash
# The part of counts.sh's section about the escalations and the decisions. counts.sh's header says what each holds.
# NAMES holds the principles' names, one a line, as "principles-part.sh names" prints them.
#   escalations-part.sh facts <issue>   print the facts of the issue's escalations and decisions, from the lines of its
#                                       comments on standard input, as counts.sh reads them
#   escalations-part.sh list            print the part "Escalations: <N>", after a blank line, from the facts on
#                                       standard input, as counts.sh collects them
#   escalations-part.sh uncovered <queue issue>
#                                       print the part "Decisions that no principle covers: <N>", after a blank line,
#                                       from the same facts. <queue issue> is the queue issue that quotes the
#                                       decisions, "#<number>", or empty when there is none.
# Runs on macOS's bash 3.2.
set -u

# decided <issue> <lines>: from the issue's comments, as counts.sh reads them, print the facts of its escalations
# and its decisions. The decision that answers an escalation is the newest decision after it and before the next
# escalation. The escalation that a decision answers is the newest escalation before it. First "escalations <issue>
# <escalations>". Then, for each escalation, "escalation <issue> <escalation's URL> <its quote> <decision's URL>
# <decision's quote>", with the last two empty when no decision answers it. A decision names a principle when a line of
# it, other than a "factory-considered:" line, holds the name of a principle, one of $NAMES, as a whole word: no letter,
# digit, "_" or "-" joins it at either end. For each decision that names none, "uncovered-decision <issue> <k>
# <comment's URL> <its quote> <what it answers>", which is "answers: " and the quote of the escalation that it answers,
# or "no escalation". Then "decision-line <issue> <k> <line>" for each of its lines, where k counts the issue's
# decisions from 1. Then "settled <issue> 1" if the issue has an escalation and a decision that names a principle.
decided() {
  awk -F '\t' -v n="$1" '
    BEGIN { k = split(ENVIRON["NAMES"], w, "\n") }
    function whole(s, name,   i, at, before, after) {
      at = 0
      while ((i = index(substr(s, at + 1), name)) > 0) {
        at += i
        before = at > 1 ? substr(s, at - 1, 1) : ""
        after = substr(s, at + length(name), 1)
        if (before !~ /[A-Za-z0-9_-]/ && after !~ /[A-Za-z0-9_-]/) return 1
      }
      return 0
    }
    function principled(s,   j) { for (j = 1; j <= k; j++) if (w[j] != "" && whole(s, w[j])) return 1; return 0 }
    function flush(   i) {
      if (!open) return
      open = 0
      if (named) { settled = 1; return }
      printf "uncovered-decision\t%s\t%d\t%s\t%s\t%s\n", n, q, url, quote, (asked == "" ? "no escalation" : "answers: " asked)
      for (i = 1; i <= nl; i++) printf "decision-line\t%s\t%d\t%s\n", n, q, line[i]
    }
    $1 == "escalation-comment" { flush(); e++; xurl[e] = $2; xq[e] = $3; asked = $3; next }
    $1 == "decision-comment" { flush(); open = 1; q++; url = $2; quote = $3; named = 0; nl = 0; if (e) { aurl[e] = $2; aq[e] = $3 }
      next }
    $1 == "decision-text" { line[++nl] = substr($0, length($1 FS $2 FS) + 1); if ($2 != "c" && principled(line[nl])) named = 1 }
    END {
      flush()
      printf "escalations\t%s\t%d\n", n, e
      for (i = 1; i <= e; i++) printf "escalation\t%s\t%s\t%s\t%s\t%s\n", n, xurl[i], xq[i], aurl[i], aq[i]
      if (e && settled) printf "settled\t%s\t1\n", n
    }' <<<"$2"
}

case "$1" in
  facts) decided "$2" "$(cat)" ;;
  list)
    facts="$(cat)"
    escalations="$(awk -F '\t' '$1 == "escalation" {
  print "- #" $2 ": " $4 " (" $3 "), " ($5 == "" ? "no decision" : "answered: " $6 " (" $5 ")") }' <<<"$facts")"
    echo
    echo "Escalations: $(grep -c . <<<"$escalations")"
    if [ -n "$escalations" ]; then echo; printf '%s\n' "$escalations"; fi
    ;;
  uncovered)
    facts="$(cat)"
    decisions_queue="$2"
    decisions="$(awk -F '\t' '$1 == "uncovered-decision" {print "- #" $2 ": " $5 " (" $4 "), " $6}' <<<"$facts")"
    echo
    echo "Decisions that no principle covers: $(grep -c . <<<"$decisions")"
    if [ -n "$decisions" ]; then
      echo
      printf '%s\n' "$decisions"
      if [ -n "$decisions_queue" ]; then echo; echo "Queue issue $decisions_queue quotes them."; fi
    fi
    ;;
esac
