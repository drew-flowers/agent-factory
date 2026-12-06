#!/usr/bin/env bash
# #180: In a PowerShell command, the test-lock hook reads a backtick as the escape and a backslash as part of a
# path, as PowerShell does: in plain words and in double quotes.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/180-lib.sh"
fx180_locked
for cmd in \
  'Remove-Item test\acceptance\5.test.sh' \
  'Remove-Item "test\acceptance\5.test.sh"' \
  'Remove-Item .\test\acceptance\5.test.sh' \
  'Remove-Item test/acceptance/5.te`st.sh' \
  'Remove-Item "test/acceptance/5.te`st.sh"' \
  'Set-Content -Path "test\acceptance\5.te`st.sh" -Value x'; do
  expect_hook 2 PowerShell "$cmd"
done
expect_hook 0 PowerShell 'Get-Content test\acceptance\5.test.sh'
exit 0
