# Design findings

next-number: 27
last-review: milestone 23, round not complete

## 1
- Place: `skills/run-milestone/tools/pick-batch.sh:45`, `skills/work-issue/tools/trunk.sh:18`, `.factory/rules/comments.sh:81`
- Standard: "Give each concept of the domain one place in the code." (skills/model-the-domain/SKILL.md:14)
- Fix: these three scripts read `.factory/config` through `config_text` of `skills/work-issue/tools/config.sh`, as `setup.sh`, `lock-tests.sh` and `base-check.sh` do. Today `pick-batch.sh` parses the line `PARALLEL=` with its own `sed`, `trunk.sh` repeats the `sed` for the CR, and `comments.sh` sources the file with its CRs.
- Changes ACCEPTANCE_DIR: no
- State: open
- Not fixed: #718 left `pick-batch.sh` out, because the shared code accepts forms of `PARALLEL` that the script refuses today.

## 7
- Place: `skills/work-issue/tools/merge-gate.sh:307`, `skills/work-issue/tools/merge-gate.sh:208`, `skills/work-issue/tools/merge-gate.sh:230`, `skills/work-issue/tools/merge-gate.sh:384`, `skills/work-issue/tools/merge-gate.sh:494`, `skills/work-issue/tools/merge-gate.sh:584`
- Standard: "Each class has one job." (skills/solid-design/SKILL.md:16)
- Fix: `merge-gate.sh` is split into files that it sources from its own folder: the sections of an issue body, the verdict and its unrequested rules, the owner's reasons and flags, the judgement of the lock for each kind of issue, and the calls after the merge. `merge-gate.sh` keeps finding the trunk, proving its own copy, and the order of the steps.
- Changes ACCEPTANCE_DIR: no
- State: open
- Not fixed:

## 8
- Place: `skills/work-issue/tools/lock-tests.sh:117`, `skills/work-issue/tools/lock-tests.sh:261`, `skills/verify-pr/tools/base-check.sh:62`, `skills/verify-pr/tools/base-check.sh:71`, `skills/work-issue/tools/merge-gate.sh:157`, `skills/work-issue/tools/merge-gate.sh:428`
- Standard: "Give each concept of the domain one place in the code." (skills/model-the-domain/SKILL.md:14)
- Fix: `acceptance-tests.sh` gets functions that list the files in `ACCEPTANCE_DIR` that a diff adds or changes, pick the test files among them, and say whether a commit changes a file outside that folder. The three scripts call them in place of their own `git diff` and filter loop.
- Changes ACCEPTANCE_DIR: no
- State: open
- Not fixed:

## 9
- Place: `skills/work-issue/tools/lock-tests.sh:27`, `skills/work-issue/tools/merge-gate.sh:423`
- Standard: "Give each concept of the domain one place in the code." (skills/model-the-domain/SKILL.md:14)
- Fix: `MAX_AMENDMENTS` moves from `lock-tests.sh` to `issue-locks.sh`, and the gate uses it in place of its own `2`.
- Changes ACCEPTANCE_DIR: no
- State: open
- Not fixed:

## 10
- Place: `skills/work-issue/tools/merge-gate.sh:378`, `skills/work-issue/tools/lock-tests.sh:199`
- Standard: "Give each concept of the domain one place in the code." (skills/model-the-domain/SKILL.md:14)
- Fix: a new `skills/work-issue/tools/issue-base.sh` holds one function that takes an issue and the trunk's name, and gives the branch that the issue's PR targets: `milestone-<M>` or the trunk. Both scripts source it. The gate still finds the trunk itself.
- Changes ACCEPTANCE_DIR: no
- State: open
- Not fixed:

## 11
- Place: `skills/work-issue/tools/merge-gate.sh:589`, `skills/work-issue/tools/lock-tests.sh:142`, `skills/verify-pr/tools/base-check.sh:89`
- Standard: "Give each concept of the domain one place in the code." (skills/model-the-domain/SKILL.md:14)
- Fix: a new sourced file `skills/work-issue/tools/check-settings.sh` holds one function that unsets each setting that would leave out tests (`FACTORY_CHECK_SHARD`, `FACTORY_CHECK_TESTS`, `FACTORY_ONLY_TESTS`). The three scripts call it before they run the check. Today each holds the list, so a new setting must reach all three.
- Changes ACCEPTANCE_DIR: no
- State: open
- Not fixed:

## 12
- Place: `skills/work-issue/tools/merge-gate.sh:536`
- Standard: "A new case needs no change to the other cases." (skills/solid-design/SKILL.md:17)
- Fix: the path for a merged PR asks `without_lock` (line 161) for the kind that the labels give, and reads the lock tags when that kind isn't `locked`. The second list of labels, `factory:(no-lock|refactor)`, goes.
- Changes ACCEPTANCE_DIR: no
- State: open
- Not fixed:

## 13
- Place: `skills/work-issue/tools/lock-tests.sh:32`, `skills/run-milestone/tools/github-read.sh:35`, `skills/run-milestone/tools/narrowed-part.sh:23`
- Standard: "Give each concept of the domain one place in the code." (skills/model-the-domain/SKILL.md:14)
- Fix: a new `skills/work-issue/tools/issue-branch.sh` holds the form `issue-<N>-<slug>` and gives the issue of a branch. `lock-tests.sh`, `on_issue_branch` and `narrowed-part.sh` use it. The gate (`merge-gate.sh:108`) has a looser form with no `-` after the number. Aligning it would change behaviour, so it isn't in this fix.
- Changes ACCEPTANCE_DIR: no
- State: open
- Not fixed:

## 14
- Place: `skills/work-issue/tools/merge-gate.sh:129`, `skills/run-milestone/tools/github-read.sh:18`
- Standard: "Give each concept of the domain one place in the code." (skills/model-the-domain/SKILL.md:14)
- Fix: one reader of a `## <name>` section of an issue body, in `skills/work-issue/tools/`, replaces `section` of the gate and `section_def`. The two differ today: only the gate's ends a section at a thematic break, and only the other skips code blocks. Each difference stays as an option of the one reader, so no result changes.
- Changes ACCEPTANCE_DIR: no
- State: open
- Not fixed:

## 15
- Place: `skills/work-issue/tools/merge-gate.sh:186`, `skills/work-issue/tools/merge-gate.sh:197`, `skills/run-milestone/tools/github-read.sh:39`
- Standard: "Give each concept of the domain one place in the code." (skills/model-the-domain/SKILL.md:14)
- Fix: a new sourced file `skills/work-issue/tools/verdict-line.sh` holds the form of a `factory-verdict:` line, and the gate and `fail_verdict_def` build their patterns from it. The counts accept a line with no commit, and the gate doesn't. That stays as an option.
- Changes ACCEPTANCE_DIR: no
- State: open
- Not fixed:

## 16
- Place: `skills/verify-pr/tools/base-check.sh:24`, `skills/check-criteria/tools/build-branch.sh:44`, `skills/shape/tools/check-input.sh:23`, `skills/run-milestone/tools/pick-batch.sh:41`, `.factory/check.sh:32`, `.factory/check.sh:150`
- Standard: "each caller checks the rules, one caller misses one, and an invalid value gets in" (skills/domain-patterns/SKILL.md:22)
- Fix: `skills/work-issue/tools/seconds.sh` becomes `whole-number.sh`. It holds one check of a whole number with options for "above 0", leading zeros and the largest value, and `whole_seconds` uses it. The scripts of the plugin call it, and each keeps its limits, message and exit status. In `.factory/check.sh`, the parse of `FACTORY_CHECK_JOBS` calls the file's own `digits`.
- Changes ACCEPTANCE_DIR: no
- State: open
- Not fixed:

## 17
- Place: `skills/work-issue/tools/lock-tests.sh:56`, `skills/work-issue/tools/lock-tests.sh:134`, `skills/work-issue/tools/lock-tests.sh:229`, `skills/work-issue/tools/lock-tests.sh:258`
- Standard: "Each class has one job." (skills/solid-design/SKILL.md:16)
- Fix: `lock-tests.sh` is split into files that it sources: one asks for a lock and waits for the tag, one runs the check before a lock, and one judges a first lock and prints how to start the branch again. `lock-tests.sh` keeps the amendment and the order of the steps.
- Changes ACCEPTANCE_DIR: no
- State: open
- Not fixed:

## 18
- Place: `skills/lab/tools/check-model.sh:89`, `skills/lab/tools/check-model.sh:166`, `skills/lab/tools/check-model.sh:216`, `skills/lab/tools/check-model.sh:261`
- Standard: "Each class has one job." (skills/solid-design/SKILL.md:16)
- Fix: the reader of the `.cfg` file (`config_words` and the loop after it) moves to a new `skills/lab/tools/model-config.sh`. The readers of TLC's output (`cause`, `judge`, `path_faults`, `breaks`) move to a new `skills/lab/tools/tlc-output.sh`. `check-model.sh` keeps the searches and the report.
- Changes ACCEPTANCE_DIR: no
- State: open
- Not fixed:

## 19
- Place: `.factory/rules/comments.sh:14`
- Standard: "If a new case adds a branch to a chain of special cases, model the concept that the chain stands for." (skills/model-the-domain/SKILL.md:14)
- Fix: the list of 60 paths becomes the rule that it stands for: each file in `skills/*/tools/`, `skills/*/templates/`, `.claude/hooks/`, `.github/workflows/` and `.factory/rules/`, and `.factory/check.sh`, without Markdown, `skills/shape/templates/config` and `skills/ste/tools/ste-lint.py`. The list covers the same files today. A new script then can't miss the rule.
- Changes ACCEPTANCE_DIR: no
- State: open
- Not fixed:

## 20
- Place: `skills/shape/tools/setup.sh:235`
- Standard: "Give each concept of the domain one place in the code." (skills/model-the-domain/SKILL.md:14)
- Fix: the update of a label on GitHub moves from `label` in `setup.sh` to a function `update_label` in `labels.sh`, beside `create_label`. Today both scripts split the line of `label_style` into a colour and a description.
- Changes ACCEPTANCE_DIR: no
- State: open
- Not fixed:

## 21
- Place: `skills/shape/tools/setup.sh:1`, `skills/shape/templates/check.sh:1`
- Standard: "A script that two skills use stays in the skill that owns its job. The other skill calls it by its relative path." (docs/adrs/0081-the-layout-of-the-source.md:13). `/onboard` owns the install (docs/specs/factory.md:28, docs/specs/onboarding.md:33).
- Fix: `skills/shape/tools/setup.sh` and the templates that it installs move to `skills/onboard/tools/` and `skills/onboard/templates/`. `/shape` calls `setup.sh --check` there by its relative path. `test/lib/factory.sh`, outside ACCEPTANCE_DIR, changes too.
- Changes ACCEPTANCE_DIR: yes: test/acceptance/16-no-main-or-master-as-code.test.sh, test/acceptance/16-setup-new-repo.test.sh, test/acceptance/172-bans-rule.test.sh, test/acceptance/172-lib.sh, test/acceptance/173-check-runs-rules.test.sh, test/acceptance/173-lib.sh, test/acceptance/174-this-repo-bans.test.sh, test/acceptance/175-config-template-suppressions.test.sh, test/acceptance/177-comments.test.sh, test/acceptance/177-lib.sh, test/acceptance/180-setup-crlf-config.test.sh, test/acceptance/181-lib.sh, test/acceptance/201-lib.sh, test/acceptance/201-list.test.sh, test/acceptance/211-lib.sh, test/acceptance/215-lib.sh, test/acceptance/215-repo-review-holds-template.test.sh, test/acceptance/322-hook-same-after-setup.test.sh, test/acceptance/470-lock-workflow-keeps-earlier-tests.test.sh, test/acceptance/57-lock-workflow-file.test.sh, test/acceptance/58-cleanup-workflow-file.test.sh, test/acceptance/59-setup-adds-workflows.test.sh, test/acceptance/595-comments.test.sh, test/acceptance/595-file-size.test.sh, test/acceptance/595-lib.sh, test/acceptance/595-setup.test.sh, test/acceptance/644-check-settings.test.sh, test/acceptance/644-keep-files.test.sh, test/acceptance/660-check-only-tests.test.sh, test/acceptance/663-check-only-tests.test.sh, test/acceptance/70-template-names-results.test.sh, test/acceptance/71-config-acceptance-tests.test.sh, test/acceptance/91-config-docs-settings.test.sh, test/acceptance/91-setup-docs-settings.test.sh, test/acceptance/91-spec-adr-templates.test.sh
- State: open
- Not fixed:

## 22
- Place: `skills/run-milestone/tools/counts.sh:99`, `skills/run-milestone/tools/counts.sh:152`
- Standard: "Give each concept of the domain one place in the code." (skills/model-the-domain/SKILL.md:14)
- Fix: `counts.sh` sources `skills/work-issue/tools/issue-locks.sh`, and counts the amendments that `read_issue_locks` gives. Its own pattern for `acceptance/<N>.<k>` tags goes.
- Changes ACCEPTANCE_DIR: no
- State: open
- Not fixed:

## 23
- Place: `skills/run-milestone/tools/counts.sh:132`, `skills/run-milestone/tools/counts.sh:157`, `skills/run-milestone/tools/counts.sh:166`, `skills/run-milestone/tools/counts.sh:198`, `skills/run-milestone/tools/escalations-part.sh:59`, `skills/run-milestone/tools/principles-part.sh:27`
- Standard: "Each class has one job." (skills/solid-design/SKILL.md:16)
- Fix: the facts and the parts are separated. A new `issue-facts.sh` collects the facts, with `decided` of `escalations-part.sh`. A new `principle-names.sh` takes the command `names` of `principles-part.sh`. A new `causes-part.sh` prints the table and the shared causes. Each `*-part.sh` then only prints a part, and `counts.sh` only calls them in order.
- Changes ACCEPTANCE_DIR: no
- State: open
- Not fixed:

## 24
- Place: `skills/shape/templates/rules/bans.sh:26`, `skills/shape/templates/rules/bans.sh:64`, `skills/shape/templates/source-files.sh:17`, `skills/shape/templates/source-files.sh:30`, `.factory/rules/bans.sh:26`
- Standard: "Give each concept of the domain one place in the code." (skills/model-the-domain/SKILL.md:14)
- Fix: `source-files.sh` gives two functions that don't need the config: whether `grep -E` can read a regex, and which tracked files on disk match a regex. `bans.sh` sources it and drops its own copies. The read of `.factory/config` in `source-files.sh` becomes a function that the other two rules call. This repo gets the installed copies `.factory/source-files.sh` and `.factory/rules/bans.sh`.
- Changes ACCEPTANCE_DIR: no
- State: open
- Not fixed:

## 25
- Place: `skills/shape/tools/github-write.sh:7`, `skills/shape/tools/github-write.sh:31`, `skills/shape/tools/queue.sh:60`
- Standard: "An interface holds only what its users need." (skills/solid-design/SKILL.md:19)
- Fix: `QUEUE_LABEL`, `QUEUE_SOURCES` and `post_queue_issue` move from `github-write.sh` to a new `skills/shape/tools/queue-issue.sh`, which only `queue.sh` and `file-counts.sh` source. `issue.sh` and `milestone.sh` don't use them. The message at `queue.sh:60` builds its list from `QUEUE_SOURCES`, in place of a second list of the sources.
- Changes ACCEPTANCE_DIR: no
- State: open
- Not fixed:

## 26
- Place: `skills/work-issue/tools/land.sh:40`, `skills/work-issue/tools/merge-gate.sh:81`
- Standard: "Give each concept of the domain one place in the code." (skills/model-the-domain/SKILL.md:14)
- Fix: a new `skills/work-issue/tools/gate-files.sh` holds one function that takes the trunk's name and lists the files of the trunk that are the gate's. `land.sh` and the gate source it in place of their own `git ls-tree`. When the file is missing, each still refuses, as today.
- Changes ACCEPTANCE_DIR: no
- State: open
- Not fixed:
