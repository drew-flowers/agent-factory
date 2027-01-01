# shellcheck shell=bash
# The readers of TLC's output. check-model.sh sources it, and sets here, model, work, module and code before it calls
# one. Each reads the output of the last search, in $work/out. Runs on macOS's bash 3.2.
: "${here-}" "${model-}" "${work-}" "${module-}" "${code-}"

TLC_READERS='
  function is_failure(code, severity) {
    return (severity == 1 || severity == 2) && code != 2110 && code != 2107 && code != 2121
  }
  # path_of(line): whether the line of a state gives path a string. When it does, value is that string.
  function path_of(line) {
    if (line !~ /^(\/\\ )?path = ".*"$/) return 0
    sub(/^[^"]*"/, "", line); sub(/"$/, "", line)
    value = line
    return 1
  }
'

# cause: what TLC printed about why it stopped: its lines outside any message, and its error messages but those of
# a broken promise.
cause() {
  awk "$TLC_READERS"'
    /^@!@!@STARTMSG / { split($2, m, ":"); inside = 1
      show = is_failure(m[1], m[2]); next }
    /^@!@!@ENDMSG / { inside = 0; next }
    /^(Picked up|Parsing file|Semantic processing) / { next }
    !inside || show' "$work/out" | grep -v '^[[:space:]]*$' | head -n 30
}

# judge: exit 2 unless the last search was complete, with no error but a broken promise.
judge() {
  if [ "$code" != 0 ] && [ "$code" != 12 ] || ! awk "$TLC_READERS"'
    /^@!@!@STARTMSG / { split($2, m, ":")
      if (is_failure(m[1], m[2])) bad = 1 }
    /^[0-9]+ states generated, .* 0 states left on queue\./ { complete = 1 }
    END { exit (bad || !complete) }' "$work/out"; then
    printf 'check-model: TLC stopped before it finished a search of %s (exit %s):\n' "$model" "$code" >&2
    cause >&2
    exit 2
  fi
}

# path_faults: the faults of the paths in the last search, in tab-separated lines. Exit 1 if the output has no
# coverage or the modules can't be read.
#   broken <name>  the definition or statement breaks the form of a path, or uses one that does, directly or not. The
#                  definition that gives the first states breaks it when one of them has the name of a path. A
#                  definition whose name a state has isn't here, unless each one that breaks the form has such a state.
#   none           no definition of the model is a path
#   first <name>   a first state has the name of this path
#   idle <name>    no state has the name of this path, so it never ran. Without TLC's dump of the states, the paths
#                  that ran are those that TLC's coverage counts.
path_faults() {
  local file files=("$work/$module.tla")
  while read -r file; do
    file="$work/${file##*/}"
    [ ! -f "$file" ] || [ "$file" = "${files[0]}" ] || files+=("$file")
  done <<< "$(sed -n 's/^Parsing file //p' "$work/out")"
  [ -f "$work/reached.dump" ] || : > "$work/reached.dump"
  awk -f "$here/model-form.awk" "${files[@]}" > "$work/form" || return 1
  awk -F'\t' "$TLC_READERS"'
    FILENAME == ARGV[1] && /^@!@!@STARTMSG / {
      split($0, m, /[ :]/); action = m[2]; if (action == 2202) covered = 1; next
    }
    FILENAME == ARGV[1] && /^Finished computing initial states: / {
      split($0, m, " "); firsts = m[5]
      if (match($0, /with [0-9]+ of them distinct/)) firsts = substr($0, RSTART + 5) + 0
    }
    FILENAME == ARGV[1] && /^</ && (action == 2772 || action == 2773) {
      n = split($0, m, ":"); split($0, part, /[< ]/)
      if (action == 2773) starter[part[2]] = 1
      else if (m[n] + 0 > 0) counted[part[2]] = 1
      action = 0
    }
    FILENAME == ARGV[2] && /^State [0-9]+:/ { state = substr($0, 7) + 0 }
    FILENAME == ARGV[2] && path_of($0) { ran[value] = 1; if (state <= firsts) first[value] = 1 }
    FILENAME != ARGV[3] { next }
    $1 == "path" { path[$2] = some = 1 }
    $1 == "broken" { broken[$2] = 1 }
    $1 == "uses" { user[++links] = $2; used[links] = $3 }
    END {
      if (!state) for (name in counted) ran[name] = 1
      for (name in path) if (name in first) { print "first\t" name; for (s in starter) broken[s] = 1 }
      for (name in broken) { listed[name] = 1; if (!(name in ran)) silent = 1 }
      for (more = 1; more;) {
        more = 0
        for (i = 1; i <= links; i++) if ((used[i] in listed) && !(user[i] in listed)) listed[user[i]] = more = 1
      }
      for (name in listed) if (!silent || !(name in ran)) print "broken\t" name
      for (name in path) if (!(name in ran)) print "idle\t" name
      if (!some) print "none"
      exit !covered
    }' "$work/out" "$work/reached.dump" "$work/form" > "$work/faults" && sort "$work/faults"
}

# breaks <promise>: a line for each path that breaks the promise in the last search, with the steps of its first
# break, which a search of one worker finds in the fewest steps. Exit 1 if a state of a break has no path.
breaks() {
  awk -v promise="$1" "$TLC_READERS"'
    function first() { if (!started++) print promise ": broken by the first state" }
    function flush(   i, steps) {
      if (!tracing) return
      tracing = 0
      if (named != states) { unnamed = 1; return }
      if (states < 2) { first(); return }
      if (step[states] in listed) return
      listed[step[states]] = 1
      steps = step[2]
      for (i = 3; i <= states; i++) steps = steps " > " step[i]
      print promise ": broken by " step[states] ": " steps
    }
    /^@!@!@STARTMSG / {
      split($2, m, ":"); code = m[1]
      if (code == 2217) states++
      else if (code != 2121) {
        flush()
        if (code == 2110) { tracing = 1; states = 0; named = 0 }
        if (code == 2107) first()
      }
      next
    }
    code == 2217 && path_of($0) { step[states] = value; named++ }
    END { flush(); exit unnamed }' "$work/out"
}
