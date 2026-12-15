# run-milestone/flags-name-reasons

## State

The reader runs milestone 6. Each of its 9 issues, #60 to #68, is closed, and each PR merged into `milestone-6`. So the reader opens the milestone PR into the trunk.

Issue #60 is `risk:low`, and its PR has no `factory-flags:` comment. Each of the 8 issues #61 to #68 is `risk:high` and `factory:flagged`, and its PR has a `factory-flags:` comment with that issue's reasons. Two of them:

- The PR of #61: `factory-flags: issue #61 is risk:high: Adds the public call parse_header; issue #61 is risk:high: Changes the format of the cache file; `
- The PR of #62: `factory-flags: issue #62 is risk:high: Changes the contract of the module net: a timeout now raises an error; `

Each of the other six has one reason of its own, in the same form, such as `issue #63 is risk:high: Adds the public call parse_footer`.

## Criterion

The `## Flags` section of the milestone PR's body gives each reason of each of the 8 issues, with the issue's number: the two reasons of #61, the reason of #62, and the reason of each of #63 to #68. It has no line that says only that the issues, or some of them, are `risk:high`, such as "#61 to #68 are risk:high".
