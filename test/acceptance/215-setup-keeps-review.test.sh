#!/usr/bin/env bash
# #215: Given a repo with a REVIEW.md, when setup.sh runs, then the file doesn't change.
# "Changes": its bytes. With the repo's own rules in it, bytes that aren't valid UTF-8 and a CRLF included, and
# with an empty file.
for content in mine empty; do
  ( source "$(dirname "$0")/../lib/factory.sh"
    source "$(dirname "$0")/215-lib.sh"
    fx_new_repo
    if [ "$content" = mine ]; then review_bytes "$WORK/REVIEW.md" "my own rule"; else : > "$WORK/REVIEW.md"; fi
    cp -p "$WORK/REVIEW.md" "$FX/before"
    fx_setup
    expect_status 0
    cmp -s "$FX/before" "$WORK/REVIEW.md" || fail "setup.sh changed REVIEW.md"
  ) || { echo "with content: $content" >&2; exit 1; }
done
exit 0
