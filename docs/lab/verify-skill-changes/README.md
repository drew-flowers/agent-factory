# Lab findings: verify skill changes

The lab topic that led to [ADR 0036](../../adrs/0036-prove-a-skill-change-by-a-lazy-reading.md) and [skill changes](../../specs/skill-changes.md). The decisions are the owner's, from 2026-12-07. Lines marked **(agent)** are the agent's.

- Examined: `milestone-9` at `3d848b7`.
- The lab's working folder, `lab/`, is ignored by git. This folder holds the findings and the files that they rest on.

## The question

How can the factory prove that a change to a skill landed as intended, without running an agent through the skill many times?

## E2: the traps in this milestone's skill changes

The lab read the diff of `skills/**/*.md` from `master` to `milestone-9` (6 files, +154 −40). A phrase scan of the added lines found 6 lines, and none was a trap ([e2-phrase-hits.txt](e2-phrase-hits.txt)). A read of the whole diff found these:

- **History in the skill:** `work-issue/SKILL.md:34`, "not the smallest change that passes".
- **Escape hatches:** `work-issue/SKILL.md:87` (the builder goes on when the runner refuses), `shape/SKILL.md:52` (leave out a link), `shape/SKILL.md:63` ("unless it's a small, clear change with no question"), `verify-pr/SKILL.md:91` ("or give `human` and say why").
- **Rules written for one incident:** which eval runner to use, in `work-issue` and `verify-pr`. "Don't use a helper or a fixture from outside `ACCEPTANCE_DIR`".
- **One rule in several places:** why prose gets no phrase tests (`shape`, `work-issue`, `verify-pr`). The outcomes of `land.sh` (`run-milestone`, `work-issue`). Why a local lock tag doesn't count (`verify-pr` steps 4 and 5).

## E3: does one cheap call, with no tools, find a trap?

Two paragraphs of `work-issue/SKILL.md`: T1 with the history trap, and T2 with the escape hatch. Each also had a fixed variant without the trap. Haiku, `claude -p --tools ""`, given only the paragraph. Two prompts, 3 runs each, 24 calls.

| | T1 history, trap | T1 fixed | T2 escape hatch, trap | T2 fixed |
|---|---|---|---|---|
| Audit | 1/3 found it | 0/3 flagged it | 3/3 found it | 3/3 `none` |
| Fresh reader | 0/3 | 0/3 | 3/3 listed it | 0/3 |

- The escape hatch was found every time, and the fixed text was clean every time.
- The history trap was found once in three. **(agent)** History is a difference between two versions, so a reader of the new text alone has little to go on. The standards ban history outright instead.
- Every audit of T1 flagged "Add any lower-level tests that the code needs" as an escape hatch. The owner hasn't judged it.
- The 24 calls cost $0.026 in all.

The inputs, the prompts and every answer are in [e3/](e3/).

## Decisions

- No automated suite starts a real Claude session.
- The factory stops using evals. A skill change passes by surviving a lazy reading that keeps to the letter of the text.
- What must always hold is a script.
- Standards for editing skills, and a skill that audits skill text against them.
- The traps that E2 found are removed.
