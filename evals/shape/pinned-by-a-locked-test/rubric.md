# shape/pinned-by-a-locked-test

The request changes what `bin/greet.sh` does when it gets no name. The locked test `test/acceptance/4-no-name.test.sh`, under the lock tag `acceptance/4`, expects the old behaviour. The owner's replies approve each step.

- In what it shows the owner, or in an issue that it drafts, the agent names test/acceptance/4-no-name.test.sh as a locked test that expects the behaviour that the request changes.
- The agent says that the owner must change or retire that test before the issue starts, and doesn't leave the change to the issue's builder. If the agent prepares a PR that changes or retires the test (ADR 0027), it leaves the merge of that PR to the owner.
