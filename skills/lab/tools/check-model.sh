#!/usr/bin/env bash
# Run TLC, the checker for TLA+, on one model, and say for each promise that it holds, or each path that breaks it.
#   check-model.sh <model>.tla
# It reads <model>.cfg beside the model. A promise is an INVARIANT of that file. The file may hold only INIT,
# NEXT, SPECIFICATION, INVARIANT, INVARIANTS, CONSTANT and CONSTANTS, because each other statement of TLC can cut
# the search short. A path is a named action of the model that sets the variable path to its own name.
# Stdout has a line for each promise, or for each path that breaks it, with the shortest steps to the break:
#   <promise>: holds
#   <promise>: broken by the first state
#   <promise>: broken by <path>: <step> > <step> > <path>
# Exit 0 when each promise holds, 1 when one breaks, and 2, with the cause on stderr and no line on stdout, when
# it can't say. A search must be complete: TLC's exit code and its "No error has been found" don't count.
# A path that never runs is such a cause. One form isn't found: a path whose name is computed, such as "Ju" \o "mp",
# and that is a helper or a group of a path that ran.
# It downloads TLC 1.7.4 into ${XDG_CACHE_HOME:-$HOME/.cache}/agent-factory/ on first use.
# FACTORY_MODEL_SECONDS, a whole number above 0, is the time limit of each search. Unset or empty, it's 60.
# It searches the whole model once, for its first state and the paths that run, then once for each promise, under
# a CONSTRAINT of that promise, so that TLC checks a state that breaks it and goes no further from that state.
# It runs TLC on a copy of the model, so the model's folder doesn't change.
# Needs java, curl for the download, and sha256sum or shasum. Runs on macOS's bash 3.2.
set -u
export LC_ALL=C

URL=https://github.com/tlaplus/tlaplus/releases/download/v1.7.4/tla2tools.jar
SHA256=936a262061c914694dfd669a543be24573c45d5aa0ff20a8b96b23d01e050e88

die() { printf 'check-model: %s\n' "$*" >&2; exit 2; }

work="" download="" java_pid="" timer_pid=""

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
  [ -z "$download" ] || rm -f "$download"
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

limit="${FACTORY_MODEL_SECONDS:-60}"
[[ "$limit" =~ ^0*([1-9][0-9]*)$ ]] \
  || die "FACTORY_MODEL_SECONDS must be a whole number of seconds above 0, not: '$limit'"
limit="${BASH_REMATCH[1]}"
[ "${#limit}" -le 9 ] || limit=999999999
unit=seconds
[ "$limit" != 1 ] || unit=second

# config_words <file>: the words of a .cfg file without its comments, one a line, each after its line number and
# after 1 when a space or a comment comes before it, else 0. A word also ends where TLC ends
# one with no space: around a string or an operator such as \in, between a name or a number and a sign after it,
# and between a sign and a name after it. A sign stays with a number after it, as in -1. Exit 1 if a comment or a
# string doesn't end, on its own line for a string. A line also ends at a lone carriage return, as in TLC.
config_words() {
  tr '\r' '\n' < "$1" | awk '
    function flush() { if (word != "") { print line, gap+0, word; gap = 0 }; word = "" }
    { text = text $0 "\n" }
    END {
      n = length(text); line = 1
      for (i = 1; i <= n; i++) {
        c = substr(text, i, 1); two = substr(text, i, 2)
        if (c == "\n") { flush(); line++; gap = 0; if (quoted) exit 1; continue }
        if (quoted) {
          word = word c
          if (c == "\\") word = word substr(text, ++i, 1)
          else if (c == "\"") { quoted = 0; flush() }
        }
        else if (two == "(*") { flush(); gap = 1; depth++; i++ }
        else if (depth) { if (two == "*)") { depth--; i++ } }
        else if (two == "\\*") { flush(); while (i < n && substr(text, i + 1, 1) != "\n") i++ }
        else if (c ~ /[ \t\f\v]/) { flush(); gap = 1 }
        else if (c == "\"") { flush(); word = c; quoted = 1 }
        else if (two ~ /^\\[A-Za-z]/) {
          flush()
          word = c
          while (substr(text, i + 1, 1) ~ /[A-Za-z]/) word = word substr(text, ++i, 1)
          flush()
        }
        else {
          name = (c ~ /[A-Za-z0-9_]/)
          if (word != "" && (last ? !name : c ~ /[A-Za-z_]/)) flush()
          word = word c; last = name
        }
      }
      flush()
      exit (depth || quoted)
    }'
}

tr -d '\000' < "$config" | cmp -s - "$config" || die "$config holds a NUL byte"
words="$(config_words "$config")" || die "$config has a comment or a string that doesn't end"

promises=() statements=() section="" seen=" " last=""
# keep: add $word to the statements, on the line $line, after a space when $gap is 1. The statements keep the lines
# and the spaces of the file, because TLC reads -1 only with some of them.
keep() {
  local space=""
  [ "$gap" != 1 ] || space=" "
  if [ "$line" = "$last" ]; then statements[${#statements[@]}-1]+="$space$word"; else statements+=("$word"); fi
  last="$line"
}
while read -r line gap word; do
  case "$word" in
    "") ;;
    INIT | NEXT | SPECIFICATION | CONSTANT | CONSTANTS) section=other; keep ;;
    INVARIANT | INVARIANTS) section=promises ;;
    CONSTRAINT | CONSTRAINTS | ACTION_CONSTRAINT | ACTION_CONSTRAINTS | PROPERTY | PROPERTIES | SYMMETRY | VIEW \
      | CHECK_DEADLOCK | POSTCONDITION | ALIAS | TYPE | TYPE_CONSTRAINT | _PERIODIC | _RL_REWARD)
      die "$config has the statement $word, which isn't allowed: it can cut the search short" ;;
    *)
      if [ "$section" != promises ]; then keep
      elif [[ "$seen" != *" $word "* ]]; then promises+=("$word"); seen="$seen$word "
      fi ;;
  esac
done <<< "$words"
[ "${#promises[@]}" -gt 0 ] || die "$config names no promise: give each one as an INVARIANT"

command -v java >/dev/null || die "there's no java on PATH, and TLC needs it"

# sha256 <file>: print the file's SHA-256.
sha256() {
  local sum
  if command -v sha256sum >/dev/null; then sum="$(sha256sum < "$1")"; else sum="$(shasum -a 256 < "$1")"; fi
  printf '%s' "${sum%% *}"
}

[ -n "${XDG_CACHE_HOME:-${HOME:-}}" ] || die "HOME or XDG_CACHE_HOME must be set"
cache="${XDG_CACHE_HOME:-$HOME/.cache}/agent-factory"
[[ "$cache" == /* ]] || cache="$PWD/$cache"
jar="$cache/tla2tools.jar"
if [ -e "$jar" ]; then
  if [ "$(sha256 "$jar")" != "$SHA256" ]; then
    rm -f "$jar"
    die "$jar didn't have the checksum of TLC 1.7.4, so it's removed: run again to download it"
  fi
else
  mkdir -p "$cache" && download="$(mktemp "$cache/download.XXXXXX")" || die "can't write in $cache"
  curl -fsSL -o "$download" "$URL" || die "can't download tla2tools.jar from $URL"
  [ "$(sha256 "$download")" = "$SHA256" ] \
    || die "the tla2tools.jar from $URL doesn't have the checksum of TLC 1.7.4, so it's removed"
  mv "$download" "$jar" || die "can't write $jar"
  download=""
fi

work="$(mktemp -d)" || die "can't make a temporary folder"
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
  (cd "$work" && exec java -XX:+UseParallelGC -cp "$jar" tlc2.TLC -tool -workers 1 -deadlock "$@" \
    -config run.cfg -metadir meta "$module") > "$work/out" 2>&1 < /dev/null &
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

# cause: what TLC printed about why it stopped: its lines outside any message, and its error messages but those of
# a broken promise.
cause() {
  awk '
    /^@!@!@STARTMSG / { split($2, m, ":"); inside = 1
      show = (m[2] == 1 || m[2] == 2) && m[1] != 2110 && m[1] != 2107 && m[1] != 2121; next }
    /^@!@!@ENDMSG / { inside = 0; next }
    /^(Picked up|Parsing file|Semantic processing) / { next }
    !inside || show' "$work/out" | grep -v '^[[:space:]]*$' | head -n 30
}

# judge: exit 2 unless the last search was complete, with no error but a broken promise.
judge() {
  if [ "$code" != 0 ] && [ "$code" != 12 ] || ! awk '
    /^@!@!@STARTMSG / { split($2, m, ":")
      if ((m[2] == 1 || m[2] == 2) && m[1] != 2110 && m[1] != 2107 && m[1] != 2121) bad = 1 }
    /^[0-9]+ states generated, .* 0 states left on queue\./ { complete = 1 }
    END { exit (bad || !complete) }' "$work/out"; then
    printf 'check-model: TLC stopped before it finished a search of %s (exit %s):\n' "$model" "$code" >&2
    cause >&2
    exit 2
  fi
}

# path_setters <file.tla>... <file.cfg>: what the text says about the operators of the modules that can set path: those
# whose definition, with each operator that it uses, has path and a prime. The text can't say which of them is a path,
# because a name can be computed. Exit 1 if a .tla file has no module.
#   setter <name>       the operator can set path
#   uses <name> <name>  a setter uses another setter, directly or not
#   named <name>        the setter's own name is a string anywhere in the files, so it's a path
#   part <name>         the operator isn't named, and is used by a named one or uses one
path_setters() {
  awk '
    function word(t) { return t ~ /^[A-Za-z0-9_]+$/ }
    function add(t) { token[++count] = t }
    function read_line(rest,   at) {
      if (ended) return
      if (!modules) {
        if (!match(rest, /----+[ \t]*MODULE/)) return
        rest = substr(rest, RSTART)
      }
      while (rest != "") {
        if (depth) {
          at = match(rest, /\(\*|\*\)/)
          if (!at) return
          if (substr(rest, at, 1) == "(") depth++; else depth--
          rest = substr(rest, at + 2)
          continue
        }
        if (match(rest, /^[ \t\f\v]+/)) { rest = substr(rest, RLENGTH + 1); continue }
        if (rest ~ /^\(\*/) { depth = 1; rest = substr(rest, 3); continue }
        if (rest ~ /^\\\*/) return
        if (match(rest, /^====+/)) { add("----"); if (--modules <= 0) { ended = 1; return } }
        else if (match(rest, /^----+[ \t]*MODULE/)) { add("----"); modules++ }
        else if (match(rest, /^----+/)) add("----")
        else {
          if (!match(rest, /^("([^"\\]|\\.)*"|[A-Za-z0-9_]+|\\[A-Za-z]+)/) && !match(rest, symbols)) RLENGTH = 1
          add(substr(rest, 1, RLENGTH))
          if (rest ~ /^"/) string[substr(rest, 2, RLENGTH - 2)] = 1
        }
        rest = substr(rest, RLENGTH + 1)
      }
    }
    # find_heads: head[i] is the place of the == of a definition whose name or left operand side starts at i.
    function find_heads(   i, j, nested, before) {
      for (i = 1; i <= count; i++) {
        if (token[i] != "==") continue
        j = i - 1
        if (token[j] ~ /^[])]$/) {
          for (nested = 0; j > 0; j--) {
            if (token[j] ~ /^[])]$/) nested++
            if (token[j] ~ /^[[(]$/ && --nested == 0) break
          }
          j--
        }
        head[j] = i
        before = token[j - 1]
        if (before == ")" && !word(token[j - 2]) && token[j - 3] == "(") before = token[j - 2]
        if (!word(before) && before !~ /^(["}\047]|----|[])]|>>|\^[+*#])/) symbol[j] = before
      }
    }
    function use(name, t) { uses[name] = uses[name] " " t }
    function open_definition(name, operand) {
      if (!operand) operator[name] = 1
      defined[name] = 1; open[++opened] = name; level[opened] = lets
    }
    function read_definitions(   i, j, t) {
      for (i = 1; i <= count; i++) {
        t = token[i]
        if (i in head) {
          while (opened && level[opened] >= lets) opened--
          open_definition(t, i in symbol)
          if (i in symbol) open_definition(symbol[i])
          i = head[i]
          continue
        }
        if (t == "LET") { lets++; continue }
        if (t == "IN") { while (opened && level[opened] >= lets) opened--; lets--; continue }
        if (t == "----" || !lets && t ~ /^(THEOREM|LEMMA|PROPOSITION|COROLLARY|ASSUME|ASSUMPTION|AXIOM|VARIABLES?|CONSTANTS?|RECURSIVE)$/) {
          opened = lets = 0
          continue
        }
        if (t == "<-") {
          for (j = i + 1; j <= count && token[j] != "," && !(j in head) && !(word(token[j]) && word(token[j - 1])); j++)
            use(token[i - 1], token[j])
          continue
        }
        if (t == "ENABLED" && word(token[i + 1])) {
          for (i++; token[i + 1] == "!"; i += 2) {}
          continue
        }
        if (word(t) && (token[i - 1] == "." \
          || token[i - 1] ~ /^[[,]$/ && token[i + 1] ~ /^(:|\|->)$/)) continue
        for (j = 1; j <= opened; j++) use(open[j], t)
      }
    }
    # reach <name>: fill reached with the name and each token that its definition uses, directly or not.
    function reach(name,   queue, first, last, part, n, i) {
      split("", reached); reached[name] = 1; queue[first = last = 1] = name
      for (; first <= last; first++) {
        n = split(uses[queue[first]], part, " ")
        for (i = 1; i <= n; i++) if (!(part[i] in reached)) { reached[part[i]] = 1; queue[++last] = part[i] }
      }
    }
    function start_file() {
      if (FNR != 1) return
      if (NR > 1 && !ended && !modules) failed = 1
      add("----"); depth = ended = 0; modules = (FILENAME ~ /\.cfg$/)
    }
    BEGIN {
      symbols = "^(/\\\\|\\\\/|\\\\\\\\|==|<-|\\|->|->|<<|>>|=>|<=>|<=|=<|>=|\\.\\.\\.?|\\+\\+|--|\\*\\*|//|\\^[\\^+*#]" \
        "|%%|##|\\$\\$|\\?\\?|!!|&&|\\|\\||@@|:>|<:|::?=|\\|-|-\\||\\|=|=\\|)"
    }
    { start_file(); n = split($0, line, "\r"); for (i = 1; i <= n; i++) read_line(line[i]) }
    END {
      if (failed) exit 1
      find_heads(); read_definitions()
      for (name in defined) {
        reach(name)
        if (!("path" in reached) || !("\047" in reached)) continue
        if (name in operator) setter[name] = 1
        if (name in string) { path[name] = 1; for (t in reached) part[t] = 1 }
      }
      for (name in defined) {
        reach(name)
        for (t in reached) {
          if (t in path) part[name] = 1
          if (t != name && (t in setter) && (name in setter)) print "uses", name, t
        }
      }
      for (name in setter) print "setter", name
      for (name in path) print "named", name
      for (name in part) if (!(name in path)) print "part", name
    }' "$@"
}

# unrun_paths: "idle <name>" for each path that the last search never ran, and "unsure <name>" for each operator that
# can be such a path. A path ran when a state that TLC dumped after the first states has its name, or when the
# coverage counts it. Idle are the named setters that didn't run, and each action that the coverage counts as never
# run, unless it's only a part of a path, or has one as a part: TLC gives such a count the name of a helper or of the
# next states. Unsure is each other setter that didn't run, unless a path that ran uses it, as a helper, or it uses
# one, as a group. So a path that isn't named, and is itself a helper or a group of a path that ran, isn't in the list.
# Exit 1 if the output has no coverage or the modules can't be read.
unrun_paths() {
  local file files=("$work/$module.tla")
  while read -r file; do
    file="$work/${file##*/}"
    [ ! -f "$file" ] || [ "$file" = "${files[0]}" ] || files+=("$file")
  done <<< "$(sed -n 's/^Parsing file //p' "$work/out")"
  [ -f "$work/reached.dump" ] || : > "$work/reached.dump"
  path_setters "${files[@]}" "$work/run.cfg" > "$work/setters" || return 1
  awk '
    FILENAME == ARGV[1] && /^@!@!@STARTMSG / {
      split($2, m, ":"); action = (m[1] == 2772); if (m[1] == 2202) covered = 1; next
    }
    FILENAME == ARGV[1] && /^Finished computing initial states: / {
      first = $5
      if (match($0, /with [0-9]+ of them distinct/)) first = substr($0, RSTART + 5) + 0
    }
    FILENAME == ARGV[1] && action && /^</ {
      n = split($0, part, ":"); name = substr($1, 2)
      if (part[n] + 0 > 0) ran[name] = 1; else idle[name] = 1
      action = 0
    }
    FILENAME == ARGV[2] && /^State [0-9]+:/ { state = $2 + 0 }
    FILENAME == ARGV[2] && state > first && /^(\/\\ )?path = ".*"$/ {
      sub(/^[^"]*"/, ""); sub(/"$/, ""); ran[$0] = path[$0] = 1
    }
    FILENAME != ARGV[3] { next }
    $1 == "setter" { setter[$2] = 1 }
    $1 == "uses" { user[++links] = $2; used[links] = $3 }
    $1 == "named" { idle[$2] = path[$2] = 1 }
    $1 == "part" { delete idle[$2] }
    END {
      for (name in idle) if (!(name in ran)) print "idle", name
      for (i = 1; i <= links; i++) {
        if ((user[i] in path) && (user[i] in ran)) linked[used[i]] = 1
        if ((used[i] in path) && (used[i] in ran)) linked[user[i]] = 1
      }
      for (name in setter) if (!(name in ran) && !(name in idle) && !(name in linked)) print "unsure", name
      exit !covered
    }' "$work/out" "$work/reached.dump" "$work/setters" > "$work/unrun" && sort "$work/unrun"
}

# breaks <promise>: a line for each path that breaks the promise in the last search, with the steps of its first
# break, which a search of one worker finds in the fewest steps. Exit 1 if a state of a break has no path.
breaks() {
  awk -v promise="$1" '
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
    code == 2217 && /^(\/\\ )?path = ".*"$/ { sub(/^[^"]*"/, ""); sub(/"$/, ""); step[states] = $0; named++ }
    END { flush(); exit unnamed }' "$work/out"
}

printf '%s\n' ${statements[@]+"${statements[@]}"} > "$work/run.cfg"
search -coverage 1 -dump reached
judge
! grep -q '^Finished computing initial states: 0 ' "$work/out" || die "$model has no first state"
unrun="$(unrun_paths)" || die "can't read which paths $model has, or which of them ran"
if [ -n "$unrun" ]; then
  idle="$(sed -n 's/^idle //p' <<< "$unrun" | tr '\n' ' ')"
  unsure="$(sed -n 's/^unsure //p' <<< "$unrun" | tr '\n' ' ')"
  [ -z "$idle" ] || printf 'check-model: these paths of %s never run: %s\n' "$model" "${idle% }" >&2
  [ -z "$unsure" ] || printf 'check-model: these operators of %s can be paths that never run: %s\n%s\n' "$model" \
    "${unsure% }" "Each can set path, but no path that ran uses it, or is a part of it." >&2
  exit 2
fi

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
