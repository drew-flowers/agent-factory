#!/usr/bin/env bash
# The part of counts.sh's section about the escalations and the decisions. counts.sh's header says what each holds.
#   escalations-part.sh list            print the part "Escalations: <N>", after a blank line, from the facts on
#                                       standard input, as issue-facts.sh prints them
#   escalations-part.sh uncovered <queue issue>
#                                       print the part "Decisions that no principle covers: <N>", after a blank line,
#                                       from the same facts. <queue issue> is the queue issue that quotes the
#                                       decisions, "#<number>", or empty when there is none.
# Runs on macOS's bash 3.2.
set -u

case "$1" in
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
