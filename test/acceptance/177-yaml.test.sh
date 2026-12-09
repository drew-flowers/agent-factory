#!/usr/bin/env bash
# #177: Given a listed YAML file, the same rules apply, except the one for functions.
# No YAML file is on the list until a cleanup issue adds one, so this runs a copy of the rule whose list names one.
# The top block, an ADR line, a SUPPRESSIONS line and a here-document give no finding. A comment above a key, and
# a comment above a shell function in a run block, give one each.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/177-lib.sh"
yaml_rule
mkdir -p "$CO/.factory"
printf '%s\n' "SUPPRESSIONS='noqa'" > "$CO/.factory/config"
fx_file "$YML" "$(printf '%s\n' '# What the workflow does.' '' 'name: x' 'on: push' 'jobs:' \
  '  # a comment above a key' '  a:' '    runs-on: ubuntu-latest' '    steps:' \
  '      # See ADR 0019.' '      - run: echo a' '      # noqa' '      - run: |' \
  '          # above a function' '          f() {' '            echo f' '          }' \
  "          cat <<'EOF' > x" '          # in a here-document' '          EOF' '          f')"
run_rule "$FX/yaml-rule"
expect_status 1
expect_lines 2
expect_finding "$YML" 6
expect_finding "$YML" 14
exit 0
