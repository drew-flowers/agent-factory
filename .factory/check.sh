#!/usr/bin/env bash
# The project's one verification command. $1 is the checkout to verify. Exit 0 only if it's good.
# If FACTORY_RESULTS names a file, write one line per test file to it: "pass <path>" or "fail <path>", with the
# path relative to the checkout root. The gate reads it to see that every locked test ran and passed. A step that
# isn't a test writes "fail <step>" when it fails: syntax, syntax-bash3.2, shellcheck or ste-lint. lock-tests.sh
# reads those.
# Tests are files named *.test.sh anywhere under test/. Each runs from the checkout root and passes by exiting 0.
# FACTORY_ONLY_TESTS names the only tests to run: paths relative to the checkout root, one a line, each as the
# results file writes it. Every step that isn't a test still runs. Unset or empty means every test. An empty line
# names nothing. Any other line that names no test fails the check, and writes "fail <line>". Such a run proves no
# merge: the gate unsets the setting, and CI never sets it.
# FACTORY_CHECK_JOBS is how many run at once: a whole number above 0. If it's unset or empty, the machine's CPUs.
# FACTORY_CHECK_SHARD=<k>/<n>, whole numbers with k from 1 to n, runs share k of n: of the tests in sorted order, the
# k-th, then every n-th after it. Only share 1 runs the steps that aren't tests. Unset or empty, it runs everything.
# Needs bash, git, python3 and shellcheck (pip install shellcheck-py). With a bash 3.2 on PATH as bash3.2, it also
# parses each script with it. Without one, it skips that parse and says so.
# FACTORY_CHECK_TESTS=off skips every test, for a quick local run: the steps that aren't tests still run, and the
# results file gets no line for a test. Any other value, or none, runs the tests. The gate and lock-tests.sh unset
# it, and CI never sets it, so they always run every test. See ADR 0042.
set -u
results="${FACTORY_RESULTS:-}"
case "$results" in "" | /*) ;; *) results="$PWD/$results" ;; esac
cd "${1:?usage: check.sh <checkout>}" || exit 1
failed=()
if [ -n "$results" ]; then : > "$results" || failed+=("can't write the results file: $results"); fi
# step_failed <step>: record a failed step that isn't a test, in the results too.
step_failed() {
  [ -z "$results" ] || printf 'fail %s\n' "$1" >> "$results"
}

# digits <text>: print the run of digits without its leading zeros, 0 for zeros alone, or nothing if it isn't one.
digits() {
  case "$1" in "" | *[!0123456789]*) return ;; esac
  local d="${1#"${1%%[!0]*}"}"
  echo "${d:-0}"
}

# on_path <name>: print the first executable file named <name> in a folder of PATH, or nothing if there's none.
on_path() {
  local dirs d
  IFS=: read -r -a dirs <<< "$PATH"
  for d in ${dirs[@]+"${dirs[@]}"}; do
    d="${d:-.}/$1"
    if [ -f "$d" ] && [ -x "$d" ]; then echo "$d"; return; fi
  done
}

shard="${FACTORY_CHECK_SHARD:-}"; share=1; shares=1
if [ -n "$shard" ]; then
  k=""; n=""
  case "$shard" in */*) k="$(digits "${shard%%/*}")"; n="$(digits "${shard#*/}")" ;; esac
  if [ -z "$k" ] || [ -z "$n" ] || [ "$k" = 0 ] || [ "${#k}" -gt "${#n}" ] \
    || { [ "${#k}" = "${#n}" ] && ! printf '%s\n%s\n' "$k" "$n" | LC_ALL=C sort -C; }; then
    echo "FACTORY_CHECK_SHARD must be <k>/<n>, whole numbers with k from 1 to n, not: '$shard'"
    step_failed shard; echo "CHECK FAILED"; exit 1
  fi
  [ "${#k}" -le 9 ] || k=999999999
  [ "${#n}" -le 9 ] || n=999999999
  share="$k"; shares="$n"
fi

if [ "$share" = 1 ]; then
  scripts=()
  while IFS= read -r f; do scripts+=("$f"); done < <(find . -path ./.git -prune -o -type f -name '*.sh' -print | sort)

  echo "== syntax (${#scripts[@]} scripts)"
  bad=0
  for f in ${scripts[@]+"${scripts[@]}"}; do bash -n "$f" || { failed+=("syntax: $f"); bad=1; }; done
  [ "$bad" = 0 ] || step_failed syntax

  bash32="$(on_path bash3.2)"
  if [ -n "$bash32" ]; then
    echo "== syntax with bash 3.2 (${#scripts[@]} scripts)"
    bad=0
    for f in ${scripts[@]+"${scripts[@]}"}; do
      "$bash32" -n "$f" || { echo "bash 3.2 can't parse $f"; failed+=("syntax with bash 3.2: $f"); bad=1; }
    done
    [ "$bad" = 0 ] || step_failed syntax-bash3.2
  else
    echo "== syntax with bash 3.2: skipped, because no bash3.2 is on PATH"
  fi

  echo "== shellcheck"
  if ! command -v shellcheck >/dev/null; then
    failed+=("shellcheck isn't installed: pip install shellcheck-py"); step_failed shellcheck
  else
    shellcheck -S warning -e SC1090 ${scripts[@]+"${scripts[@]}"} || { failed+=("shellcheck"); step_failed shellcheck; }
  fi

  echo "== ste-lint selftest"
  python3 skills/ste/tools/ste-lint.py --selftest || { failed+=("ste-lint selftest"); step_failed ste-lint; }

  # Rules: ADR 0023.
  co="$(pwd)"
  rules=()
  while IFS= read -r r; do
    if [ -f "$r" ] && [ -x "$r" ]; then rules+=("$r"); fi
  done < <(find .factory/rules -mindepth 1 -maxdepth 1 2>/dev/null | LC_ALL=C sort)
  echo "== rules (${#rules[@]})"
  rout="$(mktemp)" || exit 1
  for r in ${rules[@]+"${rules[@]}"}; do
    name="${r##*/}"
    rc=0; "$co/$r" "$co" < /dev/null > "$rout" 2>&1 || rc=$?
    while IFS= read -r line || [ -n "$line" ]; do printf '%s: %s\n' "$name" "$line"; done < "$rout"
    case "$rc" in
      0) ;;
      1) failed+=("rule: $name"); step_failed "rule:$name" ;;
      *) echo "$name: the rule broke: it exited $rc, not 0 or 1"
         failed+=("rule $name broke: exit $rc"); step_failed "rule:$name" ;;
    esac
  done
  rm -f "$rout"
fi

tests=()
while IFS= read -r t; do tests+=("$t"); done < <(find test -type f -name '*.test.sh' 2>/dev/null | sort)
only="${FACTORY_ONLY_TESTS:-}"
if [ -n "$only" ]; then
  named=()
  while IFS= LC_ALL=C read -r line; do
    [ -n "$line" ] || continue
    found=""
    for ((i = 0; i < ${#tests[@]}; i++)); do
      if [ "${tests[$i]}" = "$line" ]; then named[i]="$line"; found=1; fi
    done
    [ -n "$found" ] && continue
    bad="FACTORY_ONLY_TESTS names no test: $line"
    printf '%s\n' "$bad"; failed+=("$bad"); step_failed "$line"
  done <<< "$only"
  tests=(${named[@]+"${named[@]}"})
  echo "== only the tests that FACTORY_ONLY_TESTS names. CI and the gate run every test."
fi
if [ "${FACTORY_CHECK_TESTS-}" = off ]; then
  echo "== tests: skipped all ${#tests[@]}, because FACTORY_CHECK_TESTS=off. CI and the gate run every test."
  tests=()
elif [ -n "$shard" ]; then
  all=${#tests[@]}; picked=(); i=$((share - 1))
  while [ "$i" -lt "$all" ]; do picked+=("${tests[$i]}"); i=$((i + shares)); done
  tests=(${picked[@]+"${picked[@]}"})
  echo "== tests (${#tests[@]} of $all: share $shard)"
  [ ${#tests[@]} -gt 0 ] || echo "share $shard has no tests"
else
  echo "== tests (${#tests[@]})"
fi
njobs="${FACTORY_CHECK_JOBS:-}"
if [ -z "$njobs" ]; then
  njobs="$(nproc 2>/dev/null || sysctl -n hw.ncpu 2>/dev/null || getconf _NPROCESSORS_ONLN 2>/dev/null)"
  case "$njobs" in "" | *[!0123456789]*) njobs=1 ;; esac
fi
case "$njobs" in
  "" | *[!0123456789]*) njobs=0 ;;
  *) njobs="${njobs#"${njobs%%[!0]*}"}"; [ "${#njobs}" -le 4 ] || njobs=9999; njobs="${njobs:-0}" ;;
esac
if [ "$njobs" = 0 ]; then
  bad="FACTORY_CHECK_JOBS must be a whole number above 0, not: '${FACTORY_CHECK_JOBS:-}'"
  echo "$bad"; failed+=("$bad"); step_failed tests; tests=()
fi
out="$(mktemp -d)" || exit 1
trap 'rm -rf "$out"' EXIT
trap 'jobs -p | xargs kill 2>/dev/null; exit 130' INT TERM
n=${#tests[@]}; started=0; finished=0; shown=0; seen=()
while [ "$shown" -lt "$n" ]; do
  while [ "$started" -lt "$n" ] && [ $((started - finished)) -lt "$njobs" ]; do
    o="$out/$started"
    (unset FACTORY_RESULTS FACTORY_CHECK_SHARD FACTORY_CHECK_TESTS FACTORY_ONLY_TESTS; bash "${tests[$started]}" < /dev/null > "$o.out" 2>&1; echo $? > "$o.tmp"; mv "$o.tmp" "$o.rc") &
    started=$((started + 1))
  done
  i=$shown
  while [ "$i" -lt "$started" ]; do
    if [ -z "${seen[$i]:-}" ] && [ -f "$out/$i.rc" ]; then seen[$i]=1; finished=$((finished + 1)); fi
    i=$((i + 1))
  done
  while [ "$shown" -lt "$started" ] && [ -n "${seen[$shown]:-}" ]; do
    t="${tests[$shown]}"
    cat "$out/$shown.out"
    if [ "$(cat "$out/$shown.rc")" = 0 ]; then r=pass; echo "ok   $t"; else r=fail; echo "FAIL $t"; failed+=("test: $t"); fi
    [ -z "$results" ] || printf '%s %s\n' "$r" "$t" >> "$results"
    shown=$((shown + 1))
  done
  if [ "$shown" -lt "$n" ] && { [ "$started" -ge "$n" ] || [ $((started - finished)) -ge "$njobs" ]; }; then sleep 0.1; fi
done
wait

if [ ${#failed[@]} -gt 0 ]; then
  echo "CHECK FAILED"; printf -- '- %s\n' "${failed[@]}"; exit 1
fi
echo "CHECK PASSED"
