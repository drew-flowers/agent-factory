# 0046. Turn one decision into one approval

## Context

In milestone 6 of a project that uses the factory, the owner decided one escalation with "B". Option B needed a new behaviour in another issue, and a change to four locked assertions of closed issues. The owner then had three more touches:

- a second escalation, which asked the owner to shape the new issue,
- a PR into the trunk, which unpinned the assertions,
- a merge of the trunk into the milestone branch.

The queue issue for the new behaviour said "Questions: None", because the decision already settled the intent.

## Decision

- An option of an escalation can need work outside the issue. Then the option says so, under **Needs**. It names the new behaviour, and each locked assertion that must stop pinning a value, by path and line.
- When the owner's `factory-decision:` chooses such an option, `run-milestone` drafts the follow-up issue in `/shape`'s format. It also drafts the change to the docs that the decision makes, such as an ADR. It runs `check-criteria` on the drafted issue.
- It opens one PR into `milestone-<M>`. The PR changes the docs and the locked assertions, and its body holds the drafted issue.
- The owner's merge of the PR approves both. `run-milestone` then creates the issue in the milestone, with `factory:ready`, builds it, and builds the blocked issue with its decision after it.
- If the owner closes the PR without a merge, `run-milestone` posts an escalation on the blocked issue.
- A builder that finds a follow-up that no option named escalates, as before.

The owner asked for one approval of both. The agent proposed the PR into the milestone branch and the docs in it, and the owner agreed.

## Options rejected

- **A PR into the trunk, as `/shape` uses before a milestone starts.** The milestone branch already holds the locked tests. A PR into the trunk needs a merge of the trunk into the milestone branch, which is one more touch.
- **The decision alone approves the follow-up issue.** The owner approves every issue's criteria. A decision approves an option, not the words of a new issue.

## Consequences

- One intent decision costs the owner one decision and one merge.
- `run-milestone` writes docs and issues in this case, which only `/shape` did before. The owner reviews them in the PR that they merge, and again in the milestone PR.

## Status

Accepted. Extended by 0052.
