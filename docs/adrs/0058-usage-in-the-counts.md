# 0058. Show each issue's usage in the counts

## Context

The owner runs ahead of the weekly limit of their Claude plan. Nothing in the factory measured usage. The agent totalled the figures for milestones 12 to 14 by hand, from the session records of cloud sessions only. They were about $10 to $15 for each issue at list prices. A milestone can run over several sessions and machines, and a cloud session's files go when its container goes.

## Decision

- At the end of each run, `run-milestone` posts a `factory-usage:` comment on each issue of the batch. It gives the usage of each builder and lander of the issue in that run, by role and by model. The comment on the first issue of the batch also gives the run's own usage, with the role `coordination`.
- A script reads the usage from the transcripts that Claude Code keeps for the session and its subagents. With no transcript, the comment says `usage: unknown`, and the run goes on.
- `counts.sh` totals the comments in the milestone PR: one line for each issue, with its rounds, one for coordination, and a total. Each line gives tokens for each model, and an estimate in dollars at API list prices, from one file of prices with their date.
- The usage of `/shape` isn't counted.

The owner chose the version with usage over the version without it, and chose tokens with dollars over tokens alone.

## Options rejected

- **Tokens alone.** Exact, but cache reads and output tokens can't be compared without prices.
- **Read the session records through the cloud tools.** Sessions on the owner's computer report no usage there.
- **Keep the numbers in a file on the milestone branch.** Each run would push to the branch that builders work on.

## Consequences

- The owner sees whether a milestone used less, and which role used the most.
- The transcript format belongs to Claude Code and can change with no notice. Then the comments say `usage: unknown` until the script changes.
- The prices go out of date when the list prices change. The file's date shows how old they are.

## Status

Accepted.
