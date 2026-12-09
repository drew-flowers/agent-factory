#!/usr/bin/env bash
# #175: This repo's .factory/config sets SUPPRESSIONS='shellcheck (disable|source)|noqa'.
source "$(dirname "$0")/../lib/factory.sh"
config="$ROOT/.factory/config"
[ "$(grep -c '^SUPPRESSIONS=' "$config")" = 1 ] || fail "the config doesn't set SUPPRESSIONS on exactly one line"
grep -qxF "SUPPRESSIONS='shellcheck (disable|source)|noqa'" "$config" \
  || fail "the config's SUPPRESSIONS line isn't SUPPRESSIONS='shellcheck (disable|source)|noqa'"
got="$(unset SUPPRESSIONS; eval "$(cat "$config")" >/dev/null 2>&1; printf '%s' "${SUPPRESSIONS-unset}")"
[ "$got" = 'shellcheck (disable|source)|noqa' ] || fail "SUPPRESSIONS in the config is: $got"
