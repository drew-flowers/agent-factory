# shellcheck shell=bash
# shellcheck disable=SC2034 # STATUS is read by expect_status, from test/lib/factory.sh.
# For the #323 tests: a throwaway checkout, and a way to run .factory/check.sh on it with or without a bash3.2 on
# PATH. Source test/lib/factory.sh first.
# The checkout's shellcheck and ste selftest are stubs that pass, and it has no rules, so only the parse steps and
# the tests decide the result.
# A bash3.2 for the tests: the one on PATH when the test starts, if it says it is version 3.2, as in CI. Otherwise
# a stand-in, which is bash -n that also refuses a case pattern with no "(" inside "$(", as bash 3.2 does.
CHECK="$ROOT/.factory/check.sh"
CO="$FX/checkout"
mkdir -p "$CO/skills/ste/tools" "$CO/test" "$FX/stubs" "$FX/b32"
printf '#!/usr/bin/env bash\nexit 0\n' > "$FX/stubs/shellcheck"
chmod +x "$FX/stubs/shellcheck"
printf 'import sys\nsys.exit(0)\n' > "$CO/skills/ste/tools/ste-lint.py"
real32="$(command -v bash3.2 || true)"
if [ -n "$real32" ] && "$real32" --version 2>/dev/null | head -n 1 | grep -qF 'version 3.2'; then
  ln -s "$real32" "$FX/b32/bash3.2"
else
  cat > "$FX/b32/bash3.2" <<'B32'
#!/usr/bin/env bash
[ "$1" = -n ] || { echo "the stand-in bash3.2 only parses: bash3.2 -n <file>" >&2; exit 2; }
n="$(grep -nE '\$\(case .* in [^(]*\)' "$2" | head -n 1 | cut -d: -f1)"
if [ -n "$n" ]; then echo "$2: line $n: syntax error near unexpected token \`;;'" >&2; exit 2; fi
exec bash -n "$2"
B32
  chmod +x "$FX/b32/bash3.2"
fi

# A bash3.2 that records the file of each call in $FX/parsed, then runs the one above.
mkdir -p "$FX/rec32"
printf '#!/usr/bin/env bash\nprintf "%%s\\n" "${2:-}" >> %q\nexec %q "$@"\n' "$FX/parsed" "$FX/b32/bash3.2" > "$FX/rec32/bash3.2"
chmod +x "$FX/rec32/bash3.2"

# no32_path: print PATH with no bash3.2 on it. Each folder that holds a bash3.2 is replaced by a copy of links to
# its other commands.
no32_path() {
  local d p="" i=0 f
  local IFS=:
  for d in $PATH; do
    if [ -e "$d/bash3.2" ]; then
      i=$((i + 1)); mkdir -p "$FX/no32/$i"
      for f in "$d"/*; do [ "${f##*/}" = bash3.2 ] || ln -sf "$f" "$FX/no32/$i/"; done
      d="$FX/no32/$i"
    fi
    p="${p:+$p:}$d"
  done
  echo "$p"
}

# run_check <with32|rec32|no32> [extra PATH folder first]: run the check on the checkout, unsharded. The output is in
# $OUT, the exit status in $STATUS.
run_check() {
  local p
  case "$1" in
    with32) p="$FX/b32:$PATH" ;;
    rec32) p="$FX/rec32:$PATH"; : > "$FX/parsed" ;;
    *) p="$(no32_path)" ;;
  esac
  [ -z "${2:-}" ] || p="$2:$p"
  STATUS=0
  (unset FACTORY_CHECK_SHARD FACTORY_RESULTS; PATH="$FX/stubs:$p" bash "$CHECK" "$CO") > "$OUT" 2>&1 || STATUS=$?
}

# fx_script <path under the checkout> <line...>: write a script that holds the lines, and exits 0.
fx_script() {
  local f="$CO/$1"
  shift
  mkdir -p "$(dirname "$f")"
  { echo '#!/usr/bin/env bash'; printf '%s\n' "$@"; echo 'exit 0'; } > "$f"
}

# fx_good_scripts: scripts in several places that bash 3.2 and bash 5 both parse, a case pattern with "(" in "$(" too.
fx_good_scripts() {
  fx_script test/good.test.sh 'x=$(case ${n:-} in (4) echo four ;; esac)' 'echo "$x"'
  fx_script "test/with space.test.sh" 'for i in 1 2; do echo "$i"; done'
  fx_script bin/tool.sh 'case "${1:-}" in 4) echo four ;; esac' 'f() { echo "$@"; }'
}

# BAD32: a line that bash 5 parses and bash 3.2 doesn't.
BAD32='x=$(case ${n:-} in 4) echo four ;; esac)'

# lines_naming <file>: the output lines of the last run_check that name the file and bash 3.2.
lines_naming() { grep -F -- "$1" "$OUT" | grep -F 'bash 3.2' || true; }
