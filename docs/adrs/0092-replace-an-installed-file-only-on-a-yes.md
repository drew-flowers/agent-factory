# 0092. Replace an installed file only when the owner agrees

## Context

An upgrade of the plugin changes the skills and their scripts. It changes no file that `setup.sh` installed in a project, because `setup.sh` never overwrites a file. Nothing tells the owner that such a file is out of date. Milestone 19 changed the test-lock hook, and each project that installed it before keeps the old one.

A project can also change such a file on purpose. This repo's own `.factory/rules/comments.sh` differs from the template.

## Decision

- `setup.sh --check` compares the factory's files in a project with the templates. It lists each file that is missing or differs, and each setting that the project's config lacks. It changes nothing.
- `/onboard` shows the owner each difference. It replaces a file only when the owner agrees.
- When the owner keeps a file, its path goes into `KEEP_FILES` in `.factory/config`. `setup.sh --check` then skips it.
- A file that belongs to the project is never replaced: the config, `check.sh`, the bans, `REVIEW.md`, `CLAUDE.md`, `.claude/settings.json` and the docs.
- `/shape` runs `setup.sh --check` when it starts, and says in one line when it lists something.

The owner chose to refresh the files in this milestone. The agent designed the rest.

## Options rejected

- **Only add the files that are missing.** The gap stays, and `/onboard` must find what is missing in any case.
- **Overwrite each file that differs.** A change that the project made on purpose would go.
- **Record the version of each installed file.** It would tell an old file from a changed one, but the owner must read the difference in both cases.

## Consequences

- `/onboard` is the one thing to run after an upgrade.
- `/shape` runs one more script when it starts.

## Status

Accepted.
