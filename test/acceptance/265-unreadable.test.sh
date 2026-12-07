#!/usr/bin/env bash
# #265: Given a file under skills/ that the rule can't read, then it exits 2.
# A link that leads nowhere can't be read, by anyone. A file or a folder without read permission can't be read,
# except by root: that part runs only when this test can't read them either.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/265-lib.sh"
fx_file skills/a/SKILL.md '# A' 'Nothing to report.'
ln -s nowhere.md "$CO/skills/a/gone.md"
run_rule
expect_status 2

rm -rf "$CO"; mkdir -p "$CO"
fx_file skills/a/SKILL.md '# A' 'Nothing to report.'
fx_file skills/a/locked.md 'See ADR 0030.'
chmod 000 "$CO/skills/a/locked.md"
if cat "$CO/skills/a/locked.md" > /dev/null 2>&1; then
  echo "skipped the file without read permission: this test can read it"
else
  run_rule
  chmod 600 "$CO/skills/a/locked.md"
  expect_status 2
fi
chmod 600 "$CO/skills/a/locked.md"

rm -rf "$CO"; mkdir -p "$CO"
fx_file skills/a/SKILL.md '# A' 'Nothing to report.'
fx_file skills/b/SKILL.md 'See ADR 0030.'
chmod 000 "$CO/skills/b"
if ls "$CO/skills/b" > /dev/null 2>&1; then
  echo "skipped the folder without read permission: this test can read it"
else
  run_rule
  chmod 700 "$CO/skills/b"
  expect_status 2
fi
chmod 700 "$CO/skills/b"
exit 0
