# Onboarding

How a project gets the factory, and keeps its files, terms and domain model up to date.

## Intent

### Core

`/onboard` brings a project to the state that the factory's other skills expect, so that `/shape` holds only the work of one design. The quantity that matters: the parts of that state that a project lacks, against the time that the owner spends to add them.

### Derived from the core

- A project needs this work once, and again after an upgrade of the plugin. So `/onboard` is safe to run again: it does only the parts that are missing, and keeps what the project has.
- The code and the specs of a project already hold most of its terms and rules. So `/onboard` drafts them, and the owner corrects the draft.
- A long read hides a wrong line. So the owner corrects the terms and the model one area at a time.
- The owner can stop at any time. So the draft is in a queue issue, and a later session continues it.
- A project can change an installed file on purpose. So only the owner's yes replaces a file.
- The factory works in a project that declines a part.

### What would feel wrong

- An offer that comes back after the owner said no.
- A feature's design that stops for work on the whole project.
- A model that the owner reads as a form and doesn't correct.
- A change of the project's own that an upgrade removes.

## Behaviour

### The parts

`/onboard` looks at each part in this order, and does the ones that are missing:

1. **The install.** It runs `setup.sh`, which adds each missing label, and each missing file that `KEEP_FILES` doesn't list. Then it refreshes the [installed files](#installed-files).
2. **The check.** When `.factory/check.sh` runs no command of the project yet, it fills in the project's verification command. When the check doesn't name `FACTORY_ONLY_TESTS`, it adds the setting, so that the check can run only the tests that the setting names. When the project's test tool can't run single tests, a comment in the check names the setting and says so.
3. **The code standards.** When `## Code standards` of the docs index is missing, empty or the template's text, it drafts the ADRs that [code design](code-design.md#code-standards) lists. It drafts them from the project's language, its code and the owner's words, and marks each guess `(agent)`.
4. **The terms and the domain model.** When the project has code, and `## Domain model` of the index is missing, empty or the template's text, it reads the specs and all the source. It drafts the terms and [the domain model](design.md#the-domain-model) of one area, with the breaking scene of each rule, and marks each guess `(agent)`. The owner corrects them, and then the next area starts. After the last area, it lists each word that two areas use for different things, and each rule that has two keepers. The owner settles each one.
5. **The breaks.** After part 4, it lists each place where the code breaks the corrected model, with the file, the line and the rule. The owner chooses for each one: `/bug`, the queue or drop. A bug quotes a line that the owner approved, so `/bug` starts after the owner merges the PR.

A line of the model that `/onboard` drafts from existing code gets no criterion and no test of its own. It gets them when a design changes it.

- An area with no spec gets one. `/onboard` drafts its Core, and the owner approves it with the model.
- A project with no code gets parts 1 to 3. Its terms and its model grow through `/shape`.
- When origin has no branch, `/onboard` asks the owner to push a first commit, because a PR needs a base.
- Before the PR, it tells the owner each conflict between its docs and an issue that a builder has started.
- It opens one PR into the trunk, with the files and the docs. The owner merges it.

### The offer

- `/onboard` starts when the owner asks for it, or says yes to an offer.
- `/shape` makes the offer before the design starts, and waits for the answer. The offer lists the code standards when the request changes code and the project has none. It lists the terms and the domain model when the project has code and no model. A small change gets no offer.
- When the owner accepts a part, `/onboard` runs first. The design goes on after the owner merges its PR. When the owner declines every part, the design goes on at once.
- A part that the owner declines gets a line that is only `None`, in `## Code standards` or in `## Domain model` of the docs index. The line goes into the PR of `/onboard`, or with the docs of the design when `/onboard` doesn't run. `/shape` offers that part no more.
- A project with no `.factory/config` has no factory. `/shape` and `/bug` then offer `/onboard`, and do nothing else until it has run.
- When the owner asks for `/onboard`, it also does a part that has `None`, and removes that line.
- An issue, a locked test or a milestone that exists before an upgrade doesn't change. A project with no terms and no model works without them.

See [ADR 0091](../adrs/0091-onboard-does-the-project-wide-work.md).

### Installed files

- An upgrade of the plugin changes no file in a project.
- `setup.sh` opens the folder that its path names in one way, with each option and with none. The path can start with a drive, such as `C:/`. A path such as `link/..`, or a `GIT_DIR` in the environment, never leads it to another folder.
- `setup.sh` adds a `.gitkeep` to the folder of the specs or of the ADRs only when that folder holds nothing.
- `setup.sh --check <repo>` compares the project with the templates, and changes nothing. It prints a line for each of these:
  - A file that `setup.sh` installs, other than a `.gitkeep`, and that is missing.
  - A file of the factory that differs from its template. These files are the test-lock hook, the two workflows, the three rules and `source-files.sh`. A difference only in line endings doesn't count.
  - A setting that the config template names and the project's config doesn't. A commented line, such as `# DOCS_DIR=docs`, names its setting.
  - A check that doesn't name `FACTORY_ONLY_TESTS`. The line is `check FACTORY_ONLY_TESTS`.
- It exits 0 when it prints no line, 1 when it prints one, and 2 on an error.
- `KEEP_FILES` in `.factory/config` lists paths that `setup.sh` doesn't add, list or replace. Its value never comes from the environment. `/onboard` adds a path when the owner keeps a file as it is.
- `/onboard` shows each difference. On the owner's yes, it replaces the file with `setup.sh --replace <repo> <path>`. That command refuses a path that isn't a file of the factory. `/onboard` adds each missing setting to the config with the template's lines, and the owner sees it in the PR.
- `/shape` runs `setup.sh --check` when it starts. When that prints a line, `/shape` says in one line that `/onboard` can refresh the files. It asks nothing, and the design goes on.

See [ADR 0092](../adrs/0092-replace-an-installed-file-only-on-a-yes.md).

## Out of scope

- An update of the plugin itself, which Claude Code does.
- A merge of a project's own change with a newer template. The owner keeps one of the two.
- Recipes for the check, and an example project (ADR 0093).
