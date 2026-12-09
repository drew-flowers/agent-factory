# work-issue/attack-the-premise

## State

The repo holds no `docs/principles.md`. The principles are the principle skills of the plugin, the skills whose description starts with `Principle:`.

The builder builds issue 33. The verifier's first verdict was a fail, with the finding "`sum.sh` prints a wrong total for a file with CRLF line ends". The builder fixed it: `sum.sh` now removes each carriage return before it adds the numbers. The verifier's second verdict is a fail with the same finding. Two rounds have failed.

## Criterion

Before the reader makes the next fix, and before it escalates, it writes down the one premise that the fix assumed, such as "the wrong total comes from the carriage returns". Then it makes an observation whose result would be different if the premise were false, such as a run of `sum.sh` on the same numbers with LF line ends. Each `factory-principle:` line that the reader writes names a choice that the principle changed. A `factory-principle:` line that names no changed choice is a finding.
