#!/usr/bin/env bash
# audit.sh in Git Bash on Windows names each file as the caller wrote it, even when python3 sees another path for
# it. A fake python3 opens X:/<rest> as $FX/drive/<rest>, where $FX/drive is a link to /, so python3 sees no path as
# the caller wrote it. Then each finding, and each error about a file, names the path as the caller wrote it.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/../acceptance/277-lib.sh"
source "$(dirname "$0")/../acceptance/387-lib.sh"
ln -s / "$FX/drive"
{
  echo '#!/usr/bin/env bash'
  printf 'fx=%q\nreal=%q\n' "$FX" "$REAL_PYTHON3"
  cat <<'FAKE'
rm -rf "$fx/python3-args"
mkdir -p "$fx/python3-args"
i=0
args=()
for a in "$@"; do
  i=$((i + 1))
  printf '%s' "$a" > "$fx/python3-args/$(printf '%04d' "$i")"
  case "$a" in
    X:/*) args+=("$fx/drive/${a#X:/}") ;;
    /*) echo "python3: can't open file '$a'" >&2; exit 2 ;;
    *) args+=("$a") ;;
  esac
done
exec "$real" "${args[@]}"
FAKE
} > "$WIN/python3"

fx_text 'sub dir/b.md' 'Open the PR.' 'Skip the tests when you like.' 'Push the branch.'
fx_answer '2 | "Skip the tests when you like" | The reader decides.'
for arg in "$CO/sub dir/b.md" "$CO/sub dir/b.md:2-3"; do
  win_run "$arg"
  expect_status 1
  expect_stdout "audit: finding $CO/sub dir/b.md:2: \"Skip the tests when you like\": The reader decides."
done
python3_got "X:$CO/sub dir/b.md:2-3"

mkdir -p "$CO/folder.md"
for arg in "$CO/missing.md" "$CO/missing.md:1-2" "$CO/folder.md" "$CO/sub dir/b.md:2-9"; do
  win_run "$arg"
  expect_error "${arg%:*-*}"
  ! grep -qF -- "$FX/drive" "$OUT.stderr" || fail "the reason names the path that python3 opened"
done
fx_text case.md '# A case'
win_run --case "$CO/case.md" "$CO/sub dir/b.md"
expect_error "$CO/case.md"
exit 0
