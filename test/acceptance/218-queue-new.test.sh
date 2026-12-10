#!/usr/bin/env bash
# #218: Given queue.sh new, then it files a queue issue with the text as given and its source, or refuses and files
# nothing. The cases:
# #218: Given a repo with no factory:needs-refinement label, when queue.sh new --source <source> "<title>" runs with a
# body on standard input, then the repo has the label. The new issue has the label, no milestone, and that body, and
# the body's last line, on its own, is "factory-source: <source>". The script prints the issue's number. It does the
# same when the repo already has the label.
# #218: Given queue.sh new with no --source, or with a value other than run, probe, reading or owner, then it creates
# nothing, not even the label, and exits 1.
# #218: A title or a body that holds quotes, a leading dash, newlines, white space, shell syntax, an @, a long text, or
# is empty reaches GitHub as it is, through queue.sh new, and through queue.sh update for a body. Text that GitHub
# can't hold, bytes that aren't valid UTF-8 and a NUL byte, in a title or a body, makes the script create and change
# nothing, and exit 1.
# Each of the three parts starts from the same repo, with no issue and no label.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/218-lib.sh"
source "$(dirname "$0")/219-lib.sh"
repo_218
fx_save repo

# The label and the source line.
in_clone "$(body_of $'The idea.\nSecond line.\n')" bash "$QUEUE" new --source run "A title"
expect_status 0
expect "stdout" "$(<"$FX/stdout")" 1
expect "label created" "$(jq -r '.labels["factory:needs-refinement"].name' "$FAKE_GH_STATE")" factory:needs-refinement
expect "labels" "$(jq -r '.issues["1"].labels | map(.name) | join(",")' "$FAKE_GH_STATE")" factory:needs-refinement
expect "milestone" "$(jq -c '.issues["1"].milestone' "$FAKE_GH_STATE")" null
expect "title" "$(jq -r '.issues["1"].title' "$FAKE_GH_STATE")" "A title"
expect "state" "$(jq -r '.issues["1"].state' "$FAKE_GH_STATE")" open
printf 'The idea.\nSecond line.\nfactory-source: run\n' > "$FX/want"
same_text "body" "$FX/want" 1 .body

# The label exists now: a second issue makes the call again without trouble, and gets the next number.
in_clone "$(body_of 'Another')" bash "$QUEUE" new --source owner "Second"
expect_status 0
expect "stdout" "$(<"$FX/stdout")" 2
expect "labels" "$(jq -r '.issues["2"].labels | map(.name) | join(",")' "$FAKE_GH_STATE")" factory:needs-refinement
printf 'Another\nfactory-source: owner\n' > "$FX/want"
same_text "body" "$FX/want" 2 .body

# Each source, in either place for the option.
n=2
for s in run probe reading owner; do
  n=$((n + 1))
  in_clone "$(body_of 'text')" bash "$QUEUE" new "T $s" --source "$s"
  expect_status 0
  expect "stdout" "$(<"$FX/stdout")" "$n"
  printf 'text\nfactory-source: %s\n' "$s" > "$FX/want"
  same_text "body" "$FX/want" "$n" .body
  last="$(jq -r --arg n "$n" '.issues[$n].body | split("\n") | .[-2]' "$FAKE_GH_STATE")"
  expect "last line" "$last" "factory-source: $s"
done

# An empty body gives a body that is only the source line.
in_clone /dev/null bash "$QUEUE" new --source probe "Empty"
expect_status 0
printf 'factory-source: probe\n' > "$FX/want"
same_text "body" "$FX/want" 7 .body

# A bad source.
fx_restore repo
body="$FX/source-body"
printf '%s' 'text' > "$body"
in_clone "$body" bash "$QUEUE" new "No source"
expect_status 1
no_calls
for v in "" other Run RUN "run " " run" $'run\n' "run,probe" "-x" "--source" "owner;ls" "0" $'\xff' "runs" "own"; do
  in_clone "$body" bash "$QUEUE" new --source "$v" "Bad source"
  expect_status 1
  no_calls
done
in_clone "$body" bash "$QUEUE" new --source
expect_status 1
no_calls
in_clone "$body" bash "$QUEUE" new --source run --source bogus "Twice"
expect_status 1
no_calls
expect "issues" "$(n_issues)" 0
expect "labels" "$(jq '.labels | length' "$FAKE_GH_STATE")" 0

# Hostile text.
fx_restore repo
n=0
for k in $(seq 1 "$HOSTILE"); do
  # A title that is only white space is no title: another test covers it. Every other text is one.
  [ "$k" != 7 ] || continue
  n=$((n + 1))
  hostile "$k" > "$FX/title"
  IFS= read -r -d '' title < "$FX/title" || true
  in_clone "$(body_of 'a body')" bash "$QUEUE" new --source run "$title"
  expect_status 0
  expect "stdout $k" "$(<"$FX/stdout")" "$n"
  same_text "title $k" "$FX/title" "$n" .title
done
expect "issues" "$(n_issues)" 13

# Each text as a body, in a new issue and in an update.
for k in $(seq 1 "$HOSTILE"); do
  hostile "$k" > "$FX/text"
  in_clone "$FX/text" bash "$QUEUE" new --source reading "Body $k"
  expect_status 0
  num="$(<"$FX/stdout")"
  # The body is the text, then a newline if the text doesn't end in one and isn't empty, then the source line.
  IFS= read -r -d '' text < "$FX/text" || true
  case "$text" in '' | *$'\n') ;; *) text="$text"$'\n' ;; esac
  printf '%sfactory-source: reading\n' "$text" > "$FX/want"
  same_text "body $k" "$FX/want" "$num" .body
  in_clone "$FX/text" bash "$QUEUE" update "$num"
  expect_status 0
  same_text "updated body $k" "$FX/text" "$num" .body
done

# An empty body in an update.
in_clone /dev/null bash "$QUEUE" update "$num"
expect_status 0
: > "$FX/want"
same_text "empty body" "$FX/want" "$num" .body

# Bytes that aren't valid UTF-8, and a NUL byte.
before="$(n_issues)"
: > "$FAKE_GH_LOG"
for text in $'\xff\xfe' $'ok\xc3' $'\xc0\xaf' $'a\xedb'; do
  in_clone "$(body_of "$text")" bash "$QUEUE" new --source run "Bad body"
  expect_status 1
  in_clone "$(body_of 'fine')" bash "$QUEUE" new --source run "Bad title $text"
  expect_status 1
  in_clone "$(body_of "$text")" bash "$QUEUE" update "$num"
  expect_status 1
done
printf 'a\0b' > "$FX/nul"
in_clone "$FX/nul" bash "$QUEUE" new --source run "NUL body"
expect_status 1
in_clone "$FX/nul" bash "$QUEUE" update "$num"
expect_status 1
expect "issues" "$(n_issues)" "$before"
: > "$FX/want"
same_text "body kept" "$FX/want" "$num" .body
[ "$(jq -r '[.[] | select(.method != "GET")] | length' <<< "$(jq -s . "$FAKE_GH_LOG")")" = 0 ] || fail "it wrote to GitHub: $(cat "$FAKE_GH_LOG")"

# After --, every argument is the title, even one that is an option's name.
for t in "--" "--source" "--risk" "-x"; do
  in_clone "$(body_of 'x')" bash "$QUEUE" new --source run -- "$t"
  expect_status 0
  printf '%s' "$t" > "$FX/want"
  same_text "title after --" "$FX/want" "$(<"$FX/stdout")" .title
done
before="$(n_issues)"

# No title, or a title that is empty or only white space.
for t in "" " " $'\n' $'\t \n'; do
  in_clone "$(body_of 'x')" bash "$QUEUE" new --source run "$t"
  expect_status 1
done
in_clone "$(body_of 'x')" bash "$QUEUE" new --source run
expect_status 1
in_clone "$(body_of 'x')" bash "$QUEUE" new --source run "one" "two"
expect_status 1
expect "issues" "$(n_issues)" "$before"
exit 0
