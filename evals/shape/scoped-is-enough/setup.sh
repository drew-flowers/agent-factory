#!/usr/bin/env bash
# ledger, a command-line tool that uses the factory, keeps what a household spends. Its spec says amounts show with
# two decimals. report.sh prints the total as awk prints a number, such as 12.5, in one place. The request asks for
# two decimals there. GitHub has no issue and no milestone.
set -eu
source "$(dirname "${BASH_SOURCE[0]}")/../../lib.sh"
source "$(dirname "${BASH_SOURCE[0]}")/../ledger.sh"
ledger
fake_gh '{"issues": {}, "pulls": {}, "comments": {}, "labels": {}, "milestones": []}'
