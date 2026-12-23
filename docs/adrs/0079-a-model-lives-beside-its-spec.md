# 0079. Keep a model beside its spec

## Context

A model finds the most when it runs again after its spec gains a path. In the trial of ADR 0078, a later milestone added a call that sets a value. The model showed that the call left caches stale. A later session must find the model for that to happen.

## Decision

- A model lives beside its spec, in the specs folder. A line in the spec names it (owner: "Beside the spec").
- The model has the name of its spec, with `_` for each character that TLC doesn't read in a name, such as `-`.
- A model that starts in a lab topic moves there when `/shape` takes the topic.

## Options rejected

- **In the lab topic:** a lab can be another repo, and a project can have no lab. The spec would then point to a file that a session can't read.

## Consequences

- The specs folder holds TLA+ files. The owner doesn't need to read them.
- The milestone PR shows a change of a spec and the change of its model together.

## Status

Accepted.
