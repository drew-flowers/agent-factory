#!/usr/bin/env bash
# Promote rendered assets into the project's canon (design/canon/). Only with the owner's say-so:
# canon is what every future asset is compared against.
#   approve.sh <project-dir> <asset> [asset ...]
set -eu
PROJECT="$(cd "${1:?usage: approve.sh <project-dir> <asset> ...}" && pwd)"; shift
[ $# -gt 0 ] || { echo "name at least one asset" >&2; exit 1; }
mkdir -p "$PROJECT/design/canon"
for n in "$@"; do
  cp "$PROJECT/out/$n.aseprite" "$PROJECT/design/canon/$n.aseprite"
  echo "canon: $n"
done
