# Design findings

next-number: 28
last-review: milestone 23

## 1
- Place: `skills/run-milestone/tools/pick-batch.sh:45`, `skills/work-issue/tools/trunk.sh:18`, `.factory/rules/comments.sh:101`
- Standard: "Give each concept of the domain one place in the code." (skills/model-the-domain/SKILL.md:14)
- Fix: these three scripts read `.factory/config` through `config_text` of `skills/work-issue/tools/config.sh`, as `setup.sh`, `lock-tests.sh` and `base-check.sh` do. Today `pick-batch.sh` parses the line `PARALLEL=` with its own `sed`, `trunk.sh` repeats the `sed` for the CR, and `comments.sh` sources the file with its CRs.
- Changes ACCEPTANCE_DIR: yes: test/acceptance/177-lib.sh, test/acceptance/177-comments.test.sh
- State: open
- Not fixed: #735 left it out. The fix needs a change to a locked test: `test/acceptance/177-comments.test.sh` runs a copy of `comments.sh` on a checkout with no `skills/`, so the copy can't source `config.sh`.

## 19
- Place: `.factory/rules/comments.sh:14`
- Standard: "If a new case adds a branch to a chain of special cases, model the concept that the chain stands for." (skills/model-the-domain/SKILL.md:14)
- Fix: the list of 60 paths becomes the rule that it stands for: each file in `skills/*/tools/`, `skills/*/templates/`, `.claude/hooks/`, `.github/workflows/` and `.factory/rules/`, and `.factory/check.sh`, without Markdown, `skills/shape/templates/config` and `skills/ste/tools/ste-lint.py`. The list covers the same files today. A new script then can't miss the rule.
- Changes ACCEPTANCE_DIR: yes: test/acceptance/177-lib.sh, test/acceptance/177-comments.test.sh
- State: open
- Not fixed: #736 left it out. The fix needs a change to locked tests: `yaml_rule` in `test/acceptance/177-lib.sh` replaces a name in the list, and `177-comments.test.sh` expects no finding for `skills/new/tools/new.sh`, which the rule would cover.

## 21
- Place: `skills/shape/tools/setup.sh:1`, `skills/shape/templates/check.sh:1`
- Standard: "A script that two skills use stays in the skill that owns its job. The other skill calls it by its relative path." (docs/adrs/0081-the-layout-of-the-source.md:13). `/onboard` owns the install (docs/specs/factory.md:28, docs/specs/onboarding.md:33).
- Fix: `skills/shape/tools/setup.sh` and the templates that it installs move to `skills/onboard/tools/` and `skills/onboard/templates/`. `/shape` calls `setup.sh --check` there by its relative path. `test/lib/factory.sh`, outside ACCEPTANCE_DIR, changes too.
- Changes ACCEPTANCE_DIR: yes: test/acceptance/16-no-main-or-master-as-code.test.sh, test/acceptance/16-setup-new-repo.test.sh, test/acceptance/172-bans-rule.test.sh, test/acceptance/172-lib.sh, test/acceptance/173-check-runs-rules.test.sh, test/acceptance/173-lib.sh, test/acceptance/174-this-repo-bans.test.sh, test/acceptance/175-config-template-suppressions.test.sh, test/acceptance/177-comments.test.sh, test/acceptance/177-lib.sh, test/acceptance/180-setup-crlf-config.test.sh, test/acceptance/181-lib.sh, test/acceptance/201-lib.sh, test/acceptance/201-list.test.sh, test/acceptance/211-lib.sh, test/acceptance/215-lib.sh, test/acceptance/215-repo-review-holds-template.test.sh, test/acceptance/322-hook-same-after-setup.test.sh, test/acceptance/470-lock-workflow-keeps-earlier-tests.test.sh, test/acceptance/57-lock-workflow-file.test.sh, test/acceptance/58-cleanup-workflow-file.test.sh, test/acceptance/59-setup-adds-workflows.test.sh, test/acceptance/595-comments.test.sh, test/acceptance/595-file-size.test.sh, test/acceptance/595-lib.sh, test/acceptance/595-setup.test.sh, test/acceptance/644-check-settings.test.sh, test/acceptance/644-keep-files.test.sh, test/acceptance/660-check-only-tests.test.sh, test/acceptance/663-check-only-tests.test.sh, test/acceptance/70-template-names-results.test.sh, test/acceptance/71-config-acceptance-tests.test.sh, test/acceptance/91-config-docs-settings.test.sh, test/acceptance/91-setup-docs-settings.test.sh, test/acceptance/91-spec-adr-templates.test.sh
- State: open
- Not fixed: the builder of #737 escalated, and #737 was closed with no merge. ADR 0091 says "`setup.sh` and the templates stay in `skills/shape`" (docs/adrs/0091-onboard-does-the-project-wide-work.md:14), so the move needs a new decision first.

## 24
- Place: `skills/shape/templates/rules/bans.sh:26`, `skills/shape/templates/rules/bans.sh:64`, `skills/shape/templates/source-files.sh:17`, `skills/shape/templates/source-files.sh:30`, `.factory/rules/bans.sh:26`
- Standard: "Give each concept of the domain one place in the code." (skills/model-the-domain/SKILL.md:14)
- Fix: `source-files.sh` gives two functions that don't need the config: whether `grep -E` can read a regex, and which tracked files on disk match a regex. `bans.sh` sources it and drops its own copies. The read of `.factory/config` in `source-files.sh` becomes a function that the other two rules call. This repo gets the installed copies `.factory/source-files.sh` and `.factory/rules/bans.sh`.
- Changes ACCEPTANCE_DIR: yes: test/acceptance/327-no-real-sleep.test.sh
- State: open
- Not fixed: #736 left it out. The fix needs a change to a locked test: `test/acceptance/327-no-real-sleep.test.sh` copies `bans.sh` into a checkout with no `.factory/source-files.sh`, so a `bans.sh` that sources it exits 2.

## 27
- Place: `skills/work-issue/tools/merge-gate.sh:24`, `skills/work-issue/tools/trunk.sh:12`
- Standard: "Give each concept of the domain one place in the code." (skills/model-the-domain/SKILL.md:14)
- Fix: one sourced file finds the trunk, and the gate and `trunk.sh` both use it. Today each holds the same lookup of `BASE_BRANCH`, with its own `sed` for the CR.
- Changes ACCEPTANCE_DIR: no
- State: open
- Not fixed: the verdict of PR #738 reported it after the round was made. The fix contradicts a spec: "The gate names the trunk itself, with no helper script" (docs/specs/trunk.md:29).
