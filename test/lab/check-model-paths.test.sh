#!/usr/bin/env bash
# The paths that TLC's coverage doesn't list, below a guard or a \E over an empty set, in the module that the runner
# gets and in one that it extends, and by a helper that sets path. The recordings are of the real TLC 1.7.4.
. "$(dirname "$0")/../acceptance/611-lib.sh"
export REC="$ROOT/test/lab/check-model-paths"

# The fake java of the library writes no states, so this one adds the recorded dump where TLC writes it.
mkdir "$FX/dumps"
cat > "$FX/dumps/java" <<FAKE
#!/usr/bin/env bash
case " \$* " in *" -dump reached "*) cp "\$FAKE_TLC/reached.dump" reached.dump ;; esac
exec "$BIN/java" "\$@"
FAKE
chmod +x "$FX/dumps/java"
export PATH="$FX/dumps:$PATH"

# never <scenario> <path>: the runner names this path, and no other, as one that never runs.
never() {
  model "$1"
  MODEL="$MODEL_DIR/$2.tla"
  run
  refused 'never run'
  grep -qx "check-model: these paths of $MODEL never run: $3" "$FX/err" || fail "expected only the path $3"
}
never guard Guard Jump
never empty Empty StepN
never helper Helper Jump

model ran
run
status 0
lines 'Small: holds'
