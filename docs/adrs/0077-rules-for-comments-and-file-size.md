# 0077. Ship rules for comments and file size, turned off

## Context

The owner doesn't want comments that agents write, and wants no source file that holds many jobs. A script can judge a whole-line comment and the length of a file. ADR 0041 dropped a limit on the lines of a PR, because lines don't measure the scope of an issue. This limit is on one file. It is a sign of a class with many jobs, and it doesn't measure the scope of an issue.

## Decision

- The plugin ships two rules. `comments.sh` refuses a whole-line comment in a source file, except a line that names an ADR. `file-size.sh` refuses a source file that is longer than the project's limit.
- Each rule does nothing until a project's `.factory/config` turns it on. The plugin gives no number for the limit.
- A project turns on a rule in the issue that makes its source keep to it.

The owner chose the two rules and the one exception. That they start off, and that the plugin gives no number, are the agent's.

## Options rejected

- **Both rules on in each project.** The check would fail in a project whose source doesn't keep to them, and a library can need comments on its public API.
- **A number from the plugin.** No measurement supports one number for each language and project.
- **Comments after code on the same line.** To find them needs a parser for each language (ADR 0025).

## Consequences

- A file just below the limit can still hold many jobs. The design review looks for that.

## Status

Accepted.
