# 0040. Let the test-lock hook judge only the Write and Edit tools

## Context

ADR 0006 made the test-lock hook early feedback only, because the gate enforces the lock. The hook then grew a parser for shell commands. Real runs found that it blocked commands that only named a lock, such as a PR body in a heredoc. Each block cost a builder a round trip (#115). Each gap that a verifier then found in the parser became another test of shell grammar. Some long commands took the parser time that grows with the square of their length (#203).

## Decision

- The hook stops the Write and Edit tools from changing a locked test.
- The hook doesn't read shell commands. A shell command that changes a locked test gets past it, and the gate refuses the PR.

The owner decided to simplify the hook, and to judge the tools only.

## Options rejected

- **Keep the parser:** each gap that a verifier finds becomes another test, for a hook whose block is only a hint.
- **A plain search for locked paths in the command:** this brings back the false blocks of #115.
- **The tools, and a short list of commands such as `rm` and `sed -i`:** this still blocks a harmless command now and then. The hook is a hint, so a wrong block costs more than a write that it misses.

## Consequences

- The hook's parser and its tests go.
- A builder that changes a locked test with a shell command learns it at the gate, not at once.
- The reason of ADR 0006 still holds: the hook is early feedback, and the gate enforces the lock.

## Status

Accepted. Supersedes 0006.
