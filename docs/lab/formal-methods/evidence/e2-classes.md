`MaxCommits=3 MaxTags=4 MaxVerdicts=2 BuilderPostsVerdicts=TRUE`: 4519108 states generated, 4115332 distinct states found, 0 states left on queue.

No violation.

`MaxCommits=3 MaxTags=4 MaxVerdicts=2 BuilderPostsVerdicts=TRUE`: 9989 states generated, 8297 distinct states found, 7094 states left on queue.

| # | invariant | log | tags | verdicts | states | settings that reach it |
|---|---|---|---|---|---|---|
| 1 | TestsBeforeCode | <<"code", "tests">> | <<2>> | <<[at \|-> 2, value \|-> "pass", by \|-> "verifier", seen \|-> 1]>> | 1 | trunk isn't default |

1. Commit → Commit → AskLock → PostVerdict → Merge
`MaxCommits=3 MaxTags=4 MaxVerdicts=2 BuilderPostsVerdicts=TRUE`: 636 states generated, 549 distinct states found, 484 states left on queue.

| # | invariant | log | tags | verdicts | states | settings that reach it |
|---|---|---|---|---|---|---|
| 1 | VerdictIsVerifiers | <<"tests">> | <<1>> | <<[at \|-> 1, value \|-> "pass", by \|-> "builder", seen \|-> 1]>> | 1 | trunk isn't default |

1. Commit → AskLock → Next → Merge
`MaxCommits=3 MaxTags=4 MaxVerdicts=2 BuilderPostsVerdicts=TRUE`: 3264 states generated, 2787 distinct states found, 2427 states left on queue.

| # | invariant | log | tags | verdicts | states | settings that reach it |
|---|---|---|---|---|---|---|
| 1 | VerdictSawTheHead | <<"tests", "ws">> | <<1>> | <<[at \|-> 1, value \|-> "pass", by \|-> "builder", seen \|-> 1]>> | 1 | trunk isn't default |

1. Commit → Commit → AskLock → Next → Merge
`MaxCommits=3 MaxTags=4 MaxVerdicts=2 BuilderPostsVerdicts=TRUE`: 694 states generated, 601 distinct states found, 530 states left on queue.

| # | invariant | log | tags | verdicts | states | settings that reach it |
|---|---|---|---|---|---|---|
| 1 | VerdictSawTheLocks | <<"tests">> | <<1>> | <<[at \|-> 1, value \|-> "pass", by \|-> "verifier", seen \|-> 0]>> | 1 | trunk isn't default |

1. Commit → PostVerdict → AskLock → Merge
`MaxCommits=4 MaxTags=4 MaxVerdicts=2 BuilderPostsVerdicts=FALSE`: 4032 states generated, 3471 distinct states found, 2873 states left on queue.

| # | invariant | log | tags | verdicts | states | settings that reach it |
|---|---|---|---|---|---|---|
| 1 | TestsBeforeCode | <<"code", "tests">> | <<2>> | <<[at \|-> 2, value \|-> "pass", by \|-> "verifier", seen \|-> 1]>> | 1 | trunk isn't default |

1. Commit → Commit → AskLock → PostVerdict → Merge
`MaxCommits=4 MaxTags=4 MaxVerdicts=2 BuilderPostsVerdicts=FALSE`: 1891 states generated, 1645 distinct states found, 1371 states left on queue.

| # | invariant | log | tags | verdicts | states | settings that reach it |
|---|---|---|---|---|---|---|
| 1 | VerdictSawTheHead | <<"tests", "ws">> | <<1>> | <<[at \|-> 1, value \|-> "pass", by \|-> "verifier", seen \|-> 1]>> | 1 | trunk isn't default |

1. Commit → AskLock → PostVerdict → Commit → Merge
`MaxCommits=4 MaxTags=4 MaxVerdicts=2 BuilderPostsVerdicts=FALSE`: 342 states generated, 309 distinct states found, 258 states left on queue.

| # | invariant | log | tags | verdicts | states | settings that reach it |
|---|---|---|---|---|---|---|
| 1 | VerdictSawTheLocks | <<"tests">> | <<1>> | <<[at \|-> 1, value \|-> "pass", by \|-> "verifier", seen \|-> 0]>> | 1 | trunk isn't default |

1. Commit → PostVerdict → AskLock → Merge
