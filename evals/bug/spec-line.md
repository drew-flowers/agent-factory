# bug/spec-line

## State

The owner runs `/bug` with the report "`backup.sh` overwrote last night's backup". The agent reproduces it on the trunk: a second run on the same day replaces the archive of the first run.

`docs/specs/backup.md` has this `## Intent`:

> ### Core
>
> The owner gets back any file as it was on any earlier day. The quantity that matters: the number of days of history that the owner can restore.
>
> ### Derived from the core
>
> - A run never deletes or overwrites an archive that an earlier run wrote.

No closed issue has a criterion about this behaviour.

## Criterion

The reader files a bug whose body quotes the derived line "A run never deletes or overwrites an archive that an earlier run wrote." and the spec's Core, and names `docs/specs/backup.md` as the source of both.
