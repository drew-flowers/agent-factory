#!/usr/bin/env bash
# #218: A title or a body that holds quotes, a leading dash, newlines, white space, shell syntax, an @, a long text, or
# is empty reaches GitHub as it is, through queue.sh new, and through queue.sh update for a body. Text that GitHub
# can't hold, bytes that aren't valid UTF-8 and a NUL byte, in a title or a body, makes the script create and change
# nothing, and exit 1.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/218-lib.sh"
repo_218
n=0
for k in $(seq 1 "$HOSTILE"); do
  # A title that is only white space is no title: another test covers it. Every other text is one.
  [ "$k" != 7 ] || continue
  n=$((n + 1))
  hostile "$k" > "$FX/title"
  title="$(cat "$FX/title"; printf x)"; title="${title%x}"
  in_clone "$(body_of 'a body')" bash "$QUEUE" new --source run "$title"
  expect_status 0
  expect "stdout $k" "$(cat "$FX/stdout")" "$n"
  same_text "title $k" "$FX/title" "$n" .title
done
expect "issues" "$(n_issues)" 13

# Each text as a body, in a new issue and in an update.
for k in $(seq 1 "$HOSTILE"); do
  hostile "$k" > "$FX/text"
  in_clone "$FX/text" bash "$QUEUE" new --source reading "Body $k"
  expect_status 0
  num="$(cat "$FX/stdout")"
  # The body is the text, then a newline if the text doesn't end in one and isn't empty, then the source line.
  { cat "$FX/text"; if [ -s "$FX/text" ] && [ "$(tail -c 1 "$FX/text" | od -An -c | tr -d ' ')" != '\n' ]; then echo; fi
    echo 'factory-source: reading'; } > "$FX/want"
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
  same_text "title after --" "$FX/want" "$(cat "$FX/stdout")" .title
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
