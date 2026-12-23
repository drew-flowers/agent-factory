#!/usr/bin/env bash
# #611: the download of TLC 1.7.4, and its checksum.
. "$(dirname "$0")/611-lib.sh"
model clean

# files: the files in the cache folder.
files() { find "$XDG_CACHE_HOME" -type f 2>/dev/null; }
ran_java() { grep -q '^java ' "$FAKE_LOG"; }

# The first run downloads, and the second doesn't.
rm "$JAR"; : > "$FAKE_LOG"
run
status 0
[ "$(files)" = "$JAR" ] || fail "the cache holds: $(files)"
grep -q '^curl .*https://github.com/tlaplus/tlaplus/releases/download/v1.7.4/tla2tools.jar' "$FAKE_LOG" \
  || fail "the download: $(cat "$FAKE_LOG")"
: > "$FAKE_LOG"
run
status 0
! grep -q '^curl ' "$FAKE_LOG" || fail "a second download"

# With no XDG_CACHE_HOME, the cache is under HOME.
: > "$FAKE_LOG"
XDG_CACHE_HOME="" run
status 0
[ -f "$HOME/.cache/agent-factory/tla2tools.jar" ] || fail "no jar under HOME"

# A downloaded file with another checksum, and a download that fails: no file stays, and nothing runs.
for how in other fail; do
  rm -rf "$XDG_CACHE_HOME"; : > "$FAKE_LOG"
  FAKE_CURL="$how" run
  refused tla2tools.jar
  [ -z "$(files)" ] || fail "$how: the cache holds: $(files)"
  ! ran_java || fail "$how: java ran"
done

# A cached file with another checksum is removed, and doesn't run.
mkdir -p "${JAR%/*}"; printf 'ANOTHER FILE\n' > "$JAR"; : > "$FAKE_LOG"
run
refused tla2tools.jar
[ ! -e "$JAR" ] || fail "the file stays"
! ran_java || fail "java ran"
