# shellcheck shell=bash
# The reader of a model's .cfg file. check-model.sh sources it, and gives die. Runs on macOS's bash 3.2.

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

# read_model_config <file>: set promises to the promises that the file names, and statements to its other lines, which
# a search gets. It dies when the file can't be read as a .cfg file, holds a statement that isn't allowed or names no
# promise.
read_model_config() {
  local config="$1" words section="" seen=" " last="" line gap word
  tr -d '\000' < "$config" | cmp -s - "$config" || die "$config holds a NUL byte"
  words="$(config_words "$config")" || die "$config has a comment or a string that doesn't end"

  promises=() statements=()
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
}
