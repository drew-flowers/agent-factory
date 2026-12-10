#!/usr/bin/env bash
# shellcheck disable=SC2034 # expect_status, from the sourced library, reads STATUS.
# #91, #104, #172, #215: Given a repo where a file that setup.sh installs exists, when setup.sh runs, then it leaves
# that file unchanged. Each case starts from the same new repo, with only that case's own files in it.
# #91: the docs files docs/README.md, docs/roadmap.md, docs/specs/.gitkeep and docs/adrs/.gitkeep. Each of the 4 files
# on its own, with some content and empty. setup.sh prints "kept <path>": a line of the output contains "kept" and
# the path. The other files are still created.
# #172: .factory/rules/bans.sh and .factory/bans. "Changes": its bytes, or whether it's executable. With other
# content in both, and with both empty and the rule not executable.
# #215: REVIEW.md. "Changes": its bytes. With the repo's own rules in it, bytes that aren't valid UTF-8 and a CRLF
# included, and with an empty file.
# #104: a CLAUDE.md with text and no "## Factory" section keeps its text. One blank line and then "## Factory"
# follow the text. Cases: text that ends in a newline, and text whose last line has no newline. Either way the
# text's lines come first, unchanged, then exactly one empty line, then the line "## Factory".
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/104-lib.sh"
source "$(dirname "$0")/215-lib.sh"
setup_new

all="docs/README.md docs/roadmap.md docs/specs/.gitkeep docs/adrs/.gitkeep"
for mine in $all; do
  for content in "my own $mine" ""; do
    ( fx_restore new
      mkdir -p "$(dirname "$WORK/$mine")"
      printf '%s' "$content" > "$WORK/$mine"
      setup_run
      expect_status 0
      [ "$(cat "$WORK/$mine")" = "$content" ] || fail "setup.sh changed $mine"
      grep -F "kept" "$OUT" | grep -qF "$mine" || fail "setup.sh didn't print kept $mine"
      for f in $all; do [ -f "$WORK/$f" ] || fail "setup.sh didn't create $f"; done
    ) || { echo "with my own $mine, content: '$content'" >&2; exit 1; }
  done
done

for content in mine empty; do
  ( fx_restore new
    mkdir -p "$WORK/.factory/rules"
    if [ "$content" = mine ]; then
      printf '#!/bin/sh\necho my rule\n' > "$WORK/.factory/rules/bans.sh"
      chmod +x "$WORK/.factory/rules/bans.sh"
      printf 'ban: x\nin: y\nuse: z\n' > "$WORK/.factory/bans"
    else
      : > "$WORK/.factory/rules/bans.sh"
      chmod -x "$WORK/.factory/rules/bans.sh"
      : > "$WORK/.factory/bans"
    fi
    cp -p "$WORK/.factory/rules/bans.sh" "$FX/rule.before"
    cp -p "$WORK/.factory/bans" "$FX/bans.before"
    setup_run
    expect_status 0
    cmp -s "$FX/rule.before" "$WORK/.factory/rules/bans.sh" || fail "setup.sh changed .factory/rules/bans.sh"
    cmp -s "$FX/bans.before" "$WORK/.factory/bans" || fail "setup.sh changed .factory/bans"
    if [ "$content" = mine ]; then
      [ -x "$WORK/.factory/rules/bans.sh" ] || fail "setup.sh made .factory/rules/bans.sh not executable"
    else
      [ ! -x "$WORK/.factory/rules/bans.sh" ] || fail "setup.sh made .factory/rules/bans.sh executable"
    fi
  ) || { echo "bans, with content: $content" >&2; exit 1; }
done

for content in mine empty; do
  ( fx_restore new
    if [ "$content" = mine ]; then review_bytes "$WORK/REVIEW.md" "my own rule"; else : > "$WORK/REVIEW.md"; fi
    cp -p "$WORK/REVIEW.md" "$FX/before"
    setup_run
    expect_status 0
    cmp -s "$FX/before" "$WORK/REVIEW.md" || fail "setup.sh changed REVIEW.md"
  ) || { echo "REVIEW.md, with content: $content" >&2; exit 1; }
done

# claude_md <name> <printf format for the text>
claude_md() {
  ( fx_restore new
    # shellcheck disable=SC2059 # the format is the test's own text.
    printf "$2" > "$WORK/CLAUDE.md"
    setup_run
    expect_status 0
    got=(); while IFS= read -r l || [ -n "$l" ]; do got+=("$l"); done < "$WORK/CLAUDE.md"
    want=("# My project" "" "Some notes about it." "" "## Factory")
    for i in 0 1 2 3 4; do
      [ "${got[$i]-<none>}" = "${want[$i]}" ] \
        || fail "line $((i + 1)) of CLAUDE.md is '${got[$i]-<none>}', not '${want[$i]}': $(cat "$WORK/CLAUDE.md")"
    done
  ) || { echo "CLAUDE.md case: $1" >&2; exit 1; }
}
claude_md "ends in a newline" '# My project\n\nSome notes about it.\n'
claude_md "no newline at the end" '# My project\n\nSome notes about it.'
exit 0
