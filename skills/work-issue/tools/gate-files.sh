# shellcheck shell=bash
# Which files of the trunk are the gate's. land.sh and merge-gate.sh source this file, and each sets own, the gate's
# folder from the checkout's root. Runs on macOS's bash 3.2.
: "${own-}"

# gate_files <trunk>: print the path of each file of origin/<trunk> that is the gate's, from the checkout's root, each
# ended by a NUL: every file of the gate's folder, because the gate can source any of them.
gate_files() { git ls-tree -r -z --name-only "origin/$1" -- "$own/"; }
