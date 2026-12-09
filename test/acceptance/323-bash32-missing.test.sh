#!/usr/bin/env bash
# #323: Given no bash3.2 on PATH, then the check prints that it skipped the parse with bash 3.2, and that step doesn't
# fail. The checkout holds a script that bash 3.2 can't parse too, which nothing can find with no bash3.2.
# "No bash3.2": none at all, a file named bash3.2 that isn't executable, and a folder named bash3.2.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/323-lib.sh"
fx_good_scripts
fx_script test/t.test.sh "$BAD32"
mkdir -p "$FX/noexec" "$FX/dir/bash3.2"
printf '#!/bin/sh\nexit 1\n' > "$FX/noexec/bash3.2"
for extra in "" "$FX/noexec" "$FX/dir"; do
  run_check no32 "$extra"
  expect_status 0
  grep -i 'skip' "$OUT" | grep -qF 'bash 3.2' \
    || fail "with no bash3.2 on PATH (${extra:-none}), the check doesn't say it skipped the parse with bash 3.2"
done
exit 0
