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
# It downloads TLC 1.7.4 into ${XDG_CACHE_HOME:-$HOME/.cache}/agent-factory/ on first use.
# FACTORY_MODEL_SECONDS, a whole number above 0, is the time limit of each search. Unset or empty, it's 60.
# It searches the whole model once, for its first state and the paths that run, then once for each promise, under
# a CONSTRAINT of that promise, so that TLC checks a state that breaks it and goes no further from that state.
# It runs TLC on a copy of the model, so the model's folder doesn't change. TLC gets a temporary folder of its own,
# because two runs of TLC at once in one folder break each other's modules.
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

# model_form <file.tla>...: how the modules keep the form of a path, in tab-separated lines. The first one is the
# model. Exit 1 if a file has no module.
#   path <name>         the definition writes path' = "<name>"
#   broken <name>       the definition or the statement, such as VARIABLES of <module>, breaks the form
#   uses <name> <name>  the definition has the name of another one in it
# A place in a LET belongs to the definition around it. The word path breaks the form in each place that
# read_places doesn't list.
model_form() {
  awk '
    function word(t) { return t ~ /^[A-Za-z0-9_]+$/ }
    function add(t) { token[++count] = t; file_of[count] = files }
    function read_line(rest,   at, t) {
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
        if (rest ~ /^----+[ \t]*MODULE/) modules++
        if (!match(rest, /^(----+|====+|"([^"\\]|\\.)*"|[A-Za-z0-9_]+|\\[A-Za-z]+)/) && !match(rest, symbols))
          RLENGTH = 1
        t = substr(rest, 1, RLENGTH)
        rest = substr(rest, RLENGTH + 1)
        sub(/^----+$/, "----", t); sub(/^====+$/, "====", t)
        add(t == "\\land" ? "/\\" : t == "\\lor" ? "\\/" : t)
        if (t == "====" && --modules <= 0) { ended = 1; return }
      }
    }
    # name_before <i>: the place of the name of the definition that has its == at i, or of its last operand.
    function name_before(i,   nested) {
      if (token[--i] !~ /^[])]$/) return i
      for (; i > 1; i--) {
        if (token[i] ~ /^[])]$/) nested++
        if (token[i] ~ /^[[(]$/ && --nested == 0) break
      }
      return i - 1
    }
    # find_owners: owner[i] is the definition or the statement that the token at i is in.
    function find_owners(   i, lets, module, nested, name, head, starts) {
      for (i = 1; i <= count; i++) {
        if (token[i] == "LET") lets++
        else if (token[i] == "IN") lets--
        else if (lets) continue
        else if (token[i] == "==") head[name_before(i)] = 1
        else if (token[i] ~ statement || token[i] == "INSTANCE" && token[i - 1] != "==") starts[i] = 1
      }
      for (i = 1; i <= count; i++) {
        if (token[i] ~ /^(----|====)$/) name = ""
        if (token[i] == "MODULE") module[++nested] = token[i + 1]
        if (i in head) {
          name = (token[i - 1] ~ infix) ? token[i - 1] : token[i]
          defined[name] = 1
        }
        else if (i in starts) name = token[i] " of " module[nested]
        owner[i] = name
        foreign[i] = (nested != 1 || file_of[i] != 1)
        if (token[i] == "====") nested--
      }
    }
    # ends_part <t>: a definition, or an operand that is a string, can end before the token t.
    function ends_part(t) { return word(t) || t ~ /^(-[.]|----|====)$/ }
    # is_subscript <i>: the part that starts at the token at i is a subscript, also in brackets, as in _(vars).
    function is_subscript(i) {
      if (token[i - 1] == "(") i--
      return token[i - 1] ~ /^([WS]F)?_$/
    }
    # in_tuple <i>: the token at i is in a tuple of variables that is a subscript or a whole definition.
    function in_tuple(i,   from, to) {
      for (from = i; (token[from] in variable) || token[from] == ","; from--);
      for (to = i; (token[to] in variable) || token[to] == ","; to++);
      if (token[from] != "<<" || token[to] != ">>") return 0
      if (is_subscript(from)) return 1
      if (token[from - 1] != "==" || !ends_part(token[to + 1])) return 0
      return tuple[token[from - 2]] = 1
    }
    function writes_name(i) {
      return token[i + 1] == "\047" && token[i + 2] == "=" && token[i + 3] == "\"" owner[i] "\"" \
        && (ends_part(token[i + 4]) || token[i + 4] ~ /^(\/\\|\\\/|=>|[]),}]|>>)$/ \
          || token[i + 4] == "[" && token[i + 5] == "]")
    }
    function read_places(   i, j, t) {
      for (i = 1; i <= count; i++) if (token[i] ~ /^VARIABLES?$/)
        for (j = i + 1; j; j = (token[j + 1] == ",") ? j + 2 : 0) variable[token[j]] = listed[j] = 1
      for (i = 1; i <= count; i++) {
        t = token[i]
        if (t == "\047" && (!(token[i - 1] in variable) || token[i - 2] ~ /^[!.]$/)) broken[owner[i]] = 1
        if (t != "path") continue
        if (foreign[i]) broken[owner[i]] = 1
        else if (listed[i] || token[i + 1] ~ /^(=|#|\/=|\\in|\\notin)$/) continue
        else if (writes_name(i)) path[owner[i]] = 1
        else if (!is_subscript(i) && !in_tuple(i)) broken[owner[i]] = 1
      }
      for (i = 1; i <= count; i++) {
        t = token[i]
        if ((t in tuple) && token[i + 1] != "==" && !is_subscript(i)) broken[owner[i]] = 1
        sub(/^([WS]F)?_/, "", t)
        if ((t in defined) && owner[i] != "" && t != owner[i] && !((owner[i], t) in uses)) {
          uses[owner[i], t] = 1
          print "uses\t" owner[i] "\t" t
        }
      }
    }
    BEGIN {
      statement = "^(THEOREM|LEMMA|PROPOSITION|COROLLARY|ASSUME|ASSUMPTION|AXIOM|VARIABLES?|CONSTANTS?|RECURSIVE)$"
      doubled = "\\+\\+|--|\\*\\*|//|\\^\\^|%%|##|&&|\\|\\||[$][$]|[?][?]|!!|@@"
      symbols = "^(/\\\\|\\\\/|==|=>|/=|<<|>>|[.][.]|-[.]|" doubled ")"
      infix = "^(\\\\[A-Za-z]+|" doubled ")$"
    }
    FNR == 1 {
      if (NR > 1 && !ended && !modules) failed = 1
      add("----"); files++; depth = ended = modules = 0
    }
    { n = split($0, line, "\r"); for (i = 1; i <= n; i++) read_line(line[i]) }
    END {
      if (failed) exit 1
      find_owners(); read_places()
      for (name in path) print "path\t" name
      for (name in broken) print "broken\t" name
    }' "$@"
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
  model_form "${files[@]}" > "$work/form" || return 1
  awk -F'\t' '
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
    FILENAME == ARGV[2] && /^(\/\\ )?path = ".*"$/ {
      sub(/^[^"]*"/, ""); sub(/"$/, ""); ran[$0] = 1; if (state <= firsts) first[$0] = 1
    }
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
