#!/usr/bin/env bash
# #175: skills/shape/templates/config sets SUPPRESSIONS to the value in $want below, with a line above it that
# says what it does: a comment line.
source "$(dirname "$0")/../lib/factory.sh"
config="$ROOT/skills/shape/templates/config"
want='shellcheck disable|noqa|eslint-disable|@ts-ignore|@ts-expect-error|type: ignore|NOLINT|@SuppressWarnings|pragma warning disable'
[ "$(grep -c '^SUPPRESSIONS=' "$config")" = 1 ] || fail "the template doesn't set SUPPRESSIONS on exactly one line"
got="$(unset SUPPRESSIONS; eval "$(cat "$config")" >/dev/null 2>&1; printf '%s' "${SUPPRESSIONS-unset}")"
[ "$got" = "$want" ] || fail "SUPPRESSIONS in the template is: $got"
above="$(grep -B1 '^SUPPRESSIONS=' "$config" | head -n 1)"
[[ "$above" =~ ^#\ *[^[:space:]] ]] || fail "the line above SUPPRESSIONS isn't a comment: $above"
