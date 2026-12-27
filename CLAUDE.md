# agent-factory

A Claude Code plugin: skills in `skills/<name>/SKILL.md`, with their scripts in `tools/` and the files they install in `templates/`. There's no build. The product is the skills' text and the shell scripts.

To run the product, run its scripts against a throwaway git repo. `merge-gate.sh`, `lock-tests.sh` and `setup.sh` also call `gh`, so tests use a fake `gh` on `PATH` instead of GitHub. Tests are files named `*.test.sh` under `test/`. `.factory/check.sh .` runs them all, with `bash -n`, shellcheck and the `ste` linter's selftest.

A command or a filter in a skill's text is also a part of the product, and most of them have no test. Before you commit one, run it exactly as the text gives it. Then use its output for the next step of the text, as the reader must. When it only reads GitHub, run it with the real `gh` on this repo. Do the same for each script that you change and that only reads GitHub. When it writes, run it against a throwaway repo and the fake `gh`. Words that say what to select, such as "the comments that start with a mark", are a filter too. Apply them to real data that holds such a case, and see that they find it. A fake accepts input that the real tool refuses, and a reader can't see that a selection finds nothing.

This repo builds itself with its own factory. Run `merge-gate.sh` from the trunk's copy (today, `master`), never from the PR under review, so a PR can't change the gate that judges it.

## Factory

Work flows through GitHub milestones and issues: `/shape` plans, `/bug` files a bug against what was approved, `/run-milestone` coordinates, `/work-issue` builds, `/verify-pr` checks, and `merge-gate.sh` decides. Issue PRs merge into `milestone-<M>`, and the owner reviews one PR per milestone into the trunk, `master`. `.factory/check.sh` is the project's verification command. The docs in `docs/` record what the product is, and belong to the owner. `docs/roadmap.md` holds the milestones.

Each milestone releases a new version of the plugin, because an installed plugin updates only when its version changes. When `/run-milestone` finishes a milestone, after it merges the trunk into `milestone-<M>` and before it runs the check, compare `version` in `.claude-plugin/plugin.json` with the trunk's. If it isn't higher than the trunk's, raise the trunk's minor version by one, such as 0.13.0 to 0.14.0, then commit and push that to `milestone-<M>`. The `plugin-version` workflow fails a milestone PR whose version isn't higher than the trunk's.

`docs/README.md` is the index of the specs and the decisions (ADRs). Read it, then only the docs the work needs.
