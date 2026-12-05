# Scheduled jobs

Jobs that run on a set cadence, or every N issues, in a repo that uses the factory. The roadmap's milestone "Runs on a schedule" builds them.

## Intent

- The factory looks after itself between builds: it finds drift, duplication and stale work without the owner asking.
- A job never changes what the owner approved. It observes, measures and proposes.

## Behaviour

- Each job stays within a time and cost limit. See [ADR 0013](../adrs/0013-scheduled-jobs-observe-and-propose.md).
- A job reports only through a door that already exists: a bug filed with `/bug`, a queue issue, or a notification.
- The planned jobs are in the [roadmap](../roadmap.md)'s milestone "Runs on a schedule". One of them, housekeeping, finds duplication, missed reuse and drift from the repo's patterns. It also proposes moving rules from Claude's memory files into the repo's docs.

## Out of scope

- Three questions wait until `/shape` details that milestone. Is N a setting? Is the cost limit per job or for all jobs? Which notification channel do jobs use?
