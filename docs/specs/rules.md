# Rules

A rule is a check that fails and names the fix. The project's check runs every rule.

## Intent

### Core

A rule that the owner wants kept is a check that fails and names the fix. A rule needs evidence: the owner asks for it, or its cause came up in two issues. The quantity that matters: faults that a rule exists to stop and that reach a PR again, which must be none. The other measure is rules that fail with no fault behind them.

### Derived from the core

- A rule that the owner wants kept is a check, not a reminder in a comment or a prompt. When the check fails, it says what to do instead.
- A builder can't silence a rule without the owner. Removing a rule, changing it or suppressing it in the code goes to the owner.
- The factory bans a method that needs a lot of judgement to use well, and doesn't explain it.
- A rule stays while real runs show the fault that it guards, in the causes and counts of failed verdicts. A rule leaves by the owner's decision, with no experiment first. See [ADR 0038](../adrs/0038-real-runs-decide-whether-a-rule-stays.md).
- Nothing turns a single correction into a rule. A rule comes from the owner, or from a cause that came up in two issues.

## Behaviour

### A rule

- A rule is an executable file in `.factory/rules/`. The check calls it as `<rule> <checkout>`. See [ADR 0023](../adrs/0023-rules-are-executables.md).
- A rule prints one line for each finding: `file:line: what's wrong: what to do instead`.
- A rule exits 0 when it finds nothing, and 1 when it finds something. Any other exit means that the rule itself broke, and the check fails and says so.

### The check runs the rules

- The check runs every rule in `.factory/rules/`, in name order. It puts the rule's name before each line that the rule prints.
- For each rule that doesn't exit 0, the check fails and writes `fail rule:<name>` to the results file. So `lock-tests.sh` refuses to lock while a rule fails, as for any failed step.

### Bans

- The factory ships the rule `bans.sh`. It reads `.factory/bans`, a list of blocks with a blank line between them:

  ```
  ban: \bmapfile\b
  in: \.sh$
  use: a `while IFS= read -r` loop. macOS's bash 3.2 has no mapfile.
  ```

- `ban:` is the banned text, as an extended regex. `in:` is a regex for the tracked files that the ban covers. `use:` is the fix that the check prints.
- `bans.sh` finds the banned text anywhere in a covered file, in code, strings and comments alike.
- `setup.sh` installs `rules/bans.sh`, the two rules of [Comments and file size](#comments-and-file-size), the file `source-files.sh` that those two rules read, an empty `bans` list, and a check template that runs the rules. [Onboarding](onboarding.md#installed-files) says how a project gets a newer version of the rules.
- A project with its own linter adds a rule that calls it, such as `npx eslint --format unix .`.

### Comments and file size

- The factory ships two rules for source files, `comments.sh` and `file-size.sh`. See [ADR 0077](../adrs/0077-rules-for-comments-and-file-size.md).
- `SOURCE_FILES` in `.factory/config` is a regex for the tracked files that both rules cover.
- `comments.sh` refuses a whole-line comment, except a line that names an ADR. A first line that starts with `#!` isn't a comment. `COMMENT_LINE` is a regex for such a comment in the project's language. When it is empty, the rule finds nothing.
- `file-size.sh` refuses a file with more lines than `MAX_FILE_LINES`. When it is empty, the rule finds nothing.

### What goes to the owner

- `.factory/` is in `PROTECTED`. So a PR that adds, changes or removes a rule or a ban goes to the owner. In a milestone, the gate flags it.
- `SUPPRESSIONS` is a regex in `.factory/config` for a line that silences a tool, such as `shellcheck disable`. The gate sends a PR that adds such a line to the owner. In a milestone, the gate flags it. See [the gate](merge-gate.md).

### Causes

- A fail verdict names a cause for each finding, so that a cause that comes up twice can become a rule. See [the factory](factory.md).

## Out of scope

- A rule that reads the code's structure, as a parser does. A project adds one by calling its own linter from a rule.
- Rules that run outside the check, such as in an editor.
