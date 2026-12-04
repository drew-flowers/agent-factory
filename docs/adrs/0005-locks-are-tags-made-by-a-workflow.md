# 0005. Lock tests with tags that a workflow creates

## Context

Locked tests must not change after the builder locks them. Cloud sessions can't push tags or delete branches. Milestone 1 used lock branches, which needed admin setup and protection of their own, and cloud sessions couldn't delete them.

## Decision

A lock is a tag, `acceptance/<N>`, or `acceptance/<N>.<k>` for an amendment. `lock-tests.sh` posts `factory-lock: <commit>` on the issue, and a GitHub Action creates the tag. The workflow runs the default branch's copy, checks the author's write access, the commit and that the tag is new, and never moves a tag. A tag the owner creates by hand also counts. The gate, the hook and the verifier read only tags.

## Options rejected

- **Lock branches with a ruleset:** they needed admin setup and their own protection, and the owner saw them as a workaround.
- **A lock that lives only in a comment:** the owner chose real tags.
- **Tag pushes from the session:** the cloud proxy refuses them.

## Consequences

- Each lock takes a workflow run: about one minute of Actions time on a private repo.
- No ruleset protects the tags. Someone with push rights can move one by hand.
- A clean-up workflow deletes merged issue branches, because sessions can't.

## Status

Accepted.
