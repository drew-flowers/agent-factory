# Roadmap

The milestones already placed, in the order they're built. Ideas not yet placed are GitHub issues labelled
`factory:needs-refinement`. A milestone's status comes from GitHub: planned (no GitHub milestone), detailed, building
(its branch exists), in review (its PR is open) or done (closed).

## Roadmap

1. **The factory tests itself**: done when each way around the gate has a test. Each test fails if someone removes its rule from the gate. The scripts pass in CI on Linux and on macOS.
   Scope: a fake `gh` and throwaway-repo helpers. Tests for `merge-gate.sh`, `lock-tests.sh` and the test-lock hook. CI on Linux and macOS. Fixes for `tac` and `source <(...)` on macOS. `lock-tests.sh` stops adding a commit trailer that names a model.
   The owner trimmed this milestone during the build. The owner dropped lock-branch protection, and milestone 3 took the code-fence fix.
   Also in scope:
   - When the trunk holds the gate's own scripts, as in this repo, the gate refuses to run if its `merge-gate.sh` or `trunk.sh` differs from the trunk's copy.
   - A test of a gate that can't reach GitHub doesn't wait 15 seconds for the gate's retries.
   - A fix for `sed 's/\r$//'`, which on macOS probably removes a final `r` from each line. Because of this fault, `BASE_BRANCH=master` reads as `maste`.
   Not: CI on Windows.
2. **Locks are tags**: done when a builder in a cloud session locks its tests with a tag, with no step from the owner. Merged issue branches and the old lock branches are gone from origin.
   Scope: the lock workflow and its script, and `lock-tests.sh` locking through a comment. Readers of tags only. Deletion of merged issue branches and old lock branches. `setup.sh` installs the workflow.
3. **No unproven pass**: done when the gate refuses a PR unless every locked test ran and passed, and CI passed on the PR's head.
   Scope: a results file that the check writes and the gate reads. The gate reads CI's results.
   Not: telling the verifier's verdict from anyone else's. Protecting the shared test helpers.
   Also in scope:
   - `/verify-pr` says the verdict is a line of its own, not the comment's last line, so a footer can follow it.
   - From the milestone review: `lock-tests.sh` runs the check first and locks only tests whose failures are their own. The builder waits for CI before the verifier and before the gate.
   - The gate names the trunk itself, with no `trunk.sh`, so a changed `trunk.sh` can't get past the gate's check. (#50)
   - `test/lib/mdcode.py` finds code fences that a list item indents by more than 3 spaces. (#34)
4. **Specs live with the code**: done when `/shape` records a design as specs and ADRs in the milestone PR and pushes nothing to the trunk. Ideas wait in GitHub issues until the owner sets goals.
   Scope: `docs/specs`, `docs/adrs`, `docs/roadmap.md` and an index. `SPEC.md` moves there and goes away, and its Later list becomes queue issues. The queue replaces `factory:draft` and the `## For /shape` notes. The skills read only the docs that an issue names.
   Not: `/status` and `/retro`. The owner dropped them, because the factory already records problems as they come up.
   Also in scope:
   - When an issue's PR merges, the clean-up workflow removes `factory:review` and `factory:in-progress` from the issue.
   - `/shape` bounds a criterion that would have to hold for every possible input, such as every way to write a shell command. It names the inputs that the criterion covers, and puts the rest out of scope. A verifier can't prove a criterion with no bound. #24 showed this.
   - `ci-wait.sh` prints the link of each run that didn't pass, so a builder can re-run it.
5. **No way round the lock**: done when none of the four ways round the gate that the lab found merges a PR. Each has a test that fails if someone removes its rule.
   Scope:
   - The gate reads lock tags from origin, not from the clone it runs in.
   - A verdict names the newest lock that the verifier judged. The gate refuses when a newer lock exists.
   - A verdict carries over to a new head only when the patch is the same byte for byte, white space included.
   - Tests come before code. The lock workflow refuses a first lock unless its commit is one commit on top of the base branch and changes only tests. The gate refuses a PR whose first lock isn't.
   Not: telling the verifier's verdict from anyone else's. Code that a builder wrote before the tests but didn't commit.
6. **The lock holds**: done when none of the four ways round the lock that milestone 5's verifiers found merges a PR. Each has a test that fails if someone removes its rule.
   Scope:
   - The gate refuses a PR when a lock tag of its issue on origin doesn't lead to a commit. An annotated tag that points to a commit counts as a commit. (#126)
   - A verdict carries over to a new head only when the two patches, with each changed file whole, are the same. A line moved to another place needs a new verdict. (#131)
   - The first commit of the PR's branch is the first lock's commit, or a commit with the same patch. (#139)
   - On a rerun, `lock-tests.sh` refuses a lock commit that changes a file outside `ACCEPTANCE_DIR`, before it pushes. (#140, part 1)
   Also in scope:
   - `setup.sh` starts a new `CLAUDE.md` with no blank line, and takes the docs paths only from `.factory/config`. (#101, #104)
   - The three details that #107 lists, which the move from `SPEC.md` lost, reach the specs, and no text names `SPEC.md` or `## For /shape` any more. (#107, #109)
   - The test of #95 splits sentences on macOS too. (#134)
   - The lab's README says that its scripts run against the commit that the lab examined. (#136)
   Not: a builder that sets out to beat the gate. That includes a change to the gate's clone, or to the check's results, while the gate runs (ADR 0019). Code that a builder wrote before the tests but didn't commit.
7. **No issue gets stuck**: done when an issue always has a next step that the texts name. That holds after a call inside the gate fails, after a session stops, and after the owner decides an escalation.
   Scope:
   - The gate reports each call that fails after the merge, and exits 1.
   - The gate, run on a PR that is already merged, finishes what is left: the label, the flags and the close.
   - The clean-up workflow closes an issue when its PR merges into a trunk that isn't the default branch. It also removes `factory:needs-human`.
   - The owner's decision starts an escalated issue again. An escalation is a comment that starts with `factory-escalation:`. The decision is a later comment on the issue that starts with `factory-decision:`, from someone with write access. A script finds it. `run-milestone` then removes `factory:needs-human` and gives the decision to a fresh builder.
   - A `human` verdict goes to the gate, as a pass does.
   - `lock-tests.sh` can ask for a lock again after code is committed.
   Also in scope:
   - The gate and `trunk.sh` fetch in a clone that fetches every tag and has a tag that differs from origin's. (#125)
   - The gate's message about git 2.39 prints only when git is older than 2.39. (#130)
   - `verify-pr` reads the lock tags from origin, and names a lock with no `tags/` prefix. (#133, #135)
   - `work-issue` escalates a lock refusal only when the builder can't fix it, and says how to push a branch that was started again. (#137, #140 part 2)
   - `ci-wait.sh` doesn't pass a new head before its CI runs appear. (#116)
   - The test-lock hook blocks a command that changes a locked test or a lock tag, and no command that only names one. (#115)
   Not: proof that the owner wrote a decision. An agent posts as the same GitHub user.
8. **Rules, not reminders**: done when a rule is a check that fails and names the fix. A PR can't silence a check without the owner. A cause that comes up twice reaches `/shape`.
   Scope:
   - Rules: a rule is an executable in `.factory/rules/` that the check runs. It prints each finding with its fix. The factory ships one rule, `bans.sh`, which reads a list of banned text in `.factory/bans`.
   - `SUPPRESSIONS`, a regex in `.factory/config`. The gate sends a PR to the owner, or flags it in a milestone, when its diff adds a matching line.
   - This repo's bans: `mapfile`, `tac`, `source <(...)`, `sed` with `\r`, and `sed` with `\n` in the replacement (#134).
   - This repo's comments, in three kinds. A comment that states a rule becomes a check. A comment that explains a decision points to its ADR. A comment that states a script's interface stays. A rule of this repo refuses any other comment in the scripts, templates, hooks and workflows.
   - The gate flags a new Markdown file outside the docs folders.
   - Causes and counts. The verifier names a cause for each finding of a fail verdict, from a short fixed list. A script counts rounds, amendments, escalations and causes into the milestone PR. A cause seen in two issues becomes a queue issue.
   Also in scope:
   - `FACTORY_CI_WAIT`, `FACTORY_CI_POLL` and `FACTORY_LOCK_WAIT` don't wrap round when they are too large for bash. (#158)
   - `verify-pr` step 4 reads the latest lock from origin. (#161)
   - The check runs its tests in parallel, so the macOS job takes less time. (#163)
   - `FACTORY_PARALLEL` overrides `PARALLEL`, so the owner changes it without a PR. (#164)
   Not: a retrospective skill. Asking a repo for its standards. Comments in the tests, and comments after code on the same line.
9. **From intent to the best version**: done when the factory's discovery and specification draw out what the owner means. They also set up builders to build the best version of it. [Flora.Hopper](https://github.com/drew-flowers/flora.hopper) is the proof. It is the owner's endless-runner game, in the spirit of Chrome's offline dinosaur game. Its reaction window is the time between the moment an obstacle becomes visible and the last moment that the player can jump:
   - The new `/shape` reads Hopper's code, spec and history, and plays Hopper back as a test of how fast the player reacts.
   - It derives the jump, the rock sizes, the speed ramp and the gap between obstacles from the reaction window, each with its reasoning.
   - Before anyone plays, it finds the fault that Hopper's first milestone found only in play. The frog stayed in the air far longer than a jump needed.
   - The factory builds Hopper's next milestone from that design, and the owner plays the result.
   - The new `/shape` gives every spec of this repo a Core, before `run-milestone` opens the milestone PR. The owner judges whether each playback starts from the purpose. These specs are the cases that the method wasn't designed from.
   Scope:
   - Every design starts from a purpose chain. `/shape` researches before it asks, plays the chain back, and asks one question at a time, from the top. A small change's playback is one line. See [design](specs/design.md).
   - Each spec gets a Core and a Derived section.
   - `/shape` offers a more ambitious version when the purpose calls for one.
   - Property, budget and differential criteria, beside the example criterion.
   - A lazy reading in place of tests that find a phrase in a skill. `audit.sh` reads the changed text, by its letter only, against the standards for editing skills and a named case. The builder and the verifier run it on the skill text of every PR. An issue that changes only prose has no lock, and the gate sends it to the owner. The factory stops using evals. See [skill changes](specs/skill-changes.md).
   - Every skill's text passes the audit once, including the traps that the lab found.
   - Issues sized by behaviour. The gate doesn't count the locked tests towards `MAX_LINES`. The builder implements what the criteria require, with the design that it would want to maintain. The list of hostile inputs moves out of the generic skills.
   - Each question and each escalation names the link of the chain that it is about. It also says why the intent and sound technical principles don't settle it.
   - CI splits the tests across several jobs on each system, so a PR waits less for CI.
   - `land.sh` runs the wait for CI, the verifier and the gate. Scripts make the GitHub calls of `shape` and `bug`.
   - One review rubric, `REVIEW.md`, for the verifier and for `/code-review`.
   - Each queue issue records its source. Each rule that compensates for a model records its reason. A harness builds closed issues again without the rule, and measures whether the rule still earns its place.
   - Principles that settle decisions, each a skill that triggers in its situation: the owner's guiding principle and seven more. Builders and `/shape` decide by them, and cite one where it changed a choice. An escalation lists the principles that it considered. The milestone PR counts the citations, and the escalations that a principle would have settled. See [ADR 0035](adrs/0035-principles-are-skills.md).
   - Shipped files name nothing that only this repo has, such as an ADR. A rule of this repo enforces it. See [ADR 0034](adrs/0034-shipped-files-name-nothing-outside-the-plugin.md).
   - `bug` quotes the line of the Core that a bug breaks. `lab` takes a derived number that depends on feel or on human limits.
   Before it starts:
   - The owner retires the tests that pin a skill's wording. See [ADR 0027](adrs/0027-wording-pins-expire.md).
   - Hopper moves to the current factory, and its check runs in a cloud session. The owner runs that work in Hopper's repo, with the factory.
   Not: game development skills in this repo. Removing a rule with no result from the harness.
10. **Cheap tests, the same promises**: done when the owner can run this repo's check on Windows. Every rule that a test covers today still has a test. The gate and CI run every test, and the factory's rules for tests are the same for every repo.
    Scope:
    - One pass over this repo's tests. It removes the probes, the duplicates and the obsolete tests. It joins the cases of one rule into one test that shares its fixture, or into a table test, and keeps every assertion. It replaces real sleeps, and the check's slow steps in tests, with stubs. It points the tests of the check's rule handling at the template that ships. See [ADR 0042](adrs/0042-cheap-tests-not-weaker-tests.md).
    - `FACTORY_CHECK_TESTS=off` skips the tests on a local run. The gate and `lock-tests.sh` unset it.
    - Standing rules for this repo's tests: one fixture for each rule, no real sleeps, and no probes, duplicates or obsolete tests. The verifier judges them from `REVIEW.md`, and a ban refuses a real sleep.
    - Spec bullets for the rules that have tests and no bullet: `ci-wait.sh`, `land.sh`, the refusals of a PR's shape, and `lock-tests.sh --amend`.
    - The harness goes. Real runs decide whether a rule stays. See [ADR 0038](adrs/0038-real-runs-decide-whether-a-rule-stays.md).
    - The test-lock hook judges only the Write and Edit tools. See [ADR 0040](adrs/0040-the-test-lock-hook-judges-only-tools.md).
    - The check parses every script with a bash 3.2 on Linux, and then the macOS jobs leave CI. (#299, #302)
    - The gate drops `MAX_LINES`. See [ADR 0041](adrs/0041-drop-max-lines-from-the-gate.md). (#307)
    - The gate refuses a head that CI never ran on, when an earlier head of the PR had runs. (#270)
    - `audit.sh` asks the model again when it can't read the answer, and names the right line. (#301)
    Not: tiers of tests, or tests that leave the suite. Running the full suite only once for each state. A change to the template of the check that ships.
11. **Principles that earn their place**: done when the principles that the factory missed are there, and the principles grow from real runs. The owner's words keep the scope that the owner meant. A clarification changes only what it clarifies. A criterion covers the purpose of its example, not only the example. A change reads as if its idea had been there from the start. A finding blocks a PR only for what the PR changed. A kind of decision that the owner makes twice, and that no principle covers, comes to `/shape` as a candidate.
    Scope:
    - Four principle skills: `from-first-principles` (#311), `clarifications-keep-their-scope` (#315), `criteria-fit-the-purpose` (#295) and `findings-are-about-the-diff`. The verifier uses the first and the last. See [ADR 0043](adrs/0043-four-principles-for-the-scope-of-the-owners-words.md).
    - Candidate principles: the milestone PR lists each decision that names no principle, and one queue issue quotes them. `/shape` proposes a principle, a rule or a fix for tooling when two decisions are of one kind. See [ADR 0044](adrs/0044-candidate-principles-from-the-owners-decisions.md).
    - `/bug` quotes the purpose behind the line that a bug breaks, and its criteria cover that purpose (#222). `/bug` can file a bug against a PR that has a pass and hasn't merged (#244). `/lab` states the derivation of a number that depends on feel (#222).
    - One pass of `from-first-principles` over the shipped skills, except `ste`. The skills do the same things after it.
    Not: a harness to measure a principle (ADR 0038). A flag for a principle that no run cites. Principles for one repo only.
12. **Escalations only for intent**: done when a run of a milestone asks the owner only about intent, and each decision costs the owner one touch. The milestone PR lists each escalation with its question and its decision, so the owner can judge which ones the factory could have avoided. To try it, build the next milestone of a project with the plugin, and read its escalations.
    Scope:
    - Before gate 2, `check-criteria` checks the draft criteria in a fresh context, with the verifier's kinds of probe. The owner settles each finding at gate 2. See [ADR 0045](adrs/0045-check-the-criteria-in-a-fresh-context.md). (#380)
    - One decision, one approval. An option of an escalation names the work that it needs outside the issue. When the owner chooses it, `run-milestone` drafts the follow-up issue and the change to the specs or the ADRs that the decision makes. It opens one PR into the milestone branch. The owner's merge approves both. See [ADR 0046](adrs/0046-one-decision-one-approval.md). (#381)
    - The first line of an escalation states its question. The owner can give a decision in a conversation, or by a PR that the owner merges for the run. The agent records each such decision on the blocked issue. The counts list each escalation with its question and its decision. See [ADR 0047](adrs/0047-escalations-state-their-question.md). (#382, #383)
    - Each `risk:high` issue names its reasons, and the gate's flag quotes them. See [ADR 0048](adrs/0048-a-flag-names-its-reason.md). (#384)
    - A budget's limit clears its measured spread. See [ADR 0049](adrs/0049-a-limit-clears-its-measured-spread.md). (#385)
    - `audit.sh` runs in Git Bash on Windows. (#379)
    Not: a label for the kind of an escalation, or a count of escalations by kind (ADR 0047). A project setting that narrows `risk:high` (ADR 0048). Budgets that earlier milestones locked. CI on Windows.
13. **Builders decide what the principles settle**: done when a builder takes each choice that three tests settle. It escalates only for intent, for a change to a spec or an ADR, or for work that only the owner can do. An issue that waits for the owner goes to no builder. Each decision reaches a builder after one action of the owner, such as a comment or a merge. To try it, build a milestone and read its escalations and its `factory-choice:` flags.
    Scope:
    - One decision point in `work-issue`. Three tests settle a choice: it best serves the issue's Goal, it is the easiest to maintain, and it fits the existing patterns. A choice contradicts no spec, no ADR and no criterion of another open issue. The verifier judges each `factory-choice:` line, and the gate flags it in a milestone. See [ADR 0050](adrs/0050-the-three-tests-settle-a-decision.md). (#424, #397, #404, #413)
    - "Waits for the owner" is one state, and `pick-batch.sh` picks each batch. See [ADR 0051](adrs/0051-a-script-picks-each-batch.md). (#399, #421, #415, #411, #419, #373)
    - An approval PR can change locked assertions alone. See [ADR 0052](adrs/0052-an-approval-pr-for-locked-assertions-alone.md). (#417)
    Not: a check that a choice serves the milestone's "done when". A step that re-grounds a builder on earlier choices. A wait for the owner on a PR into the trunk because of a `factory-choice:` line.
14. **Audit findings that are real**: done when a PR's audit reports only the traps that the PR makes. No queue issue from an old finding stays open. To try it, change a skill's text in a PR, and read its `audit:` lines.
    Scope:
    - `audit.sh --base <ref>` sends each changed section whole, and reports only on the change. A case also reads the base, so a change that makes an old line into a trap still fails. The builder and the verifier use it. See [ADR 0053](adrs/0053-a-prs-audit-reports-only-its-change.md).
    - One sweep for each skill clears its old findings. The builder fixes each one, or answers it as false with a reason. (#353, #356, #359, #360, #361, #363, #366, #367, #368, #369, #370, #371, #372, #374, #376, #400, #401, #405, #407, #408, #409, #414, #416, #422, #425, #426, #435, #438, #439, #441, #442, #443, #444, #445, #446, #447, #449, #450, #451, #453, #454, #455)
    - `check-criteria`'s choice of the build branch is a script. (#418)
    - The verifier reads the PR in its own worktree, and judges with the trunk's skills. (#289)
    - The fake `gh` keeps carriage returns. (#437)
    - A first lock changes no file that is already in `ACCEPTANCE_DIR`. (#334)
    - The gate fetches a PR whose pull ref GitHub didn't create. (#268)
    Not: a rule for when `/shape` takes old findings (ADR 0053). A scheduled sweep, which is the Hygiene job of "Runs on a schedule".
15. **Less of the owner's plan**: done when a milestone run uses less of the owner's Claude plan for each merged issue, with no more escalations for each issue than in milestones 12 to 14. The milestone PR shows the usage of each issue in tokens and in dollars at list prices. To try it, run the next milestone. Then compare its usage lines with milestones 12 to 14. Those used about $10 to $15 for each issue, and up to $24 for one turn of the coordinating session.
    Scope:
    - The coordinating session stays small. A builder builds each issue, a batch of one included. A fresh lander takes each PR through CI, the verifier and the gate, and reports one line. `/shape` tells the owner to start `/loop /run-milestone` in a new session. See [ADR 0054](adrs/0054-a-lander-takes-each-pr-to-the-gate.md).
    - `FACTORY_BUILDER_MODEL` names the model of an issue's first builder, `sonnet` by default. Each later builder of the issue, the lander, the verifier, `/shape` and `check-criteria` use the session's model. See [ADR 0055](adrs/0055-the-first-builder-uses-a-cheaper-model.md).
    - The builder checks its new tests against the project's rules for tests in `REVIEW.md` before it locks them. See [ADR 0056](adrs/0056-check-the-rules-for-tests-before-the-lock.md). (#504, #506)
    - `check-criteria` reports the conflicts between criteria, and between a criterion and a spec, that it missed in #458 and #471. (#505)
    - `audit.sh --base` reports no finding on a line that the PR doesn't change and that is the same on the base. (#498)
    - `factory:light`, for a change to prose that changes no rule. The owner approves it at gate 2. See [ADR 0057](adrs/0057-a-light-label-for-wording.md).
    - Usage in the counts. See [ADR 0058](adrs/0058-usage-in-the-counts.md).
    Not: fewer rounds before an escalation. A lower limit adds escalations, and the owner's time comes first. Usage of `/shape`.
16. **Criteria that say what they cover**: done when a criterion's words, a decision's knock-on effects and an escalation's pick reach the owner before a build finds them. A decision of the owner that makes a criterion too broad costs the owner no second escalation. To try it, build the next milestone of a project with the plugin, and read its escalations and its `criterion` causes.
    Scope:
    - An example criterion names each input that its result depends on, and covers only that state. The verifier and `check-criteria` read it that way. See [ADR 0059](adrs/0059-an-example-covers-the-state-it-names.md).
    - `check-criteria` runs each example and budget criterion whose code is on the build branch, before the owner approves its numbers. See [ADR 0060](adrs/0060-run-the-example-before-approval.md).
    - Each option of an escalation lists each criterion of its issue that it makes false, with the narrowed words. When the owner's decision makes the issue's own criterion false only in states that its locked tests don't check, the builder narrows the criterion, and the milestone PR lists each narrowing. See [ADR 0061](adrs/0061-the-factory-narrows-a-criterion-to-the-owners-decision.md).
    - Each escalation opens with the option that the builder recommends, and what the owner would notice. A question about how the real world works gets an answer from a source first. See [ADR 0062](adrs/0062-an-escalation-opens-with-its-pick.md).
    - `counts.sh` counts each cause over the last 3 milestones, as well as in the milestone. See [ADR 0063](adrs/0063-count-a-cause-across-milestones.md). (#505, #539)
    Not: the round limit of the verifier, and a widened criterion, which stays the owner's.
17. **Code that the owner keeps**: done when the owner sees the structure of a design as diagrams before the build, and the milestone PR lists the design faults that the factory didn't fix. To try it, run `/shape` for a refactor in a project with no code standards, then run the milestone and read its `## Design` section.
    Scope: [Code design](specs/code-design.md).
    - `/shape` drafts a project's code standards when it has none. See [ADR 0073](adrs/0073-shape-drafts-a-projects-code-standards.md).
    - Two principle skills, `solid-design` and `names-say-the-job`. See [ADR 0072](adrs/0072-a-design-fault-breaks-a-written-standard.md).
    - The structure as diagrams at gate 1. See [ADR 0074](adrs/0074-show-the-structure-as-diagrams.md).
    - One design review for each milestone, and one round of fixes. See [ADR 0075](adrs/0075-one-design-review-for-each-milestone.md).
    - A route for a refactor. See [ADR 0076](adrs/0076-a-refactor-has-no-lock-of-its-own.md).
    - Rules for comments and file size. See [ADR 0077](adrs/0077-rules-for-comments-and-file-size.md).
    Not: a restructure of this repo's own scripts. A second design review inside a milestone.
18. **Designs that are checked**: done when `/shape` can check a design with several paths, actors or promises before any issue exists. Each confirmed bad path becomes a criterion. To try it, run `/shape` for a design that adds a path to an engine or a workflow, and say yes to the model check.
    Scope: [Model checks](specs/model-checks.md).
    - A model check inside `/shape`, and as an experiment in `/lab`. See [ADR 0078](adrs/0078-check-a-design-with-tla-inside-shape.md).
    - A model beside its spec, which runs again when the spec gains a path. See [ADR 0079](adrs/0079-a-model-lives-beside-its-spec.md).
    - The runner. See ADRs [0080](adrs/0080-the-runner-judges-tlcs-output.md) and [0084](adrs/0084-a-model-writes-each-path-in-one-form.md).
    - This repo's code standards. See ADRs [0081](adrs/0081-the-layout-of-the-source.md), [0082](adrs/0082-what-is-data.md) and [0083](adrs/0083-no-limit-on-the-size-of-a-file.md).
    Not: Lean. A comparison of a model with the code on every check. A model of this repo's own specs.
19. **The factory does what its docs promise**: done when tests can't lock before the check judges them, a PR can't change the docs that judge it, and the milestone PR shows what the run cost in dollars. To try it, read the usage lines of this milestone's PR.
    Scope:
    - The check before each request for a lock. See [ADR 0085](adrs/0085-check-the-tests-before-each-request-for-a-lock.md). (#535)
    - The probes of the verifier read the specs and the ADRs from the PR's base. (#527)
    - The list prices of the models that the factory uses now. (#608, #623)
    - Five places where a skill, a script or a spec is wrong. (#492, #496, #497, #524, #624)
    Not: a check in the gate that a first lock only adds tests ([ADR 0086](adrs/0086-the-gate-doesnt-check-that-a-first-lock-only-adds-tests.md)). A guard for a faulty new test or a real sleep ([ADR 0087](adrs/0087-no-guard-for-a-faulty-new-test-or-a-real-sleep.md)). A count of verifier escapes. (#520)
20. **Code that follows the domain**: done when the owner corrects a product's terms and rules before the build, and can follow each rule that a design changes from the spec to its test and to the one place in the code that keeps it. Each test names the mistake that it would catch. A project that already has code gets there with one command. To try it, run `/onboard` on a project that has code, then `/shape` a feature that changes one of its rules.
    Scope: [Onboarding](specs/onboarding.md), and the domain model in [Design](specs/design.md#the-domain-model).
    - The terms of the product, which each agent reads. See [ADR 0088](adrs/0088-one-place-defines-each-term.md).
    - A domain model before the structure. See [ADR 0089](adrs/0089-a-domain-model-before-the-structure.md).
    - A principle skill, `domain-patterns`. See [ADR 0090](adrs/0090-each-pattern-has-a-trigger.md).
    - `/onboard`, which takes the project-wide work from `/shape`. See [ADR 0091](adrs/0091-onboard-does-the-project-wide-work.md).
    - `setup.sh --check`, and a refresh of the installed files. See [ADR 0092](adrs/0092-replace-an-installed-file-only-on-a-yes.md).
    - [Choosing tests](specs/choosing-tests.md): scenes that an agent picks for the mistake that each one shows. See [ADR 0094](adrs/0094-an-agent-draws-no-inputs-on-its-own.md).
    Not: marks for the core, supporting and generic areas of a product. A rule for where one area ends and the next begins. A move of `setup.sh` out of `skills/shape`. The other items of "Easy to adopt" ([ADR 0093](adrs/0093-retire-easy-to-adopt.md)).
21. **Fewer repeated checks**: done when an issue that passes the first time gets two runs of the whole check. Before, it got five, and a bug got six. This holds in a project whose check reads `FACTORY_ONLY_TESTS`. Every merge still has the gate's run of the whole check as its proof. To try it, run `/onboard` in a project with a slow check. Then run `/bug` for two bugs, say yes to one milestone, and compare the time of the run with an earlier one. The milestone PR also lists each fault that got past the verifier.
    Scope: [Runs of the check](specs/factory.md#runs-of-the-check).
    - Time is the fourth measure of the Core. See [ADR 0095](adrs/0095-time-is-a-measure-of-the-core.md).
    - The verifier runs no check on the PR's head. The builder rebases before its last run. See [ADR 0096](adrs/0096-two-runs-of-the-whole-check.md).
    - `FACTORY_ONLY_TESTS`, for the lock and for the verifier's run on the base. `/onboard` adds it to a project's check. See [ADR 0097](adrs/0097-name-the-only-tests-to-run.md).
    - `/bug` offers one milestone for several bugs. See [ADR 0098](adrs/0098-bugs-in-one-milestone.md).
    - `/bug` records each fault that got past the verifier, and the counts list them. See [ADR 0099](adrs/0099-record-each-verifier-escape.md). (#520)
    Not: a gate that accepts a run from the verifier or the builder. A script that works out which tests a change affects.
22. **Code that stays clean**: done when the factory stops and fixes design faults with no word from the owner. The plan, the builder and the verifier stop them, and one round fixes each one that the review still finds. To try it, run a milestone that several issues build. Then read the `## Design` section of its PR: it asks nothing, and lists only what the round couldn't fix.
    Scope: [Code design](specs/code-design.md), [The retro](specs/retro.md), and [Installed files](specs/onboarding.md#installed-files) for the bug.
    - A fix round for each design finding, and a record of what is still open or left on purpose. See [ADR 0101](adrs/0101-fix-each-design-finding-by-default.md). (#675, #676)
    - A PR that adds a second copy of logic fails, and the builder knows it first. See [ADR 0100](adrs/0100-a-second-copy-of-logic-fails-a-pr.md). (#678)
    - The builder reads its own diff against the code standards. (#677)
    - A fresh check of the structure, and shared logic that one issue builds. See [ADR 0103](adrs/0103-check-the-structure-before-the-build.md). (#679)
    - `/shape` plans the fix of a known fault first. See [ADR 0104](adrs/0104-plan-the-fix-of-a-known-fault-first.md).
    - The refactor of the design review leaves out what it can't fix. See [ADR 0102](adrs/0102-a-refactor-leaves-out-what-it-cant-fix.md).
    - A retro in each milestone, which proposes lessons for the next one. See [ADR 0105](adrs/0105-a-retro-in-each-milestone.md).
    - `setup.sh` opens a project's folder in one way, and adds a `.gitkeep` only to an empty folder. (#658, #680)
    Not: a fail verdict for any other code standard. A script that finds copies.
23. **Nothing you didn't ask for**: done when each rule that an agent added and nobody asked for is on the milestone PR, and one comment removes it. To try it, run a milestone that changes a skill. Then read `## Rules nobody asked for` in its PR, and comment `factory-rules: remove` with a number.
    Scope: [Unrequested rules](specs/unrequested-rules.md).
    - The verifier reports each unrequested rule, and the gate and the milestone PR carry it to the owner. See [ADR 0107](adrs/0107-show-the-owner-each-unrequested-rule.md) and [ADR 0108](adrs/0108-post-a-rule-on-the-open-milestone-pr-first.md). (#711)
    - Tests and `land.sh` copy whole folders, so a script can be split without a change to a locked test. (#714)
    - The design findings that milestone 22 left open are fixed. See [the design record](design-findings.md).
    - Each rule is in one place, and the places that disagree today agree. See [ADR 0106](adrs/0106-state-each-rule-in-one-place.md). (#715)
    Not: product behaviour that nobody asked for. A proof that a new rule works.
24. **Runs on a schedule**: done when jobs run on a set cadence or every N issues in a repo. They stay within a time and cost limit. They report only through the doors in [Scheduled jobs](specs/scheduled-jobs.md).
    Scope: the time and cost limit first. Then these jobs:
    - **Resume:** start `/run-milestone` again when the owner's decision is on an escalated issue.
    - **Trunk health:** run the check on the trunk when nothing changed, to find drift and flaky tests.
    - **Upstream watch:** read changes in Claude Code, in models and in the `ste` upstream, and propose changes.
    - **Benchmark:** run the factory on one project with each model, and record the pass rate, rounds and cost.
    - **Verifier audit:** run the verifier again on a sample of merged PRs, with a different model, and record how often a pass was wrong.
    - **Hygiene:** remind the owner of old escalations, remove stale branches, worktrees and tags, and run the sweep of each skill's text (ADR 0053).
    - **Housekeeping:** every N issues, find duplication, missed reuse and drift from the repo's patterns. Propose moving rules from Claude's memory files into the repo's docs.
