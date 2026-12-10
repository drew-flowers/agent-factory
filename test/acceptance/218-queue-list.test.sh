#!/usr/bin/env bash
# #218: Given an open factory:needs-refinement issue, a closed one, an open issue without the label, and an open issue
# with a label that only starts with factory:needs-refinement, when queue.sh list runs, then it prints one line: the
# open queue issue's number, its title and its source, separated by tabs. A queue issue with no factory-source line
# shows its source as unknown, and so does one whose last such line holds anything but run, probe, reading or owner.
# A title with a newline or a tab stays on one line. A repo with more than one page of queue issues lists them all.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/218-lib.sh"
source "$(dirname "$0")/219-lib.sh"
repo_218
add_issue 1 open "The queue issue" factory:needs-refinement
fx_state '.issues["1"].body = "idea\nfactory-source: probe\n"'
add_issue 2 closed "Closed queue issue" factory:needs-refinement
add_issue 3 open "No label" factory:ready
add_issue 4 open "Longer label" factory:needs-refinement-later
add_issue 5 closed "Closed, no label"
in_clone /dev/null bash "$QUEUE" list
expect_status 0
printf '1\tThe queue issue\tprobe\n' > "$FX/want"
cmp -s "$FX/stdout" "$FX/want" || fail "list printed '$(<"$FX/stdout")'"

# The sources.
fx_state 'del(.issues["2","3","4","5"])'
for s in run probe reading owner; do
  fx_state --arg s "$s" '.issues["1"].body = "x\nfactory-source: " + $s'
  in_clone /dev/null bash "$QUEUE" list
  printf '1\tThe queue issue\t%s\n' "$s" > "$FX/want"
  cmp -s "$FX/stdout" "$FX/want" || fail "list printed '$(<"$FX/stdout")' for $s"
done
# CRLF line ends, and the source line anywhere in the body.
fx_state '.issues["1"].body = "x\r\nfactory-source: reading\r\nmore\r\n"'
in_clone /dev/null bash "$QUEUE" list
printf '1\tThe queue issue\treading\n' > "$FX/want"
cmp -s "$FX/stdout" "$FX/want" || fail "list printed '$(<"$FX/stdout")' for a CRLF body"

# Unknown: no line, an empty body, another value, a line that doesn't start the line, a null body.
for body in 'just an idea' '' 'factory-source: other' 'factory-source:run' ' factory-source: run' 'a factory-source: run' \
  'factory-source: run extra' 'Factory-Source: run'; do
  fx_state --arg b "$body" '.issues["1"].body = $b'
  in_clone /dev/null bash "$QUEUE" list
  expect_status 0
  printf '1\tThe queue issue\tunknown\n' > "$FX/want"
  cmp -s "$FX/stdout" "$FX/want" || fail "list printed '$(<"$FX/stdout")' for the body '$body'"
done
fx_state '.issues["1"].body = null'
in_clone /dev/null bash "$QUEUE" list
printf '1\tThe queue issue\tunknown\n' > "$FX/want"
cmp -s "$FX/stdout" "$FX/want" || fail "list printed '$(<"$FX/stdout")' for a null body"

# A title with a newline or a tab, and a non-ASCII one, is one line.
fx_state '.issues["1"].title = "two\nlines\tand a tab" | .issues["1"].body = "factory-source: run"'
in_clone /dev/null bash "$QUEUE" list
expect "lines" "$(wc -l < "$FX/stdout" | tr -d ' ')" 1
expect "fields" "$(awk -F '\t' '{print NF}' "$FX/stdout")" 3
expect "source" "$(cut -f 3 "$FX/stdout")" run
expect "number" "$(cut -f 1 "$FX/stdout")" 1

# No queue issue: no output.
fx_state 'del(.issues["1"])'
in_clone /dev/null bash "$QUEUE" list
expect_status 0
[ ! -s "$FX/stdout" ] || fail "list printed '$(<"$FX/stdout")' for an empty queue"

# More than one page, 250 queue issues, and issues of other labels among them.
# As add_issue "$i" open "Queue $i" factory:needs-refinement for each i from 1 to 250, in one change of the state.
fx_state '.issues += (reduce range(1; 251) as $i ({}; .[$i | tostring] = {number: $i, title: "Queue \($i)",
  body: "body \($i)", state: "open", state_reason: null, labels: [{name: "factory:needs-refinement"}], milestone: null}))'
add_issue 251 open "Other" factory:ready
in_clone /dev/null bash "$QUEUE" list
expect_status 0
expect "lines" "$(wc -l < "$FX/stdout" | tr -d ' ')" 250
exit 0
