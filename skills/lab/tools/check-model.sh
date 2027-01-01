#!/usr/bin/env bash
# Run TLC, the checker for TLA+, on one model, and say for each promise that it holds, or each path that breaks it.
#   check-model.sh <model>.tla
# It reads <model>.cfg beside the model. A promise is an INVARIANT of that file. The file may hold only INIT,
# NEXT, SPECIFICATION, INVARIANT, INVARIANTS, CONSTANT and CONSTANTS, because each other statement of TLC can cut
# the search short. A path is a named action of the model that sets the variable path to its own name. The runner
# takes only a model that keeps one form, so that a path ran exactly when a state has its name in path:
#   - A path is a definition in the model's own file, outside any LET. No other module holds the word path.
#   - The word path stands only in the list of variables, in the write path' = "<its own name>", which no operator but
#     /\, \/ and => can follow, directly before = # /= \in or \notin, in a definition that is only a tuple of
#     variables, and in a subscript.
#   - The name of such a tuple stands only as a subscript, as in [][Next]_vars.
#   - The mark ' comes only right after the name of a variable.
#   - A first state gives path a value that isn't the name of a path.
# Stdout has a line for each promise, or for each path that breaks it, with the shortest steps to the break:
#   <promise>: holds
#   <promise>: broken by the first state
#   <promise>: broken by <path>: <step> > <step> > <path>
# Exit 0 when each promise holds, 1 when one breaks, and 2, with the cause on stderr and no line on stdout, when
# it can't say. A search must be complete: TLC's exit code and its "No error has been found" don't count.
# A path that never runs is such a cause, and so is a model that breaks the form.
# fetch-tlc.sh downloads TLC 1.7.4 on first use. model-form.awk reads the form of the modules. model-config.sh reads
# the .cfg file, and tlc-output.sh reads what TLC prints.
# FACTORY_MODEL_SECONDS, a whole number above 0, is the time limit of each search. Unset or empty, it's 60.
# It searches the whole model once, for its first state and the paths that run, then once for each promise, under
# a CONSTRAINT of that promise, so that TLC checks a state that breaks it and goes no further from that state.
# It runs TLC on a copy of the model, so the model's folder doesn't change. TLC gets a temporary folder of its own,
# because two runs of TLC at once in one folder break each other's modules.
# Needs java, curl for the download, and sha256sum or shasum. Runs on macOS's bash 3.2.
set -u
export LC_ALL=C

here="$(CDPATH='' cd "$(dirname "$0")" && pwd)" || exit 2

die() { printf 'check-model: %s\n' "$*" >&2; exit 2; }
. "$here/../../work-issue/tools/whole-number.sh"
. "$here/model-config.sh" || die "can't read $here/model-config.sh"
. "$here/tlc-output.sh" || die "can't read $here/tlc-output.sh"

work="" java_pid="" timer_pid=""
: "${code-}" "${promises-}" "${statements-}"

# stop_search: kill the process group of the running TLC and that of its timer, if there are any.
stop_search() {
  {
    [ -z "$timer_pid" ] || kill -9 -- "-$timer_pid"
    [ -z "$java_pid" ] || kill -9 -- "-$java_pid"
    wait
  } 2>/dev/null
  java_pid="" timer_pid=""
}

# clean_up: stop what still runs, and remove the temporary files.
clean_up() {
  stop_search
  [ -z "$work" ] || rm -rf "$work"
}
trap clean_up EXIT
trap 'exit 130' INT
trap 'exit 143' TERM HUP

[ $# -eq 1 ] && [[ "$1" == *.tla ]] || die "usage: check-model.sh <model>.tla"
model="$1"
config="${model%.tla}.cfg"
for f in "$model" "$config"; do
  [ -f "$f" ] && [ -r "$f" ] || die "there's no file $f that can be read"
done

given="${FACTORY_MODEL_SECONDS:-60}"
limit="$(whole_seconds "$given" above-0)" \
  || die "FACTORY_MODEL_SECONDS must be a whole number of seconds above 0, not: '$given'"
unit=seconds
[ "$limit" != 1 ] || unit=second

read_model_config "$config"

command -v java >/dev/null || die "there's no java on PATH, and TLC needs it"

jar="$(bash "$here/fetch-tlc.sh")" || exit

work="$(mktemp -d)" && mkdir "$work/tmp" || die "can't make a temporary folder"
dir="$(dirname -- "$model")"
for f in "$dir"/*.tla; do
  [ ! -f "$f" ] || cp "$f" "$work/" || die "can't copy $f"
done
module="$(basename -- "$model" .tla)"

# search <TLC option>...: run TLC on the copy of the model with $work/run.cfg, for $limit seconds at most. Its
# output goes to $work/out, and its exit code to $code.
search() {
  rm -rf "$work/meta" "$work/late"
  set -m
  (cd "$work" && exec java -XX:+UseParallelGC -Djava.io.tmpdir="$work/tmp" -cp "$jar" tlc2.TLC -tool \
    -workers 1 -deadlock "$@" -config run.cfg -metadir meta "$module") > "$work/out" 2>&1 < /dev/null &
  java_pid=$!
  (sleep "$limit" && : > "$work/late" && kill -9 -- "-$java_pid") > /dev/null 2>&1 &
  timer_pid=$!
  disown "$timer_pid"
  set +m
  code=0
  wait "$java_pid" 2>/dev/null || code=$?
  stop_search
  [ ! -e "$work/late" ] \
    || die "TLC didn't finish a search of $model in $limit $unit. FACTORY_MODEL_SECONDS sets another limit."
}

printf '%s\n' ${statements[@]+"${statements[@]}"} > "$work/run.cfg"
search -coverage 1 -dump reached
judge
! grep -q '^Finished computing initial states: 0 ' "$work/out" || die "$model has no first state"
faults="$(path_faults)" || die "can't read which paths $model has, or which of them ran"
# named <fault>: the names that $faults has for this fault, with a comma between two names.
named() { sed -n "s/^$1	//p" <<< "$faults" | awk '{ printf "%s%s", sep, $0; sep = ", " }'; }
if [ -n "$(named broken)" ]; then
  printf 'check-model: these parts of %s break the form of a path, or use one that does: %s\n' \
    "$model" "$(named broken)" >&2
  printf '%s\n' "Write each path as a definition in $model, outside any LET, that writes path' = \"<its own name>\"" \
    "itself, and joins it to the rest with /\\, \\/ or =>. The word path can also stand in the list of variables," \
    "before = # /= \\in or \\notin, in a definition such as vars == <<x, path>>, and in a subscript. Use vars only" \
    "as a subscript, as in [][Next]_vars. No other module can hold the word path. The mark ' comes only right after" \
    "the name of a variable. A first state gives path a value that isn't the name of a path." >&2
  [ -z "$(named first)" ] || printf 'A first state has the name of these paths: %s\n' "$(named first)" >&2
  exit 2
fi
! grep -qx none <<< "$faults" || die "$model has no path: no definition writes path' = \"<its own name>\""
[ -z "$(named idle)" ] || die "these paths of $model never run: $(named idle)"

report="" status=0
for promise in "${promises[@]}"; do
  printf '%s\n' ${statements[@]+"${statements[@]}"} "CONSTRAINT $promise" "INVARIANT $promise" > "$work/run.cfg"
  search -continue
  judge
  found="$(breaks "$promise")" || die "a path of $model doesn't set the variable path"
  if [ -n "$found" ]; then status=1; else found="$promise: holds"; fi
  report="$report$found
"
done
printf '%s' "$report"
exit "$status"
