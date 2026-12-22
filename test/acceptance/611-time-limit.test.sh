#!/usr/bin/env bash
# #611: the time limit of each search, and its setting.
. "$(dirname "$0")/611-lib.sh"

# The runner stops at the limit, and no java that it started still runs.
model clean
export FAKE_HANG=whole FACTORY_MODEL_SECONDS=1
run_timed
refused '1 second'
slept 1
[ -s "$FAKE_PIDS" ] || fail "the fake java didn't start"
while read -r p; do
  ! kill -0 "$p" 2>/dev/null || fail "java $p still runs"
done < "$FAKE_PIDS"

# The limit is for each search: each of three searches has a timer of its own, with the whole limit.
export FAKE_HANG="" FACTORY_MODEL_SECONDS=2
run_timed
status 0
slept 2 2 2
lines 'Bounded: holds' 'Fresh: holds'
[ "$(grep -c '^java ' "$FAKE_LOG")" -ge 3 ] || fail "the fixture"
unset FACTORY_MODEL_SECONDS

# The default is 60 seconds. A fake sleep lets that time pass at once, and each longer setting too.
real_sleep="$(command -v sleep)"
mkdir "$FX/fast"
cat > "$FX/fast/sleep" <<FAKE
#!/usr/bin/env bash
case "\$1" in 60 | 7) exit 0 ;; esac
exec "$real_sleep" "\$@"
FAKE
chmod +x "$FX/fast/sleep"
export FAKE_HANG=whole
for value in unset empty; do
  [ "$value" = unset ] || export FACTORY_MODEL_SECONDS=""
  PATH="$FX/fast:$PATH" run
  refused '60 seconds'
done
FACTORY_MODEL_SECONDS=007 PATH="$FX/fast:$PATH" run
refused '7 seconds'
unset FAKE_HANG

# A very large number is a whole number above 0.
FACTORY_MODEL_SECONDS=99999999999999999999 run
status 0

# Any other value is refused, and names the setting.
: > "$FAKE_LOG"
for value in 0 000 -1 +1 1.5 1e3 ' 5' '5 ' $'5\n' $'5\t' abc $'\xff' $'\e'; do
  FACTORY_MODEL_SECONDS="$value" run
  refused FACTORY_MODEL_SECONDS
done
[ ! -s "$FAKE_LOG" ] || fail "TLC ran with a bad setting"
