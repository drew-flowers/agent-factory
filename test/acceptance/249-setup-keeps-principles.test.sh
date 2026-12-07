#!/usr/bin/env bash
# #249: Given a repo that has a principles.md in its docs folder, when setup.sh runs, then the file doesn't change.
# "Its docs folder": docs, with no .factory/config, and the folder that DOCS_DIR names in a .factory/config from
# setup.sh's template. "Changes": its bytes. With the repo's own principles in it, bytes that aren't valid UTF-8 and
# a CRLF included, and with an empty file.
for dir in docs documentation; do
  for content in mine empty; do
    ( source "$(dirname "$0")/../lib/factory.sh"
      source "$(dirname "$0")/249-lib.sh"
      fx_new_repo
      [ "$dir" = docs ] || docs_dir_config "$dir"
      mkdir -p "$WORK/$dir"
      if [ "$content" = mine ]; then principles_bytes "$WORK/$dir/principles.md" "my-own-principle"
      else : > "$WORK/$dir/principles.md"
      fi
      cp -p "$WORK/$dir/principles.md" "$FX/before"
      fx_setup
      expect_status 0
      cmp -s "$FX/before" "$WORK/$dir/principles.md" || fail "setup.sh changed $dir/principles.md"
    ) || { echo "in $dir, with content: $content" >&2; exit 1; }
  done
done
exit 0
