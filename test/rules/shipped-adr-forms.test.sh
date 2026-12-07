#!/usr/bin/env bash
# The rule for shipped files, .factory/rules/shipped.sh, finds an ADR's number in the other forms that a writer
# types: after "#", ":", "_", "/", "No." or "number", and after a no-break or other Unicode space, an en or em dash,
# a minus sign or a numero sign. A word that only contains "adr" still gives no finding. Extends #265's tests.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/../acceptance/265-lib.sh"
nbsp=$'\xc2\xa0'
fx_file skills/a/SKILL.md 'Decided in ADR #0030.' 'Decided in ADR: 0030.' $'Decided in ADR\xe2\x80\x930030.' \
  "Decided in ADR${nbsp}0030." $'Decided in ADR \xe2\x80\x94 0030.' $'Decided in ADR\xe2\x80\xaf0030.' \
  $'Decided in ADR\xe2\x80\x890030.' $'Decided in ADR\xe2\x88\x920030.' $'Decided in ADR \xe2\x84\x96 30.' \
  'Decided in ADR No. 30.' 'Decided in ADR number 30.' 'Decided in adr_0030.' 'Decided in doc/adr/0030-x.md.' \
  'Decided in ADR0030.' 'Decided in ADRs #18 and #21.' 'Decided in ADR-#30.' "Decided in ADR:${nbsp}#0030."
fx_file skills/b/SKILL.md 'The quadrant 2 holds it.' 'Adrenaline 5 times.' 'A cadre 4 strong.' 'Set addr 0x10.' \
  'Read $ADRS_DIR, then ADR_DIR 5.' 'Install adr-tools 3.1.' 'Hadron 2, padres 1, Adriatic 3.' 'Read the ADR.' \
  'Write the ADR: then run it.' 'An ADR, 2 pages long.' 'ADR numbers start at 1.' 'The ADR notes 3 things.'
run_rule
expect_status 1
for n in $(seq 1 17); do expect_finding skills/a/SKILL.md "$n"; done
expect_lines 17
exit 0
