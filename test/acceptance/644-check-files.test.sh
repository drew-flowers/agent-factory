#!/usr/bin/env bash
# #644: setup.sh --check prints a line for each factory file that differs or is missing, and for each project
# file that is missing. It prints nothing for a fresh project, for a project file that the project changed, or
# for a factory file that differs only in its line endings.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/104-lib.sh"
source "$(dirname "$0")/644-lib.sh"
fresh_project

( check_says ) || { echo "a fresh project" >&2; exit 1; }

for f in "${FACTORY[@]}"; do
  ( fx_restore fresh; echo "# one more" >> "$WORK/$f"; check_says "differs $f" ) \
    || { echo "one more line in $f" >&2; exit 1; }
done

for f in "${FACTORY[@]}" "${PROJECT[@]}" .factory/config; do
  ( fx_restore fresh; rm "$WORK/$f"; check_says "missing $f" ) || { echo "without $f" >&2; exit 1; }
done

for f in README.md roadmap.md; do
  ( fx_restore fresh
    mv "$WORK/docs" "$WORK/design"
    config_add DOCS_DIR=design
    check_says
    rm "$WORK/design/$f"
    check_says "missing design/$f"
  ) || { echo "DOCS_DIR=design without $f" >&2; exit 1; }
done

for f in "${PROJECT[@]}"; do
  ( fx_restore fresh; echo "# one more" >> "$WORK/$f"; check_says ) || { echo "one more line in $f" >&2; exit 1; }
done

( fx_restore fresh
  sed 's/^PARALLEL=.*/PARALLEL=7/' "$WORK/.factory/config" > "$FX/config"
  cp "$FX/config" "$WORK/.factory/config"
  grep -qx PARALLEL=7 "$WORK/.factory/config" || fail "setup: PARALLEL isn't 7"
  check_says
) || exit 1

( fx_restore fresh
  for f in "${FACTORY[@]}"; do
    sed $'s/$/\r/' "$WORK/$f" > "$FX/crlf"
    cp "$FX/crlf" "$WORK/$f"
  done
  check_says
) || { echo "CRLF line endings" >&2; exit 1; }
exit 0
