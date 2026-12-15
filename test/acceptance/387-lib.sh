# shellcheck shell=bash
# For the #387 tests: audit.sh in Git Bash on Windows, played on Linux by two fakes in $FX/win. Source
# test/lib/factory.sh and test/acceptance/277-lib.sh first.
#
# - The fake cygpath takes options, then paths, and prints each path on a line of its own. With -m or -w, it prints
#   an absolute path /<rest> as X:/<rest>, as the real one prints /c/<rest> as C:/<rest>. With neither, it prints
#   each path as it is, as the real one does in its default mode, -u.
# - The fake python3 turns each argument X:/<rest> back into /<rest>, and refuses any other argument that starts
#   with /, as a python3 for Windows can't open it. It passes each other argument as it is, and runs the real
#   python3 with them.
# linux_run runs audit.sh with a second fake python3 that passes each argument as it is, and no cygpath.
#
# Each call of a fake python3 records its arguments, one to a file in $FX/python3-args/, in the order it got them.
# A test reads them with python3_got.
REAL_PYTHON3="$(command -v python3)" || fail "no python3 on PATH"
WIN="$FX/win"
mkdir -p "$WIN"
cat > "$WIN/cygpath" <<'FAKE'
#!/usr/bin/env bash
windows=""
while [ "$#" -gt 0 ]; do
  case "$1" in
    --) shift; break ;;
    -m | -w) windows=1 ;;
    -u) windows="" ;;
    -*) echo "cygpath: the fake knows no option $1" >&2; exit 1 ;;
    *) break ;;
  esac
  shift
done
[ "$#" -gt 0 ] || { echo "cygpath: no path" >&2; exit 1; }
for p in "$@"; do
  case "$windows$p" in
    1/*) printf 'X:%s\n' "$p" ;;
    *) printf '%s\n' "$p" ;;
  esac
done
FAKE
chmod +x "$WIN/cygpath"

# fake_python3 <folder> <windows>: write a fake python3 in <folder> that records its arguments and runs the real
# python3. With <windows> 1, it plays a python3 for Windows: it turns X:/<rest> back into /<rest>, and refuses any
# other argument that starts with /. With 0, it passes each argument as it is.
fake_python3() {
  mkdir -p "$1"
  {
    echo '#!/usr/bin/env bash'
    printf 'fx=%q\nreal=%q\nwindows=%q\n' "$FX" "$REAL_PYTHON3" "$2"
    cat <<'FAKE'
rm -rf "$fx/python3-args"
mkdir -p "$fx/python3-args"
i=0
args=()
for a in "$@"; do
  i=$((i + 1))
  printf '%s' "$a" > "$fx/python3-args/$(printf '%04d' "$i")"
  case "$windows$a" in
    1X:/*) args+=("${a#X:}") ;;
    1/*) echo "python3: can't open file '$a': [Errno 2] No such file or directory" >&2; exit 2 ;;
    *) args+=("$a") ;;
  esac
done
exec "$real" "${args[@]}"
FAKE
  } > "$1/python3"
  chmod +x "$1/python3"
}
fake_python3 "$WIN" 1
fake_python3 "$FX/linux" 0

# win_run <args>...: audit_run, in Git Bash on Windows: the fakes cygpath and python3 come first on PATH.
win_run() {
  rm -rf "$FX/python3-args"
  PATH="$WIN:$PATH" audit_run "$@"
}

# linux_run <args>...: audit_run with the fake python3 that passes its arguments as they are first on PATH, and
# no cygpath, as on Linux and macOS.
linux_run() {
  rm -rf "$FX/python3-args"
  PATH="$FX/linux:$PATH" audit_run "$@"
}

# python3_args: print the arguments of the last call of the fake python3, each followed by a NUL.
python3_args() {
  local f
  [ -d "$FX/python3-args" ] || fail "python3 didn't run"
  for f in "$FX/python3-args"/*; do cat "$f"; printf '\0'; done
}

# python3_got <arg>: the last call of the fake python3 had the argument <arg>, whole.
python3_got() {
  printf '%s' "$1" > "$FX/need"
  python3_args > "$FX/python3-got"
  "$REAL_PYTHON3" - "$FX/need" "$FX/python3-got" <<'PY' || fail "python3 didn't get the argument: $1"
import sys
need = open(sys.argv[1], "rb").read()
sys.exit(0 if need in open(sys.argv[2], "rb").read().split(b"\0")[:-1] else 1)
PY
}
