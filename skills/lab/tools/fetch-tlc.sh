#!/usr/bin/env bash
# fetch-tlc.sh: print the path of the jar of TLC 1.7.4, the checker for TLA+, which check-model.sh runs. On first use
# it downloads the jar into ${XDG_CACHE_HOME:-$HOME/.cache}/agent-factory/. A relative path there counts from the
# current folder.
# Exit 0 with the path on stdout, and 2, with the cause on stderr, when the jar can't be had or doesn't have the
# checksum of TLC 1.7.4. A jar in the cache with another checksum is removed.
# Needs curl for the download, and sha256sum or shasum. Runs on macOS's bash 3.2.
set -u
export LC_ALL=C

URL=https://github.com/tlaplus/tlaplus/releases/download/v1.7.4/tla2tools.jar
SHA256=936a262061c914694dfd669a543be24573c45d5aa0ff20a8b96b23d01e050e88

die() { printf 'check-model: %s\n' "$*" >&2; exit 2; }

download=""
# clean_up: remove a download that didn't become the jar.
clean_up() { [ -z "$download" ] || rm -f "$download"; }
trap clean_up EXIT
trap 'exit 130' INT
trap 'exit 143' TERM HUP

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
printf '%s\n' "$jar"
