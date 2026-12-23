# model-form.awk <file.tla>...: how the modules keep the form of a path, in tab-separated lines. The first one is the
# model. Exit 1 if a file has no module.
#   path <name>         the definition writes path' = "<name>"
#   broken <name>       the definition or the statement, such as VARIABLES of <module>, breaks the form
#   uses <name> <name>  the definition has the name of another one in it
# A place in a LET belongs to the definition around it. The word path breaks the form in each place that
# read_places doesn't list.
# check-model.sh runs it as awk -f. Runs on macOS's awk.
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
}
