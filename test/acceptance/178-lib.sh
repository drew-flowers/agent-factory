# shellcheck shell=bash
# For the #178 tests: a way to read the code of the gate, $GATE, and of trunk.sh, $TRUNK_SH.
# Source test/lib/factory.sh first.
# code <file>: the lines of <file> that aren't blank or whole-line comments, as "<line number>:<line>".
code() {
  grep -nvE '^[[:space:]]*(#|$)' "$1"
}
