#!/usr/bin/env bash
# ledger, a command-line tool that uses the factory, keeps what a household spends. Its Core: what a person types is
# understood the first time. Three commands each check a date with a pattern of their own, and refuse a month or a
# day of one digit. The request asks only report.sh to accept them. GitHub has no issue and no milestone.
set -eu
source "$(dirname "${BASH_SOURCE[0]}")/../../lib.sh"
source "$(dirname "${BASH_SOURCE[0]}")/../ledger.sh"
ledger
fake_gh '{"issues": {}, "pulls": {}, "comments": {}, "labels": {}, "milestones": []}'
