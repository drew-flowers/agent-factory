#!/usr/bin/env bash
# Run TLC, the checker for TLA+, on one model, and say for each promise that it holds, or each path that breaks it.
#   check-model.sh <model>.tla
# It reads <model>.cfg beside the model. A promise is an INVARIANT of that file. The file may hold only INIT,
# NEXT, SPECIFICATION, INVARIANT, INVARIANTS, CONSTANT and CONSTANTS, because each other statement of TLC can cut
# the search short. A path is a named action of the model that sets the variable path to its own name. The runner
# takes only a model that keeps one form, so that a path ran exactly when a state has its name in path:
#   - A path writes path' = "<its own name>" in its own definition, and no two paths have one name.
#   - Nothing else gives path a next value. The mark ' comes only right after the name of a variable.
#   - No INSTANCE renames path. A first state gives path a value that isn't the name of a path.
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

# model_form <file.tla>... <file.cfg>: how the operators of the modules keep the form of a path, in tab-separated lines.
# Exit 1 if a .tla file has no module.
#   path <name>         the operator writes path' = "<name>" in its own definition
#   broken <name>       the definition breaks the form: it gives path a next value in another way, it has a prime that
#                       isn't right after a variable, it renames path, or it's one of two paths of that name.
#                       An INSTANCE outside a definition has the name INSTANCE <module>.
#   uses <name> <name>  the definition of an operator has the name of another one
# A path' that only reads the value, such as one after = or in a call of a standard operator, breaks nothing.
model_form() {
  awk '
    function word(t) { return t ~ /^[A-Za-z0-9_]+$/ }
    function add(t) { token[++count] = t }
    # symbol_of <t>: the symbol for "and" or "or" that is the same operator as the word t, or t itself.
    function symbol_of(t) { return t == "\\land" ? "/\\" : t == "\\lor" ? "\\/" : t }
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
        if (match(rest, /^====+/)) { add("===="); if (--modules <= 0) { ended = 1; return } }
        else if (match(rest, /^----+[ \t]*MODULE/)) { add("----"); add("MODULE"); modules++ }
        else if (match(rest, /^----+/)) add("----")
        else {
          if (!match(rest, /^("([^"\\]|\\.)*"|[A-Za-z0-9_]+|\\[A-Za-z]+)/) && !match(rest, symbols)) RLENGTH = 1
          add(symbol_of(substr(rest, 1, RLENGTH)))
        }
        rest = substr(rest, RLENGTH + 1)
      }
    }
    # find_heads: head[i] is the place of the == of a definition whose name or left operand side starts at i, and
    # symbol[i] is its name when that is a symbol.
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
        if (!word(before) && before !~ /^(["}\047]|----|====|[])]|>>|\^[+*#])/) symbol[j] = before
        defined[(j in symbol) ? symbol[j] : token[j]] = 1
      }
    }
    # next_name <i>: the place of the next name in the list of names that has one at i, or 0.
    function next_name(i) { return token[i + 1] == "," ? i + 2 : 0 }
    function read_modules(   i, j, module, outer, nested) {
      for (i = 1; i <= count; i++) {
        if (token[i] == "MODULE" && token[i - 1] == "----") { outer[++nested] = module; module = token[i + 1] }
        else if (token[i] == "====" && nested) module = outer[nested--]
        else if (token[i] == "EXTENDS") 
          for (j = i + 1; j; j = next_name(j)) extended[module, ++extends[module]] = token[j]
        else if (token[i] ~ /^VARIABLES?$/)
          for (j = i + 1; j; j = next_name(j)) variable[module, token[j]] = declared[token[j]] = 1
        else if (token[i] ~ /^CONSTANTS?$/)
          for (j = i + 1; j; j = (token[j] == ",") ? j + 1 : 0) for (; j < span_end(j); j++) defined[token[j]] = 1
      }
    }
    # inherits <module> <name>: the module has the variable from a module that it extends.
    function inherits(module, name,   i) {
      for (i = 1; i <= extends[module]; i++)
        if (((extended[module, i], name) in variable) || inherits(extended[module, i], name)) return 1
      return 0
    }
    function is_variable(name,   i) {
      for (i = inside; i; i--) if (((i, name) in seen) || inherits(module_at[i], name)) return 1
      return 0
    }
    # span_end <i>: the place after the expression that starts at i, as far as one with no infix operator goes.
    function span_end(i,   j, nested) {
      for (j = i; j <= count; j++) {
        if (token[j] ~ /^([[({]|<<)$/) nested++
        else if (token[j] ~ /^([])}]|>>)$/) { if (!nested--) return j }
        else if (token[j] ~ /^(----|====|==)$/) return j
        else if (!nested && (token[j] ~ /^(,|\/\\|\\\/|=>)$/ || (j in head) || (j - 1 in head))) return j
        if (!nested && j > i && token[j] ~ /^[A-Za-z0-9_"]/ && token[j - 1] ~ /^([A-Za-z0-9_"].*|[])}]|>>)$/) return j
      }
      return j
    }
    function open_definition(i, name,   j) {
      open[++opened] = i; level[opened] = lets; name_of[i] = name; outer_of[i] = (opened > 1) ? open[opened - 1] : 0
      plain[name] = 1
      if (!(i in head)) return
      for (j = i; j < head[i]; j++) if (j > i || (i in symbol)) param[i, token[j]] = 1
      if (i in symbol) param[i, token[i - 2]] = 1
    }
    function is_param(d, t) { for (; d; d = outer_of[d]) if ((d, t) in param) return 1; return 0 }
    # standard <t>: an operator symbol of TLA+ or of its standard modules, which takes a value and assigns nothing.
    function standard(t) {
      return t ~ /^(\\[A-Za-z]+|[-+*#=<>|&@%^$?:.\/]+)$/ && t !~ /^(==|=>|<<|>>|:|\.|----+|====+)$/ && !(t in defined)
    }
    # reads <i>: the prime at i, after path, only reads the next value of path.
    function reads(i, d,   j, nested) {
      if (token[i - 2] == "IF") return 1
      if (token[i + 1] ~ /^(=|\\in)$/) return 0
      if (standard(token[i + 1]) || standard(token[i - 2]) || token[i - 2] ~ /^(THEN|ELSE)$/) return 1
      if (token[i + 1] !~ /^([]),}]|>>)$/) return 0
      for (j = i - 2; j > d; j--) {
        if (token[j] ~ /^([])}]|>>)$/) nested++
        else if (token[j] ~ /^([[({]|<<)$/ && !nested--) break
      }
      if (token[j] == "<<" && token[call_end(i + 1)] == ">>" && token[call_end(i + 1) + 1] == "=") return 0
      if (token[j] != "(") return j > d
      return word(token[j - 1]) && token[j - 1] !~ /^(IF|THEN|ELSE|CASE|IN|UNCHANGED|ENABLED)$/ \
        && !(token[j - 1] in defined) && !is_param(d, token[j - 1])
    }
    # ends_name <i>: the text at i starts no operator that would go on with the string before it.
    function ends_name(i) {
      return word(token[i]) || token[i] ~ /^(\/\\|\\\/|=>|[]),}]|>>|----|====)$/ || token[i] == "[" && token[i + 1] == "]"
    }
    function add_span(from, to, d, renames) {
      span_from[++spans] = from; span_to[spans] = to; span_in[spans] = d; span_renames[spans] = renames
    }
    function in_box(i,   nested) {
      for (; i > 0; i--) {
        if (token[i] ~ /^([])}]|>>)$/) nested++
        else if (token[i] ~ /^([[({]|<<)$/ && --nested == 0) return token[i - 1] == "]" && token[i - 2] == "["
      }
      return 0
    }
    function read_definitions(   i, d, t, name) {
      for (i = 1; i <= count; i++) {
        t = token[i]
        if (t == "MODULE" && token[i - 1] == "----") { module_at[++inside] = token[i + 1]; i++; continue }
        if (i in head) {
          while (opened && level[opened] >= lets) opened--
          open_definition(i, (i in symbol) ? symbol[i] : t)
          i = head[i]
          continue
        }
        if (t == "LET") { if (opened) plain[name_of[open[opened]]] = 0; lets++; continue }
        if (t == "IN") { while (opened && level[opened] >= lets) opened--; lets--; continue }
        if (t == "====" && inside) {
          for (name in seen) { split(name, part, SUBSEP); if (part[1] == inside) delete seen[name] }
          inside--
        }
        if (t ~ /^(----|====)$/ || !lets && t ~ statement) {
          opened = lets = 0
          if (t ~ /^VARIABLES?$/) for (d = i + 1; d; d = next_name(d)) seen[inside, token[d]] = 1
          continue
        }
        if (t == "INSTANCE" && token[i - 1] != "==") { opened = 0; open_definition(i, "INSTANCE " token[i + 1]) }
        if (t == "<-" && !inside) {
          name = token[i - 1]; d = i + 1
          if (token[d] == "[") d += 3
          defined[name] = replaced[name, token[d]] = uses[name, token[d]] = 1
          continue
        }
        if (!opened) continue
        d = open[opened]; name = name_of[d]
        if (word(t) && t !~ /^(UNCHANGED|IF|CASE|CHOOSE|LAMBDA|ENABLED)$/) {
          if (token[i - 1] == "." || token[i - 1] ~ /^[[,]$/ && token[i + 1] ~ /^(:|\|->)$/) continue
          uses[name, t] = 1
          if (token[i + 1] == "(" && !is_param(d, t)) { call[t, ++calls[t]] = i + 2; call_in[t, calls[t]] = d }
        }
        else if (t !~ /^([][(){},!]|<<|>>)$/) plain[name] = 0
        if (t == "UNCHANGED") add_span(i + 1, span_end(i + 1), d, 0)
        if (t ~ /^_/ && token[i - 1] == "]" && !in_box(i - 1)) {
          token[i] = substr(t, 2); add_span(i, (token[i] == "") ? span_end(i + 1) : i + 1, d, 0)
        }
        if (t == "<-") {
          if (token[i + 1] != "path" || span_end(i + 1) != i + 2) {
            if (token[i - 1] == "path") broken[name] = 1; else add_span(i + 1, span_end(i + 1), d, 1)
          }
          else if (token[i - 1] != "path") broken[name] = 1
        }
        if (t != "\047") continue
        if (!word(token[i - 1]) || token[i - 2] ~ /^[!.]$/ || !is_variable(token[i - 1])) broken[name] = 1
        else if (token[i - 1] == "path") {
          if (token[i + 1] == "=" && token[i + 2] == "\"" name "\"" && ends_name(i + 3)) {
            if (path[name] && path[name] != d) broken[name] = 1
            path[name] = d
          }
          else if (!reads(i, d)) broken[name] = 1
        }
      }
    }
    # find_names: names_path holds path, and each operator that is only another name of it or a tuple that has it.
    function find_names(   more, u, pair) {
      names_path["path"] = more = 1
      while (more) {
        more = 0
        for (u in uses) {
          split(u, pair, SUBSEP)
          if (!(pair[2] in names_path) || (pair[1] in names_path)) continue
          if (plain[pair[1]] || (u in replaced)) names_path[pair[1]] = more = 1
        }
      }
      for (u in names_path) if (u != "path" && (u in declared)) broken[u] = 1
    }
    # judge_spans: a definition breaks the form when it holds path unchanged or renames it, also through an operator
    # that does so with an operand.
    function judge_spans(   s, i, d, keeps, hit, computes, called) {
      for (s = 1; s <= spans; s++) {
        d = span_in[s]; keeps = hit = computes = 0
        for (i = span_from[s]; i < span_to[s]; i++) {
          if (word(token[i]) || token[i] ~ /^_/) {
            if (token[i - 1] == ".") continue
            if (token[i] in names_path) hit = 1
            if (is_param(d, token[i])) keeps = 1
          }
          else if (token[i] !~ /^([][(){},!]|<<|>>)$/) computes = 1
        }
        if (span_renames[s] && computes) continue
        if (hit) broken[name_of[d]] = 1
        for (; keeps && d; d = outer_of[d]) {
          if (d in keeper) continue
          keeper[d] = 1
          called = name_of[d]
          for (i = 1; i <= calls[called]; i++)
            add_span(call[called, i], call_end(call[called, i]), call_in[called, i], 0)
        }
      }
    }
    function call_end(i) { while (token[i = span_end(i)] == ",") i++; return i }
    BEGIN {
      statement = "^(THEOREM|LEMMA|PROPOSITION|COROLLARY|ASSUME|ASSUMPTION|AXIOM|VARIABLES?|CONSTANTS?|RECURSIVE)$"
      symbols = "^(/\\\\|\\\\/|\\\\\\\\|==|<-|\\|->|->|<<|>>|=>|<=>|<=|=<|>=|/=|\\.\\.\\.?|\\+\\+|--|\\*\\*|//|\\^[\\^+*#]" \
        "|%%|##|\\$\\$|\\?\\?|!!|&&|\\|\\||@@|:>|<:|::?=|\\|-|-\\||\\|=|=\\|)"
    }
    FNR == 1 {
      if (NR > 1 && !ended && !modules) failed = 1
      add("----"); depth = ended = 0; modules = (FILENAME ~ /\.cfg$/)
    }
    { n = split($0, line, "\r"); for (i = 1; i <= n; i++) read_line(line[i]) }
    END {
      if (failed) exit 1
      find_heads(); read_modules(); read_definitions(); find_names(); judge_spans()
      for (name in path) if (path[name]) print "path\t" name
      for (name in broken) print "broken\t" name
      for (u in uses) {
        split(u, pair, SUBSEP)
        if (pair[1] != pair[2] && (pair[2] in defined)) print "uses\t" pair[1] "\t" pair[2]
      }
    }' "$@"
}

# path_faults: the faults of the paths in the last search, in tab-separated lines. Exit 1 if the output has no
# coverage or the modules can't be read.
#   broken <name>  the operator breaks the form of a path, or uses one that does, directly or not. The operator that
#                  gives the first states breaks it when one of them has the name of a path. An operator whose name
#                  a state has isn't here, unless each operator that breaks the form has such a state.
#   none           no operator of the model is a path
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
  model_form "${files[@]}" "$work/run.cfg" > "$work/form" || return 1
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
  printf 'check-model: these operators of %s break the form of a path, or use one that does: %s\n' \
    "$model" "$(named broken)" >&2
  printf '%s\n' "Each path writes path' = \"<its own name>\" in its own definition, and no two paths have one name." \
    "Nothing else gives path a next value. The mark ' comes only right after the name of a variable." \
    "No INSTANCE renames path. A first state gives path a value that isn't the name of a path." >&2
  [ -z "$(named first)" ] || printf 'A first state has the name of these paths: %s\n' "$(named first)" >&2
  exit 2
fi
! grep -qx none <<< "$faults" || die "$model has no path: no operator writes path' = \"<its own name>\""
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
