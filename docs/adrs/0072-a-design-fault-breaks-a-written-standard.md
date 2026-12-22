# 0072. A design fault is code that breaks a written standard

## Context

The first milestone of a game project met its criteria with code that the owner didn't want to keep. The owner named unclear names, classes with many jobs, values in code that belong in data files, comments, and a source folder with no order. The builder had no standard for any of these, and the review rubric says to skip style. The owner: "Future agent context should be driven by readable code, plus specs and ADRs."

## Decision

- A design fault is code that breaks a written standard: a principle skill, a line of a spec or an ADR. Each finding quotes the standard.
- The plugin gets two principle skills, `solid-design` and `names-say-the-job`.

The owner chose this definition and the two principles. The names of the skills are the agent's.

## Options rejected

- **A fault is code that makes a likely change harder.** An unclear name rarely blocks a change, so the review would miss it.
- **The reviewer's own taste.** A reviewer that looks for problems always finds one, and two runs find different ones.

## Consequences

- A new kind of complaint needs a new standard before the review can find it.
- The principles apply in each project that installs the plugin.

## Status

Accepted.
