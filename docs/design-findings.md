# Design findings

next-number: 7
last-review: milestone 22

## 1
- Place: `skills/shape/tools/setup.sh:57`, `skills/shape/tools/setup.sh:71`, `skills/work-issue/tools/merge-gate.sh:89`, `skills/work-issue/tools/merge-gate.sh:218`, `skills/work-issue/tools/lock-tests.sh:27`, `skills/verify-pr/tools/base-check.sh:34`, `skills/run-milestone/tools/pick-batch.sh:45`
- Standard: "Give each concept of the domain one place in the code." (skills/model-the-domain/SKILL.md:14)
- Fix: a new `skills/work-issue/tools/config.sh` reads the text of `.factory/config` and gives the defaults of `DOCS_DIR`, `SPECS_DIR` and `ADRS_DIR`, and these scripts source it. Today `setup.sh` and the gate each hold the three defaults, and the scripts read the file in different ways. The gate checks that its copy of `config.sh` is the trunk's, and `land.sh` copies it with the gate.
- Changes ACCEPTANCE_DIR: yes: test/acceptance/31-gate-runs-from-trunk-copy.test.sh, test/acceptance/50-gate-and-trunk-sh-agree.test.sh
- State: open
- Not fixed: the fix changes a locked test or a file that locked tests use.

## 2
- Place: `skills/work-issue/tools/merge-gate.sh:480`, `skills/work-issue/tools/ci-wait.sh:33`, `skills/work-issue/tools/ci-wait.sh:61`
- Standard: "Give each concept of the domain one place in the code." (skills/model-the-domain/SKILL.md:14)
- Fix: a new `skills/work-issue/tools/ci-runs.sh` reads the check runs of a head, says which are going and which failed, and finds an earlier head that had CI. The gate and `ci-wait.sh` source it. Today both hold the rule "success, neutral or skipped" and the search for an earlier head. The gate checks that its copy is the trunk's, and `land.sh` copies it with the gate.
- Changes ACCEPTANCE_DIR: yes: test/acceptance/31-gate-runs-from-trunk-copy.test.sh, test/acceptance/50-gate-and-trunk-sh-agree.test.sh, test/acceptance/217-land-ci-failed.test.sh, test/acceptance/217-land-ci-wait-stops.test.sh, test/acceptance/324-land-didnt-start.test.sh
- State: open
- Not fixed: the fix changes a locked test or a file that locked tests use.

## 3
- Place: `skills/work-issue/tools/merge-gate.sh:342`, `skills/work-issue/tools/merge-gate.sh:454`, `skills/work-issue/tools/lock-tests.sh:36`, `skills/verify-pr/tools/base-check.sh:44`
- Standard: "Give each concept of the domain one place in the code." (skills/model-the-domain/SKILL.md:14)
- Fix: a new `skills/work-issue/tools/issue-locks.sh` reads the lock tags of an issue from origin, and gives the first lock, the amendments in order and the newest lock. The gate, `lock-tests.sh` and `base-check.sh` source it. The gate checks that its copy is the trunk's, and `land.sh` copies it with the gate.
- Changes ACCEPTANCE_DIR: yes: test/acceptance/31-gate-runs-from-trunk-copy.test.sh, test/acceptance/50-gate-and-trunk-sh-agree.test.sh
- State: open
- Not fixed: the fix changes a locked test or a file that locked tests use.

## 4
- Place: `skills/work-issue/tools/lock-tests.sh:122`, `skills/verify-pr/tools/base-check.sh:75`, `skills/work-issue/tools/merge-gate.sh:520`
- Standard: "Give each concept of the domain one place in the code." (skills/model-the-domain/SKILL.md:14)
- Fix: a function `is_acceptance_test <path>`, in a new `skills/work-issue/tools/acceptance-tests.sh`, says whether `ACCEPTANCE_TESTS` makes a file a test. The three scripts call it. Today each repeats the `grep -qE` and its rule for a regex that can't be read. The gate checks that its copy is the trunk's, and `land.sh` copies it with the gate.
- Changes ACCEPTANCE_DIR: yes: test/acceptance/31-gate-runs-from-trunk-copy.test.sh, test/acceptance/50-gate-and-trunk-sh-agree.test.sh
- State: open
- Not fixed: the fix changes a locked test or a file that locked tests use.

## 5
- Place: `skills/work-issue/tools/ci-wait.sh:20`, `skills/work-issue/tools/lock-tests.sh:20`, `skills/lab/tools/check-model.sh:77`
- Standard: "each caller checks the rules, one caller misses one, and an invalid value gets in" (skills/domain-patterns/SKILL.md:22)
- Fix: a new `skills/work-issue/tools/seconds.sh` holds the check of a setting in whole seconds: digits only, no leading zeros, 999999999 at most, and an option for "above 0". The three scripts source it in place of their own copies. Each keeps its message and its exit status.
- Changes ACCEPTANCE_DIR: yes: test/acceptance/217-land-ci-failed.test.sh, test/acceptance/217-land-ci-wait-stops.test.sh, test/acceptance/324-land-didnt-start.test.sh
- State: open
- Not fixed: the fix changes a locked test or a file that locked tests use.

## 6
- Place: `skills/verify-pr/tools/review.sh:2`
- Standard: "A name tells the reader the job of the thing, and tells it apart from each neighbour." (skills/names-say-the-job/SKILL.md:14)
- Fix: `review.sh` is renamed `print-rubric.sh`, because it prints the review rubric of a branch and reviews nothing. `skills/verify-pr/SKILL.md`, `.factory/rules/comments.sh` and `test/verify-pr/review-errors.test.sh` use the new name.
- Changes ACCEPTANCE_DIR: yes: test/acceptance/215-lib.sh
- State: open
- Not fixed: the fix changes a locked test or a file that locked tests use.
