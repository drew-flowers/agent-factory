#!/usr/bin/env bash
# #211: Given skills/shape/templates/spec.md, then it has the headings "### Core" and "### Derived from the core",
# in that order, below "## Intent" and above "## Behaviour".
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/211-lib.sh"
intent="$(heading_at "## Intent")" || exit 1
core="$(heading_at "### Core")" || exit 1
derived="$(heading_at "### Derived from the core")" || exit 1
behaviour="$(heading_at "## Behaviour")" || exit 1
[ "$intent" -lt "$core" ] || fail "### Core isn't below ## Intent"
[ "$core" -lt "$derived" ] || fail "### Derived from the core isn't below ### Core"
[ "$derived" -lt "$behaviour" ] || fail "### Derived from the core isn't above ## Behaviour"
exit 0
