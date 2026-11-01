# Retro: first run of the `/lab` skill

Session of 2026-11-01. The owner explored a simulation engine for a 2D grid game: first fire and water, then fire spread. The lab started as uncommitted scratch and ended in its own repo, `drew-flowers/env-simulation`, with three topics, 11 experiment cards (E1, S1–S9b), six sandbox modules and a draft handoff for fire spread.

This retro evaluates the skill (`skills/lab/`), not the simulation.

## What the session produced

| | |
|---|---|
| Topics | engine-core (frame), fire-and-water (E1), fire-spread (S1–S9b; draft handoff) |
| Experiment cards | 11, each with a question, expectation, checks and recorded result |
| Owner decisions recorded | about 30 (adoptions, fidelity, abstractions, parks and pins) |
| Systems | 9 adopted, 1 parked (tree presets), 1 pinned (integrity), 6 deferred |
| Bugs caught by checks before a result counted | 2 (S9b: heat pumped past the ceiling, heat flowing cold to hot) |
| Times the owner redirected depth | 3 ("step back… a game, not a simulation"; "too deep with trees"; "revisit trees later, and refocus") |

## What worked

**Intent as a compass.** Step 2 (get the intent in the owner's words) paid off all session. "The map is not the territory" and later "a game, not a real wildfire simulation" were quoted back whenever a choice got hard, and they settled the abstraction decisions (flame temperature, shelter instead of 3D canopies, hand-waving hollowing).

**Ownership stayed clear.** Marking agent additions `(agent)` and recording decisions with the owner's quotes kept the line between "the owner decided" and "the agent proposed" visible. Every adoption, deferral and park came from the owner.

**Expectations made surprises legible.** The card's *Expect: if it holds… if not…* turned most results into clear, explainable surprises: the wet strip acting as a fuse (E1), the lone-pair budget being 10× too strict (S1), capping fire temperature making trees *harder* to light (S4), air cooling more than it primes (S6). "Lead with surprises" was the right default for reviews.

**Checks earned their place.** Conservation and ceiling checks on every run caught two real bugs in S9b before any result counted, and exposed one misleading reading (a drift of "0.0" that was a print rounding). Controls (the no-strip run, the unlit bed, S5 reproduced inside S6–S8) kept the comparisons honest.

**Evidence the agent could read.** Contact sheets, time-lapses and fixed scales let the agent spot things the numbers hid: the fuse creeping along the strip, unlit trees leaving unburned pockets, hot air pooling inside stands.

**Diagnostics answered the owner's "why" questions with data.** Per-tree burn (S3), heat budgets and priming by distance (S5), air flows (S6) and the hollowing race (S9b) turned hunches into measurements, and twice confirmed the owner's intuition ("we're losing heat to the atmosphere", "air dissipates quickly").

**Journals made the session resumable and the handoff cheap.** Because results and decisions were written as they happened, the draft handoff was assembled from the journal rather than reconstructed, and moving the lab into its own repo lost nothing.

## What didn't

**1. Depth spiral inside a topic.** Step 4 ("watch for expansion") caught every new *system*, but nothing caught the topic going deeper on the same system. Fire spread grew from one question to 10 cards: trees, then shells, then air, shelter, bark rates, coatings, wounds. The owner had to pull back three times. The skill has no "park" status and no prompt to ask "is this still serving intent?"

**2. The agent's bias toward simulating.** Step 5 says depth is the owner's call and "deeper isn't better", but after the first fidelity table the agent stopped offering the shallow option. Each failure was met with a deeper mechanism (air layer, two-part cells, wounds) rather than the question "should this be rule-based?". The owner eventually hand-waved hollowing; the agent could have offered that at S3.

**3. A lesson not carried forward.** E1 and S1 both reported lower bounds because runs hit the tick cap; it was only fixed in S2. `references/systems.md` has no "did every run settle?" check.

**4. Card discipline under direct requests.** Several times the owner asked directly ("let's see what happens", "let's try it", "quickly cover C"). The agent then wrote the card with its own defaults and built without a separate agreement (S2, S3, S5, S9, S9b), marking the defaults. That felt right, but the skill doesn't say whether it's allowed. Small mid-run deviations (S1's widened axis, S6's tuning choice) had no defined home either; the agent recorded them on the card.

**5. Time-box overrun.** S9b changed the model three times within one card: two genuine bug fixes, then a third change to the wound's temperature bound. All were disclosed, but the third was a model decision, and "stay within the card" should have stopped it.

**6. Sandbox sprawl.** Each card added a module (`fuel`, `flame`, `layered`, `air`, `shelter`, `coat`), and later experiments reached into earlier ones (S6–S9 run S5's runner, loaded by file path to avoid a module-name clash, with hooks added to it). The adopted model is spread across six files and two experiments' glue. Nothing in the skill says how to keep one current model.

**7. Stale evidence isn't flagged.** fire-and-water's E1 ran on the first heat model, which S4 replaced. Nothing in `LAB.md` marks E1's conclusions as resting on a superseded model; the agent only noted it in the handoff's Open list.

**8. The interaction matrix went stale.** Systems and feedback loops were kept current; the matrix stayed mostly `?` from the first hour. Either the review step should enforce it, or it's the wrong shape for this kind of topic.

**9. Setup and portability rough edges.** In scratch mode `setup.sh` prints "the lab is its own repo", which is misleading. Moving the lab into its own repo needed path fixes, because runners located output and the git commit relative to the old layout.

**10. Free-text answers to structured questions.** The owner often answered adopt/defer/stub questions in prose. The agent echoed its reading back for confirmation, which worked, but the skill doesn't ask for it.

## Recommendations for the skill

Most valuable first.

1. **Add a depth check and a park status.** In the workflow: before proposing a *new mechanism to fix the last result*, or after about three cards on one system, stop and ask the owner whether the topic still serves the intent and whether the interaction could be rule-based instead. Add `parked` (with a resume note) to topic and system statuses in `LAB.md` and `topic.md`.
2. **Offer the shallow option every time.** In step 8 (review), when a result disappoints, list a scripted or rule-based way to get the outcome alongside any deeper fix.
3. **Make "runs settled" a standard check.** Add to `references/systems.md` and the card template's Checks: every run ends before the cap, or the result is reported as a lower bound.
4. **Define the fast path and minor deviations.** When the owner asks directly, the agent may write the card with marked defaults and proceed; the owner can veto at review. Record small deviations on the card under *Deviations*. Any change to the model beyond a bug fix ends the card.
5. **Keep one current model.** In `references/systems.md`: the sandbox has one entry point for the adopted model; experiments compose from it, never from other experiments' runners; each result records the commit it ran on.
6. **Flag superseded evidence.** When an adopted model changes, mark earlier cards that relied on it as "on model ≤ X" in the topics table, so stale conclusions are visible.
7. **Ship a runner template.** A small runner skeleton with the stamp (command, seeds, commit) resolved from the lab root, so evidence stays reproducible when a lab moves between repos.
8. **Echo back prose answers.** When the owner answers a structured question in prose, restate the reading per item and record it as the agent's reading until confirmed.
9. **Rethink the matrix.** Either update it at every review, or replace it with an interactions list per topic that rolls up to `LAB.md`.
10. **Setup modes.** Make `setup.sh` handle a scratch lab and a lab-as-its-own-repo explicitly, with accurate messages.

## Verdict

The skill's core loop (intent → diverge → fidelity → card → evidence → review) worked, and produced a model the owner calls "a serviceable system of temperature and fires", plus findings that will inform how materials are built. Its guard against sprawl is the weak point: it watches for new systems but not for depth, and the agent's bias toward simulating filled that gap. Recommendations 1–4 would have saved the most time this session.
