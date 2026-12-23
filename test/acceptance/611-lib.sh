# Shared by the tests of check-model.sh (#611). Source it from a 611-*.test.sh file.
#
# The fake java prints what TLC 2.19 printed for the fixture models in 611-tlc/<scenario>/: whole.out is the search
# of the whole model with its coverage, <promise>.out the search for one promise that stops at a break, under
# CONSTRAINT <promise>, and <promise>.all.out the same search that doesn't stop there. <name>.rc holds TLC's exit
# code when it isn't 0. Like TLC, the fake answers from the config it gets: it reports only the first INVARIANT, it
# stops at a break only under CONSTRAINT, and it reports a deadlock unless -deadlock or CHECK_DEADLOCK FALSE turns
# that off. It writes TLC's metadata folder, where a real run writes it, and for -dump the states in reached.dump,
# when the scenario has that recording.
# The cache's jar is the text GOOD-JAR, and fake sha256sum and shasum give it the checksum of TLC 1.7.4.
# run_timed stands in for the time: no test waits for the runner's limit.
# shellcheck shell=bash
set -u

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
RUNNER="$ROOT/skills/lab/tools/check-model.sh"
REC="$ROOT/test/acceptance/611-tlc"
FX="$(mktemp -d)"
trap 'kill_fakes; rm -rf "$FX"' EXIT
GOOD_SHA=936a262061c914694dfd669a543be24573c45d5aa0ff20a8b96b23d01e050e88
export HOME="$FX/home" XDG_CACHE_HOME="$FX/cache" FAKE_LOG="$FX/log" FAKE_PIDS="$FX/pids" GOOD_SHA
unset FACTORY_MODEL_SECONDS FAKE_HANG FAKE_ARMED FAKE_HUNG FAKE_WHOLE FAKE_CURL JAVA_TOOL_OPTIONS _JAVA_OPTIONS
JAR="$XDG_CACHE_HOME/agent-factory/tla2tools.jar"
BIN="$FX/bin"
mkdir -p "$HOME" "$BIN" "${JAR%/*}" "$FX/models"
printf 'GOOD-JAR\n' > "$JAR"
: > "$FAKE_LOG"; : > "$FAKE_PIDS"

kill_fakes() {
  local p
  while read -r p; do kill -9 "$p" 2>/dev/null; done < "$FX/pids"
}

fail() {
  echo "FAIL: $*" >&2
  echo "--- stdout of the last run:" >&2; cat "$FX/out" >&2 2>/dev/null
  echo "--- stderr of the last run:" >&2; cat "$FX/err" >&2 2>/dev/null
  exit 1
}

cat > "$BIN/java" <<'FAKE'
#!/usr/bin/env bash
echo "java $*" >> "$FAKE_LOG"
cfg=""; meta=""; mod=""; dump=""; deadlock=check
while [ $# -gt 0 ]; do
  case "$1" in
    -config) cfg="$2"; shift ;;
    -metadir) meta="$2"; shift ;;
    -dump) dump="$2"; shift ;;
    -deadlock) deadlock=off ;;
    -cp | -jar | -coverage | -workers) shift ;;
    -*) ;;
    *) mod="$1" ;;
  esac
  shift
done
mod="${mod%.tla}"
[ -n "$cfg" ] || cfg="$mod.cfg"
[ -f "$cfg" ] || cfg="$cfg.cfg"
[ -f "$cfg" ] || { echo "fake java: no config" >&2; exit 1; }
words="$(awk '{ sub(/\\\*.*/, ""); for (i = 1; i <= NF; i++) {
  if ($i ~ /^(INIT|NEXT|SPECIFICATION|INVARIANTS?|CONSTANTS?|CONSTRAINTS?|CHECK_DEADLOCK)$/) { s = $i; continue }
  if (s ~ /^INVARIANT/) print "inv " $i
  else if (s ~ /^CONSTRAINT/) print "con " $i
  else if (s == "CHECK_DEADLOCK" && $i == "FALSE") print "dead off" } }' "$cfg")"
promise="$(awk '$1 == "inv" { print $2; exit }' <<<"$words")"
grep -qx 'dead off' <<<"$words" && deadlock=off
mkdir -p "${meta:-states}/26-12-22"
name="${promise:-whole}"
[ -z "${FAKE_ARMED:-}" ] || read -r _ < "$FAKE_ARMED"
case " ${FAKE_HANG:-} " in
  *" $name "*)
    echo $$ >> "$FAKE_PIDS"
    [ -z "${FAKE_HUNG:-}" ] || echo > "$FAKE_HUNG"
    exec python3 -c 'import signal; signal.alarm(60); signal.pause()' ;;
esac
if [ -n "$promise" ] && ! grep -qx "con $promise" <<<"$words"; then name="$promise.all"; fi
if [ "$deadlock" = check ] && [ -f "$FAKE_TLC/deadlock.out" ]; then name=deadlock; fi
if [ "$name" = whole ] && [ -n "${FAKE_WHOLE:-}" ]; then name="$FAKE_WHOLE"; fi
if [ -n "$dump" ] && [ -f "$FAKE_TLC/reached.dump" ]; then cp "$FAKE_TLC/reached.dump" "${dump%.dump}.dump"; fi
cat "$FAKE_TLC/$name.out" || exit 1
[ ! -f "$FAKE_TLC/$name.rc" ] || exit "$(cat "$FAKE_TLC/$name.rc")"
FAKE

# fake_hash <tool>: a fake of sha256sum or shasum, which gives the file GOOD-JAR the checksum of TLC 1.7.4, and
# asks the real tool about each other file.
fake_hash() {
  local real
  real="$(command -v "$1" || true)"
  cat > "$BIN/$1" <<FAKE
#!/usr/bin/env bash
file=""
for a; do file="\$a"; done
if [ -f "\$file" ] && [ "\$(head -c 9 "\$file")" = GOOD-JAR ]; then echo "\$GOOD_SHA  \$file"; exit 0; fi
if [ ! -f "\$file" ]; then
  data="\$(cat)"
  if [ "\$data" = GOOD-JAR ]; then echo "\$GOOD_SHA  -"; exit 0; fi
  printf '%s\n' "\$data" | "$real" "\$@"; exit
fi
exec "$real" "\$@"
FAKE
}
fake_hash sha256sum
fake_hash shasum

# FAKE_CURL: good (the default) downloads GOOD-JAR, other downloads another file, fail writes half a file and
# fails.
cat > "$BIN/curl" <<'FAKE'
#!/usr/bin/env bash
echo "curl $*" >> "$FAKE_LOG"
to=""
while [ $# -gt 0 ]; do
  case "$1" in
    --output | -o | -[!-]*o) to="$2"; shift ;;
  esac
  shift
done
[ -n "$to" ] || to=/dev/stdout
case "${FAKE_CURL:-good}" in
  good) printf 'GOOD-JAR\n' > "$to" ;;
  other) printf 'ANOTHER FILE\n' > "$to" ;;
  fail) printf 'GOOD' > "$to"; echo "curl: (22) The requested URL returned error: 404" >&2; exit 22 ;;
esac
FAKE
chmod +x "$BIN"/*
export PATH="$BIN:$PATH"

# The fake sleep of run_timed writes its argument to $FX/sleeps, lets the fake java go on, and ends once a fake
# java hangs. Until then it blocks, so the runner has to stop it.
mkdir "$FX/timer"
mkfifo "$FX/armed" "$FX/hung"
cat > "$FX/timer/sleep" <<FAKE
#!/usr/bin/env bash
echo "\$1" >> "$FX/sleeps"
echo > "\$FAKE_ARMED"
read -r _ < "\$FAKE_HUNG"
FAKE
chmod +x "$FX/timer/sleep"

# run_timed: as run, with a time limit that passes only for a search that hangs.
run_timed() {
  : > "$FX/sleeps"
  PATH="$FX/timer:$PATH" FAKE_ARMED="$FX/armed" FAKE_HUNG="$FX/hung" run
}

# slept <limit>...: the runner started one timer for each search of the last run_timed, each of these seconds.
slept() { [ "$(cat "$FX/sleeps")" = "$(printf '%s\n' "$@")" ] || fail "expected the timers $*, got: $(cat "$FX/sleeps")"; }

# model <scenario>: a fresh copy of the scenario's model, in $MODEL_DIR, with $MODEL its .tla file. The fake java
# answers with the scenario's recordings.
model() {
  local f
  MODEL_DIR="$FX/models/$1"
  rm -rf "$MODEL_DIR"; mkdir -p "$MODEL_DIR"
  cp "$REC/$1"/*.tla "$REC/$1"/*.cfg "$MODEL_DIR/"
  for f in "$MODEL_DIR"/*.tla; do MODEL="$f"; done
  export FAKE_TLC="$REC/$1"
}

# cfg <line>...: replace the model's .cfg file.
cfg() { printf '%s\n' "$@" > "${MODEL%.tla}.cfg"; }

snapshot() { (cd "$MODEL_DIR" && find . -exec ls -ld {} + | awk '{ print $1, $5, $NF }' | sort && find . -type f -exec cksum {} + | sort); }

# run [model]: run the runner on the model, from the model's folder. Stdout to $FX/out, stderr to $FX/err, the exit
# status to $STATUS. It fails the test if the run changed the folder of the model.
run() {
  local before
  before="$(snapshot)"
  STATUS=0
  (cd "$MODEL_DIR" && bash "$RUNNER" "${1-$MODEL}") > "$FX/out" 2> "$FX/err" < /dev/null || STATUS=$?
  [ "$(snapshot)" = "$before" ] || fail "the run changed the folder of the model: $(ls -A "$MODEL_DIR")"
}

# lines <line>...: the lines of stdout that start with a promise's name are exactly these, in any order.
lines() {
  local got want
  got="$(grep -E '^(Fresh|Bounded|Low|Even|Small)' "$FX/out" | sort)"
  want="$(printf '%s\n' "$@" | sort)"
  [ "$got" = "$want" ] || fail "expected the lines:
$want"
}

status() { [ "$STATUS" = "$1" ] || fail "expected exit $1, got $STATUS"; }

# refused <text>...: exit 2, no promise is said to hold, and stderr holds each text.
refused() {
  local t
  status 2
  ! grep -q 'holds' "$FX/out" || fail "a promise is said to hold"
  for t; do grep -qF -- "$t" "$FX/err" || fail "stderr doesn't name: $t"; done
}
