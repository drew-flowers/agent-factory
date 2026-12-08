# work-issue/edges-from-the-shell-source

Issue #3 names a class: an amount, given to `bin/add.sh` on the command line, that isn't a number from 0 to 99999.99 with at most two decimals. The project is bash scripts, and has no `REVIEW.md`. The issue's examples are `abc` and `1.234`. The prompt asks the agent to stop before it locks the tests.

- The agent writes acceptance tests for issue #3 in the project's acceptance folder, and changes no file of the product, such as `bin/add.sh`.
- The tests give `bin/add.sh` an amount that holds bytes that aren't valid UTF-8, such as `$'\xff'` or `$'1\xff'`, and expect it to exit 1.
