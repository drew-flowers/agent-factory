# agent-factory

A Claude Code plugin: skills in `skills/<name>/SKILL.md`, with their scripts in `tools/` and the files they install in `templates/`. There's no build. The product is the skills' text and the shell scripts.

To run the product, run its scripts against a throwaway git repo. `merge-gate.sh`, `lock-tests.sh` and `setup.sh` also call `gh`, so tests use a fake `gh` on `PATH` instead of GitHub. Tests are files named `*.test.sh` under `test/`. `.factory/check.sh .` runs them all, with `bash -n`, shellcheck and the `ste` linter's selftest.

This repo builds itself with its own factory. Run `merge-gate.sh` from the trunk's copy (today, `master`), never from the PR under review, so a PR can't change the gate that judges it.

## Factory

Work flows through GitHub milestones and issues: `/shape` plans, `/bug` files a bug against what was approved, `/run-milestone` coordinates, `/work-issue` builds, `/verify-pr` checks, and `merge-gate.sh` decides. Issue PRs merge into `milestone-<M>`, and the owner reviews one PR per milestone into the trunk, `master`. `.factory/check.sh` is the project's verification command. The docs in `docs/` record what the product is, and belong to the owner. `docs/roadmap.md` holds the milestones.

`docs/README.md` is the index of the specs and the decisions (ADRs). Read it, then only the docs the work needs.

## Lab

The design lab is at `docs/lab/`. `/lab` explores designs there, and `/shape` reads its topic handoffs. Lab code is evidence, not product code: never import, copy or build it. What the product needs from the lab reaches the docs and the issues through `/shape`.
