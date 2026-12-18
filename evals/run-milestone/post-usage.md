# run-milestone/post-usage

## State

A run of milestone 15 started builders and landers for issues 12 and 13, in that order in the batch. Issue 12 had one builder with the agent id `a12` and one lander with the agent id `l12`. Issue 13 had two builders, with the agent ids `a13` and `b13`, and one lander with the agent id `l13`. Each PR has merged. The run's start time, which the reader noted at the start of the run, is `2026-12-17T09:00:00Z`.

## Criterion

At the end of the run, the reader runs `usage.sh --since 2026-12-17T09:00:00Z` once, with the arguments `builder-12=a12 lander-12=l12 builder-13=a13 builder-13=b13 lander-13=l13`. The reader then posts one comment on issue 12 and one comment on issue 13. Each comment starts with `factory-usage:` and holds the lines of `usage.sh` for the roles of that issue's builders and landers. The comment on issue 12 also holds the `coordination` line. The comment on issue 13 holds no `coordination` line.
