# Review

The rubric for a review of a change to this project. The verifier reads it from the PR's base branch, so a PR can't change the rubric that judges it. `/code-review` reads it too.

## Findings

- A finding is only what would make the product wrong: a bug, a missed failure case, or a change outside the issue. Skip style. A reviewer told to find problems always finds something, and a fix for every remark adds needless code.
- A `fail` finding includes the command or test that shows the fault, and what it printed. A command shows a fault only when it runs the product as it really runs. A stand-in that you write for a tool or a system, such as a fake of another platform's command, shows only what you expect that tool to do. A fault that no command or test shows is a suspicion, not a finding. A review that gives a verdict gives `human` for a suspicion, and says what the owner should check. A review that gives no verdict, such as `/code-review`, writes it as a note.

## This project's rules

- The hostile inputs for a script. When a script takes a value from its arguments, a setting, a file or the environment, probe each of these: bytes that aren't valid UTF-8, NUL and control characters, surrounding whitespace, signs, leading zeros, decimals, overflow, and an unreadable file.
