# shellcheck shell=bash
# The text of a .factory/config, and the defaults of the docs folders. Source it. Runs on macOS's bash 3.2.

# config_text [file]: print the config in <file>, or on stdin, without the CR at the end of each line.
config_text() { sed $'s/\r$//' "$@"; }

# docs_dir_defaults: set each of DOCS_DIR, SPECS_DIR and ADRS_DIR that is unset or empty to its default.
docs_dir_defaults() {
  DOCS_DIR="${DOCS_DIR:-docs}"; SPECS_DIR="${SPECS_DIR:-docs/specs}"; ADRS_DIR="${ADRS_DIR:-docs/adrs}"
}
