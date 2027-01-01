# shellcheck shell=bash
# The one reader of a "## <name>" section of an issue body. Source it. Runs on macOS's bash 3.2.

# section_def: print the jq function section, for the front of a jq program. section($name) and section($name; $o)
# read an issue's body, or null, and give the lines of its "## <name>" sections, as an array, each with no CR at its
# end. <name> is a regex. A section ends at the next heading of level 1 or 2. $o names the options that are on:
#   loose   the case of <name> doesn't count, up to 3 spaces may come before a heading, and "#"s may follow <name>
#   fences  a fence opens a code block, and no line of a code block is in a section. A fence of the same character, at
#           least as long, with only white space after it, closes the block. A run of backticks with a backtick later
#           in its line is no fence.
#   breaks  a section also ends at a thematic break: a line of three or more "-", "*" or "_"
# section($name) has loose and fences on. The program runs in --jq, whose regexps are Go's, with no lookahead or
# lookbehind.
section_def() {
  printf '%s' 'def section($name; $o): (if $o.loose then "^ {0,3}" else "^" end) as $start
  | reduce ((. // "") | split("\n")[] | sub("\r$"; "")) as $l ({in: false, fence: null, out: []};
    (if $o.fences then [$l | capture("^ {0,3}(?:(?<b>`{3,})[^`]*$|(?<t>~{3,}))") | .b // .t] | first else null end) as $f
    | if .fence != null then .fence as $open
        | (if ($l | test("^ {0,3}" + $open + $open[0:1] + "*[ \t]*$")) then .fence = null else . end)
      elif $f != null then .fence = $f
      elif ($l | test($start + "#{1,2}([ \t]|$)")) then
        .in = ($l | test($start + "##[ \t]+" + $name + (if $o.loose then "[ \t#]*$" else "[ \t]*$" end);
                         if $o.loose then "i" else "" end))
      elif $o.breaks and ($l | test("^[ \t\r\f\u000b]*(---+|\\*\\*\\*+|___+)[ \t\r\f\u000b]*$")) then .in = false
      elif .in then .out += [$l]
      else . end)
  | .out;
  def section($name): section($name; {loose: true, fences: true}); '
}
