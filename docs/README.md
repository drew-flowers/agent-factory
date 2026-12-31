# Docs

The index of this repo's specs and decisions. Read this, then only the files the work needs. The milestones are in [the roadmap](roadmap.md).

## Specs

- [The factory](specs/factory.md): A Claude Code plugin that builds software from GitHub issues.
- [The gate](specs/merge-gate.md): `merge-gate.sh` decides with fixed rules whether a PR can merge.
- [Scheduled jobs](specs/scheduled-jobs.md): Jobs that run on a set cadence, or every N issues, in a repo that uses the factory.
- [The test lock](specs/test-lock.md): A builder writes an issue's acceptance tests from its criteria before any code, then locks them.
- [Tests of the factory](specs/tests-of-the-factory.md): How this repo tests its own scripts.
- [The trunk](specs/trunk.md): The trunk is the branch the factory merges work into.
- [Rules](specs/rules.md): A rule is a check that fails and names the fix.
- [Design](specs/design.md): How `/shape` draws out what the owner means, from the purpose down.
- [Onboarding](specs/onboarding.md): How a project gets the factory, and keeps its files, terms and domain model up to date.
- [Choosing tests](specs/choosing-tests.md): How an agent decides what to test, and when it has tested enough.
- [Code design](specs/code-design.md): How the factory delivers code that the owner is willing to keep.
- [Model checks](specs/model-checks.md): How the factory finds the bad paths of a design before it builds the design.
- [The retro](specs/retro.md): What a milestone teaches the factory, and how it reaches the agents that build the next one.
- [Skill changes](specs/skill-changes.md): How the factory changes a skill's text, and how the owner knows that the change landed as intended.
- [Unrequested rules](specs/unrequested-rules.md): How the owner sees each rule that nobody asked for, and has it removed.

## ADRs

- [0001. Call GitHub only through its REST API](adrs/0001-github-only-through-rest.md).
- [0002. Name the trunk on the default branch](adrs/0002-trunk-named-on-default-branch.md).
- [0003. Run the gate from the trunk's copy](adrs/0003-gate-runs-from-the-trunk.md).
- [0004. Leave the shared test helpers unlocked](adrs/0004-shared-test-helpers-are-not-locked.md).
- [0005. Lock tests with tags that a workflow creates](adrs/0005-locks-are-tags-made-by-a-workflow.md).
- [0006. Use the test-lock hook for early feedback only](adrs/0006-test-lock-hook-gives-early-feedback.md). Superseded.
- [0007. Have the check report each test's result](adrs/0007-check-reports-each-test.md).
- [0008. Trust any verdict on the PR's head](adrs/0008-gate-trusts-any-verdict.md).
- [0009. Refuse on CI in the gate, and wait for it in the builder](adrs/0009-builder-waits-for-ci.md).
- [0010. Run the check before locking tests](adrs/0010-check-before-locking.md).
- [0011. Keep the design draft in a GitHub issue](adrs/0011-design-draft-in-an-issue.md). Superseded.
- [0012. Keep specs and decisions in the milestone PR, and ideas in a queue](adrs/0012-docs-in-milestone-prs-and-a-queue.md).
- [0013. Let scheduled jobs only observe and propose](adrs/0013-scheduled-jobs-observe-and-propose.md).
- [0014. Let a repo tell the factory its standards](adrs/0014-repo-standards-and-context.md).
- [0015. Read lock tags from origin only](adrs/0015-gate-reads-locks-from-origin.md).
- [0016. Name the judged lock in the verdict](adrs/0016-verdict-names-its-lock.md).
- [0017. Carry a verdict over only to the same bytes](adrs/0017-verdict-carries-to-the-same-bytes.md). Superseded.
- [0018. Refuse a first lock that isn't on the base](adrs/0018-first-lock-sits-on-the-base.md). Superseded.
- [0019. Guard against mistakes and shortcuts, not a builder that attacks the gate](adrs/0019-guard-against-mistakes-not-attacks.md).
- [0020. Carry a verdict over only when each changed file is the same](adrs/0020-verdict-carries-to-the-same-files.md).
- [0021. Make the first lock the first commit of the branch](adrs/0021-first-lock-is-the-first-commit.md).
- [0022. Take the owner's decision from a `factory-decision:` comment](adrs/0022-owner-decides-with-a-comment.md).
- [0023. Make a rule an executable that the check runs](adrs/0023-rules-are-executables.md).
- [0024. Take only the settings that change how the factory runs from the environment](adrs/0024-run-settings-from-the-environment.md).
- 0025. Keep only interface comments and ADR pointers in the factory's scripts. Linked in [Code standards](#code-standards).
- [0026. Count the causes of failed verdicts, in place of a retrospective](adrs/0026-causes-and-counts.md).
- [0027. Let tests that pin a skill's wording expire](adrs/0027-wording-pins-expire.md).
- [0028. Start every design from its purpose](adrs/0028-designs-start-from-purpose.md).
- [0029. Offer the more ambitious version, when the purpose calls for it](adrs/0029-offer-the-more-ambitious-version.md).
- [0030. Size issues by behaviour, and don't count the locked tests](adrs/0030-issues-sized-by-behaviour.md).
- [0031. Measure a rule before removing it, and rank evidence from real runs first](adrs/0031-measure-a-rule-before-removing-it.md). Superseded.
- [0032. Judge a change to prose by what it makes an agent do](adrs/0032-judge-prose-by-what-it-makes-an-agent-do.md). Superseded.
- [0033. Name the principles that settle decisions](adrs/0033-name-the-principles-that-settle-decisions.md). Superseded.
- 0034. Shipped files name nothing outside the plugin. Linked in [Code standards](#code-standards).
- [0035. Make each principle a skill](adrs/0035-principles-are-skills.md).
- [0036. Prove a skill change by a lazy reading, not by evals](adrs/0036-prove-a-skill-change-by-a-lazy-reading.md).
- [0037. Mark each promise with its upkeep and its evidence](adrs/0037-mark-each-promise-with-its-upkeep-and-evidence.md).
- [0038. Let real runs decide whether a rule stays](adrs/0038-real-runs-decide-whether-a-rule-stays.md).
- [0039. Retire the milestone "A pass that is measured"](adrs/0039-retire-a-pass-that-is-measured.md).
- [0040. Let the test-lock hook judge only the Write and Edit tools](adrs/0040-the-test-lock-hook-judges-only-tools.md).
- [0041. Drop MAX_LINES from the gate](adrs/0041-drop-max-lines-from-the-gate.md).
- [0042. Make this repo's tests cheap, and keep the factory's rules for tests](adrs/0042-cheap-tests-not-weaker-tests.md).
- [0043. Add four principles, and let the verifier use two of them](adrs/0043-four-principles-for-the-scope-of-the-owners-words.md).
- [0044. Find candidate principles in the owner's decisions](adrs/0044-candidate-principles-from-the-owners-decisions.md).
- [0045. Check the draft criteria in a fresh context before gate 2](adrs/0045-check-the-criteria-in-a-fresh-context.md).
- [0046. Turn one decision into one approval](adrs/0046-one-decision-one-approval.md).
- [0047. Each escalation states its question, and each decision is on an issue](adrs/0047-escalations-state-their-question.md).
- [0048. Name the reason of each risk:high flag](adrs/0048-a-flag-names-its-reason.md).
- [0049. A budget's limit clears its measured spread](adrs/0049-a-limit-clears-its-measured-spread.md).
- [0050. Let three tests settle a decision, at one decision point](adrs/0050-the-three-tests-settle-a-decision.md).
- [0051. Give "waits for the owner" one state, and let a script pick each batch](adrs/0051-a-script-picks-each-batch.md).
- [0052. Let an approval PR change locked assertions alone](adrs/0052-an-approval-pr-for-locked-assertions-alone.md).
- [0053. A PR's audit reports only its change](adrs/0053-a-prs-audit-reports-only-its-change.md).
- [0054. A lander takes each PR to the gate](adrs/0054-a-lander-takes-each-pr-to-the-gate.md).
- [0055. The first builder of an issue uses a cheaper model](adrs/0055-the-first-builder-uses-a-cheaper-model.md).
- [0056. Check the rules for tests before the lock](adrs/0056-check-the-rules-for-tests-before-the-lock.md).
- [0057. A light label for a change of wording](adrs/0057-a-light-label-for-wording.md).
- [0058. Show each issue's usage in the counts](adrs/0058-usage-in-the-counts.md).
- [0059. An example covers only the state that it names](adrs/0059-an-example-covers-the-state-it-names.md).
- [0060. Run each example before the owner approves it](adrs/0060-run-the-example-before-approval.md).
- [0061. The factory narrows a criterion to the owner's decision](adrs/0061-the-factory-narrows-a-criterion-to-the-owners-decision.md).
- [0062. An escalation opens with its pick](adrs/0062-an-escalation-opens-with-its-pick.md).
- [0063. Count a cause across milestones](adrs/0063-count-a-cause-across-milestones.md).
- [0064. Drop the audit as a gate](adrs/0064-drop-the-audit-as-a-gate.md).
- [0065. Only fixed checks fail a PR](adrs/0065-only-fixed-checks-fail-a-pr.md).
- [0066. Agents file no queue issues during a run](adrs/0066-agents-file-no-queue-issues-during-a-run.md).
- [0067. Every builder uses the cheaper model](adrs/0067-every-builder-uses-the-cheaper-model.md).
- [0068. The owner picks the notes](adrs/0068-the-owner-picks-the-notes.md).
- [0069. Check the knock-ons before gate 2](adrs/0069-check-the-knock-ons-before-gate-2.md).
- [0070. A wrong narrowing is a note, not a fail](adrs/0070-a-wrong-narrowing-is-a-note.md).
- [0071. The agent starts the next skill on the owner's yes](adrs/0071-the-agent-starts-the-next-skill-on-a-yes.md).
- [0072. A design fault is code that breaks a written standard](adrs/0072-a-design-fault-breaks-a-written-standard.md).
- [0073. Let `/shape` draft a project's code standards](adrs/0073-shape-drafts-a-projects-code-standards.md).
- [0074. Show the structure as diagrams before the build](adrs/0074-show-the-structure-as-diagrams.md).
- [0075. Run one design review for each milestone](adrs/0075-one-design-review-for-each-milestone.md).
- [0076. Give a refactor no lock of its own](adrs/0076-a-refactor-has-no-lock-of-its-own.md).
- [0077. Ship rules for comments and file size, turned off](adrs/0077-rules-for-comments-and-file-size.md).
- [0078. Check a design with TLA+ inside `/shape`, and leave out Lean](adrs/0078-check-a-design-with-tla-inside-shape.md).
- [0079. Keep a model beside its spec](adrs/0079-a-model-lives-beside-its-spec.md).
- [0080. Let the runner judge TLC's output, and keep TLC out of the check](adrs/0080-the-runner-judges-tlcs-output.md).
- 0081. The layout of the source. Linked in [Code standards](#code-standards).
- 0082. What is data. Linked in [Code standards](#code-standards).
- 0083. No limit on the size of a file. Linked in [Code standards](#code-standards).
- [0084. Write each path of a model in one form](adrs/0084-a-model-writes-each-path-in-one-form.md).
- [0085. Check the tests before each request for a lock](adrs/0085-check-the-tests-before-each-request-for-a-lock.md).
- [0086. The gate doesn't check that a first lock only adds tests](adrs/0086-the-gate-doesnt-check-that-a-first-lock-only-adds-tests.md).
- [0087. Add no guard for a faulty new test or a real sleep](adrs/0087-no-guard-for-a-faulty-new-test-or-a-real-sleep.md).
- [0088. One place defines each term, and each agent reads it](adrs/0088-one-place-defines-each-term.md).
- [0089. Agree a domain model before the structure](adrs/0089-a-domain-model-before-the-structure.md).
- [0090. Give each domain pattern a trigger](adrs/0090-each-pattern-has-a-trigger.md).
- [0091. A skill, `/onboard`, does the project-wide work](adrs/0091-onboard-does-the-project-wide-work.md).
- [0092. Replace an installed file only when the owner agrees](adrs/0092-replace-an-installed-file-only-on-a-yes.md).
- [0093. Retire the milestone "Easy to adopt"](adrs/0093-retire-easy-to-adopt.md).
- [0094. An agent draws no inputs on its own](adrs/0094-an-agent-draws-no-inputs-on-its-own.md).
- [0095. Make time the fourth measure of the Core](adrs/0095-time-is-a-measure-of-the-core.md).
- [0096. Run the whole check twice for each issue](adrs/0096-two-runs-of-the-whole-check.md).
- [0097. Name the only tests to run with `FACTORY_ONLY_TESTS`](adrs/0097-name-the-only-tests-to-run.md).
- [0098. Offer one milestone for several bugs](adrs/0098-bugs-in-one-milestone.md).
- [0099. Record each verifier escape](adrs/0099-record-each-verifier-escape.md).
- [0100. A second copy of logic fails a PR](adrs/0100-a-second-copy-of-logic-fails-a-pr.md).
- [0101. Fix each design finding by default](adrs/0101-fix-each-design-finding-by-default.md).
- [0102. The refactor of the design review leaves out what it can't fix](adrs/0102-a-refactor-leaves-out-what-it-cant-fix.md).
- [0103. Check the structure in a fresh context before the build](adrs/0103-check-the-structure-before-the-build.md).
- [0104. Plan the fix of a known design fault first](adrs/0104-plan-the-fix-of-a-known-fault-first.md).
- [0105. Look back at the end of each milestone, and propose lessons](adrs/0105-a-retro-in-each-milestone.md).
- [0106. State each rule in one place, and link it from the others](adrs/0106-state-each-rule-in-one-place.md).
- [0107. Show the owner each rule that nobody asked for](adrs/0107-show-the-owner-each-unrequested-rule.md).
- [0108. Post an unrequested rule on the open milestone PR before the merge](adrs/0108-post-a-rule-on-the-open-milestone-pr-first.md).

## Code standards

- The layout of the source: [ADR 0081](adrs/0081-the-layout-of-the-source.md).
- What is data: [ADR 0082](adrs/0082-what-is-data.md).
- Comments: [ADR 0025](adrs/0025-three-kinds-of-comment.md) and [ADR 0034](adrs/0034-shipped-files-name-nothing-outside-the-plugin.md).
- The size of a file: [ADR 0083](adrs/0083-no-limit-on-the-size-of-a-file.md).

## Domain model

- Design findings: [Code design](specs/code-design.md#domain-model).
- Lessons: [The retro](specs/retro.md#domain-model).
- Unrequested rules: [Unrequested rules](specs/unrequested-rules.md#domain-model).

## Lab findings

- [TLA+ and Lean on the factory](lab/formal-methods/README.md): eight faults that the two tools found in the gate and the skills. Milestones 5 and 7 fix them.
- [Verify skill changes](lab/verify-skill-changes/README.md): one cheap call with no tools finds an escape hatch in skill text. Milestone 9 replaces evals with it.

## Terms

- **Owner:** the person who approves the design and reviews each milestone PR.
- **Criterion:** one line in an issue's acceptance criteria. It says what someone can observe once the work is complete.
- **Lazy reading:** a reading of a skill's text that keeps to its letter and does nothing more. `audit.sh` makes one with a small model, when a person or a session runs it by hand.
- **Locked tests:** the acceptance tests for an issue. The builder writes them from the criteria before any code, then locks them with a tag in git, which a GitHub Action creates. After that, a builder may change them only by two amendments that the verifier judges. The owner's merge can also change a locked test: in an approval PR, in a refactor, or in a PR into the trunk before an issue starts.
- **Lander:** a fresh subagent that `run-milestone` starts for one PR. It waits for CI, invokes the verifier and runs `land.sh`, then reports one line.
- **Verifier:** the `/verify-pr` skill. It checks a PR against its issue in a fresh context, then posts a verdict as a PR comment.
- **Check:** `.factory/check.sh`, the project's one verification command.
- **Whole check:** a run of the check with every test. Not: a run in which `FACTORY_ONLY_TESTS` names the tests.
- **Rule:** a statement in a spec, a skill or another doc that says what must hold or what a reader must do. In [the rules of the check](specs/rules.md), it is a rule of the check.
- **Rule of the check:** an executable in `.factory/rules/` that the check runs. It fails and names the fix.
- **Gate:** `merge-gate.sh`, a script that decides with fixed rules whether a PR can merge.
- **Trunk:** the branch the factory merges work into. Its spec is in the list above.
- **Milestone branch:** `milestone-<M>`, where a milestone's issue PRs merge before the owner reviews it.
- **Queue:** the open issues labelled `factory:needs-refinement`. Each one waits for `/shape`, or holds a draft of `/onboard`.
- **Spec:** a file in `docs/specs` that says what one area of the product does.
- **ADR:** a file in `docs/adrs` that records one decision.
- **Domain model:** the section of a spec that gives each main thing of an area, its states, what changes them, what it refuses, and each rule with its keeper and its breaking scene. Not: a TLA+ model.
- **Keeper:** the one thing of the domain model that makes sure a rule holds.
- **Chosen scene:** a test or a run whose inputs an agent picked to show one mistake. Not: drawn inputs.
- **Breaking scene:** the chosen scene that a domain model gives beside a rule. It would show the rule broken.
- **Drawn inputs:** inputs that a generator picks, such as random values or random sessions of the product.
- **Pattern:** one of the seven shapes for code in the principle skill `domain-patterns`, such as a value object.
- **Changeset:** the draft issues and roadmap edits that `/shape` shows the owner at gate 2.
- **Verdict:** the verifier's answer on a PR: `pass`, `fail` or `human`.
- **Finding:** a fault that a probe, the verifier or the design review reports. Only a finding of a fixed check fails a PR (ADR 0065 and ADR 0100). The verifier writes each other finding as a note.
- **Design finding:** a place in the source that breaks a written standard of design, and that goes to the fix round. The design review reports most of them. It is open, left on purpose or fixed. Not: a finding that fails a PR.
- **Design record:** the file `design-findings.md` in the docs folder. It holds each design finding that isn't fixed.
- **Left on purpose:** the state of a design finding that the owner chose not to fix. Not: open, which is a design finding that a fix round takes.
- **Fix round:** the refactor issues that `run-milestone` builds for the open design findings, after the design review and before the milestone PR.
- **Second copy:** code that works out what other code of the source already works out, so that one change of a rule must reach both. Not: two places that look alike and answer different questions.
- **Note:** a line for the owner that fails nothing. The owner picks which notes become work.
- **Unrequested rule:** a change of text that agents load, that changes what a reader does, and that no criterion of the issue names. Not: a change of wording, or a choice.
- **Retro:** the look back that `run-milestone` starts before it opens the milestone PR. Not: the milestone review, which the owner does.
- **Theme:** a cause that at least two separate cases share. Not: a symptom, or a cause that the counts list.
- **Lesson:** a change to a doc that agents load, which the retro proposes for a theme. It holds no history. Not: a note, which names one fault.
- **Lessons PR:** the PR of the retro's lessons. The owner's merge accepts them.
- **Escalation:** a comment on an issue that asks the owner for a decision and stops the work on that issue.
- **Escape:** a bug's break of a criterion of one issue, when the verifier gave that issue's PR a `pass` or a `human` verdict. A bug that breaks criteria of two issues is two escapes. Not: a break of only a line of a spec or an ADR.
- **Shipped file:** a file under `skills/`. An agent reads it in another project's repo, so it names nothing that only this repo has (ADR 0034).
- **Model:** a TLA+ description of a spec's paths and promises. TLC, the checker for TLA+, tries every order of the paths. Not: the domain model, or a Claude model.
- **Principle:** a skill whose description starts with `Principle:`. It settles a decision that the criteria and the docs leave open (ADR 0035).
- **Choice:** an option that a builder takes without the owner, because it is the best on three tests. It best serves the issue's Goal, it is the easiest to maintain, and it fits the existing patterns. The PR body records it in a `factory-choice:` line (ADR 0050).
